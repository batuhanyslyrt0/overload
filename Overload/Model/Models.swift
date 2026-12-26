import Foundation
import SwiftData

enum MuscleGroup: String, CaseIterable, Identifiable, Codable {
    case chest, back, shoulders, legs, arms, core

    var id: String { rawValue }

    var title: String {
        switch self {
        case .chest: "Göğüs"
        case .back: "Sırt"
        case .shoulders: "Omuz"
        case .legs: "Bacak"
        case .arms: "Kol"
        case .core: "Karın"
        }
    }
}

@Model
final class Exercise {
    /// Everkinetic number ("0042") for built-in exercises, nil for the user's own.
    var catalogID: String?
    var name: String
    var muscleRaw: String
    var equipment: String
    var howTo: String
    var caution: String
    var createdAt: Date
    /// Exercises the user plans to do; shown first when picking.
    var isFavorite: Bool = false
    /// The user's own photo, for example of the machine at their gym.
    @Attribute(.externalStorage) var photo: Data?

    @Relationship(deleteRule: .nullify, inverse: \WorkoutEntry.exercise)
    var entries: [WorkoutEntry] = []

    @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.exercise)
    var planned: [PlannedExercise] = []

    init(catalogID: String?, name: String, muscle: MuscleGroup, equipment: String, howTo: String = "", caution: String = "") {
        self.catalogID = catalogID
        self.name = name
        self.muscleRaw = muscle.rawValue
        self.equipment = equipment
        self.howTo = howTo
        self.caution = caution
        self.createdAt = .now
    }

    var muscle: MuscleGroup {
        get { MuscleGroup(rawValue: muscleRaw) ?? .core }
        set { muscleRaw = newValue.rawValue }
    }

    var isCustom: Bool { catalogID == nil }
}

@Model
final class Program {
    var name: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \ProgramDay.program)
    var days: [ProgramDay] = []

    init(name: String) {
        self.name = name
        self.createdAt = .now
    }

    var orderedDays: [ProgramDay] { days.sorted { $0.order < $1.order } }
}

@Model
final class ProgramDay {
    var name: String
    var order: Int
    var program: Program?

    @Relationship(deleteRule: .cascade, inverse: \PlannedExercise.day)
    var items: [PlannedExercise] = []

    @Relationship(deleteRule: .nullify, inverse: \Workout.day)
    var workouts: [Workout] = []

    init(name: String, order: Int) {
        self.name = name
        self.order = order
    }

    var orderedItems: [PlannedExercise] { items.sorted { $0.order < $1.order } }
}

@Model
final class PlannedExercise {
    var order: Int
    var sets: Int
    var repsLow: Int
    var repsHigh: Int
    var exercise: Exercise?
    var day: ProgramDay?

    init(order: Int, sets: Int, repsLow: Int, repsHigh: Int) {
        self.order = order
        self.sets = sets
        self.repsLow = repsLow
        self.repsHigh = repsHigh
    }

    var targetText: String {
        repsLow == repsHigh ? "\(sets) × \(repsLow)" : "\(sets) × \(repsLow)–\(repsHigh)"
    }
}

@Model
final class Workout {
    var title: String
    /// When "Başlat" was tapped. Until then it is the time the workout was opened.
    var startedAt: Date
    var finishedAt: Date?
    /// False while exercises are being picked, before "Başlat". Older records were all started.
    var begun: Bool = true
    var day: ProgramDay?

    @Relationship(deleteRule: .cascade, inverse: \WorkoutEntry.workout)
    var entries: [WorkoutEntry] = []

    init(title: String, day: ProgramDay? = nil) {
        self.title = title
        self.startedAt = .now
        self.begun = false
        self.day = day
    }

    var orderedEntries: [WorkoutEntry] { entries.sorted { $0.order < $1.order } }
    var doneSets: [SetLog] { entries.flatMap(\.sets).filter(\.done) }
    var volume: Double { doneSets.reduce(0) { $0 + $1.weight * Double($1.reps) } }
    var lastSetAt: Date? { doneSets.compactMap(\.doneAt).max() }
    var duration: TimeInterval { (finishedAt ?? .now).timeIntervalSince(startedAt) }
}

@Model
final class WorkoutEntry {
    var order: Int
    var target: String?
    var exercise: Exercise?
    var workout: Workout?

    @Relationship(deleteRule: .cascade, inverse: \SetLog.entry)
    var sets: [SetLog] = []

    init(order: Int, target: String? = nil) {
        self.order = order
        self.target = target
    }

    var orderedSets: [SetLog] { sets.sorted { $0.order < $1.order } }
    var bestOneRepMax: Double { sets.filter(\.done).map(\.oneRepMax).max() ?? 0 }
    var topWeight: Double { sets.filter(\.done).map(\.weight).max() ?? 0 }
}

@Model
final class SetLog {
    var order: Int
    var weight: Double
    var reps: Int
    var done: Bool
    var doneAt: Date?
    var entry: WorkoutEntry?

    init(order: Int, weight: Double, reps: Int) {
        self.order = order
        self.weight = weight
        self.reps = reps
        self.done = false
    }

    var oneRepMax: Double { Formulas.oneRepMax(weight: weight, reps: reps) }
}

@Model
final class BodyWeight {
    var date: Date
    var kg: Double
    /// "scale", "manual" or "health"
    var source: String
    var impedance: Int?
    var healthUUID: UUID?

    init(date: Date, kg: Double, source: String, impedance: Int? = nil, healthUUID: UUID? = nil) {
        self.date = date
        self.kg = kg
        self.source = source
        self.impedance = impedance
        self.healthUUID = healthUUID
    }

    var sourceTitle: String {
        switch source {
        case "scale": "Tartı"
        case "health": "Sağlık"
        default: "Elle"
        }
    }
}

nonisolated enum Formulas {
    /// Epley estimate. A single rep is the weight itself.
    static func oneRepMax(weight: Double, reps: Int) -> Double {
        guard weight > 0, reps > 0 else { return 0 }
        if reps == 1 { return weight }
        return weight * (1 + Double(reps) / 30)
    }

    static func bmi(kg: Double, heightCm: Double) -> Double? {
        guard heightCm > 0 else { return nil }
        let m = heightCm / 100
        return kg / (m * m)
    }
}

nonisolated enum Format {
    static func kg(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "tr_TR")))
    }

    static func volume(_ value: Double) -> String {
        if value >= 10_000 {
            return (value / 1000).formatted(.number.precision(.fractionLength(0...1)).locale(Locale(identifier: "tr_TR"))) + " t"
        }
        return value.formatted(.number.precision(.fractionLength(0)).locale(Locale(identifier: "tr_TR"))) + " kg"
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        if minutes < 60 { return "\(minutes) dk" }
        return "\(minutes / 60) sa \(minutes % 60) dk"
    }

    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let (hours, minutes, rest) = (total / 3600, total / 60 % 60, total % 60)
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, rest) : String(format: "%d:%02d", minutes, rest)
    }

    static func parseNumber(_ text: String) -> Double? {
        Double(text.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces))
    }
}

extension Calendar {
    static let turkish: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "tr_TR")
        calendar.firstWeekday = 2
        return calendar
    }()
}
