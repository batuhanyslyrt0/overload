import Charts
import SwiftData
import SwiftUI
import UIKit

struct ExerciseLibraryView: View {
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @State private var search = ""
    @State private var showAdd = false
    @State private var scope: ExerciseScope?

    var body: some View {
        NavigationStack {
            ExerciseList(exercises: exercises, search: search,
                         scope: Binding(get: { scope ?? .all }, set: { scope = $0 })) { exercise in
                NavigationLink { ExerciseDetailView(exercise: exercise) } label: {
                    ExerciseRow(exercise: exercise, showsStar: true)
                }
            }
            .searchable(text: $search, prompt: "Hareket ara")
            .onAppear { if scope == nil { scope = .defaultScope(for: exercises) } }
            .navigationTitle("Hareketler")
            .toolbar {
                Button("Hareket ekle", systemImage: "plus") { showAdd = true }
            }
            .sheet(isPresented: $showAdd) { AddExerciseView() }
            #if DEBUG
            .navigationDestination(isPresented: $demoDetail) {
                if let bench = exercises.first(where: { $0.catalogID == "0042" }) { ExerciseDetailView(exercise: bench) }
            }
            .onAppear { if Demo.screen == "exercise" { demoDetail = true } }
            #endif
        }
    }

    #if DEBUG
    @State private var demoDetail = false
    #endif
}

enum ExerciseScope: Hashable {
    case favorites, all

    static func defaultScope(for exercises: [Exercise]) -> ExerciseScope {
        exercises.contains(where: \.isFavorite) ? .favorites : .all
    }
}

/// Favorites or all exercises, grouped by muscle and filtered by search text.
struct ExerciseList<Row: View>: View {
    let exercises: [Exercise]
    let search: String
    @Binding var scope: ExerciseScope
    @ViewBuilder let row: (Exercise) -> Row

    var body: some View {
        let query = search.trimmingCharacters(in: .whitespaces)
        let favoriteCount = exercises.filter(\.isFavorite).count
        // Searching always looks through every exercise.
        let pool = (scope == .favorites && query.isEmpty) ? exercises.filter(\.isFavorite) : exercises
        let filtered = query.isEmpty ? pool : pool.filter {
            $0.name.localizedStandardContains(query) || $0.equipment.localizedStandardContains(query)
        }
        List {
            Picker("Liste", selection: $scope) {
                Text(favoriteCount > 0 ? "Favorilerim (\(favoriteCount))" : "Favorilerim").tag(ExerciseScope.favorites)
                Text("Tüm hareketler").tag(ExerciseScope.all)
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)
            .listRowInsets(EdgeInsets())

            if scope == .favorites && query.isEmpty && favoriteCount == 0 {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Henüz favorin yok").font(.display(.headline)).foregroundStyle(Ink.ink)
                        Text("Tüm hareketler listesinde yapacağın hareketlerin yanındaki yıldıza dokun. Program kurarken önce bunlar çıkar.")
                            .font(.subheadline).foregroundStyle(Ink.muted)
                        Button("Tüm hareketleri göster") { scope = .all }
                            .foregroundStyle(Ink.action)
                            .padding(.top, 4)
                    }
                    .padding(.vertical, 6)
                    .pageRow()
                }
            }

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
            if filtered.isEmpty && !query.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }
}

struct ExerciseRow: View {
    let exercise: Exercise
    var showsStar = false
    var thumbSize: CGFloat = 56

    var body: some View {
        HStack(spacing: 12) {
            ExerciseThumb(exercise: exercise, size: thumbSize)
            VStack(alignment: .leading, spacing: 2) {
                Text(exercise.name).foregroundStyle(Ink.ink)
                Text(exercise.equipment).font(.caption).foregroundStyle(Ink.muted)
            }
            Spacer(minLength: 4)
            if showsStar {
                FavoriteButton(exercise: exercise)
            }
        }
    }
}

struct FavoriteButton: View {
    @Bindable var exercise: Exercise

    var body: some View {
        Button {
            exercise.isFavorite.toggle()
            try? exercise.modelContext?.save()
        } label: {
            Image(systemName: exercise.isFavorite ? "star.fill" : "star")
                .foregroundStyle(exercise.isFavorite ? Ink.live : Ink.muted)
                .frame(width: 36, height: 36)
                .contentShape(Rectangle())
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(exercise.isFavorite ? "Favorilerden çıkar" : "Favorilere ekle")
        .sensoryFeedback(.selection, trigger: exercise.isFavorite)
    }
}

struct ExerciseThumb: View {
    let exercise: Exercise
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let data = exercise.photo, let image = UIImage(data: data) {
                Image(uiImage: image).resizable().scaledToFill()
            } else if let id = exercise.catalogID {
                Image("ek-\(id)-b").resizable().scaledToFit().padding(3)
            } else {
                Image(systemName: "dumbbell").font(.title3)
            }
        }
        .foregroundStyle(Ink.ink)
        .frame(width: size, height: size)
        .background(Ink.field)
        .clipShape(RoundedRectangle(cornerRadius: 6))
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

    var body: some View {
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

            Section {
                PhotoField(data: $exercise.photo).pageRow()
            } header: {
                PageHeader(title: "Salondaki alet")
            } footer: {
                if exercise.photo == nil {
                    Text("Aletin fotoğrafını eklersen listede çizim yerine o görünür.").foregroundStyle(Ink.muted)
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
                        Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(Ink.live)
                    }
                    .pageRow()
                } header: { PageHeader(title: "Dikkat") }
            }

            Section {
                LabeledContent("Bölge", value: exercise.muscle.title).pageRow()
                LabeledContent("Ekipman", value: exercise.equipment).pageRow()
            }

            ExerciseHistorySection(exercise: exercise)

            if exercise.isCustom {
                Section { DeleteExerciseButton(exercise: exercise).pageRow() }
            }
        }
        .paper()
        .navigationTitle(exercise.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) { FavoriteButton(exercise: exercise) }
        }
    }
}

/// Its own view: `dismiss` changes during the push animation and would redraw the whole screen.
private struct DeleteExerciseButton: View {
    let exercise: Exercise
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        Button("Hareketi sil", role: .destructive) { confirmDelete = true }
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

/// Goes through every set of the exercise, so it is kept out of the screen's own body.
private struct ExerciseHistorySection: View {
    let exercise: Exercise

    var body: some View {
        let history = exercise.entries
            .filter { $0.workout?.finishedAt != nil && $0.sets.contains(where: \.done) }
            .sorted { ($0.workout?.startedAt ?? .distantPast) < ($1.workout?.startedAt ?? .distantPast) }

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
    }
}

struct ProgressChart: View {
    let entries: [WorkoutEntry]

    var body: some View {
        Chart {
            ForEach(entries) { entry in
                if let date = entry.workout?.startedAt {
                    LineMark(x: .value("Tarih", date), y: .value("1RM", entry.bestOneRepMax))
                        .foregroundStyle(Ink.action)
                        .interpolationMethod(.monotone)
                    PointMark(x: .value("Tarih", date), y: .value("1RM", entry.bestOneRepMax))
                        .foregroundStyle(Ink.action)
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

/// Pick one or more exercises. Favorites come first; each row shows the drawing.
struct ExercisePicker: View {
    let onPick: ([Exercise]) -> Void
    @Query(sort: \Exercise.name) private var exercises: [Exercise]
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var showAdd = false
    @State private var scope: ExerciseScope?
    @State private var selected: [Exercise] = []

    var body: some View {
        NavigationStack {
            ExerciseList(exercises: exercises, search: search,
                         scope: Binding(get: { scope ?? .all }, set: { scope = $0 })) { exercise in
                Button {
                    if let index = selected.firstIndex(where: { $0 === exercise }) {
                        selected.remove(at: index)
                    } else {
                        selected.append(exercise)
                    }
                } label: {
                    HStack {
                        ExerciseRow(exercise: exercise, thumbSize: 64)
                        if let index = selected.firstIndex(where: { $0 === exercise }) {
                            Text("\(index + 1)")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Ink.onInk)
                                .frame(width: 26, height: 26)
                                .background(Ink.action, in: Circle())
                        } else {
                            Circle().stroke(Ink.rule, lineWidth: 1.5).frame(width: 26, height: 26)
                        }
                    }
                }
            }
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Hareket ara")
            .onAppear { if scope == nil { scope = .defaultScope(for: exercises) } }
            .navigationTitle("Hareket seç")
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if !selected.isEmpty {
                    Button(selected.count == 1 ? "1 hareketi ekle" : "\(selected.count) hareketi ekle") {
                        onPick(selected)
                        dismiss()
                    }
                    .buttonStyle(InkButtonStyle())
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
                }
            }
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
    @State private var photo: Data?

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
                Section {
                    PhotoField(data: $photo).pageRow()
                } header: { PageHeader(title: "Fotoğraf") } footer: {
                    Text("Salondaki aletin fotoğrafını çekersen hareketi listede kolayca tanırsın.").foregroundStyle(Ink.muted)
                }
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
                        exercise.isFavorite = true
                        exercise.photo = photo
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
