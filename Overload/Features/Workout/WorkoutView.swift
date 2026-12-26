import SwiftData
import SwiftUI

struct WorkoutView: View {
    @Bindable var workout: Workout
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @AppStorage("restSeconds") private var restSeconds = 90

    @State private var showPicker = false
    @State private var confirmFinish = false
    @State private var confirmDiscard = false
    @State private var editStart = false
    @State private var infoExercise: Exercise?
    @State private var removing: WorkoutEntry?
    @State private var restEnds: Date?
    @FocusState private var focused: SetField?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    WorkoutHeader(workout: workout)
                        .listRowInsets(EdgeInsets(top: 0, leading: 16, bottom: 8, trailing: 16))
                        .listRowBackground(Color.clear)
                }

                ForEach(workout.orderedEntries) { entry in
                    EntrySection(entry: entry, focused: $focused, onInfo: { infoExercise = $0 },
                                 onRemove: remove, onDone: setDone)
                }

                Section {
                    Button("Hareket ekle", systemImage: "plus") { showPicker = true }
                        .font(.display(.headline))
                        .foregroundStyle(Ink.action)
                        .pageRow()
                }
            }
            .paper()
            .animation(.default, value: workout.entries.count)
            .navigationTitle(workout.title)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if focused == nil {
                    if !workout.begun {
                        Button("Antrenmanı başlat") { WorkoutFactory.begin(workout, in: context) }
                            .buttonStyle(InkButtonStyle(live: true))
                            .padding(.horizontal, 16)
                            .padding(.bottom, 8)
                            .sensoryFeedback(.start, trigger: workout.begun)
                    } else if let restEnds {
                        RestBar(ends: restEnds) { self.restEnds = $0 }
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Küçült", systemImage: "chevron.down") { close() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Seçenekler", systemImage: "ellipsis") {
                        if workout.begun {
                            Button("Başlangıç saatini değiştir", systemImage: "clock") { editStart = true }
                        }
                        Button("Antrenmanı sil", systemImage: "trash", role: .destructive) { confirmDiscard = true }
                    }
                }
                if workout.begun {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Bitir") { focused = nil; confirmFinish = true }
                            .fontWeight(.semibold)
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Tamam") { focused = nil }
                }
            }
            .confirmationDialog(workout.doneSets.isEmpty ? "Hiç set işaretlemedin" : "Antrenman bitsin mi?",
                                isPresented: $confirmFinish, titleVisibility: .visible) {
                if workout.doneSets.isEmpty {
                    Button("Kaydetmeden sil", role: .destructive) { discard() }
                } else {
                    if let last = workout.lastSetAt, Date.now.timeIntervalSince(last) > 20 * 60 {
                        // Forgotten to finish: the last set is closer to the truth than now.
                        Button("Son sete göre bitir (\(last.formatted(date: .omitted, time: .shortened)))") { finish(at: last) }
                    }
                    Button("Şimdi bitir") { finish(at: .now) }
                }
            } message: {
                Text(workout.doneSets.isEmpty ? "Yaptığın setlerin yanındaki kutuya dokunursan kaydedilir."
                     : "İşaretlemediğin setler kaydedilmez.")
            }
            .confirmationDialog("Bu antrenman silinsin mi?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Sil", role: .destructive) { discard() }
            }
            .confirmationDialog("\(removing?.exercise?.name ?? "Hareket") çıkarılsın mı?",
                                isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
                                titleVisibility: .visible) {
                Button("Çıkar", role: .destructive) {
                    if let removing { WorkoutFactory.remove(removing, in: context) }
                    removing = nil
                }
            } message: {
                Text("İşaretlediğin setler de silinir.")
            }
            .sheet(isPresented: $showPicker) {
                ExercisePicker { exercises in
                    for exercise in exercises { WorkoutFactory.add(exercise, to: workout, in: context) }
                    save()
                }
            }
            .sheet(item: $infoExercise) { exercise in
                NavigationStack { ExerciseDetailView(exercise: exercise) }
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $editStart, onDismiss: save) {
                NavigationStack {
                    DatePicker("Başlangıç", selection: $workout.startedAt, in: ...Date.now)
                        .datePickerStyle(.wheel)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "tr_TR"))
                        .navigationTitle("Başlangıç saati")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { Button("Tamam") { editStart = false } }
                }
                .presentationDetents([.height(320)])
            }
        }
        .interactiveDismissDisabled()
    }

    private func save() { try? context.save() }

    /// Leaves the workout open. One that never started and has nothing in it is not kept.
    private func close() {
        focused = nil
        if !workout.begun && workout.entries.isEmpty { discard() } else { save(); dismiss() }
    }

    private func discard() {
        dismiss()
        context.delete(workout)
        save()
    }

    private func finish(at end: Date) {
        WorkoutFactory.finish(workout, at: end, in: context)
        dismiss()
    }

    private func remove(_ entry: WorkoutEntry) {
        focused = nil
        if entry.sets.contains(where: \.done) { removing = entry } else { WorkoutFactory.remove(entry, in: context) }
    }

    private func setDone() {
        // Ticking a set also starts the clock, in case "Başlat" was forgotten.
        WorkoutFactory.begin(workout, in: context)
        save()
        guard restSeconds > 0 else { return }
        restEnds = .now.addingTimeInterval(TimeInterval(restSeconds))
    }
}

/// Before the start: what to do. After it: the running clock.
private struct WorkoutHeader: View {
    let workout: Workout

    var body: some View {
        if workout.begun {
            HStack(alignment: .lastTextBaseline) {
                VStack(alignment: .leading, spacing: 0) {
                    TimelineView(.periodic(from: workout.startedAt, by: 1)) { timeline in
                        Text(Format.clock(timeline.date.timeIntervalSince(workout.startedAt)))
                            .font(.system(size: 60, weight: .heavy).width(.condensed))
                            .monospacedDigit()
                            .foregroundStyle(Ink.ink)
                    }
                    Text("Başlangıç \(workout.startedAt.formatted(date: .omitted, time: .shortened))")
                        .font(.subheadline).foregroundStyle(Ink.muted)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(workout.doneSets.count) set").font(.display(.title3)).foregroundStyle(Ink.ink)
                    Text(Format.volume(workout.volume)).font(.display(.title3)).foregroundStyle(Ink.muted)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text(workout.entries.isEmpty ? "Bugün ne yapacaksın?" : "Hazır mısın?")
                    .font(.display(.title, weight: .heavy)).foregroundStyle(Ink.ink)
                Text(workout.entries.isEmpty
                     ? "Hareketleri şimdi ekle ya da başlatıp salonda ekle. Süre, sen başlatınca işler."
                     : "Süre, sen başlatınca işlemeye başlar.")
                    .foregroundStyle(Ink.muted)
            }
            .padding(.vertical, 6)
        }
    }
}

enum SetField: Hashable {
    case weight(PersistentIdentifier)
    case reps(PersistentIdentifier)
}

private struct EntrySection: View {
    @Bindable var entry: WorkoutEntry
    var focused: FocusState<SetField?>.Binding
    let onInfo: (Exercise) -> Void
    let onRemove: (WorkoutEntry) -> Void
    let onDone: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            HStack(spacing: 12) {
                if let exercise = entry.exercise {
                    Button { onInfo(exercise) } label: { ExerciseThumb(exercise: exercise, size: 48) }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Nasıl yapılır")
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.exercise?.name ?? "Silinmiş hareket")
                        .font(.display(.title3)).foregroundStyle(Ink.ink)
                    if let target = entry.target { Text("Hedef \(target)").font(.footnote).foregroundStyle(Ink.muted) }
                    if let previousLine { Text(previousLine).font(.footnote).foregroundStyle(Ink.muted) }
                }
                Spacer(minLength: 0)
                Menu {
                    if let exercise = entry.exercise {
                        Button("Nasıl yapılır", systemImage: "info.circle") { onInfo(exercise) }
                    }
                    Button("Yukarı taşı", systemImage: "arrow.up") { WorkoutFactory.move(entry, by: -1, in: context) }
                    Button("Aşağı taşı", systemImage: "arrow.down") { WorkoutFactory.move(entry, by: 1, in: context) }
                    Button("Hareketi çıkar", systemImage: "trash", role: .destructive) { onRemove(entry) }
                } label: {
                    Image(systemName: "ellipsis")
                        .foregroundStyle(Ink.muted)
                        .frame(width: 40, height: 44)
                        .contentShape(Rectangle())
                }
                .accessibilityLabel("\(entry.exercise?.name ?? "Hareket") seçenekleri")
            }
            .pageRow()
            .listRowSeparator(.hidden)

            if let total = plateWeight, Plate.perSide(total: total) != nil {
                PlateGuide(total: total).pageRow().listRowSeparator(.hidden)
            }

            ForEach(entry.orderedSets) { log in
                SetRow(log: log, focused: focused) {
                    fillEmptyWeights(from: log)
                    onDone()
                }
                .pageRow()
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 20, bottom: 4, trailing: 20))
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button("Sil", systemImage: "trash", role: .destructive) {
                        focused.wrappedValue = nil
                        WorkoutFactory.remove(log, from: entry, in: context)
                    }
                    .tint(Ink.danger)
                }
            }

            Button("Set ekle", systemImage: "plus") {
                WorkoutFactory.addSet(to: entry, in: context)
            }
            .font(.display(.subheadline))
            .foregroundStyle(Ink.action)
            .pageRow()
        }
    }

    /// Weight of the set coming up, for exercises done with a standard bar.
    private var plateWeight: Double? {
        guard entry.exercise?.equipment == "Bar" else { return nil }
        let sets = entry.orderedSets
        return (sets.first { !$0.done } ?? sets.last)?.weight
    }

    /// First time with an exercise: the weight of the first set carries over to the empty ones.
    private func fillEmptyWeights(from log: SetLog) {
        for other in entry.sets where !other.done && other.weight == 0 && other.order > log.order {
            other.weight = log.weight
        }
    }

    private var previousLine: String? {
        guard let exercise = entry.exercise,
              let last = WorkoutFactory.lastEntry(for: exercise, excluding: entry.workout) else { return nil }
        let sets = last.orderedSets.filter(\.done).map { "\(Format.kg($0.weight))×\($0.reps)" }
        return "Geçen sefer " + sets.joined(separator: ", ")
    }
}

private struct SetRow: View {
    @Bindable var log: SetLog
    var focused: FocusState<SetField?>.Binding
    let onDone: () -> Void

    @State private var weightText = ""
    @State private var repsText = ""

    var body: some View {
        HStack(spacing: 10) {
            Text("\(log.order + 1)")
                .font(.display(.headline))
                .foregroundStyle(Ink.muted)
                .frame(width: 18, alignment: .leading)
                .accessibilityLabel("\(log.order + 1). set")
            field("0", unit: "kg", text: $weightText, focus: .weight(log.persistentModelID), keyboard: .decimalPad)
                .onChange(of: weightText) { _, text in
                    if let value = Format.parseNumber(text) { log.weight = max(0, value) } else if text.isEmpty { log.weight = 0 }
                }
            field("0", unit: "tekrar", text: $repsText, focus: .reps(log.persistentModelID), keyboard: .numberPad)
                .onChange(of: repsText) { _, text in
                    log.reps = Int(text) ?? 0
                }
            Button {
                focused.wrappedValue = nil
                log.done.toggle()
                log.doneAt = log.done ? .now : nil
                if log.done { onDone() } else { try? log.modelContext?.save() }
            } label: {
                Tick(done: log.done)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(log.done ? "Yapıldı" : "Yapıldı olarak işaretle")
            .sensoryFeedback(.success, trigger: log.done) { _, new in new }
        }
        .onAppear {
            weightText = log.weight > 0 ? Format.kg(log.weight) : ""
            repsText = log.reps > 0 ? "\(log.reps)" : ""
        }
        .onChange(of: log.weight) { _, weight in
            // Changed from outside this field (carried over from an earlier set).
            if focused.wrappedValue != .weight(log.persistentModelID), Format.parseNumber(weightText) ?? 0 != weight {
                weightText = weight > 0 ? Format.kg(weight) : ""
            }
        }
    }

    private func field(_ placeholder: String, unit: String, text: Binding<String>, focus: SetField, keyboard: UIKeyboardType) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            TextField(placeholder, text: text)
                .keyboardType(keyboard)
                .focused(focused, equals: focus)
                .multilineTextAlignment(.trailing)
                .font(.display(.title3).monospacedDigit())
                .foregroundStyle(Ink.ink)
                .accessibilityLabel(unit)
            Text(unit).font(.footnote).foregroundStyle(Ink.muted).fixedSize()
        }
        .padding(.horizontal, 10)
        .frame(height: 36)
        .frame(maxWidth: .infinity)
        .background(log.done ? Color.clear : Ink.field, in: RoundedRectangle(cornerRadius: 7))
        .contentShape(Rectangle())
        .onTapGesture { focused.wrappedValue = focus }
    }
}

private struct RestBar: View {
    let ends: Date
    let update: (Date?) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(ends.timeIntervalSince(context.date).rounded(.up)))
            HStack(spacing: 18) {
                Text(remaining == 0 ? "Sıradaki set" : Format.clock(TimeInterval(remaining)))
                    .font(.display(.title, weight: .heavy).monospacedDigit())
                if remaining > 0 { Text("dinlen") }
                Spacer()
                if remaining > 0 { Button("+30 sn") { update(ends.addingTimeInterval(30)) } }
                Button(remaining > 0 ? "Geç" : "Tamam") { update(nil) }
            }
            .font(.display(.headline))
            .foregroundStyle(remaining == 0 ? Color.black : Ink.onInk)
            .buttonStyle(.plain)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(remaining == 0 ? Ink.live : Ink.ink, in: RoundedRectangle(cornerRadius: 8))
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .sensoryFeedback(.warning, trigger: remaining == 0) { _, new in new }
        }
    }
}
