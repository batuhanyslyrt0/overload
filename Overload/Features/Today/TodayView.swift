import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Workout.startedAt, order: .reverse) private var workouts: [Workout]
    @Query(sort: \Program.createdAt) private var programs: [Program]
    @Query(sort: \BodyWeight.date, order: .reverse) private var weights: [BodyWeight]

    @State private var activeWorkout: Workout?
    @State private var showSettings = false

    private var running: Workout? { workouts.first { $0.finishedAt == nil } }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "tr_TR"))))
                        .font(.serif(.title2))
                        .foregroundStyle(Ink.ink)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 0, trailing: 4))
                }

                if let running {
                    Section {
                        Button {
                            activeWorkout = running
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("Antrenman sürüyor").font(.headline).foregroundStyle(Ink.ink)
                                    Text(running.title).font(.subheadline).foregroundStyle(Ink.muted)
                                }
                                Spacer()
                                Text("Devam et").foregroundStyle(Ink.red)
                            }
                        }
                        .pageRow()
                    }
                }

                WeekSection(workouts: workouts, weights: weights)

                Section {
                    if programs.isEmpty {
                        NavigationLink {
                            ProgramListView.TemplatePicker()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Önce bir program oluştur").foregroundStyle(Ink.ink)
                                Text("Hazır şablonla başlayabilir ya da kendin yazabilirsin.")
                                    .font(.footnote).foregroundStyle(Ink.muted)
                            }
                        }
                        .pageRow()
                    }
                    ForEach(programs) { program in
                        ForEach(program.orderedDays) { day in
                            Button {
                                start(day)
                            } label: {
                                DayRow(day: day, isNext: WorkoutFactory.nextDay(in: program) === day)
                            }
                            .disabled(running != nil)
                            .pageRow()
                        }
                    }
                    Button("Serbest antrenman başlat") { start(nil) }
                        .disabled(running != nil)
                        .foregroundStyle(running == nil ? Ink.red : Ink.muted)
                        .pageRow()
                } header: {
                    PageHeader(title: "Antrenmana başla")
                } footer: {
                    if running != nil {
                        Text("Yeni antrenman için önce süren antrenmanı bitir.").foregroundStyle(Ink.muted)
                    }
                }
            }
            .paper()
            .navigationTitle("Overload")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ayarlar", systemImage: "gearshape") { showSettings = true }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            #if DEBUG
            .onAppear { if Demo.screen == "workout", activeWorkout == nil { activeWorkout = running } }
            #endif
            .fullScreenCover(item: $activeWorkout) { workout in
                WorkoutView(workout: workout)
            }
        }
    }

    private func start(_ day: ProgramDay?) {
        activeWorkout = WorkoutFactory.start(day: day, in: context)
    }
}

private struct DayRow: View {
    let day: ProgramDay
    let isNext: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(day.name).font(.serif(.headline)).foregroundStyle(Ink.ink)
                Text(day.orderedItems.compactMap { $0.exercise?.name }.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(Ink.muted)
                    .lineLimit(2)
                if let program = day.program, program.days.count > 1 {
                    Text(program.name).font(.caption).foregroundStyle(Ink.muted)
                }
            }
            Spacer()
            if isNext {
                Text("Sıradaki")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(Ink.red)
            }
            Image(systemName: "play.fill").font(.caption).foregroundStyle(Ink.red)
        }
        .padding(.vertical, 2)
    }
}

private struct WeekSection: View {
    let workouts: [Workout]
    let weights: [BodyWeight]

    var body: some View {
        let calendar = Calendar.turkish
        let week = calendar.dateInterval(of: .weekOfYear, for: .now)!
        let lastWeek = DateInterval(start: calendar.date(byAdding: .day, value: -7, to: week.start)!, duration: week.duration)
        let summary = WeekSummary.make(for: week, workouts: workouts)
        let previous = WeekSummary.make(for: lastWeek, workouts: workouts)
        let weekWeights = weights.filter { week.contains($0.date) }

        Section {
            HStack(spacing: 0) {
                Stat(value: "\(summary.workouts)", label: "antrenman", previous: previous.workouts > 0 ? "geçen hafta \(previous.workouts)" : nil)
                Divider().overlay(Ink.rule)
                Stat(value: "\(summary.sets)", label: "set", previous: previous.sets > 0 ? "geçen hafta \(previous.sets)" : nil)
                Divider().overlay(Ink.rule)
                Stat(value: Format.volume(summary.volume), label: "toplam yük", previous: previous.volume > 0 ? "geçen hafta \(Format.volume(previous.volume))" : nil)
            }
            .pageRow()

            ForEach(summary.records, id: \.name) { record in
                Label {
                    Text("\(record.name): yeni rekor, tahmini 1RM \(Format.kg(record.oneRepMax)) kg")
                        .font(.subheadline).foregroundStyle(Ink.ink)
                } icon: {
                    Image(systemName: "arrow.up.right").foregroundStyle(Ink.red)
                }
                .pageRow()
            }

            if let newest = weekWeights.first, let oldest = weekWeights.last, weekWeights.count > 1 {
                let change = newest.kg - oldest.kg
                Text("Kilo bu hafta \(change >= 0 ? "+" : "")\(Format.kg(change)) kg (\(Format.kg(newest.kg)) kg)")
                    .font(.subheadline).foregroundStyle(Ink.ink)
                    .pageRow()
            }
        } header: {
            PageHeader(title: "Bu hafta")
        }
    }
}

private struct Stat: View {
    let value: String
    let label: String
    let previous: String?

    var body: some View {
        VStack(spacing: 2) {
            Text(value).font(.serif(.title2)).foregroundStyle(Ink.ink)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(label).font(.caption).foregroundStyle(Ink.muted)
            Text(previous ?? " ").font(.caption2).foregroundStyle(Ink.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 6)
    }
}
