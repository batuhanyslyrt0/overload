import SwiftData
import SwiftUI

@main
struct OverloadApp: App {
    let container: ModelContainer
    @State private var scale = ScaleScanner()
    @State private var coach = CoachSession()

    init() {
        Ink.applyAppearance()
        let schema = Schema([Exercise.self, Program.self, ProgramDay.self, PlannedExercise.self,
                             Workout.self, WorkoutEntry.self, SetLog.self, BodyWeight.self])
        // Data stays on this phone: no CloudKit.
        #if DEBUG
        let inMemory = Demo.isOn
        #else
        let inMemory = false
        #endif
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            fatalError("Veritabanı açılamadı: \(error)")
        }
        ExerciseCatalog.seed(into: container.mainContext)
        #if DEBUG
        // "fresh" opens an empty in-memory store (first-run flow for screen recordings).
        if Demo.isOn, Demo.screen != "fresh" { Demo.seed(container.mainContext) }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(scale)
                .environment(coach)
                .tint(Ink.action)
        }
        .modelContainer(container)
    }
}

enum AppTab: Hashable { case today, programs, history, library, body }

struct RootView: View {
    @State private var tab: AppTab = RootView.initialTab

    var body: some View {
        TabView(selection: $tab) {
            Tab("Bugün", systemImage: "dumbbell", value: .today) { TodayView() }
            Tab("Programlar", systemImage: "list.bullet.rectangle", value: .programs) { ProgramListView() }
            Tab("Geçmiş", systemImage: "chart.line.uptrend.xyaxis", value: .history) { HistoryView() }
            Tab("Hareketler", systemImage: "figure.strengthtraining.traditional", value: .library) { ExerciseLibraryView() }
            Tab("Vücut", systemImage: "scalemass", value: AppTab.body) { BodyView() }
        }
    }

    private static var initialTab: AppTab {
        #if DEBUG
        switch Demo.screen {
        case "library", "exercise": return .library
        case "body": return .body
        case "history": return .history
        case "programs": return .programs
        default: return .today
        }
        #else
        return .today
        #endif
    }
}
