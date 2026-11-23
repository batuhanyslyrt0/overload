import SwiftData
import SwiftUI

@main
struct OverloadApp: App {
    let container: ModelContainer
    @State private var scale = ScaleScanner()

    init() {
        Ink.applyAppearance()
        let schema = Schema([Exercise.self, Program.self, ProgramDay.self, PlannedExercise.self,
                             Workout.self, WorkoutEntry.self, SetLog.self, BodyWeight.self])
        // Data stays on this phone: no CloudKit.
        let configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        do {
            container = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            fatalError("Veritabanı açılamadı: \(error)")
        }
        ExerciseCatalog.seed(into: container.mainContext)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(scale)
                .tint(Ink.red)
        }
        .modelContainer(container)
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            Tab("Bugün", systemImage: "book.closed") { TodayView() }
            Tab("Programlar", systemImage: "list.bullet.rectangle") { ProgramListView() }
            Tab("Geçmiş", systemImage: "chart.line.uptrend.xyaxis") { HistoryView() }
            Tab("Hareketler", systemImage: "figure.strengthtraining.traditional") { ExerciseLibraryView() }
            Tab("Vücut", systemImage: "scalemass") { BodyView() }
        }
    }
}
