import SwiftUI
import UIKit

extension Color {
    /// Warm paper #F6F3EE
    static let cuveePaper = Color(red: 246.0 / 255, green: 243.0 / 255, blue: 238.0 / 255)
    /// Dark ink #28251F
    static let cuveeInk = Color(red: 40.0 / 255, green: 37.0 / 255, blue: 31.0 / 255)
    /// Warm gray that stays readable on paper and on the cabinet recess.
    static let cuveeMuted = Color(red: 96.0 / 255, green: 90.0 / 255, blue: 80.0 / 255)
    static let cuveeChip = Color(red: 232.0 / 255, green: 225.0 / 255, blue: 214.0 / 255)
    static let cuveeCard = Color(red: 251.0 / 255, green: 250.0 / 255, blue: 247.0 / 255)
    /// Wine accent #7A3040
    static let cuveeWine = Color(red: 122.0 / 255, green: 48.0 / 255, blue: 64.0 / 255)
    /// Light oak #C5A27A
    static let cuveeOak = Color(red: 197.0 / 255, green: 162.0 / 255, blue: 122.0 / 255)
    /// Darker shelf #987554
    static let cuveeShelf = Color(red: 152.0 / 255, green: 117.0 / 255, blue: 84.0 / 255)
    /// Recessed cabinet #DED4C5
    static let cuveeRecess = Color(red: 222.0 / 255, green: 212.0 / 255, blue: 197.0 / 255)
    /// Olive #68735A
    static let cuveeOlive = Color(red: 104.0 / 255, green: 115.0 / 255, blue: 90.0 / 255)
}

extension Font {
    static func cuveeSerif(_ style: TextStyle) -> Font {
        .system(style, design: .serif)
    }
}

enum JournalNavigation {
    static func apply() {
        let ink = UIColor(red: 40.0 / 255, green: 37.0 / 255, blue: 31.0 / 255, alpha: 1)
        let paper = UIColor(red: 246.0 / 255, green: 243.0 / 255, blue: 238.0 / 255, alpha: 1)
        let wine = UIColor(red: 122.0 / 255, green: 48.0 / 255, blue: 64.0 / 255, alpha: 1)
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
    var showsToolbar = true

    func body(content: Content) -> some View {
        if showsToolbar {
            if #available(iOS 26, *) {
                content
                    .preferredColorScheme(.light)
                    .background(Color.cuveePaper.ignoresSafeArea())
                    .toolbarBackground(.automatic, for: .navigationBar)
            } else {
                content
                    .preferredColorScheme(.light)
                    .background(Color.cuveePaper.ignoresSafeArea())
                    .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
                    .toolbarBackground(.visible, for: .navigationBar)
            }
        } else {
            content
                .preferredColorScheme(.light)
                .background(Color.cuveePaper.ignoresSafeArea())
        }
    }
}

/// Clears the paper navigation bar so the cabinet wood runs under the status bar.
struct CabinetStatusBarChrome: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }

    func updateUIViewController(_ controller: Controller, context: Context) {
        controller.apply()
    }

    final class Controller: UIViewController {
        override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            apply()
        }

        override func didMove(toParent parent: UIViewController?) {
            super.didMove(toParent: parent)
            apply()
        }

        func apply() {
            view.backgroundColor = .clear
            view.isUserInteractionEnabled = false
            guard let bar = navigationController?.navigationBar else { return }
            let appearance = UINavigationBarAppearance()
            appearance.configureWithTransparentBackground()
            appearance.shadowColor = .clear
            bar.standardAppearance = appearance
            bar.scrollEdgeAppearance = appearance
            bar.compactAppearance = appearance
            bar.isTranslucent = true
            bar.barStyle = .black
            bar.overrideUserInterfaceStyle = .dark
            setNeedsStatusBarAppearanceUpdate()
        }
    }
}

/// The cabinet bar stays clear so the wood shows through.
struct CabinetToolbar: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.toolbarBackground(.hidden, for: .navigationBar)
        } else {
            content
                .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
        }
    }
}

extension View {
    func journalScreen(toolbar: Bool = true) -> some View {
        modifier(JournalScreen(showsToolbar: toolbar))
    }
}

struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    let action: () -> Void

    var body: some View {
        if #available(iOS 26, *) {
            Button(action: action) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.glassProminent)
            .tint(Color.cuveeWine)
            .disabled(!isEnabled)
        } else {
            Button(action: action) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isEnabled ? Color.cuveePaper : Color.cuveeMuted)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(.ultraThinMaterial)
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.cuveeWine.opacity(isEnabled ? 0.88 : 0.35))
                            }
                    }
            }
            .buttonStyle(.plain)
            .disabled(!isEnabled)
        }
    }
}

struct SecondaryLabel: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.body.weight(.medium))
            .foregroundStyle(Color.cuveeInk)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, 4)
            .liquidGlassSurface()
    }
}

extension View {
    /// System glass on iOS 26. A material plate on iOS 17.
    @ViewBuilder
    func liquidGlassSurface(cornerRadius: CGFloat = 14) -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(
                .regular.interactive(),
                in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            )
        } else {
            self.background {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .fill(.ultraThinMaterial)
            }
        }
    }

    @ViewBuilder
    func liquidGlassCircle() -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular.interactive(), in: Circle())
        } else {
            self.background(.ultraThinMaterial, in: Circle())
        }
    }

    /// Toolbar and menu buttons. Leaves the system button alone on iOS 17.
    @ViewBuilder
    func liquidGlassButton(prominent: Bool = false) -> some View {
        if #available(iOS 26, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
                    .tint(Color.cuveeWine)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            self
        }
    }
}

/// Wine-tinted material used where iOS 26 would draw a prominent glass button.
struct ProminentGlassFallback: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(Color.cuveePaper)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.cuveeWine.opacity(0.88))
                    }
            }
    }
}
