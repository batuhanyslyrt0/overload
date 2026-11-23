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
    @State private var infoExercise: Exercise?
    @State private var restEnds: Date?
    @FocusState private var focused: SetField?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TimelineView(.periodic(from: .now, by: 30)) { _ in
                        Text("\(workout.startedAt.formatted(date: .omitted, time: .shortened)) · \(Format.duration(workout.duration)) · \(workout.doneSets.count) set")
                            .font(.footnote)
                            .foregroundStyle(Ink.muted)
                    }
                    .listRowBackground(Color.clear)
                }

                ForEach(workout.orderedEntries) { entry in
                    EntrySection(entry: entry, focused: $focused, onInfo: { infoExercise = $0 }, onDone: startRest)
                }

                Section {
                    Button("Hareket ekle", systemImage: "plus") { showPicker = true }
                        .foregroundStyle(Ink.red)
                        .pageRow()
                }
            }
            .paper()
            .navigationTitle(workout.title)
            .navigationBarTitleDisplayMode(.inline)
            .safeAreaInset(edge: .bottom) {
                if let restEnds {
                    RestBar(ends: restEnds) { self.restEnds = $0 }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button("Kapat, sonra devam et", systemImage: "chevron.down") { save(); dismiss() }
                        Button("Antrenmanı sil", systemImage: "trash", role: .destructive) { confirmDiscard = true }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Bitir") { focused = nil; confirmFinish = true }
                        .fontWeight(.semibold)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Tamam") { focused = nil }
                }
            }
            .confirmationDialog("Antrenman bitsin mi?", isPresented: $confirmFinish, titleVisibility: .visible) {
                Button("Bitir ve kaydet") {
                    WorkoutFactory.finish(workout, in: context)
                    dismiss()
                }
            } message: {
                Text("İşaretlemediğin setler kaydedilmez.")
            }
            .confirmationDialog("Bu antrenman silinsin mi?", isPresented: $confirmDiscard, titleVisibility: .visible) {
                Button("Sil", role: .destructive) {
                    context.delete(workout)
                    try? context.save()
                    dismiss()
                }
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
        }
        .interactiveDismissDisabled()
    }

    private func save() { try? context.save() }

    private func startRest() {
        save()
        guard restSeconds > 0 else { return }
        restEnds = .now.addingTimeInterval(TimeInterval(restSeconds))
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
    let onDone: () -> Void
    @Environment(\.modelContext) private var context

    var body: some View {
        Section {
            HStack(spacing: 0) {
                Text("SET").frame(width: 34, alignment: .leading)
                Text("KG").frame(maxWidth: .infinity)
                Text("TEKRAR").frame(maxWidth: .infinity)
                Color.clear.frame(width: 36)
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(Ink.muted)
            .pageRow()

            ForEach(entry.orderedSets) { log in
                SetRow(log: log, focused: focused, onDone: onDone)
                    .pageRow()
            }
            .onDelete { offsets in
                let ordered = entry.orderedSets
                for index in offsets { context.delete(ordered[index]) }
            }

            Button("Set ekle", systemImage: "plus") {
                WorkoutFactory.addSet(to: entry, in: context)
            }
            .font(.subheadline)
            .foregroundStyle(Ink.red)
            .pageRow()
        } header: {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(entry.exercise?.name ?? "Silinmiş hareket")
                        .font(.serif(.title3))
                        .foregroundStyle(Ink.ink)
                    Spacer()
                    if let exercise = entry.exercise {
                        Button("Nasıl yapılır", systemImage: "info.circle") { onInfo(exercise) }
                            .labelStyle(.iconOnly)
                            .foregroundStyle(Ink.muted)
                    }
                }
                if let line = previousLine {
                    Text(line).font(.caption).foregroundStyle(Ink.muted).italic()
                }
            }
            .textCase(nil)
        }
    }

    private var previousLine: String? {
        var parts: [String] = []
        if let target = entry.target { parts.append("Hedef \(target)") }
        if let exercise = entry.exercise,
           let last = WorkoutFactory.lastEntry(for: exercise, excluding: entry.workout) {
            let sets = last.orderedSets.filter(\.done).map { "\(Format.kg($0.weight))×\($0.reps)" }
            parts.append("Geçen sefer " + sets.joined(separator: ", "))
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }
}

private struct SetRow: View {
    @Bindable var log: SetLog
    var focused: FocusState<SetField?>.Binding
    let onDone: () -> Void

    @State private var weightText = ""
    @State private var repsText = ""

    var body: some View {
        HStack(spacing: 0) {
            Text("\(log.order + 1)")
                .font(.serif(.body))
                .foregroundStyle(Ink.muted)
                .frame(width: 34, alignment: .leading)
            TextField("0", text: $weightText)
                .keyboardType(.decimalPad)
                .focused(focused, equals: .weight(log.persistentModelID))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .onChange(of: weightText) { _, text in
                    if let value = Format.parseNumber(text) { log.weight = max(0, value) } else if text.isEmpty { log.weight = 0 }
                }
            TextField("0", text: $repsText)
                .keyboardType(.numberPad)
                .focused(focused, equals: .reps(log.persistentModelID))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .onChange(of: repsText) { _, text in
                    log.reps = Int(text) ?? 0
                }
            Button {
                focused.wrappedValue = nil
                log.done.toggle()
                log.doneAt = log.done ? .now : nil
                if log.done { onDone() }
            } label: {
                Tick(done: log.done)
            }
            .buttonStyle(.plain)
            .frame(width: 36)
            .sensoryFeedback(.success, trigger: log.done) { _, new in new }
        }
        .font(.body.monospacedDigit())
        .foregroundStyle(log.done ? Ink.muted : Ink.ink)
        .onAppear {
            weightText = log.weight > 0 ? Format.kg(log.weight) : ""
            repsText = log.reps > 0 ? "\(log.reps)" : ""
        }
    }
}

private struct RestBar: View {
    let ends: Date
    let update: (Date?) -> Void

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let remaining = max(0, Int(ends.timeIntervalSince(context.date).rounded(.up)))
            HStack {
                Text("Dinlen").foregroundStyle(Ink.onInk.opacity(0.8))
                Text(String(format: "%d:%02d", remaining / 60, remaining % 60))
                    .font(.serif(.title3).monospacedDigit())
                    .foregroundStyle(Ink.onInk)
                Spacer()
                Button("+30 sn") { update(ends.addingTimeInterval(30)) }
                Button("Geç") { update(nil) }
            }
            .buttonStyle(.bordered)
            .tint(Ink.onInk)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(remaining == 0 ? Ink.red : Ink.ink, in: RoundedRectangle(cornerRadius: 14))
            .padding(.horizontal, 12)
            .sensoryFeedback(.warning, trigger: remaining == 0) { _, new in new }
        }
    }
}
