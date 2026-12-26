import Foundation
import SwiftData

/// A program suggested in the chat; nothing is stored until the person adds it.
struct ProgramDraft {
    struct Item: Identifiable {
        let id = UUID()
        let exercise: Exercise
        let sets: Int
        let low: Int
        let high: Int
        var target: String { low == high ? "\(sets) × \(low)" : "\(sets) × \(low)–\(high)" }
    }
    struct Day: Identifiable {
        let id = UUID()
        let name: String
        let items: [Item]
    }

    let name: String
    let days: [Day]

    /// Adds the program, or updates the one with the same name. Days that keep their
    /// name stay the same objects, so past workouts remain linked to them.
    @discardableResult
    func save(in context: ModelContext) -> Program {
        let program = Self.existing(named: name, in: context) ?? {
            let new = Program(name: name)
            context.insert(new)
            return new
        }()
        var old = program.orderedDays
        for (order, draft) in days.enumerated() {
            let day: ProgramDay
            if let index = old.firstIndex(where: { $0.name == draft.name }) {
                day = old.remove(at: index)
                day.order = order
                for item in day.items { context.delete(item) }
                day.items = []
            } else {
                day = ProgramDay(name: draft.name, order: order)
                context.insert(day)
                day.program = program
            }
            for (index, item) in draft.items.enumerated() {
                let planned = PlannedExercise(order: index, sets: item.sets, repsLow: item.low, repsHigh: item.high)
                context.insert(planned)
                planned.exercise = item.exercise
                planned.day = day
            }
        }
        for day in old {
            program.days.removeAll { $0 === day }
            context.delete(day)
        }
        try? context.save()
        return program
    }

    static func existing(named name: String, in context: ModelContext) -> Program? {
        ((try? context.fetch(FetchDescriptor<Program>())) ?? []).first { $0.name == name }
    }
}

/// The JSON ChatGPT answers with.
struct CoachReply: Decodable {
    struct Item: Decodable { let exercise: String; let sets: Int; let reps_low: Int; let reps_high: Int }
    struct Day: Decodable { let name: String; let exercises: [Item] }
    struct Plan: Decodable { let name: String; let days: [Day] }
    let message: String
    let program: Plan?

    /// Accepts bare JSON or JSON inside other text.
    static func parse(_ text: String) -> CoachReply? {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}"), start < end else { return nil }
        return try? JSONDecoder().decode(CoachReply.self, from: Data(text[start...end].utf8))
    }

    /// Keeps only exercises the app knows and sane numbers.
    func draft(exercises: [String: Exercise]) -> ProgramDraft? {
        guard let program else { return nil }
        var used = Set<String>()
        let days = program.days.prefix(7).enumerated().compactMap { index, day -> ProgramDraft.Day? in
            let items = day.exercises.prefix(15).compactMap { item -> ProgramDraft.Item? in
                guard let exercise = exercises[item.exercise] else { return nil }
                let low = min(max(item.reps_low, 1), 50)
                return .init(exercise: exercise, sets: min(max(item.sets, 1), 10), low: low, high: min(max(item.reps_high, low), 50))
            }
            guard !items.isEmpty else { return nil }
            var name = day.name.trimmingCharacters(in: .whitespacesAndNewlines)
            if name.isEmpty || used.contains(name) { name = "\(index + 1). gün" }
            used.insert(name)
            return .init(name: String(name.prefix(60)), items: items)
        }
        guard !days.isEmpty else { return nil }
        let name = program.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return ProgramDraft(name: name.isEmpty ? "Programım" : String(name.prefix(60)), days: days)
    }

    static let schema: [String: Any] = {
        func object(_ properties: [String: Any], nullable: Bool = false) -> [String: Any] {
            ["type": nullable ? ["object", "null"] as Any : "object", "properties": properties,
             "required": properties.keys.sorted(), "additionalProperties": false]
        }
        let string = ["type": "string"], integer = ["type": "integer"]
        let item = object(["exercise": string, "sets": integer, "reps_low": integer, "reps_high": integer])
        let day = object(["name": string, "exercises": ["type": "array", "items": item]])
        return object(["message": string,
                       "program": object(["name": string, "days": ["type": "array", "items": day]], nullable: true)])
    }()
}
