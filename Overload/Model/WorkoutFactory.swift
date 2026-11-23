import Foundation
import SwiftData

enum WorkoutFactory {
    /// Most recent finished entry of this exercise, used to prefill weights.
    static func lastEntry(for exercise: Exercise, excluding workout: Workout? = nil) -> WorkoutEntry? {
        exercise.entries
            .filter { $0.workout?.finishedAt != nil && $0.workout !== workout && $0.sets.contains(where: \.done) }
            .max { ($0.workout?.startedAt ?? .distantPast) < ($1.workout?.startedAt ?? .distantPast) }
    }

    static func start(day: ProgramDay?, in context: ModelContext) -> Workout {
        let title = day.map { day in
            if let program = day.program?.name, program != day.name { return "\(program) · \(day.name)" }
            return day.name
        } ?? "Serbest antrenman"
        let workout = Workout(title: title, day: day)
        context.insert(workout)
        for (index, planned) in (day?.orderedItems ?? []).enumerated() {
            guard let exercise = planned.exercise else { continue }
            add(exercise, to: workout, order: index, sets: planned.sets, reps: planned.repsLow,
                target: planned.targetText, in: context)
        }
        try? context.save()
        return workout
    }

    /// Adds an exercise; sets are prefilled from the last time it was done.
    static func add(_ exercise: Exercise, to workout: Workout, order: Int? = nil, sets: Int = 3, reps: Int = 10,
                    target: String? = nil, in context: ModelContext) {
        let entry = WorkoutEntry(order: order ?? ((workout.entries.map(\.order).max() ?? -1) + 1), target: target)
        context.insert(entry)
        entry.exercise = exercise
        entry.workout = workout
        let previous = lastEntry(for: exercise, excluding: workout)?.orderedSets.filter(\.done) ?? []
        for index in 0..<max(sets, 1) {
            let source = previous.indices.contains(index) ? previous[index] : previous.last
            let log = SetLog(order: index, weight: source?.weight ?? 0, reps: source?.reps ?? reps)
            context.insert(log)
            log.entry = entry
        }
    }

    static func addSet(to entry: WorkoutEntry, in context: ModelContext) {
        let last = entry.orderedSets.last
        let log = SetLog(order: (last?.order ?? -1) + 1, weight: last?.weight ?? 0, reps: last?.reps ?? 10)
        context.insert(log)
        log.entry = entry
    }

    /// Unticked sets are dropped; exercises with no ticked sets are removed.
    static func finish(_ workout: Workout, in context: ModelContext) {
        for entry in workout.entries {
            for log in entry.sets where !log.done { context.delete(log) }
            if !entry.sets.contains(where: \.done) { context.delete(entry) }
        }
        workout.finishedAt = .now
        try? context.save()
    }

    /// The day after the one done last in this program.
    static func nextDay(in program: Program) -> ProgramDay? {
        let days = program.orderedDays
        guard !days.isEmpty else { return nil }
        let last = days.flatMap(\.workouts)
            .filter { $0.finishedAt != nil }
            .max { $0.startedAt < $1.startedAt }
        guard let lastDay = last?.day, let index = days.firstIndex(where: { $0 === lastDay }) else { return days.first }
        return days[(index + 1) % days.count]
    }
}

struct WeekSummary {
    var workouts = 0
    var sets = 0
    var volume: Double = 0
    var records: [(name: String, oneRepMax: Double)] = []

    static func make(for interval: DateInterval, workouts all: [Workout]) -> WeekSummary {
        var summary = WeekSummary()
        let inWeek = all.filter { $0.finishedAt != nil && interval.contains($0.startedAt) }
        summary.workouts = inWeek.count
        summary.sets = inWeek.reduce(0) { $0 + $1.doneSets.count }
        summary.volume = inWeek.reduce(0) { $0 + $1.volume }
        // A record is a best estimated 1RM this week above everything before the week.
        var bestThisWeek: [PersistentIdentifier: (Exercise, Double)] = [:]
        for entry in inWeek.flatMap(\.entries) {
            guard let exercise = entry.exercise else { continue }
            let value = entry.bestOneRepMax
            if value > (bestThisWeek[exercise.persistentModelID]?.1 ?? 0) {
                bestThisWeek[exercise.persistentModelID] = (exercise, value)
            }
        }
        for (exercise, value) in bestThisWeek.values {
            let before = exercise.entries
                .filter { ($0.workout?.finishedAt != nil) && ($0.workout?.startedAt ?? .distantFuture) < interval.start }
                .map(\.bestOneRepMax).max() ?? 0
            if before > 0 && value > before { summary.records.append((exercise.name, value)) }
        }
        summary.records.sort { $0.oneRepMax > $1.oneRepMax }
        return summary
    }
}
