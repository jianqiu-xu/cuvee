import SwiftUI

struct MemoriesView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var type
    @FocusState private var searching: Bool
    @State private var query = ""
    @State private var sort = CabinetSort.oldest
    @State private var card: Bottle?
    @State private var recording = false
    @State private var savedID: UUID?
    @State private var highlight: UUID?
    @State private var previewed = false

    var body: some View {
        let results = MemoryCabinet.displayed(memories: store.memories, query: query, sort: sort)
        GeometryReader { geo in
            let width = min(geo.size.width, 650)
            VStack(spacing: 0) {
                searchBar
                ScrollViewReader { scroll in
                    ScrollView {
                        if results.isEmpty && !store.memories.isEmpty {
                            VStack(spacing: 20) {
                                Text("No matching memories")
                                    .font(.cuveeSerif(.title2))
                                Button("Show all memories") {
                                    query = ""
                                    searching = false
                                }
                                .buttonStyle(.borderedProminent)
                            }
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .padding(.top, 70)
                            .padding(.horizontal)
                        } else {
                            WineCabinetView(bottles: results, width: width, viewport: geo.size.height,
                                            highlight: highlight) { id in
                                searching = false
                                card = store.bottle(id: id)
                            }
                            .padding(.bottom, 114)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.23), value: results.map(\.id))
                        }
                    }
                    .scrollDismissesKeyboard(.interactively)
                    .scrollDisabled(!type.isAccessibilitySize && results.count <= Int(max(0, geo.size.height - 167)
                        / max(1, width * CabinetGeometry.height / CabinetGeometry.width)) * CabinetGeometry.columns)
                    .scrollBounceBehavior(.basedOnSize)
                    .onChange(of: query) { _, _ in scrollToStart(scroll, results) }
                    .onChange(of: sort) { _, _ in scrollToStart(scroll, results) }
                    .task(id: highlight) {
                        guard let highlight, let index = results.firstIndex(where: { $0.id == highlight }) else { return }
                        try? await Task.sleep(for: .milliseconds(120))
                        guard !Task.isCancelled else { return }
                        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.32)) {
                            if type.isAccessibilitySize {
                                scroll.scrollTo(highlight, anchor: .center)
                            } else {
                                scroll.scrollTo(index / CabinetGeometry.columns, anchor: .center)
                            }
                        }
                        try? await Task.sleep(for: .milliseconds(1150))
                        if !Task.isCancelled { withAnimation { self.highlight = nil } }
                    }
                    .ignoresSafeArea(.container, edges: .bottom)
                }
            }
            .frame(width: width)
            .overlay(alignment: .bottomTrailing) {
                if !searching { recordButton }
            }
            .frame(maxWidth: .infinity)
        }
        .background(Color.cellar.ignoresSafeArea())
        .preferredColorScheme(.dark)
        .sheet(isPresented: $recording, onDismiss: showSavedMemory) {
            RecordMemoryView { savedID = $0 }
        }
        .sheet(item: $card) { selected in
            BottleDetailView(bottleID: selected.id)
                .presentationDetents(detents(for: selected))
        }
        .alert("Cuvee", isPresented: Binding(
            get: { store.saveError != nil && card == nil && !recording },
            set: { if !$0 { store.saveError = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: { Text(store.saveError ?? "") }
        .onAppear(perform: applyPreview)
    }

    private func detents(for selected: Bottle) -> Set<PresentationDetent> {
        let current = store.bottle(id: selected.id) ?? selected
        guard !type.isAccessibilitySize, current.impression.chipWords.isEmpty,
              current.memory.line.isEmpty, current.memory.tags.isEmpty else { return [.large] }
        return [.height(current.identity.lessonSentence.isEmpty ? 406 : 480), .large]
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 0) {
                Menu {
                    Picker("Sort memories", selection: $sort) {
                        ForEach(CabinetSort.allCases) { s in
                            Text(LocalizedStringKey(s.title)).tag(s)
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.arrow.down")
                        .font(.system(size: 16, weight: .medium))
                        .frame(width: 44, height: 46)
                }
                .accessibilityLabel("Sort memories")
                .accessibilityValue(Text(LocalizedStringKey(sort.title)))
                Rectangle().fill(.white.opacity(0.28)).frame(width: 1, height: 17).padding(.trailing, 11)
                TextField("", text: $query, prompt: Text("Search memories").foregroundColor(.white.opacity(0.85)))
                    .focused($searching)
                    .accessibilityLabel("Search memories")
                    .font(.body)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                    .onSubmit { searching = false }
                    .tint(.white)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").frame(width: 36, height: 44)
                    }.accessibilityLabel("Clear search")
                }
                Button { searching.toggle() } label: {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18, weight: .semibold))
                        .frame(width: 46, height: 46)
                }
                .accessibilityLabel("Search")
            }
            .buttonStyle(.plain)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .frame(minHeight: 48)
            .floatingGlass(Capsule())
            Button {} label: {
                Image(systemName: "person")
                    .font(.system(size: 19, weight: .medium))
                    .frame(width: 48, height: 48)
                    .floatingGlass(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profile")
            .disabled(true)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 16)
        .padding(.top, 5)
        .padding(.bottom, 15)
    }

    private var recordButton: some View {
        let empty = store.memories.isEmpty
        return HStack(spacing: 12) {
            if empty {
                Button { recording = true } label: {
                    HStack(spacing: 10) {
                        Text("Keep your first memory")
                            .font(.subheadline.weight(.medium))
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Image(systemName: "arrow.right").font(.body)
                    }
                    .padding(.horizontal, 17)
                    .padding(.vertical, 13)
                    .foregroundStyle(Color.cuveeInk)
                    .background(Color.cuveePaper, in: RoundedRectangle(cornerRadius: 20))
                }
                .accessibilityHidden(true)
            }
            Button { recording = true } label: {
                VStack(spacing: 4) {
                    CorkscrewGlyph()
                        .stroke(.white, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                        .frame(width: 28, height: 28)
                    Text("Record")
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .foregroundStyle(.white)
                .frame(width: type.isAccessibilitySize ? 100 : 80, height: type.isAccessibilitySize ? 100 : 80)
                .contentShape(Circle())
                .floatingGlass(Circle(), tint: .cuveeWine, interactive: true)
            }
            .accessibilityIdentifier("recordMemory")
            .accessibilityHint("Photograph a bottle, choose a photo or write a memory")
        }
        .buttonStyle(.plain)
        .shadow(color: .black.opacity(0.25), radius: 12, y: 5)
        .padding(.horizontal, 20)
        .padding(.bottom, 14)
    }

    private func scrollToStart(_ scroll: ScrollViewProxy, _ results: [Bottle]) {
        if type.isAccessibilitySize, let first = results.first {
            scroll.scrollTo(first.id, anchor: .top)
        } else { scroll.scrollTo(0, anchor: .top) }
    }

    private func showSavedMemory() {
        guard let id = savedID else { return }
        if !query.trimmed.isEmpty, !MemoryCabinet.displayed(
            memories: store.memories, query: query, sort: sort
        ).contains(where: { $0.id == id }) { query = "" }
        highlight = id
        savedID = nil
    }

    private func applyPreview() {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        guard !previewed, arguments.contains("-previewCabinet") else { return }
        previewed = true
        if arguments.contains("-previewRecord") || arguments.contains("-previewWine") {
            recording = true
        } else if arguments.contains("-previewCard") {
            card = store.memories.first
        } else if arguments.contains("-previewSearch") { query = "Quiet" }
        #endif
    }
}
