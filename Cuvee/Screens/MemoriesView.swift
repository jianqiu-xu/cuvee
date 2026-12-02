import SwiftUI

struct DraftBottle: Identifiable {
    let id: UUID
}

struct MemoriesView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var draft: DraftBottle?
    @State private var query = ""
    @State private var ratedOnly = false
    @State private var sort: CabinetSort = .newest

    private var displayed: [Bottle] {
        MemoryCabinet.displayed(
            memories: store.memories,
            query: query,
            ratedOnly: ratedOnly,
            sort: sort
        )
    }

    private var controlsActive: Bool {
        MemoryCabinet.controlsAreActive(query: query, ratedOnly: ratedOnly, sort: sort)
    }

    private var filterToken: String {
        "\(query)|\(ratedOnly)|\(sort.rawValue)"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                controlBar
                content
            }
            .journalScreen()
            .navigationTitle("Memories")
            .navigationDestination(for: UUID.self) { id in
                BottleCardView(bottleID: id)
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: "Search saved memories"
            )
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: startDraft) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Photograph a bottle")
                }
            }
        }
        .fullScreenCover(item: $draft) { draft in
            CreateBottleFlow(bottleID: draft.id)
                .environment(store)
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
    }

    private var controlBar: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    countText
                    ratedButton(expands: true)
                    sortMenu(expands: true)
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .center, spacing: 12) {
                        countText
                        Spacer(minLength: 8)
                        ratedButton(expands: false)
                        sortMenu(expands: false)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        countText
                        ratedButton(expands: true)
                        sortMenu(expands: true)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)
    }

    private var countText: some View {
        Text(
            MemoryCabinet.countLabel(
                saved: store.memories.count,
                shown: displayed.count,
                controlsActive: controlsActive
            )
        )
        .font(.subheadline)
        .foregroundStyle(Color.cuveeMuted)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func ratedButton(expands: Bool) -> some View {
        Button {
            ratedOnly.toggle()
        } label: {
            Text("Rated only")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(ratedOnly ? Color.cuveePaper : Color.cuveeInk)
                .padding(.horizontal, 12)
                .frame(maxWidth: expands ? .infinity : nil, minHeight: 44, alignment: .center)
                .background(ratedOnly ? Color.cuveeOlive : Color.cuveeChip, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Rated only")
        .accessibilityValue(ratedOnly ? "On" : "Off")
        .accessibilityAddTraits(ratedOnly ? [.isButton, .isSelected] : .isButton)
    }

    private func sortMenu(expands: Bool) -> some View {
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
                .lineLimit(3)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: expands ? .infinity : nil, minHeight: 44, alignment: .leading)
        }
        .accessibilityLabel("Sort memories")
        .accessibilityValue(sort.title)
    }

    @ViewBuilder
    private var content: some View {
        if store.memories.isEmpty {
            emptyJournal
        } else if displayed.isEmpty {
            noMatches
        } else if dynamicTypeSize.isAccessibilitySize {
            memoryList
        } else {
            cabinet
        }
    }

    private var emptyJournal: some View {
        ScrollView {
            VStack(spacing: 22) {
                WineCabinetView(bottles: [], flatImageData: { _ in nil })
                Text("Photograph a bottle to keep a memory of it.")
                    .font(.body)
                    .foregroundStyle(Color.cuveeMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 320)
                PrimaryButton(title: "Photograph a bottle", action: startDraft)
                    .frame(maxWidth: 280)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 28)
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
                    .foregroundStyle(Color.cuveeWine)
                    .frame(minHeight: 44)
                    .frame(maxWidth: 280)
            }
            .buttonStyle(.plain)
            Spacer(minLength: 24)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var cabinet: some View {
        ScrollViewReader { proxy in
            ScrollView {
                WineCabinetView(
                    bottles: displayed,
                    flatImageData: { store.flatImageData(for: $0) }
                )
                .id("cabinet-top")
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: filterToken) { _, _ in
                proxy.scrollTo("cabinet-top", anchor: .top)
            }
        }
    }

    private var memoryList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    Color.clear.frame(height: 0).id("cabinet-top")
                    ForEach(displayed) { bottle in
                        NavigationLink(value: bottle.id) {
                            MemoryListRow(bottle: bottle)
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(bottle.cabinetAccessibilityLabel)
                        }
                        .buttonStyle(CabinetPressButtonStyle())
                    }
                }
                .frame(maxWidth: 720)
                .frame(maxWidth: .infinity)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: filterToken) { _, _ in
                proxy.scrollTo("cabinet-top", anchor: .top)
            }
        }
    }

    private func resetFilters() {
        query = ""
        ratedOnly = false
        sort = .newest
    }

    private func startDraft() {
        let bottle = store.createDraft()
        draft = DraftBottle(id: bottle.id)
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
