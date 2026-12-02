import SwiftUI
import UIKit

extension Color {
    static let cuveePaper = Color(red: 0.965, green: 0.953, blue: 0.933)
    static let cuveeInk = Color(red: 0.110, green: 0.098, blue: 0.090)
    static let cuveeMuted = Color(red: 0.420, green: 0.396, blue: 0.376)
    static let cuveeChip = Color(red: 0.906, green: 0.882, blue: 0.847)
    static let cuveeCard = Color(red: 0.992, green: 0.988, blue: 0.976)
    static let cuveeWine = Color(red: 0.478, green: 0.188, blue: 0.251)
}

extension Font {
    static func cuveeSerif(_ style: TextStyle) -> Font {
        .system(style, design: .serif)
    }
}

enum JournalNavigation {
    static func apply() {
        let ink = UIColor(red: 0.110, green: 0.098, blue: 0.090, alpha: 1)
        let paper = UIColor(red: 0.965, green: 0.953, blue: 0.933, alpha: 1)
        let wine = UIColor(red: 0.478, green: 0.188, blue: 0.251, alpha: 1)
        let largeBase = UIFont.systemFont(ofSize: 34)
        let inlineBase = UIFont.systemFont(ofSize: 17, weight: .semibold)
        let large = UIFont(descriptor: largeBase.fontDescriptor.withDesign(.serif) ?? largeBase.fontDescriptor, size: 34)
        let inline = UIFont(descriptor: inlineBase.fontDescriptor.withDesign(.serif) ?? inlineBase.fontDescriptor, size: 17)
        let appearance = UINavigationBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = paper
        appearance.shadowColor = .clear
        appearance.largeTitleTextAttributes = [.foregroundColor: ink, .font: large]
        appearance.titleTextAttributes = [.foregroundColor: ink, .font: inline]
        let bar = UINavigationBar.appearance()
        bar.standardAppearance = appearance
        bar.scrollEdgeAppearance = appearance
        bar.compactAppearance = appearance
        bar.tintColor = wine
    }
}

struct JournalScreen: ViewModifier {
    func body(content: Content) -> some View {
        content
            .background(Color.cuveePaper.ignoresSafeArea())
            .toolbarBackground(Color.cuveePaper, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
    }
}

extension View {
    func journalScreen() -> some View {
        modifier(JournalScreen())
    }
}

struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(isEnabled ? Color.cuveeWine : Color.cuveeChip)
                .foregroundStyle(isEnabled ? Color.cuveePaper : Color.cuveeMuted)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

struct SecondaryLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.body.weight(.medium))
            .foregroundStyle(Color.cuveeInk)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color.cuveeChip)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}
