import SwiftData
import SwiftUI

struct TodayView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Workout.startedAt, order: .reverse) private var workouts: [Workout]
    @Query(sort: \Program.createdAt) private var programs: [Program]
    @Query(sort: \BodyWeight.date, order: .reverse) private var weights: [BodyWeight]

    @State private var activeWorkout: Workout?
    @State private var showSettings = false
    @State private var showCoach = false

    private var open: Workout? { workouts.first { $0.finishedAt == nil } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    WeekPlates(workouts: workouts)
                    startArea
                    WeekOverview(workouts: workouts, weights: weights)
                    if open == nil, !programs.isEmpty { dayList }
                    if CoachFeature.isAvailable { coachRow }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 32)
            }
            .background(Ink.paper.ignoresSafeArea())
            .navigationTitle(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide).locale(Locale(identifier: "tr_TR"))))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Ayarlar", systemImage: "gearshape") { showSettings = true }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showCoach) { CoachView() }
            #if DEBUG
            .onAppear {
                if Demo.screen == "workout", activeWorkout == nil { activeWorkout = open }
                if Demo.screen == "prepare", activeWorkout == nil { openWorkout(nil) }
                if Demo.screen == "coach" || Demo.screen == "signin" { showCoach = true }
                if Demo.screen == "settings" { showSettings = true }
            }
            #endif
            .fullScreenCover(item: $activeWorkout) { workout in
                WorkoutView(workout: workout)
            }
        }
    }

    /// One big button for what comes next: the open workout, the next program day,
    /// or a free workout for people who train without a program.
    @ViewBuilder private var startArea: some View {
        if let open {
            Button { activeWorkout = open } label: {
                VStack(spacing: 2) {
                    if open.begun {
                        TimelineView(.periodic(from: open.startedAt, by: 1)) { timeline in
                            Text(Format.clock(timeline.date.timeIntervalSince(open.startedAt)))
                                .font(.display(.largeTitle, weight: .heavy)).monospacedDigit()
                        }
                        Text("Antrenmana dön")
                    } else {
                        Text("Hazırladığın antrenmana dön")
                        Text("Süre henüz başlamadı").font(.subheadline)
                    }
                }
            }
            .buttonStyle(InkButtonStyle(live: true))
        } else {
            VStack(spacing: 10) {
                if let next = suggestedDay {
                    Button { openWorkout(next) } label: { Text("\(next.name) antrenmanını aç") }
                        .buttonStyle(InkButtonStyle(live: true))
                    Button("Serbest antrenman") { openWorkout(nil) }
                        .font(.display(.headline))
                        .foregroundStyle(Ink.action)
                        .padding(.vertical, 8)
                } else {
                    Button("Serbest antrenman aç") { openWorkout(nil) }
                        .buttonStyle(InkButtonStyle(live: true))
                }
            }
        }
    }

    private var dayList: some View {
        VStack(alignment: .leading, spacing: 18) {
            ForEach(programs) { program in
                VStack(alignment: .leading, spacing: 8) {
                    PageHeader(title: program.name)
                    VStack(spacing: 0) {
                        ForEach(program.orderedDays) { day in
                            Button { openWorkout(day) } label: {
                                DayRow(day: day, isNext: program.days.count > 1 && WorkoutFactory.nextDay(in: program) === day)
                            }
                            .buttonStyle(.plain)
                            if day !== program.orderedDays.last { Divider().overlay(Ink.rule).padding(.leading, 14) }
                        }
                    }
                    .background(Ink.card, in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
    }

    private var coachRow: some View {
        Button { showCoach = true } label: {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("ChatGPT ile program hazırla").font(.display(.headline)).foregroundStyle(Ink.action)
                    Text("Ne istediğini yaz, birlikte düzenleyin.").font(.subheadline).foregroundStyle(Ink.muted)
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// The next program day, unless the last workout was a free one.
    private var suggestedDay: ProgramDay? {
        let last = workouts.first { $0.finishedAt != nil }
        if let last {
            guard let program = last.day?.program else { return nil }
            return WorkoutFactory.nextDay(in: program)
        }
        return programs.first.flatMap(WorkoutFactory.nextDay)
    }

    private func openWorkout(_ day: ProgramDay?) {
        guard open == nil else { return }
        activeWorkout = WorkoutFactory.prepare(day: day, in: context)
    }
}

private struct DayRow: View {
    let day: ProgramDay
    let isNext: Bool

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 3) {
                Text(day.name).font(.display(.headline)).foregroundStyle(Ink.ink)
                Text(day.items.isEmpty ? "Hareket eklenmemiş" : day.orderedItems.compactMap { $0.exercise?.name }.joined(separator: ", "))
                    .font(.footnote)
                    .foregroundStyle(Ink.muted)
                    .lineLimit(2)
            }
            Spacer()
            if isNext {
                Text("Sıradaki")
                    .font(.display(.footnote))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(Ink.live, in: RoundedRectangle(cornerRadius: 4))
            }
        }
        .padding(14)
        .contentShape(Rectangle())
    }
}

private struct WeekPlates: View {
    let workouts: [Workout]

    var body: some View {
        let calendar = Calendar.turkish
        let volumes = volumes(in: calendar.dateInterval(of: .weekOfYear, for: .now)!, calendar: calendar)
        VStack(alignment: .leading, spacing: 12) {
            WeekBar(volumes: volumes, todayIndex: index(of: .now, calendar: calendar))
            if volumes.allSatisfy({ $0 == nil }) {
                Text("Bu hafta bar boş. Antrenman yaptığın her gün bir plaka takılır.")
                    .font(.subheadline).foregroundStyle(Ink.muted)
            }
        }
    }

    private func index(of date: Date, calendar: Calendar) -> Int {
        (calendar.component(.weekday, from: date) + 5) % 7
    }

    private func volumes(in week: DateInterval, calendar: Calendar) -> [Double?] {
        var result = [Double?](repeating: nil, count: 7)
        for workout in workouts where workout.finishedAt != nil && week.contains(workout.startedAt) {
            let day = index(of: workout.startedAt, calendar: calendar)
            result[day] = (result[day] ?? 0) + workout.volume
        }
        return result
    }
}

private struct WeekOverview: View {
    let workouts: [Workout]
    let weights: [BodyWeight]

    var body: some View {
        let calendar = Calendar.turkish
        let week = calendar.dateInterval(of: .weekOfYear, for: .now)!
        let previousStart = calendar.date(byAdding: .day, value: -7, to: week.start)!
        let summary = WeekSummary.make(for: week, workouts: workouts)
        let previous = WeekSummary.make(for: DateInterval(start: previousStart, end: week.start.addingTimeInterval(-1)), workouts: workouts)

        VStack(alignment: .leading, spacing: 16) {
            if summary.workouts > 0 {
                HStack(alignment: .top, spacing: 0) {
                    Stat(value: "\(summary.workouts)", label: "antrenman", previous: "\(previous.workouts)", compare: previous.workouts > 0)
                    Stat(value: "\(summary.sets)", label: "set", previous: "\(previous.sets)", compare: previous.workouts > 0)
                    Stat(value: Format.volume(summary.volume), label: "kaldırdın", previous: Format.volume(previous.volume), compare: previous.workouts > 0)
                }
            }
            ForEach(summary.records.prefix(3), id: \.name) { record in
                HStack(alignment: .firstTextBaseline) {
                    Text("Yeni rekor").font(.display(.subheadline)).foregroundStyle(Ink.done)
                    Text(record.name).font(.subheadline).foregroundStyle(Ink.ink)
                    Spacer()
                    Text("1RM \(Format.kg(record.oneRepMax)) kg").font(.display(.subheadline)).foregroundStyle(Ink.ink)
                }
            }
            if summary.records.count > 3 {
                Text("Bu hafta \(summary.records.count - 3) harekette daha rekor kırdın.")
                    .font(.subheadline).foregroundStyle(Ink.muted)
            }
            if let change = weightChange(in: week) {
                Text("Kilon bu hafta \(change.delta >= 0 ? "+" : "")\(Format.kg(change.delta)) kg, şimdi \(Format.kg(change.now)) kg.")
                    .font(.subheadline).foregroundStyle(Ink.muted)
            }
        }
    }

    private func weightChange(in week: DateInterval) -> (delta: Double, now: Double)? {
        let inWeek = weights.filter { week.contains($0.date) }
        guard inWeek.count > 1, let newest = inWeek.first, let oldest = inWeek.last else { return nil }
        return (newest.kg - oldest.kg, newest.kg)
    }
}

private struct Stat: View {
    let value: String
    let label: String
    let previous: String
    let compare: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.display(.title, weight: .heavy)).foregroundStyle(Ink.ink)
                .minimumScaleFactor(0.7).lineLimit(1)
            Text(label).font(.subheadline).foregroundStyle(Ink.ink)
            if compare { Text("geçen hafta \(previous)").font(.caption).foregroundStyle(Ink.muted) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
