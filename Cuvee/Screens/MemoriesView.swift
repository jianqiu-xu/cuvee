import PhotosUI
import SwiftUI
import UIKit

struct DraftBottle: Identifiable {
    let id: UUID
}

struct MemoriesView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var searchFocused: Bool

    @State private var draft: DraftBottle?
    @State private var openBottleID: UUID?
    @State private var didApplyPreview = false
    @State private var query = ""
    @State private var sort: CabinetSort = .oldest
    @State private var searchPresented = false
    @State private var showAlbums = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var cameraBottleID: UUID?
    @State private var cameraKept = false
    @State private var photoError: String?
    @State private var previewMenu = false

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

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if searchPresented {
                    searchDrawer
                }
                scrollingContent
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: searchPresented)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .journalScreen(toolbar: false)
            .background(CabinetWood.back.ignoresSafeArea(edges: .bottom))
            .navigationBarTitleDisplayMode(.inline)
            .modifier(CabinetToolbar())
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    addMenu
                }
            }
            .accessibilityAction(named: "Search saved memories") {
                revealSearch()
            }
            .overlay {
                if let openBottleID {
                    BottleFloatingCard(bottleID: openBottleID) {
                        self.openBottleID = nil
                    }
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
                }
            }
            .overlay(alignment: .topTrailing) {
                if previewMenu {
                    previewAddMenu
                        .padding(.top, 4)
                        .padding(.trailing, 12)
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: openBottleID)
        }
        .sheet(item: $draft) { draft in
            CreateBottleFlow(bottleID: draft.id)
                .environment(store)
                .presentationDragIndicator(.visible)
        }
        .onAppear(perform: applyPreviewIfRequested)
        .fullScreenCover(isPresented: $showCamera, onDismiss: cameraDismissed) {
            CameraPicker(isPresented: $showCamera) { image in
                acceptCamera(image)
            }
            .ignoresSafeArea()
        }
        .photosPicker(isPresented: $showAlbums, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadAlbum(item) }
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

    private var addMenu: some View {
        Menu {
            addMenuItems
        } label: {
            Image(systemName: "plus")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.cuveeInk)
                .frame(width: 44, height: 44)
                .liquidGlassCircle()
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add a memory")
        .accessibilityHint(addHint)
    }

    private var addHint: String {
        cameraAvailable ? "Camera or Albums" : "Albums. Camera is unavailable."
    }

    @ViewBuilder
    private var addMenuItems: some View {
        Button {
            startCamera()
        } label: {
            Label("Camera", systemImage: "camera")
        }
        .disabled(!cameraAvailable)
        Button {
            showAlbums = true
        } label: {
            Label("Albums", systemImage: "photo.on.rectangle")
        }
    }

    private var scrollingContent: some View {
        GeometryReader { proxy in
            let height = proxy.size.height
            let isList = dynamicTypeSize.isAccessibilitySize && !displayed.isEmpty
            let canScroll = isList || WineCabinetView.needsScrolling(bottleCount: displayed.count, viewportHeight: height)
            ScrollViewReader { scrollProxy in
                ScrollView {
                    page(height: height)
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
                photographMenu
                    .accessibilityLabel("Photograph a bottle")
                    .accessibilityHint(addHint)
            }
            .frame(maxWidth: 320)
            .padding(20)
            .background(Color.cuveePaper.opacity(0.94), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 24)
            .padding(.bottom, 28)
        }
        .frame(height: height)
    }

    @ViewBuilder
    private var photographMenu: some View {
        if #available(iOS 26, *) {
            Menu {
                addMenuItems
            } label: {
                Text("Photograph a bottle")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.glassProminent)
            .tint(Color.cuveeWine)
        } else {
            Menu {
                addMenuItems
            } label: {
                Text("Photograph a bottle")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .modifier(ProminentGlassFallback())
            }
            .buttonStyle(.plain)
        }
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
        if arguments.contains("-previewMenu") {
            previewMenu = true
        }
        guard arguments.contains("-previewCard"),
              openBottleID == nil,
              let first = store.memories.first else { return }
        openBottleID = first.id
        #endif
    }

    /// The Camera / Albums actions, shown for a screenshot when the menu cannot be tapped.
    private var previewAddMenu: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                startCamera()
            } label: {
                Label("Camera", systemImage: "camera")
                    .foregroundStyle(cameraAvailable ? Color.cuveeInk : Color.cuveeMuted)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
            .disabled(!cameraAvailable)
            Button {
                showAlbums = true
            } label: {
                Label("Albums", systemImage: "photo.on.rectangle")
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }
        }
        .padding(.horizontal, 12)
        .frame(width: 220)
        .liquidGlassSurface(cornerRadius: 16)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Add a memory")
    }

    private func resetFilters() {
        query = ""
        sort = .oldest
    }

    private func startCamera() {
        guard cameraAvailable, draft == nil, !showCamera else { return }
        let bottle = store.createDraft()
        cameraBottleID = bottle.id
        cameraKept = false
        showCamera = true
    }

    private func acceptCamera(_ image: UIImage) {
        guard let id = cameraBottleID else { return }
        if savePhoto(image, bottleID: id) {
            cameraKept = true
        } else {
            store.discardIfUnsaved(id)
            cameraBottleID = nil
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

    private func loadAlbum(_ item: PhotosPickerItem) async {
        defer { pickerItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                photoError = "That photo could not be read."
                return
            }
            let bottle = store.createDraft()
            guard savePhoto(image, bottleID: bottle.id) else {
                store.discardIfUnsaved(bottle.id)
                return
            }
            draft = DraftBottle(id: bottle.id)
        } catch {
            photoError = "That photo could not be read."
        }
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
