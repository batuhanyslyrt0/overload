import SwiftUI
import UIKit

/// Colours come from the weight room: chalk-grey floor, white cards and the
/// standard competition plate colours. Each plate colour has one job:
/// yellow = start / live, blue = tappable, green = done, red = delete.
enum Ink {
    static let paper = Color(light: 0xE8EAEC, dark: 0x000000)
    static let card = Color(light: 0xFFFFFF, dark: 0x1C1D1F)
    static let field = Color(light: 0xEEF0F1, dark: 0x2C2E31)
    static let ink = Color(light: 0x111111, dark: 0xF5F5F5)
    static let muted = Color(light: 0x5C6268, dark: 0x9DA3A8)
    static let rule = Color(light: 0xD3D7DA, dark: 0x383B3E)
    static let action = Color(light: 0x0A4DAD, dark: 0x74A9FF)
    static let done = Color(light: 0x0B7A3B, dark: 0x35C06F)
    static let danger = Color(light: 0xC1121F, dark: 0xFF6961)
    static let live = Color(light: 0xFFC61A, dark: 0xFFC61A)
    static let onInk = Color(light: 0xFFFFFF, dark: 0x111111)

    nonisolated static func uiColor(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { @Sendable traits in traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }

    /// Condensed bold navigation titles, like the numbers on a plate.
    static func applyAppearance() {
        let inkColor = uiColor(light: 0x111111, dark: 0xF5F5F5)
        func display(_ style: UIFont.TextStyle, weight: UIFont.Weight) -> UIFont {
            let size = UIFont.preferredFont(forTextStyle: style).pointSize
            return .systemFont(ofSize: size, weight: weight, width: .condensed)
        }
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.largeTitleTextAttributes = [.font: display(.largeTitle, weight: .heavy), .foregroundColor: inkColor]
        scrolled.titleTextAttributes = [.font: display(.headline, weight: .bold), .foregroundColor: inkColor]
        let edge = UINavigationBarAppearance()
        edge.configureWithTransparentBackground()
        edge.largeTitleTextAttributes = scrolled.largeTitleTextAttributes
        edge.titleTextAttributes = scrolled.titleTextAttributes
        UINavigationBar.appearance().standardAppearance = scrolled
        UINavigationBar.appearance().compactAppearance = scrolled
        UINavigationBar.appearance().scrollEdgeAppearance = edge
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: Ink.uiColor(light: light, dark: dark))
    }
}

extension UIColor {
    nonisolated convenience init(hex: UInt32) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255,
                  green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255,
                  alpha: 1)
    }
}

extension Font {
    /// Condensed heavy face for headings and numbers.
    static func display(_ style: Font.TextStyle, weight: Font.Weight = .bold) -> Font {
        .system(style, weight: weight).width(.condensed)
    }
}

extension View {
    /// Floor-grey background for lists and scroll views.
    func paper() -> some View {
        scrollContentBackground(.hidden)
            .background(Ink.paper.ignoresSafeArea())
    }

    /// A list row on a white card.
    func pageRow() -> some View {
        listRowBackground(Ink.card)
            .listRowSeparatorTint(Ink.rule)
    }
}

/// Primary action. Yellow is reserved for starting a workout; other primary actions are black.
struct InkButtonStyle: ButtonStyle {
    var live = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.display(.title3))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(live ? Color.black : Ink.onInk)
            .background(live ? Ink.live : Ink.ink, in: RoundedRectangle(cornerRadius: 8))
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct PageHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.display(.title3))
            .foregroundStyle(Ink.ink)
            .textCase(nil)
    }
}

/// Checkbox of a set: an empty box, or a filled green one.
struct Tick: View {
    let done: Bool
    var body: some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(done ? Ink.done : Ink.field)
            .overlay {
                Image(systemName: "checkmark")
                    .font(.body.weight(.heavy))
                    .foregroundStyle(done ? Ink.card : Ink.muted.opacity(0.45))
            }
            .frame(width: 40, height: 36)
            .contentShape(Rectangle())
    }
}
