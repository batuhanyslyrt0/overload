import SwiftUI

/// Competition plates in their standard colours.
nonisolated struct Plate: Hashable {
    let kg: Double

    static let all = [25, 20, 15, 10, 5, 2.5, 1.25].map(Plate.init(kg:))
    static let barKg = 20.0

    /// Height relative to the biggest plate.
    var height: Double {
        switch kg {
        case 10...: 1
        case 5: 0.62
        case 2.5: 0.48
        default: 0.38
        }
    }

    /// Plates for one side of a 20 kg bar, biggest first; nil when the weight cannot be built.
    static func perSide(total: Double) -> [Plate]? {
        guard total >= barKg else { return nil }
        var rest = (total - barKg) / 2
        var result: [Plate] = []
        for plate in all {
            while rest >= plate.kg - 0.001 {
                result.append(plate)
                rest -= plate.kg
            }
        }
        return rest < 0.001 && result.count <= 12 ? result : nil
    }
}

extension Plate {
    var color: Color {
        switch kg {
        case 25: Color(light: 0xC8102E, dark: 0xE0313F)
        case 20: Color(light: 0x0A4DAD, dark: 0x2F74DB)
        case 15: Color(light: 0xFFC61A, dark: 0xFFC61A)
        case 10: Color(light: 0x0B7A3B, dark: 0x1F9D55)
        case 5: Color(light: 0xFFFFFF, dark: 0xF2F2F2)
        case 2.5: Color(light: 0x1E1E1E, dark: 0x55595D)
        default: Color(light: 0x9AA1A6, dark: 0x8A9196)
        }
    }
}

/// One side of a loaded bar, drawn from the side, with the plates to put on.
struct PlateGuide: View {
    let total: Double

    var body: some View {
        if let plates = Plate.perSide(total: total) {
            HStack(spacing: 10) {
                HStack(spacing: 2) {
                    Rectangle().fill(Ink.muted).frame(width: 16, height: 5)
                    ForEach(Array(plates.enumerated()), id: \.offset) { _, plate in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(plate.color)
                            .strokeBorder(Ink.muted.opacity(plate.kg == 5 ? 0.7 : 0), lineWidth: 1)
                            .frame(width: plate.kg >= 10 ? 9 : 6, height: 34 * plate.height)
                    }
                    Rectangle().fill(Ink.muted).frame(width: 12, height: 5)
                }
                .frame(height: 34)
                Text(text(plates)).font(.footnote).foregroundStyle(Ink.muted)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(text(plates))
        }
    }

    private func text(_ plates: [Plate]) -> String {
        guard !plates.isEmpty else { return "Boş bar, 20 kg" }
        let list = plates.map { $0.kg.formatted(.number.locale(Locale(identifier: "tr_TR"))) }.joined(separator: " + ")
        return "Her yana \(list)"
    }
}

/// The week as a barbell: each training day puts a plate on the bar.
/// The heavier the day compared with the rest of the week, the bigger the plate.
struct WeekBar: View {
    /// Volume per weekday, Monday first; nil on days without a workout.
    let volumes: [Double?]
    let todayIndex: Int

    private static let letters = ["Pt", "Sa", "Ça", "Pe", "Cu", "Ct", "Pz"]
    private static let names = ["Pazartesi", "Salı", "Çarşamba", "Perşembe", "Cuma", "Cumartesi", "Pazar"]

    var body: some View {
        let top = max(volumes.compactMap { $0 }.max() ?? 1, 1)
        VStack(spacing: 6) {
            ZStack {
                Capsule().fill(Ink.muted.opacity(0.55)).frame(height: 8)
                HStack(spacing: 0) {
                    ForEach(0..<7, id: \.self) { index in
                        Group {
                            if let volume = volumes[index] {
                                let plate = plate(for: volume / top)
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(plate.color)
                                    .frame(width: 24, height: plate.kg == 25 ? 104 : plate.kg == 20 ? 86 : 66)
                            } else {
                                Color.clear.frame(width: 24, height: 104)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
            .frame(height: 104)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { index in
                    Text(Self.letters[index])
                        .font(.display(.footnote, weight: index == todayIndex ? .heavy : .medium))
                        .foregroundStyle(index == todayIndex ? Ink.ink : Ink.muted)
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private func plate(for share: Double) -> Plate {
        share > 0.85 ? Plate(kg: 25) : share > 0.5 ? Plate(kg: 20) : Plate(kg: 15)
    }

    private var label: String {
        let days = volumes.indices.filter { volumes[$0] != nil }.map { Self.names[$0] }
        return days.isEmpty ? "Bu hafta antrenman yok" : "Antrenman günleri: " + days.joined(separator: ", ")
    }
}
