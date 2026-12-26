#if DEBUG
import Foundation
import SwiftData

/// Sample data for App Store screenshots. Only in debug builds, only with the
/// launch argument `-OverloadDemo <screen>`; it uses an in-memory store, so the
/// person's own data is never touched.
enum Demo {
    /// `-OverloadDemo fresh` also stays on for later launches from the home screen
    /// (so a screen recording can start from tapping the icon); `-OverloadDemo off` ends it.
    static let screen: String? = {
        let args = ProcessInfo.processInfo.arguments
        let defaults = UserDefaults.standard
        if let index = args.firstIndex(of: "-OverloadDemo"), args.indices.contains(index + 1) {
            let value = args[index + 1]
            if value == "fresh" { defaults.set(true, forKey: "demoFreshSticky") }
            if value == "off" { defaults.removeObject(forKey: "demoFreshSticky"); return nil }
            return value
        }
        return defaults.bool(forKey: "demoFreshSticky") ? "fresh" : nil
    }()

    static var isOn: Bool { screen != nil }

    static func seed(_ context: ModelContext) {
        UserDefaults.standard.set(178.0, forKey: "heightCm")
        UserDefaults.standard.set(90, forKey: "restSeconds")
        let program = ProgramTemplates.create(ProgramTemplates.all[1], in: context)
        let days = program.orderedDays
        let calendar = Calendar.turkish
        let today = calendar.startOfDay(for: .now)

        // Every other day for five weeks, including this morning; weights go up slowly.
        var sessions: [(Date, ProgramDay, Int)] = []
        let count = 18
        for i in 0..<count {
            let daysAgo = (count - 1 - i) * 2
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: today)!
            sessions.append((date, days[i % days.count], i / 3))
        }
        let base: [String: Double] = ["0042": 50, "0061": 16, "0004": 30, "0018": 6, "0205": 20,
                                      "0093": 40, "0025": 40, "0024": 18, "0023": 5, "0211": 20,
                                      "0122": 60, "0118": 50, "0127": 100, "0117": 30, "0281": 40]
        let step: [String: Double] = ["0042": 2.5, "0122": 2.5, "0118": 2.5, "0127": 10, "0093": 2.5, "0025": 2.5]
        for (date, day, week) in sessions {
            let workout = Workout(title: "\(day.name), \(program.name)", day: day)
            context.insert(workout)
            workout.begun = true
            workout.startedAt = date.addingTimeInterval(7 * 3600 + 30 * 60)
            workout.finishedAt = workout.startedAt.addingTimeInterval(62 * 60)
            for (order, planned) in day.orderedItems.enumerated() {
                guard let exercise = planned.exercise, let id = exercise.catalogID else { continue }
                let entry = WorkoutEntry(order: order, target: planned.targetText)
                context.insert(entry)
                entry.exercise = exercise
                entry.workout = workout
                let weight = (base[id] ?? 10) + Double(week) * (step[id] ?? 1)
                for set in 0..<planned.sets {
                    let log = SetLog(order: set, weight: weight, reps: max(planned.repsLow, planned.repsHigh - set))
                    context.insert(log)
                    log.done = true
                    log.doneAt = workout.startedAt.addingTimeInterval(Double(order * 10 + set * 2) * 60)
                    log.entry = entry
                }
            }
        }

        // Body weight from the scale, most mornings.
        var kg = 82.4
        for daysAgo in stride(from: 60, through: 0, by: -1) where daysAgo % 3 != 1 {
            kg -= 0.05 + Double((daysAgo * 7) % 5) * 0.01 - 0.02
            let date = calendar.date(byAdding: .day, value: -daysAgo, to: today)!.addingTimeInterval(7.5 * 3600)
            context.insert(BodyWeight(date: min(date, .now), kg: (kg * 10).rounded() / 10, source: "scale"))
        }

        if screen == "workout" {
            let workout = WorkoutFactory.prepare(day: days[2], in: context)
            workout.begun = true
            workout.startedAt = .now.addingTimeInterval(-14 * 60)
            for log in workout.orderedEntries.first?.orderedSets.prefix(2) ?? [] {
                log.done = true
                log.doneAt = .now
            }
        }
        for id in ["0066", "0123", "0142", "0212"] {
            let exercise = try? context.fetch(FetchDescriptor<Exercise>(predicate: #Predicate { $0.catalogID == id })).first
            exercise?.isFavorite = true
        }
        try? context.save()
    }
}
#endif
