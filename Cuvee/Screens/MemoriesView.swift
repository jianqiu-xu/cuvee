import SwiftUI
import UIKit

struct DraftBottle: Identifiable {
    let id: UUID
}

struct MemoriesView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.cuveeReduceAnimations) private var reduceAnimations

    var photographRequest: Int = 0

    private var motionsReduced: Bool {
        reduceMotion || reduceAnimations
    }
    @FocusState private var searchFocused: Bool

    @State private var draft: DraftBottle?
    @State private var openBottleID: UUID?
    @State private var didApplyPreview = false
    @State private var query = ""
    @State private var sort: CabinetSort = .oldest
    @State private var searchPresented = false
    @State private var showCamera = false
    @State private var cameraBottleID: UUID?
    @State private var cameraKept = false
    @State private var photoError: String?

    private var displayed: [Bottle] {
        MemoryCabinet.displayed(
            memories: store.memories,
            query: query,
            sort: sort
        )
    }

    private var filterToken: String {
        "\(query)|\(sort.rawValue)"
    }

    var body: some View {
        NavigationStack {
            ZStack {
                CabinetWood.back.ignoresSafeArea()
                VStack(spacing: 0) {
                    if searchPresented {
                        searchDrawer
                    }
                    scrollingContent
                        .ignoresSafeArea(edges: searchPresented ? .bottom : [.top, .bottom])
                }
                .animation(motionsReduced ? nil : .easeOut(duration: 0.2), value: searchPresented)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(CabinetWood.back.ignoresSafeArea())
            .preferredColorScheme(.dark)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .background(CabinetStatusBarChrome())
            .accessibilityAction(named: "Search saved memories") {
                revealSearch()
            }
            .overlay {
                if let openBottleID {
                    BottleFloatingCard(bottleID: openBottleID) {
                        self.openBottleID = nil
                    }
                    .transition(motionsReduced ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .animation(motionsReduced ? nil : .easeOut(duration: 0.2), value: openBottleID)
        }
        .cuveeChromeHidden(openBottleID != nil || showCamera || draft != nil)
        .background(CabinetWood.back.ignoresSafeArea())
        .sheet(item: $draft) { draft in
            CreateBottleFlow(bottleID: draft.id)
                .environment(store)
                .presentationDragIndicator(.visible)
        }
        .onAppear {
            applyPreviewIfRequested()
            if photographRequest > 0 {
                openCapture()
            }
        }
        .onChange(of: photographRequest) { _, request in
            guard request > 0 else { return }
            openCapture()
        }
        .fullScreenCover(isPresented: $showCamera, onDismiss: cameraDismissed) {
            CabinetCameraScreen(isPresented: $showCamera, onImage: { image in
                acceptCamera(image)
                if cameraKept {
                    showCamera = false
                }
            }, onUnreadable: {
                photoError = "That photo could not be read."
            })
            .ignoresSafeArea()
        }
        .onChange(of: searchPresented) { _, presented in
            if presented {
                searchFocused = true
            }
        }
        .onChange(of: searchFocused) { _, focused in
            if !focused, query.trimmed.isEmpty {
                searchPresented = false
            }
        }
        .alert(
            "Could not save",
            isPresented: Binding(
                get: { store.saveError != nil },
                set: { if !$0 { store.saveError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.saveError ?? "")
        }
        .alert(
            photoError ?? "Could not use that photo",
            isPresented: Binding(
                get: { photoError != nil },
                set: { if !$0 { photoError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
    }

    private var searchDrawer: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(Color.cuveeMuted)
                    .accessibilityHidden(true)
                TextField("Search saved memories", text: $query)
                    .focused($searchFocused)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.body)
                    .accessibilityLabel("Search saved memories")
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(Color.cuveeInk)
                            .frame(width: 32, height: 32)
                            .liquidGlassCircle()
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, query.isEmpty ? 12 : 4)
            .frame(minHeight: 44)
            .liquidGlassSurface(cornerRadius: 22)

            sortMenu
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .preferredColorScheme(.light)
    }

    private var sortMenu: some View {
        Menu {
            Picker("Sort memories", selection: $sort) {
                ForEach(CabinetSort.allCases) { item in
                    Text(item.title).tag(item)
                }
            }
        } label: {
            Label(sort.title, systemImage: "arrow.up.arrow.down")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.cuveeInk)
                .labelStyle(.titleAndIcon)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .liquidGlassSurface()
        }
        .accessibilityLabel("Sort memories")
        .accessibilityValue(sort.title)
    }

    private var scrollingContent: some View {
        GeometryReader { proxy in
            let clearance = proxy.safeAreaInsets.bottom + TabBarMetrics.clearance(accessibility: dynamicTypeSize.isAccessibilitySize)
            let height = max(0, proxy.size.height - clearance)
            let isList = dynamicTypeSize.isAccessibilitySize && !displayed.isEmpty
            let canScroll = isList || WineCabinetView.needsScrolling(bottleCount: displayed.count, viewportHeight: height)
            ScrollViewReader { scrollProxy in
                ScrollView {
                    page(height: height)
                        .padding(.bottom, clearance)
                        .background {
                            CabinetScrollBoundary(onPull: revealSearch)
                                .allowsHitTesting(false)
                        }
                        .background(alignment: .bottom) {
                            Color.clear.frame(height: 1).id("cabinet-end")
                        }
                        .id("cabinet-top")
                }
                .scrollDisabled(!canScroll)
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                .onChange(of: filterToken) { _, _ in
                    scrollProxy.scrollTo("cabinet-top", anchor: .top)
                }
                .onAppear {
                    guard ProcessInfo.processInfo.arguments.contains("-previewScrollEnd") else { return }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        scrollProxy.scrollTo("cabinet-end", anchor: .bottom)
                    }
                }
            }
        }
    }

    private func revealSearch() {
        searchPresented = true
    }

    @ViewBuilder
    private func page(height: CGFloat) -> some View {
        if store.memories.isEmpty {
            emptyJournal(height: height)
        } else if displayed.isEmpty {
            noMatches
                .frame(minHeight: height)
        } else if dynamicTypeSize.isAccessibilitySize {
            memoryList
                .frame(maxWidth: .infinity, minHeight: height, alignment: .top)
        } else {
            WineCabinetView(
                bottles: displayed,
                viewportHeight: height,
                onSelect: { openBottleID = $0 }
            )
        }
    }

    private func emptyJournal(height: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            WineCabinetView(bottles: [], viewportHeight: height)
            VStack(spacing: 16) {
                Text("Photograph a bottle to keep a memory of it.")
                    .font(.body)
                    .foregroundStyle(Color.cuveeMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: 320)
            .padding(20)
            .background(Color.cuveePaper.opacity(0.94), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
        }
        .frame(height: height)
    }

    private var noMatches: some View {
        VStack(spacing: 16) {
            Spacer(minLength: 24)
            Text("No saved memories match.")
                .font(.cuveeSerif(.title3))
                .foregroundStyle(Color.cuveeInk)
                .multilineTextAlignment(.center)
            Text("Try another search, or show the whole cabinet.")
                .font(.body)
                .foregroundStyle(Color.cuveeMuted)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            Button(action: resetFilters) {
                Text("Show all memories")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Color.cuveeInk)
                    .frame(minHeight: 44)
                    .frame(maxWidth: 280)
                    .liquidGlassSurface()
            }
            .buttonStyle(.plain)
            Spacer(minLength: 24)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var memoryList: some View {
        LazyVStack(spacing: 0) {
            ForEach(displayed) { bottle in
                Button {
                    openBottleID = bottle.id
                } label: {
                    MemoryListRow(bottle: bottle)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(bottle.cabinetAccessibilityLabel)
                        .accessibilityHint("Shows the bottle card")
                }
                .buttonStyle(CabinetPressButtonStyle())
            }
        }
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
        .padding(.bottom, 24)
    }

    private func applyPreviewIfRequested() {
        guard !didApplyPreview else { return }
        didApplyPreview = true
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-previewRetainCabinet") {
            query = "Quiet"
            sort = .newest
            searchPresented = true
        }
        if arguments.contains("-previewWine") {
            presentPreviewWineSheet()
            return
        }
        if arguments.contains("-previewCamera") {
            openCapture()
        }
        guard arguments.contains("-previewCard"),
              openBottleID == nil,
              let first = store.memories.first else { return }
        openBottleID = first.id
        #endif
    }

    private func resetFilters() {
        query = ""
        sort = .oldest
    }

    #if DEBUG
    /// Opens the wine sheet on a fresh photo so the lookup can be screenshotted.
    private func presentPreviewWineSheet() {
        let bottle = store.createDraft()
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: 32, height: 48), format: format).image { context in
            UIColor(red: 0.35, green: 0.12, blue: 0.16, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: 32, height: 48))
        }
        if let jpeg = ImageEncoding.jpeg(image) {
            try? store.storeOriginalPhoto(bottle.id, jpeg: jpeg)
        }
        draft = DraftBottle(id: bottle.id)
    }
    #endif

    /// Opens the camera directly. The album control lives on that screen.
    private func openCapture() {
        guard draft == nil, !showCamera else { return }
        let bottle = store.createDraft()
        cameraBottleID = bottle.id
        cameraKept = false
        showCamera = true
    }

    private func acceptCamera(_ image: UIImage) {
        guard let id = cameraBottleID else { return }
        if savePhoto(image, bottleID: id) {
            cameraKept = true
        }
    }

    private func cameraDismissed() {
        if cameraKept, let id = cameraBottleID {
            draft = DraftBottle(id: id)
        } else if let id = cameraBottleID {
            store.discardIfUnsaved(id)
        }
        cameraBottleID = nil
        cameraKept = false
    }

    private func savePhoto(_ image: UIImage, bottleID: UUID) -> Bool {
        guard let jpeg = ImageEncoding.jpeg(image) else {
            photoError = "That photo could not be read."
            return false
        }
        do {
            try store.storeOriginalPhoto(bottleID, jpeg: jpeg)
            return true
        } catch {
            photoError = "The photo could not be saved on this phone."
            return false
        }
    }
}

private struct PullOffsetKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

private struct MemoryListRow: View {
    let bottle: Bottle

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text(bottle.cabinetProducer)
                    .font(.cuveeSerif(.title3))
                    .foregroundStyle(Color.cuveeInk)
                    .fixedSize(horizontal: false, vertical: true)
                let vintage = bottle.identity.vintage.trimmed
                if !vintage.isEmpty {
                    Text(vintage)
                        .font(.body)
                        .foregroundStyle(Color.cuveeMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let score = bottle.cabinetScore {
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(score)")
                        .font(.cuveeSerif(.title2))
                        .foregroundStyle(Color.cuveeInk)
                    Text("out of 10")
                        .font(.body)
                        .foregroundStyle(Color.cuveeMuted)
                }
                .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .contentShape(Rectangle())
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(Color.cuveeInk.opacity(0.08))
                .frame(height: 1)
        }
    }
}

#Preview("Empty") {
    CabinetPreviewHost(bottles: [])
}

#Preview("One bottle") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(1))
}

#Preview("Full shelf") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(4))
}

#Preview("Five bottles") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(5))
}

#Preview("Eight bottles") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(8))
}

#Preview("Nine bottles") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(9))
}

#Preview("Forty-two bottles") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(42))
}

#Preview("Stored flat image") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(4), images: true)
}

#Preview("Missing names") {
    CabinetPreviewHost(bottles: [
        CabinetPreviewData.bottle(producer: "", vintage: "", score: nil, minutesAgo: 1, index: 1),
        CabinetPreviewData.bottle(producer: "   ", vintage: "2018", score: 0, minutesAgo: 2, index: 2),
        CabinetPreviewData.bottle(producer: "Quiet Farm", vintage: "", score: 7, minutesAgo: 3, index: 3)
    ])
}

#Preview("Accessibility text") {
    CabinetPreviewHost(bottles: CabinetPreviewData.samples(5))
        .environment(\.dynamicTypeSize, .accessibility2)
}

private struct CabinetPreviewHost: View {
    @State private var store: BottleStore

    init(bottles: [Bottle], images: Bool = false) {
        _store = State(
            initialValue: BottleStore(
                previewBottles: bottles,
                copyPlaceholderFlatImage: images
            )
        )
    }

    var body: some View {
        MemoriesView()
            .environment(store)
            .environment(\.bottleIdentifier, SampleBottleIdentifier())
            .preferredColorScheme(.light)
    }
}
