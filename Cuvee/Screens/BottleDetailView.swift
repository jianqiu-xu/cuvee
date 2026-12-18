import SwiftUI

/// Display-only grouping. A fallback title can already contain one of the details.
struct WineCardText {
    let title: String
    let producer: String
    let vintage: String
    let origin: String
    let grapes: String

    init(_ bottle: Bottle, editing: Bool = false) {
        let identity = bottle.identity
        title = bottle.displayName
        var seen = Set([(editing ? identity.wineName.trimmed : title).lowercased()])
        func detail(_ raw: String) -> String {
            let value = raw.trimmed
            return seen.insert(value.lowercased()).inserted ? value : ""
        }

        producer = detail(identity.producer)
        vintage = identity.vintage.trimmed
        origin = [detail(identity.region), detail(identity.appellation)]
            .filter { !$0.isEmpty }.joined(separator: " · ")
        grapes = detail(identity.grape)
    }
}

private extension Color {
    static func bottlePanel(for kind: WineKind?) -> Color {
        switch kind {
        case .red: Color(bottleHex: "E9DDD0")!
        case .white: Color(bottleHex: "DFE6D6")!
        case .rose: Color(bottleHex: "F0DCD4")!
        case .sparkling: Color(bottleHex: "EEE5CE")!
        case nil: .cuveeChip
        }
    }
}

/// One reading surface for every cabinet entry. Personal notes always stand
/// alone, including when the optional reference library has no matching text.
struct BottleDetailView: View {
    private var typography = WineTypography()
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @State private var editing = false
    @State private var photo = false
    @State private var remove = false
    @State private var failed = false
    let bottleID: UUID

    var body: some View {
        VStack(spacing: 0) {
            if let bottle = store.bottle(id: bottleID) {
                if editing {
                    RecordMemoryView(editing: bottle) { _ in editing = false }
                } else {
                    reading(bottle)
                }
            }
        }
        .foregroundStyle(Color.cuveeInk)
        .background(Color.cuveePaper.ignoresSafeArea())
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .preferredColorScheme(.light)
        .confirmationDialog("Delete this memory?", isPresented: $remove, titleVisibility: .visible) {
            Button("Delete memory", role: .destructive) {
                if store.delete(bottleID) { dismiss() } else {
                    _ = store.takeSaveError()
                    failed = true
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This deletes the memory and its photo from this device.") }
        .alert("Couldn’t delete the memory. Please try again.", isPresented: $failed) { Button("OK") {} }
        #if DEBUG
        .onAppear {
            if ProcessInfo.processInfo.arguments.contains("-previewCabinet") {
                editing = ProcessInfo.processInfo.arguments.contains("-previewEdit")
                photo = ProcessInfo.processInfo.arguments.contains("-previewPhoto")
                    && store.originalPhotoData(for: bottleID) != nil
            }
        }
        #endif
    }

    @ViewBuilder private func reading(_ bottle: Bottle) -> some View {
        toolbar(bottle)
        WineCardScroll { width in
            heading(bottle, width: width)
            if !bottle.memory.line.isEmpty {
                VStack(alignment: .leading, spacing: 9) {
                    SectionMark("The memory")
                    Text(bottle.memory.line)
                        .font(.memoryText(for: bottle.memory.line))
                        .tracking(0.15)
                        .lineSpacing(5)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(.leading, 16)
                .overlay(alignment: .leading) { Capsule().fill(Color.cuveeWine).frame(width: 3) }
            }
            let scene = [bottle.memory.place, bottle.memory.occasion].compactMap { $0 } + bottle.memory.tags
            if !scene.isEmpty {
                wordStrip(scene, color: .ochre, symbol: "mappin.and.ellipse")
            }
            if !bottle.impression.chipWords.isEmpty { sensoryNotes(bottle.impression) }
            if !bottle.identity.lessonSentence.isEmpty {
                knowledge(bottle)
            }
            if let image = store.originalImage(for: bottle) {
                CardPhotoButton(image: image) { photo = true }
            }
        }
        .fullScreenCover(isPresented: $photo) {
            if let image = store.originalImage(for: bottle) { PhotoViewer(image: image) }
        }
    }

    private func toolbar(_ bottle: Bottle) -> some View {
        HStack(spacing: 10) {
            Text(bottle.drinkingDate, format: .dateTime.day().month(.wide).year())
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.cuveeMuted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Menu {
                Button { editing = true } label: {
                    Label("Edit memory", systemImage: "pencil")
                }
                if store.originalImage(for: bottle) != nil {
                    Button { photo = true } label: { Label("View original photo", systemImage: "photo") }
                }
                Divider()
                Button(role: .destructive) { remove = true } label: {
                    Label("Delete memory", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis").font(.headline).frame(width: 44, height: 44)
                    .floatingGlass(Circle())
            }
            .menuOrder(.fixed)
            .accessibilityLabel("More options")
            .accessibilityIdentifier("memoryOptions")
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44)
                    .floatingGlass(Circle(), interactive: true)
            }
            .accessibilityLabel("Close")
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 22)
        .padding(.top, 17)
        .padding(.bottom, 8)
    }

    private func heading(_ bottle: Bottle, width: CGFloat) -> some View {
        let wine = WineCardText(bottle)
        return WineCardHeading(bottle: bottle, width: width) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 5) {
                    ViewThatFits(in: .horizontal) {
                        Text(wine.title).font(typography.title(wine.title))
                        Text(wine.title).font(typography.title(wine.title, compact: true))
                    }
                    .padding(.trailing, 4)
                    .accessibilityAddTraits(.isHeader)
                    if !wine.producer.isEmpty {
                        Text(wine.producer)
                            .font(.wineProducer)
                    }
                }
                VStack(alignment: .leading, spacing: 6) {
                    if !wine.vintage.isEmpty {
                        Text(wine.vintage)
                            .font(typography.vintage)
                    }
                    if !wine.origin.isEmpty { Text(wine.origin) }
                    if !wine.grapes.isEmpty { Text(wine.grapes) }
                }
                .font(.wineInfo)
                .foregroundStyle(Color.cuveeMuted)
                if let score = bottle.cabinetScore {
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(score)")
                            .font(typography.score)
                        Text("/ 10").font(.supportingText)
                    }
                    .foregroundStyle(Color.cuveeWine)
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private func sensoryNotes(_ impression: ImpressionBlock) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Divider()
            SectionMark("In the glass", color: .sage)
            let words = [impression.color].compactMap { $0 } + impression.aromas
            if !words.isEmpty { wordStrip(words, color: .sage, symbol: "leaf") }
            scale("Body", impression.body, TastingWords.bodies, .cuveeWine)
            scale("Sweetness", impression.sweetness, TastingWords.sweetnesses, .ochre)
            scale("Finish", impression.finish, TastingWords.finishes, .sage)
        }
    }

    private func wordStrip(_ words: [String], color: Color, symbol: String) -> some View {
        WrappingHStack(spacing: 7, lineSpacing: 7) {
            ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                HStack(spacing: 6) {
                    if index == 0 { Image(systemName: symbol).font(.caption2.bold()) }
                    Text(LocalizedStringKey(word))
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(color)
                .padding(.horizontal, 11).padding(.vertical, 6)
                .background(color.opacity(0.09), in: Capsule())
            }
        }
    }

    @ViewBuilder private func scale(_ title: LocalizedStringKey, _ value: String?,
                                    _ choices: [String], _ tint: Color) -> some View {
        if let value {
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading))
                : AnyLayout(HStackLayout(spacing: 10))
            layout {
                Text(title).font(.subheadline.weight(.medium)).frame(minWidth: 85, alignment: .leading)
                if let index = choices.firstIndex(of: value) {
                    HStack(spacing: 4) {
                        ForEach(choices.indices, id: \.self) { i in
                            Capsule().fill(i <= index ? tint : tint.opacity(0.14)).frame(height: 8)
                        }
                    }
                    .frame(minWidth: 44)
                    .accessibilityHidden(true)
                }
                Text(LocalizedStringKey(value)).font(.wineInfo).foregroundStyle(Color.cuveeMuted)
                    .frame(minWidth: 78, alignment: type.isAccessibilitySize ? .leading : .trailing)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private func knowledge(_ bottle: Bottle) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Divider()
            DisclosureGroup {
                VStack(alignment: .leading, spacing: 10) {
                    Text([bottle.identity.region, bottle.identity.grape].filter { !$0.isEmpty }.joined(separator: "  ×  "))
                        .font(.wineProducer)
                    Text(NSLocalizedString(bottle.identity.lessonSentence, comment: "Region and grape")).font(.supportingText).lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color.ochre.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                .padding(.top, 10)
            } label: {
                Label("Region & grape", systemImage: "book").font(.compactAction)
            }
        }
    }
}

// Both modes measure the bottle and text against the same sheet width.
struct WineCardScroll<Content: View>: View {
    @ViewBuilder let content: (CGFloat) -> Content

    var body: some View {
        GeometryReader { bounds in
            let width = max(0, min(510, bounds.size.width - 44))
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    content(width)
                }
                .frame(width: width, alignment: .leading)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}

struct WineCardHeading<Content: View>: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dynamicTypeSize) private var type
    let bottle: Bottle
    let width: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 18))
        return layout {
            bottlePanel(bottle, width: type.isAccessibilitySize ? min(width, 125) : width / 3)
                .frame(maxWidth: type.isAccessibilitySize ? .infinity : nil)
            content()
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.bottom, 8)
    }

    private func bottlePanel(_ bottle: Bottle, width: CGFloat) -> some View {
        let height = min(280, max(230, width * 2.25))
        let bottleHeight = height - 26
        return ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color.cuveeInk.opacity(0.14))
                .frame(width: bottleHeight * 0.30, height: 8)
                .offset(y: 2)
            BottleArtworkView(visual: store.visual(for: bottle), pose: .standing)
                .frame(height: bottleHeight)
        }
        .frame(width: width, height: height)
        .background(Color.bottlePanel(for: bottle.identity.wineType),
                    in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityHidden(true)
    }
}

struct CardPhotoButton: View {
    let image: UIImage
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack {
                Image(uiImage: image).resizable().scaledToFill()
                    .frame(width: 38, height: 38).clipShape(RoundedRectangle(cornerRadius: 9))
                Text("View photo").font(.compactAction)
                Image(systemName: "arrow.up.left.and.arrow.down.right").font(.caption2)
            }
            .foregroundStyle(Color.cuveeWine)
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("View original photo")
    }
}
