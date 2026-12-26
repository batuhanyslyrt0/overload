import Charts
import SwiftData
import SwiftUI

struct BodyView: View {
    @Environment(\.modelContext) private var context
    @Environment(ScaleScanner.self) private var scale
    @Query(sort: \BodyWeight.date, order: .reverse) private var weights: [BodyWeight]
    @AppStorage("heightCm") private var heightCm = 0.0
    @AppStorage("scaleEnabled") private var scaleEnabled = true
    @AppStorage("writeToHealth") private var writeToHealth = false

    @State private var showManual = false
    @State private var manualText = ""
    @State private var healthMessage: String?

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if let latest = weights.first {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Text(Format.kg(latest.kg)).font(.system(size: 56, weight: .heavy).width(.condensed)).foregroundStyle(Ink.ink)
                                Text("kg").foregroundStyle(Ink.muted)
                            }
                            Text("\(latest.date.formatted(.relative(presentation: .named).locale(Locale(identifier: "tr_TR")))), \(latest.source == "scale" ? "tartıdan" : latest.source == "health" ? "Sağlık'tan" : "elle eklendi")")
                                .font(.footnote).foregroundStyle(Ink.muted)
                            if let bmi = Formulas.bmi(kg: latest.kg, heightCm: heightCm) {
                                Text("Vücut kitle indeksi \(Format.kg(bmi))").font(.footnote).foregroundStyle(Ink.muted)
                            }
                        }
                        .padding(.vertical, 4)
                        .pageRow()
                    } else {
                        Text("Henüz ölçüm yok. Tartıya çık ya da elle ekle.")
                            .foregroundStyle(Ink.muted).pageRow()
                    }
                }

                if scaleEnabled {
                    Section {
                        ScaleStatus(state: shownScaleState).pageRow()
                    } header: { PageHeader(title: "Mi tartı") } footer: {
                        Text("Bu ekran açıkken tartıya çık. Overload tartıya bağlanmaz, yalnızca yayınladığı ölçümü okur.")
                            .foregroundStyle(Ink.muted)
                    }
                }

                if weights.count > 1 {
                    Section {
                        WeightChart(weights: Array(weights.prefix(120))).pageRow()
                    } header: { PageHeader(title: "Son ölçümler") }
                }

                Section {
                    ForEach(weights.prefix(60)) { weight in
                        HStack {
                            Text(weight.date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(Locale(identifier: "tr_TR"))))
                                .foregroundStyle(Ink.ink)
                            Spacer()
                            Text("\(Format.kg(weight.kg)) kg").monospacedDigit().foregroundStyle(Ink.ink)
                            Text(weight.sourceTitle).font(.caption).foregroundStyle(Ink.muted).frame(width: 44, alignment: .trailing)
                        }
                        .pageRow()
                    }
                    .onDelete { offsets in
                        let list = Array(weights.prefix(60))
                        for index in offsets { context.delete(list[index]) }
                        try? context.save()
                    }
                } header: {
                    if !weights.isEmpty { PageHeader(title: "Kayıtlar") }
                }

                if HealthSync.isAvailable {
                    Section {
                        Button("Sağlık'tan kiloları al") { importFromHealth() }
                            .foregroundStyle(Ink.action).pageRow()
                    } footer: {
                        Text(healthMessage ?? "Xiaomi'nin uygulaması kiloyu Sağlık'a yazıyorsa buradan alabilirsin.")
                            .foregroundStyle(Ink.muted)
                    }
                }
            }
            .paper()
            .navigationTitle("Vücut")
            .toolbar {
                Button("Elle ekle", systemImage: "plus") { manualText = ""; showManual = true }
            }
            .alert("Kilo (kg)", isPresented: $showManual) {
                TextField("Ör. 78,4", text: $manualText).keyboardType(.decimalPad)
                Button("Vazgeç", role: .cancel) {}
                Button("Kaydet") {
                    if let kg = Format.parseNumber(manualText), (20...300).contains(kg) { save(kg: kg, source: "manual") }
                }
            }
            .onAppear {
                Self.mergeScaleDuplicates(in: context)
                if scaleEnabled { scale.start() }
            }
            .onDisappear { scale.stop() }
            .onChange(of: scale.finished) { _, reading in
                guard let reading else { return }
                save(kg: (reading.kg * 10).rounded() / 10, source: "scale", impedance: reading.impedance)
                scale.finished = nil
            }
        }
    }

    private var shownScaleState: ScaleScanner.State {
        #if DEBUG
        if Demo.isOn, let latest = weights.first { return .done(latest.kg) }
        #endif
        return scale.state
    }

    private func save(kg: Double, source: String, impedance: Int? = nil) {
        // A later stable reading of the same weighing updates the entry instead of adding one.
        if source == "scale", let last = weights.first, last.source == "scale",
           Date.now.timeIntervalSince(last.date) < ScaleScanner.sessionWindow {
            last.kg = kg
            last.date = .now
            if let impedance { last.impedance = impedance }
            try? context.save()
            return
        }
        let entry = BodyWeight(date: .now, kg: kg, source: source, impedance: impedance)
        context.insert(entry)
        try? context.save()
        if writeToHealth {
            // Wait for the weighing to settle so Health gets one final value.
            let delay = source == "scale" ? ScaleScanner.sessionWindow + 5 : 0
            Task {
                try? await Task.sleep(for: .seconds(delay))
                await HealthSync.write(kg: entry.kg, date: entry.date)
            }
        }
    }

    /// Folds scale entries taken within one weighing into the latest of them.
    static func mergeScaleDuplicates(in context: ModelContext) {
        let all = (try? context.fetch(FetchDescriptor<BodyWeight>(sortBy: [SortDescriptor(\.date)]))) ?? []
        var kept: BodyWeight?
        var changed = false
        for weight in all {
            guard weight.source == "scale" else { kept = nil; continue }
            if let group = kept, weight.date.timeIntervalSince(group.date) < ScaleScanner.sessionWindow {
                group.kg = weight.kg
                group.date = weight.date
                if let impedance = weight.impedance { group.impedance = impedance }
                context.delete(weight)
                changed = true
            } else {
                kept = weight
            }
        }
        if changed { try? context.save() }
    }

    private func importFromHealth() {
        Task {
            do {
                try await HealthSync.requestAccess(write: writeToHealth)
                let added = try await HealthSync.importWeights(into: context)
                healthMessage = added == 0 ? "Yeni ölçüm bulunamadı." : "\(added) ölçüm eklendi."
            } catch {
                healthMessage = "Sağlık verisine erişilemedi."
            }
        }
    }
}

private struct ScaleStatus: View {
    let state: ScaleScanner.State

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon).foregroundStyle(color).frame(width: 24)
            Text(text).foregroundStyle(Ink.ink)
            Spacer()
            if case .scanning = state { ProgressView() }
        }
        .padding(.vertical, 2)
    }

    private var text: String {
        switch state {
        case .idle: "Bekleniyor"
        case .unavailable(let reason): reason
        case .scanning: "Tartıya çıkabilirsin"
        case .measuring(let kg): "Ölçülüyor… \(Format.kg(kg)) kg"
        case .done(let kg): "Kaydedildi: \(Format.kg(kg)) kg"
        }
    }

    private var icon: String {
        switch state {
        case .unavailable: "exclamationmark.triangle"
        case .done: "checkmark"
        default: "scalemass"
        }
    }

    private var color: Color {
        if case .done = state { return Ink.done }
        return Ink.muted
    }
}

private struct WeightChart: View {
    let weights: [BodyWeight]

    var body: some View {
        Chart(weights) { weight in
            LineMark(x: .value("Tarih", weight.date), y: .value("kg", weight.kg))
                .foregroundStyle(Ink.ink)
                .interpolationMethod(.monotone)
            PointMark(x: .value("Tarih", weight.date), y: .value("kg", weight.kg))
                .foregroundStyle(Ink.action)
                .symbolSize(16)
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .frame(height: 180)
        .padding(.vertical, 8)
    }
}
