import SwiftData
import SwiftUI

struct ProgramListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Program.createdAt) private var programs: [Program]
    @State private var newName = ""
    @State private var askName = false
    @State private var showCoach = false
    @State private var path: [Program] = []

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if programs.isEmpty {
                    Section {
                        Text("Program, antrenman günlerinden ve her günün hareketlerinden oluşur. Hazır bir şablonla başlayıp istediğin gibi değiştirebilirsin.")
                            .font(.subheadline).foregroundStyle(Ink.muted)
                            .listRowBackground(Color.clear)
                    }
                }
                ForEach(programs) { program in
                    NavigationLink(value: program) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(program.name).font(.display(.headline)).foregroundStyle(Ink.ink)
                            Text(program.orderedDays.map(\.name).joined(separator: ", "))
                                .font(.footnote).foregroundStyle(Ink.muted)
                        }
                    }
                    .pageRow()
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(programs[index]) }
                    try? context.save()
                }

                Section {
                    if CoachFeature.isAvailable {
                        Button("ChatGPT ile hazırla") { showCoach = true }
                            .foregroundStyle(Ink.action).pageRow()
                    }
                    NavigationLink("Hazır şablondan oluştur") { TemplatePicker() }
                        .foregroundStyle(Ink.ink).pageRow()
                    Button("Boş program oluştur") { newName = ""; askName = true }
                        .foregroundStyle(Ink.action).pageRow()
                }
            }
            .paper()
            .navigationTitle("Programlar")
            .sheet(isPresented: $showCoach) { CoachView() }
            .navigationDestination(for: Program.self) { ProgramDetailView(program: $0) }
            .alert("Program adı", isPresented: $askName) {
                TextField("Ör. Haftalık plan", text: $newName)
                Button("Vazgeç", role: .cancel) {}
                Button("Oluştur") {
                    let name = newName.trimmingCharacters(in: .whitespaces)
                    let program = Program(name: name.isEmpty ? "Programım" : name)
                    context.insert(program)
                    let day = ProgramDay(name: "1. gün", order: 0)
                    context.insert(day)
                    day.program = program
                    try? context.save()
                    path.append(program)
                }
            }
        }
    }

    struct TemplatePicker: View {
        @Environment(\.modelContext) private var context
        @Environment(\.dismiss) private var dismiss

        var body: some View {
            List {
                ForEach(ProgramTemplates.all) { template in
                    Section {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(template.name).font(.display(.title3)).foregroundStyle(Ink.ink)
                            Text(template.summary).font(.subheadline).foregroundStyle(Ink.muted)
                            ForEach(template.days, id: \.name) { day in
                                Text("\(day.name): " + day.items.compactMap { ExerciseCatalog.entry($0.exercise)?.name }.joined(separator: ", "))
                                    .font(.footnote).foregroundStyle(Ink.ink)
                            }
                        }
                        .padding(.vertical, 4)
                        .pageRow()
                        Button("Bu şablonu ekle") {
                            ProgramTemplates.create(template, in: context)
                            dismiss()
                        }
                        .foregroundStyle(Ink.action)
                        .pageRow()
                    }
                }
                Section {
                    Text("Kiloları kendine göre seç: her sette hedef tekrarın üst sınırına ulaşınca bir sonraki antrenmanda kiloyu biraz artır.")
                        .font(.footnote).foregroundStyle(Ink.muted)
                        .listRowBackground(Color.clear)
                }
            }
            .paper()
            .navigationTitle("Şablonlar")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct ProgramDetailView: View {
    @Bindable var program: Program
    @Environment(\.modelContext) private var context
    @State private var pickerDay: ProgramDay?
    @State private var editing: PlannedExercise?
    @State private var renaming: ProgramDay?
    @State private var dayName = ""

    var body: some View {
        List {
            Section {
                TextField("Program adı", text: $program.name)
                    .font(.display(.title3))
                    .pageRow()
            }
            ForEach(program.orderedDays) { day in
                Section {
                    ForEach(day.orderedItems) { item in
                        Button {
                            editing = item
                        } label: {
                            HStack {
                                if let exercise = item.exercise { ExerciseThumb(exercise: exercise) }
                                Text(item.exercise?.name ?? "—").foregroundStyle(Ink.ink)
                                Spacer()
                                Text(item.targetText).font(.subheadline.monospacedDigit()).foregroundStyle(Ink.muted)
                            }
                        }
                        .pageRow()
                    }
                    .onDelete { offsets in
                        let items = day.orderedItems
                        for index in offsets { context.delete(items[index]) }
                        try? context.save()
                    }
                    .onMove { from, to in
                        var items = day.orderedItems
                        items.move(fromOffsets: from, toOffset: to)
                        for (index, item) in items.enumerated() { item.order = index }
                    }
                    Button("Hareket ekle", systemImage: "plus") { pickerDay = day }
                        .font(.subheadline).foregroundStyle(Ink.action).pageRow()
                } header: {
                    HStack {
                        Text(day.name).font(.display(.headline)).foregroundStyle(Ink.ink).textCase(nil)
                        Spacer()
                        Menu {
                            Button("Yeniden adlandır", systemImage: "pencil") { dayName = day.name; renaming = day }
                            Button("Günü sil", systemImage: "trash", role: .destructive) { deleteDay(day) }
                        } label: {
                            Image(systemName: "ellipsis").foregroundStyle(Ink.muted).padding(4)
                        }
                    }
                }
            }
            Section {
                Button("Gün ekle", systemImage: "calendar.badge.plus") {
                    let day = ProgramDay(name: "\(program.days.count + 1). gün", order: (program.days.map(\.order).max() ?? -1) + 1)
                    context.insert(day)
                    day.program = program
                    try? context.save()
                }
                .foregroundStyle(Ink.action).pageRow()
            }
        }
        .paper()
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
        .sheet(item: $pickerDay) { day in
            ExercisePicker { exercises in
                var order = (day.items.map(\.order).max() ?? -1) + 1
                for exercise in exercises {
                    let item = PlannedExercise(order: order, sets: 3, repsLow: 8, repsHigh: 12)
                    context.insert(item)
                    item.exercise = exercise
                    item.day = day
                    order += 1
                }
                try? context.save()
            }
        }
        .sheet(item: $editing) { item in
            TargetEditor(item: item).presentationDetents([.height(300)])
        }
        .alert("Gün adı", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Ör. Push", text: $dayName)
            Button("Vazgeç", role: .cancel) {}
            Button("Kaydet") {
                let name = dayName.trimmingCharacters(in: .whitespaces)
                if !name.isEmpty { renaming?.name = name }
                try? context.save()
            }
        }
        .onDisappear { try? context.save() }
    }

    private func deleteDay(_ day: ProgramDay) {
        context.delete(day)
        for (index, remaining) in program.orderedDays.filter({ $0 !== day }).enumerated() { remaining.order = index }
        try? context.save()
    }
}

private struct TargetEditor: View {
    @Bindable var item: PlannedExercise
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Stepper("Set: \(item.sets)", value: $item.sets, in: 1...10).pageRow()
                Stepper("En az tekrar: \(item.repsLow)", value: $item.repsLow, in: 1...50)
                    .onChange(of: item.repsLow) { _, low in if item.repsHigh < low { item.repsHigh = low } }
                    .pageRow()
                Stepper("En çok tekrar: \(item.repsHigh)", value: $item.repsHigh, in: 1...50)
                    .onChange(of: item.repsHigh) { _, high in if item.repsLow > high { item.repsLow = high } }
                    .pageRow()
            }
            .paper()
            .navigationTitle(item.exercise?.name ?? "Hedef")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { Button("Tamam") { dismiss() } }
        }
    }
}
