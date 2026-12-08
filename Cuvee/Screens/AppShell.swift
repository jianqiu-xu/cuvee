import SwiftUI

/// Top-level destinations. Add a case to grow the bar; the corkscrew is not a tab.
enum AppDestination: String, CaseIterable, Hashable, Identifiable {
    case memories
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .memories: "Memories"
        case .profile: "Profile"
        }
    }

    var hint: String {
        switch self {
        case .memories: "Shows the cabinet"
        case .profile: "Shows your profile"
        }
    }
}

enum TabBarMetrics {
    static let horizontalInset: CGFloat = 16
    static let bottomPadding: CGFloat = 8
    static let contentGap: CGFloat = 12
    static let splitGap: CGFloat = 10

    static func height(accessibility: Bool) -> CGFloat {
        accessibility ? 76 : 62
    }

    static func clearance(accessibility: Bool) -> CGFloat {
        height(accessibility: accessibility) + bottomPadding + contentGap
    }
}

enum TabChrome {
    /// Dusty rose behind the selected tab.
    static let rose = Color(red: 0.93, green: 0.82, blue: 0.83)
}

private struct ChromeHiddenKey: PreferenceKey {
    static var defaultValue = false
    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

extension View {
    func cuveeChromeHidden(_ hidden: Bool) -> some View {
        preference(key: ChromeHiddenKey.self, value: hidden)
    }
}

struct AppShell: View {
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @AppStorage(ReduceAnimations.storageKey) private var reduceAnimations = false

    @State private var destination: AppDestination = .memories
    @State private var photographRequest = 0
    @State private var chromeHidden = false

    private var motionsReduced: Bool {
        systemReduceMotion || reduceAnimations
    }

    var body: some View {
        ZStack {
            MemoriesView(photographRequest: photographRequest)
                .opacity(destination == .memories ? 1 : 0)
                .allowsHitTesting(destination == .memories)
                .accessibilityHidden(destination != .memories)
                .zIndex(destination == .memories ? 1 : 0)
            ProfileView()
                .opacity(destination == .profile ? 1 : 0)
                .allowsHitTesting(destination == .profile)
                .accessibilityHidden(destination != .profile)
                .zIndex(destination == .profile ? 1 : 0)
        }
        .environment(\.cuveeReduceAnimations, reduceAnimations)
        .overlay(alignment: .bottom) {
            if !chromeHidden {
                GlassTabBar(
                    destination: $destination,
                    motionsReduced: motionsReduced,
                    onPhotograph: { photographRequest += 1 }
                )
                .padding(.horizontal, TabBarMetrics.horizontalInset)
                .padding(.bottom, TabBarMetrics.bottomPadding)
                .transition(.opacity)
            }
        }
        .onPreferenceChange(ChromeHiddenKey.self) { chromeHidden = $0 }
        .onAppear(perform: applyPreviewTab)
    }

    private func applyPreviewTab() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-previewPhotograph") {
            photographRequest += 1
        }
        if arguments.contains("-previewRoundTrip") {
            destination = .profile
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    destination = .memories
                }
            }
            return
        }
        guard let index = arguments.firstIndex(of: "-previewTab"),
              arguments.indices.contains(index + 1) else { return }
        if arguments[index + 1] == "profile" {
            destination = .profile
        }
        #endif
    }
}

struct GlassTabBar: View {
    @Binding var destination: AppDestination
    var motionsReduced: Bool
    var onPhotograph: () -> Void

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var merge: CGFloat = 0
    @State private var corkscrewVisible = true
    @State private var corkscrewAcceptsTaps = true

    private var barHeight: CGFloat {
        TabBarMetrics.height(accessibility: dynamicTypeSize.isAccessibilitySize)
    }

    var body: some View {
        bar
            .frame(height: barHeight)
            .onAppear {
                let merged = destination != .memories
                merge = merged ? 1 : 0
                corkscrewVisible = !merged
                corkscrewAcceptsTaps = !merged
            }
            .onChange(of: destination) { _, newValue in
                animate(toMerged: newValue != .memories)
            }
    }

    private var bar: some View {
        let reserved = (barHeight + TabBarMetrics.splitGap) * (1 - merge)
        return ZStack(alignment: .trailing) {
            capsule
                .padding(.trailing, reserved)
            if merge < 0.98 {
                corkscrew
                    .opacity(corkscrewVisible ? 1 : 0)
                    .allowsHitTesting(corkscrewAcceptsTaps && merge < 0.05)
                    .accessibilityHidden(!corkscrewAcceptsTaps || merge > 0.4)
            }
        }
    }

    private var capsule: some View {
        ZStack {
            SelectionPill(
                selectedIndex: AppDestination.allCases.firstIndex(of: destination) ?? 0,
                count: AppDestination.allCases.count,
                motionsReduced: motionsReduced
            )
            HStack(spacing: 0) {
                ForEach(AppDestination.allCases) { tab in
                    tabButton(tab)
                }
            }
        }
        .padding(4)
        .frame(maxWidth: .infinity)
        .frame(height: barHeight)
        .modifier(TabGlass(shape: Capsule(), reduceTransparency: reduceTransparency))
        .accessibilityElement(children: .contain)
    }

    private func tabButton(_ tab: AppDestination) -> some View {
        let selected = destination == tab
        return Button {
            guard destination != tab else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                destination = tab
            }
        } label: {
            VStack(spacing: 2) {
                tabIcon(tab, selected: selected)
                Text(tab.title)
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(selected ? Color.cuveeWine : Color.cuveeMuted)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityHint(tab.hint)
        .accessibilityAddTraits(selected ? .isSelected : AccessibilityTraits())
    }

    @ViewBuilder
    private func tabIcon(_ tab: AppDestination, selected: Bool) -> some View {
        switch tab {
        case .memories:
            BottleTabIcon(filled: selected)
                .frame(width: 22, height: 22)
        case .profile:
            Image(systemName: selected ? "person.fill" : "person")
                .font(.system(size: 18, weight: .regular))
                .frame(width: 22, height: 22)
        }
    }

    private var corkscrew: some View {
        Group {
            if corkscrewAcceptsTaps {
                Button(action: onPhotograph) {
                    corkscrewGlyph
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Photograph a bottle")
                .accessibilityHint("Opens the camera")
            } else {
                corkscrewGlyph
                    .accessibilityHidden(true)
            }
        }
        .frame(width: barHeight, height: barHeight)
        .modifier(TabGlass(shape: Circle(), reduceTransparency: reduceTransparency))
    }

    private var corkscrewGlyph: some View {
        CorkscrewGlyph()
            .stroke(Color.cuveeWine, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            .frame(width: 26, height: 26)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func animate(toMerged merged: Bool) {
        corkscrewAcceptsTaps = false
        if motionsReduced {
            merge = merged ? 1 : 0
            withAnimation(.easeOut(duration: 0.15)) {
                corkscrewVisible = !merged
            }
            corkscrewAcceptsTaps = !merged
            return
        }
        withAnimation(.easeOut(duration: 0.22)) {
            corkscrewVisible = !merged
        }
        withAnimation(.spring(response: 0.32, dampingFraction: 0.9)) {
            merge = merged ? 1 : 0
        } completion: {
            corkscrewAcceptsTaps = !merged && destination == .memories
        }
    }
}

private struct SelectionPill: View {
    var selectedIndex: Int
    var count: Int
    var motionsReduced: Bool

    var body: some View {
        GeometryReader { geo in
            let slots = max(count, 1)
            let width = geo.size.width / CGFloat(slots)
            let index = CGFloat(min(max(selectedIndex, 0), slots - 1))
            let pillWidth = width - 6
            let x = index * width + 3
            if width.isFinite, x.isFinite, pillWidth > 1, geo.size.height > 8 {
                Capsule()
                    .fill(TabChrome.rose)
                    .frame(width: pillWidth, height: geo.size.height - 6)
                    .offset(x: x, y: 3)
                    .animation(
                        motionsReduced ? nil : .spring(response: 0.32, dampingFraction: 0.9),
                        value: selectedIndex
                    )
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

private struct BottleTabIcon: View {
    var filled: Bool

    var body: some View {
        ZStack {
            if filled {
                BottleTabShape().fill(.foreground)
            }
            BottleTabShape()
                .stroke(.foreground, style: StrokeStyle(lineWidth: filled ? 0 : 1.6, lineJoin: .round))
        }
    }
}

private struct BottleTabShape: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width
        let h = rect.height
        var path = Path()
        let neck = CGRect(x: w * 0.38, y: h * 0.04, width: w * 0.24, height: h * 0.22)
        path.addRoundedRect(in: neck, cornerSize: CGSize(width: 1.5, height: 1.5))
        let body = CGRect(x: w * 0.16, y: h * 0.28, width: w * 0.68, height: h * 0.66)
        path.addRoundedRect(in: body, cornerSize: CGSize(width: w * 0.2, height: w * 0.2))
        return path
    }
}

private struct TabGlass<S: Shape>: ViewModifier {
    var shape: S
    var reduceTransparency: Bool

    func body(content: Content) -> some View {
        let plated = plate(content)
        plated.shadow(color: Color.black.opacity(reduceTransparency ? 0.08 : 0.16), radius: 14, y: 6)
    }

    @ViewBuilder
    private func plate(_ content: Content) -> some View {
        if reduceTransparency {
            content.background {
                shape.fill(Color.cuveePaper.opacity(0.97))
                shape.stroke(Color.cuveeInk.opacity(0.08), lineWidth: 0.5)
            }
        } else if #available(iOS 26, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            content.background {
                shape.fill(.ultraThinMaterial)
                shape.fill(Color.cuveePaper.opacity(0.58))
                shape.stroke(Color.white.opacity(0.55), lineWidth: 0.6)
            }
        }
    }
}
