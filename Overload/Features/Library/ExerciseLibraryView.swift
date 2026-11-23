import Charts
import SwiftData
import SwiftUI

struct ExerciseLibraryView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var search = ""
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            ExerciseList(exercises: exercises, search: search) { exercise in
                NavigationLink { ExerciseDetailView(exercise: exercise) } label: { ExerciseRow(exercise: exercise) }
            }
            .searchable(text: $search, prompt: "Hareket ara")
            .navigationTitle("Hareketler")
            .toolbar {
                Button("Hareket ekle", systemImage: "plus") { showAdd = true }
            }
            .sheet(isPresented: $showAdd) { AddExerciseView() }
        }
    }
}

/// Exercises grouped by muscle, filtered by search text.
struct ExerciseList<Row: View>: View {
    let exercises: [Exercise]
    let search: String
    @ViewBuilder let row: (Exercise) -> Row

    var body: some View {
        let query = search.trimmingCharacters(in: .whitespaces)
        let filtered = query.isEmpty ? exercises : exercises.filter {
            $0.name.localizedStandardContains(query) || $0.equipment.localizedStandardContains(query)
        }
        List {
            ForEach(MuscleGroup.allCases) { group in
                let items = filtered.filter { $0.muscle == group }
                if !items.isEmpty {
                    Section {
                        ForEach(items) { exercise in row(exercise).pageRow() }
                    } header: {
                        PageHeader(title: group.title)
                    }
                }
            }
        }
        .paper()
        .overlay {
            if filtered.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise

    var body: some View {
        HStack(spacing: 12) {
            ExerciseThumb(exercise: exercise)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).foregroundStyle(Ink.ink)
                Text(exercise.equipment).font(.caption).foregroundStyle(Ink.muted)
            }
        }
    }
}

struct ExerciseThumb: View {
    let exercise: Exercise

    var body: some View {
        Group {
            if let id = exercise.catalogID {
                Image("ek-\(id)-b").resizable().scaledToFit()
            } else {
                Image(systemName: "dumbbell").font(.title3)
            }
        }
        .foregroundStyle(Ink.ink)
        .frame(width: 44, height: 44)
    }
}

/// Plays the two Everkinetic frames back and forth.
struct ExerciseAnimation: View {
    let catalogID: String
    @State private var tension = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                HStack {
                    frame("a")
                    frame("b")
                }
            } else {
                ZStack {
                    frame("a").opacity(tension ? 0 : 1)
                    frame("b").opacity(tension ? 1 : 0)
                }
                .task {
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(1.3))
                        withAnimation(.easeInOut(duration: 0.7)) { tension.toggle() }
                    }
                }
            }
        }
        .foregroundStyle(Ink.ink)
        .accessibilityHidden(true)
    }

    private func frame(_ suffix: String) -> some View {
        Image("ek-\(catalogID)-\(suffix)").resizable().scaledToFit()
    }
}

struct ExerciseDetailView: View {
    @Bindable var exercise: Exercise
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        let history = exercise.entries
            .filter { $0.workout?.finishedAt != nil && $0.sets.contains(where: \.done) }
            .sorted { ($0.workout?.startedAt ?? .distantPast) < ($1.workout?.startedAt ?? .distantPast) }

        List {
            if let id = exercise.catalogID {
                Section {
                    ExerciseAnimation(catalogID: id)
                        .frame(height: 210)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .pageRow()
                }
            }

            if !exercise.howTo.isEmpty {
                Section {
                    Text(exercise.howTo).foregroundStyle(Ink.ink).pageRow()
                } header: { PageHeader(title: "Nasıl yapılır") }
            }
            if !exercise.caution.isEmpty {
                Section {
                    Label {
                        Text(exercise.caution).foregroundStyle(Ink.ink)
                    } icon: {
                        Image(systemName: "exclamationmark.circle").foregroundStyle(Ink.red)
                    }
                    .pageRow()
                } header: { PageHeader(title: "Dikkat") }
            }

            Section {
                LabeledContent("Bölge", value: exercise.muscle.title).pageRow()
                LabeledContent("Ekipman", value: exercise.equipment).pageRow()
            }

            if !history.isEmpty {
                Section {
                    ProgressChart(entries: history).pageRow()
                    let best = history.max { $0.bestOneRepMax < $1.bestOneRepMax }
                    if let best {
                        LabeledContent("En iyi tahmini 1RM", value: "\(Format.kg(best.bestOneRepMax)) kg").pageRow()
                    }
                    LabeledContent("En ağır set", value: "\(Format.kg(history.map(\.topWeight).max() ?? 0)) kg").pageRow()
                    ForEach(history.reversed().prefix(8)) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.workout?.startedAt.formatted(.dateTime.day().month(.abbreviated).year().locale(Locale(identifier: "tr_TR"))) ?? "")
                                .font(.caption).foregroundStyle(Ink.muted)
                            Text(entry.orderedSets.filter(\.done).map { "\(Format.kg($0.weight))×\($0.reps)" }.joined(separator: "  "))
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Ink.ink)
                        }
                        .pageRow()
                    }
                } header: { PageHeader(title: "İlerleme") } footer: {
                    Text("1RM: tek tekrarda kaldırabileceğin tahmini en yüksek kilo (Epley formülü).")
                        .foregroundStyle(Ink.muted)
                }
            }

            if exercise.isCustom {
                Section {
                    Button("Hareketi sil", role: .destructive) { confirmDelete = true }.pageRow()
                }
            }
        }
        .paper()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Hareket silinsin mi?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Sil", role: .destructive) {
                context.delete(exercise)
                try? context.save()
                dismiss()
            }
        } message: {
            Text("Programlardan çıkarılır. Geçmiş antrenmanlardaki setler kalır.")
        }
    }
}

struct ProgressChart: View {
    let entries: [WorkoutEntry]

    var body: some View {
        Chart {
            ForEach(entries) { entry in
                if let date = entry.workout?.startedAt {
                    LineMark(x: .value("Tarih", date), y: .value("1RM", entry.bestOneRepMax))
                        .foregroundStyle(Ink.red)
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Tarih", date), y: .value("1RM", entry.bestOneRepMax))
                        .foregroundStyle(Ink.red)
                        .symbolSize(24)
                }
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .chartYAxisLabel("tahmini 1RM (kg)")
        .frame(height: 180)
        .padding(.vertical, 8)
    }
}

struct ExercisePicker: View {
    let onPick: (Exercise) -> Void
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var showAdd = false

    var body: some View {
        NavigationStack {
            ExerciseList(exercises: exercises, search: search) { exercise in
                Button {
                    onPick(exercise)
                    dismiss()
                } label: {
                    ExerciseRow(exercise: exercise)
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hareket ara")
            .navigationTitle("Hareket seç")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Button("Yeni hareket", systemImage: "plus") { showAdd = true }
                }
            }
            .sheet(isPresented: $showAdd) { AddExerciseView() }
        }
    }
}

struct AddExerciseView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var muscle = MuscleGroup.chest
    @State private var equipment = ""
    @State private var note = ""

    var body: some View {
        NavigationStack {
            Form {
                TextField("Ad", text: $name).pageRow()
                Picker("Bölge", selection: $muscle) {
                    ForEach(MuscleGroup.allCases) { Text($0.title).tag($0) }
                }
                .pageRow()
                TextField("Ekipman (ör. Makine)", text: $equipment).pageRow()
                Section {
                    TextField("Kendine not", text: $note, axis: .vertical).lineLimit(2...5).pageRow()
                } header: { PageHeader(title: "Not") }
            }
            .paper()
            .navigationTitle("Yeni hareket")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Vazgeç") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        let exercise = Exercise(catalogID: nil, name: name.trimmingCharacters(in: .whitespaces),
                                                muscle: muscle, equipment: equipment.isEmpty ? "—" : equipment,
                                                caution: note)
                        context.insert(exercise)
                        try? context.save()
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
