import SwiftUI
import UIKit

/// "Defter" theme: cream paper, ink black, red ticks. Dark mode is a dim notebook.
enum Ink {
    static let paper = Color(light: 0xF6F2EA, dark: 0x1A1916)
    static let card = Color(light: 0xFCFAF5, dark: 0x24221E)
    static let ink = Color(light: 0x1F1D1A, dark: 0xEEE9DE)
    static let muted = Color(light: 0x756E61, dark: 0xA39C8B)
    static let rule = Color(light: 0xDCD3C2, dark: 0x3A372F)
    static let red = Color(light: 0xB3261E, dark: 0xE36357)
    static let onInk = Color(light: 0xF6F2EA, dark: 0x1A1916)

    nonisolated static func uiColor(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { @Sendable traits in traits.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) }
    }

    /// Serif navigation titles and paper-coloured bars.
    static func applyAppearance() {
        let inkColor = uiColor(light: 0x1F1D1A, dark: 0xEEE9DE)
        func serif(_ style: UIFont.TextStyle) -> UIFont {
            let base = UIFont.preferredFont(forTextStyle: style)
            guard let descriptor = base.fontDescriptor.withDesign(.serif) else { return base }
            return UIFont(descriptor: descriptor, size: base.pointSize)
        }
        let scrolled = UINavigationBarAppearance()
        scrolled.configureWithDefaultBackground()
        scrolled.largeTitleTextAttributes = [.font: serif(.largeTitle), .foregroundColor: inkColor]
        scrolled.titleTextAttributes = [.font: serif(.headline), .foregroundColor: inkColor]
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
    static func serif(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .serif, weight: weight)
    }
}

extension View {
    /// Paper background for lists and scroll views.
    func paper() -> some View {
        scrollContentBackground(.hidden)
            .background(Ink.paper.ignoresSafeArea())
    }

    /// A row on a notebook page: card background, hairline separator in rule colour.
    func pageRow() -> some View {
        listRowBackground(Ink.card)
            .listRowSeparatorTint(Ink.rule)
    }
}

/// Primary action: ink-filled button.
struct InkButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .foregroundStyle(Ink.onInk)
            .background(Ink.ink.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 12))
    }
}

/// Section header written like a notebook heading.
struct PageHeader: View {
    let title: String
    var body: some View {
        Text(title)
            .font(.serif(.subheadline))
            .italic()
            .foregroundStyle(Ink.muted)
            .textCase(nil)
    }
}

/// Small red tick used for completed sets.
struct Tick: View {
    let done: Bool
    var body: some View {
        Image(systemName: done ? "checkmark" : "circle")
            .font(done ? .body.weight(.semibold) : .footnote)
            .foregroundStyle(done ? Ink.red : Ink.rule)
            .frame(width: 28, height: 28)
    }
}
