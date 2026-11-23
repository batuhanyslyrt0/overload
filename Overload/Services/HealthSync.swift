import Foundation
import HealthKit
import SwiftData

/// Optional Apple Health link for body weight. Reads weights other apps wrote
/// (for example the Xiaomi app) and can write the scale readings Overload takes.
enum HealthSync {
    static let store = HKHealthStore()
    static let bodyMass = HKQuantityType(.bodyMass)

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    static func requestAccess(write: Bool) async throws {
        try await store.requestAuthorization(toShare: write ? [bodyMass] : [], read: [bodyMass])
    }

    /// Imports the last year of weights that are not ours and not imported before.
    static func importWeights(into context: ModelContext) async throws -> Int {
        let start = Calendar.current.date(byAdding: .year, value: -1, to: .now)
        let predicate = HKQuery.predicateForSamples(withStart: start, end: nil)
        let descriptor = HKSampleQueryDescriptor(
            predicates: [.quantitySample(type: bodyMass, predicate: predicate)],
            sortDescriptors: [SortDescriptor(\.startDate, order: .reverse)])
        let samples = try await descriptor.result(for: store)
        let known = Set(((try? context.fetch(FetchDescriptor<BodyWeight>())) ?? []).compactMap(\.healthUUID))
        let ownBundle = Bundle.main.bundleIdentifier
        var added = 0
        for sample in samples where !known.contains(sample.uuid) && sample.sourceRevision.source.bundleIdentifier != ownBundle {
            let kg = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
            context.insert(BodyWeight(date: sample.startDate, kg: kg, source: "health", healthUUID: sample.uuid))
            added += 1
        }
        try? context.save()
        return added
    }

    static func write(kg: Double, date: Date) async {
        guard isAvailable, store.authorizationStatus(for: bodyMass) == .sharingAuthorized else { return }
        let sample = HKQuantitySample(type: bodyMass, quantity: HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: kg),
                                      start: date, end: date)
        try? await store.save(sample)
    }
}
