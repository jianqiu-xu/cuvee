import SwiftUI
import UIKit

extension Color {
    init?(bottleHex: String) {
        var hex = bottleHex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, let value = UInt64(hex, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    /// Warm paper #F6F3EE
    static let cuveePaper = Color(red: 246.0 / 255, green: 243.0 / 255, blue: 238.0 / 255)
    /// Dark ink #28251F
    static let cuveeInk = Color(red: 40.0 / 255, green: 37.0 / 255, blue: 31.0 / 255)
    /// Warm gray for secondary type on paper.
    static let cuveeMuted = Color(red: 96.0 / 255, green: 90.0 / 255, blue: 80.0 / 255)
    static let cuveeChip = Color(red: 232.0 / 255, green: 225.0 / 255, blue: 214.0 / 255)
    static let cuveeCard = Color(red: 251.0 / 255, green: 250.0 / 255, blue: 247.0 / 255)
    /// Wine accent #7A3040
    static let cuveeWine = Color(red: 122.0 / 255, green: 48.0 / 255, blue: 64.0 / 255)
    /// Recessed cabinet #DED4C5
    static let cuveeRecess = Color(red: 222.0 / 255, green: 212.0 / 255, blue: 197.0 / 255)
}

extension Font {
    static func cuveeSerif(_ style: TextStyle) -> Font {
        .system(style, design: .serif)
    }
}

extension Color {
    static let cellar = Color(bottleHex: "503328")!
    static let sage = Color(bottleHex: "48695A")!
    static let ochre = Color(bottleHex: "9A592D")!
}

extension View {
    func floatingGlass<S: Shape>(_ shape: S, tint: Color? = nil, interactive: Bool = false) -> some View {
        modifier(FloatingGlass(shape: shape, tint: tint, interactive: interactive))
    }
}

private struct FloatingGlass<S: Shape>: ViewModifier {
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorScheme) private var scheme
    var shape: S
    var tint: Color?
    var interactive: Bool

    @ViewBuilder func body(content: Content) -> some View {
        if opaque {
            content.background(shape.fill(tint ?? (scheme == .dark ? Color(bottleHex: "694939")! : .cuveeCard)))
                .overlay(shape.stroke(Color.primary.opacity(0.25), lineWidth: 1).allowsHitTesting(false))
        } else if #available(iOS 26, *) {
            content.glassEffect(.regular.tint(tint).interactive(interactive), in: shape)
        } else {
            content.background {
                shape.fill(.ultraThinMaterial)
                shape.fill(tint?.opacity(0.95) ?? (scheme == .dark ? Color.cellar.opacity(0.65) : .white.opacity(0.8)))
                shape.stroke(scheme == .dark ? .white.opacity(0.36) : Color.cuveeInk.opacity(0.12), lineWidth: 0.8)
            }
        }
    }
}

struct PrimaryButton: View {
    let title: LocalizedStringKey
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(isEnabled ? .white : Color.cuveeMuted)
                .frame(maxWidth: .infinity, minHeight: 52)
                .contentShape(Capsule())
                .floatingGlass(Capsule(), tint: isEnabled ? .cuveeWine : nil, interactive: isEnabled)
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

struct SectionMark: View {
    let title: LocalizedStringKey
    var color: Color = .cuveeWine
    init(_ title: LocalizedStringKey, color: Color = .cuveeWine) {
        self.title = title
        self.color = color
    }

    var body: some View {
        Text(title)
            .font(.caption.weight(.bold))
            .textCase(.uppercase)
            .tracking(1.3)
            .foregroundStyle(color)
            .accessibilityAddTraits(.isHeader)
    }
}

struct PaperRow<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.cuveeCard, in: RoundedRectangle(cornerRadius: 21, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 21).stroke(Color.cuveeInk.opacity(0.08)))
    }
}
