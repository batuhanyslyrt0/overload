import SwiftData
import SwiftUI

struct HistoryView: View {
    @Query(filter: #Predicate<Workout> { $0.finishedAt != nil }, sort: \Workout.startedAt, order: .reverse)
    private var workouts: [Workout]
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var mode = 0

    var body: some View {
        NavigationStack {
            List {
                Picker("Görünüm", selection: $mode) {
                    Text("Antrenmanlar").tag(0)
                    Text("Hareketler").tag(1)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())

                if mode == 0 {
                    ForEach(groupedByMonth, id: \.title) { group in
                        Section {
                            ForEach(group.items) { workout in
                                NavigationLink { WorkoutSummaryView(workout: workout) } label: { WorkoutRow(workout: workout) }
                                    .pageRow()
                            }
                        } header: { PageHeader(title: group.title) }
                    }
                } else {
                    let done = exercises.filter { $0.entries.contains { $0.workout?.finishedAt != nil } }
                    Section {
                        ForEach(done) { exercise in
                            NavigationLink { ExerciseDetailView(exercise: exercise) } label: {
                                HStack {
                                    ExerciseRow(exercise: exercise)
                                    Spacer()
                                    let best = exercise.entries.filter { $0.workout?.finishedAt != nil }.map(\.bestOneRepMax).max() ?? 0
                                    Text("\(Format.kg(best)) kg").font(.subheadline.monospacedDigit()).foregroundStyle(Ink.muted)
                                }
                            }
                            .pageRow()
                        }
                    } footer: {
                        if !done.isEmpty { Text("Sağdaki değer tahmini 1RM rekorun.").foregroundStyle(Ink.muted) }
                    }
                }
            }
            .paper()
            .overlay {
                if workouts.isEmpty {
                    ContentUnavailableView("Henüz kayıt yok", systemImage: "book.closed",
                                           description: Text("Bitirdiğin antrenmanlar burada görünür."))
                }
            }
            .navigationTitle("Geçmiş")
        }
    }

    private var groupedByMonth: [(title: String, items: [Workout])] {
        var groups: [(title: String, items: [Workout])] = []
        for workout in workouts {
            let title = workout.startedAt.formatted(.dateTime.month(.wide).year().locale(Locale(identifier: "tr_TR")))
            if groups.last?.title == title {
                groups[groups.count - 1].items.append(workout)
            } else {
                groups.append((title, [workout]))
            }
        }
        return groups
    }
}

struct WorkoutRow: View {
    let workout: Workout

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline) {
                Text(workout.title).font(.display(.headline)).foregroundStyle(Ink.ink)
                Spacer()
                Text(workout.startedAt.formatted(.dateTime.weekday(.abbreviated).day().locale(Locale(identifier: "tr_TR"))))
                    .font(.caption).foregroundStyle(Ink.muted)
            }
            HStack(spacing: 14) {
                Text(Format.duration(workout.duration))
                Text("\(workout.doneSets.count) set")
                Text(Format.volume(workout.volume))
            }
            .font(.footnote).foregroundStyle(Ink.muted)
        }
        .padding(.vertical, 2)
    }
}

struct WorkoutSummaryView: View {
    @Bindable var workout: Workout
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        List {
            Section {
                DatePicker("Başlangıç", selection: $workout.startedAt, in: ...(workout.finishedAt ?? .now)).pageRow()
                DatePicker("Bitiş", selection: Binding(get: { workout.finishedAt ?? .now }, set: { workout.finishedAt = $0 }),
                           in: workout.startedAt...Date.now).pageRow()
                LabeledContent("Süre", value: Format.duration(workout.duration)).pageRow()
                LabeledContent("Toplam yük", value: Format.volume(workout.volume)).pageRow()
            }
            ForEach(workout.orderedEntries) { entry in
                Section {
                    ForEach(entry.orderedSets.filter(\.done)) { log in
                        HStack {
                            Text("\(log.order + 1)").foregroundStyle(Ink.muted).frame(width: 28, alignment: .leading)
                            Text("\(Format.kg(log.weight)) kg × \(log.reps)").foregroundStyle(Ink.ink)
                            Spacer()
                            Text("1RM ≈ \(Format.kg(log.oneRepMax))").font(.caption).foregroundStyle(Ink.muted)
                        }
                        .font(.body.monospacedDigit())
                        .pageRow()
                    }
                } header: {
                    Text(entry.exercise?.name ?? "Silinmiş hareket").font(.display(.headline)).foregroundStyle(Ink.ink).textCase(nil)
                }
            }
            Section {
                Button("Antrenmanı sil", role: .destructive) { confirmDelete = true }.pageRow()
            }
        }
        .paper()
        .environment(\.locale, Locale(identifier: "tr_TR"))
        .onDisappear { try? context.save() }
        .navigationTitle(workout.title)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Antrenman silinsin mi?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Sil", role: .destructive) {
                dismiss()
                context.delete(workout)
                try? context.save()
            }
        }
    }
}
