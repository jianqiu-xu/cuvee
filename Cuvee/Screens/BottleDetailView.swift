import SwiftUI

/// One reading surface for every cabinet entry. Personal notes always stand
/// alone, including when the optional reference library has no matching text.
struct BottleDetailView: View {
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
                toolbar(bottle)
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        heading(bottle)
                        if !bottle.memory.line.isEmpty {
                            VStack(alignment: .leading, spacing: 9) {
                                SectionMark("The memory")
                                Text(bottle.memory.line)
                                    .font(.cuveeSerif(.title3))
                                    .lineSpacing(4)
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
                    }
                    .frame(maxWidth: 510, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                }
                PrimaryButton(title: "Edit memory") { editing = true }
                    .frame(maxWidth: 510)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 10)
                    .background(Color.cuveePaper)
                .sheet(isPresented: $editing) { RecordMemoryView(editing: bottle) }
                .fullScreenCover(isPresented: $photo) {
                    if let image = store.originalImage(for: bottle) { PhotoViewer(image: image) }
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

    private func toolbar(_ bottle: Bottle) -> some View {
        HStack(spacing: 10) {
            Text(bottle.drinkingDate, format: .dateTime.day().month(.wide).year())
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.cuveeMuted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer()
            Menu {
                if store.originalImage(for: bottle) != nil {
                    Button { photo = true } label: { Label("View original photo", systemImage: "photo") }
                }
                Button(role: .destructive) { remove = true } label: {
                    Label("Delete memory", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis").font(.headline).frame(width: 44, height: 44)
                    .floatingGlass(Circle())
            }
            .accessibilityLabel("More options")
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

    private func heading(_ bottle: Bottle) -> some View {
        let identity = bottle.identity
        let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 18))
            : AnyLayout(HStackLayout(alignment: .center, spacing: 18))
        return layout {
            ZStack {
                RoundedRectangle(cornerRadius: 45).fill(Color.cuveeChip)
                Ellipse().fill(Color.cuveeInk.opacity(0.15)).frame(width: 53, height: 7).offset(y: 90)
                BottleArtworkView(visual: store.visual(for: bottle), pose: .standing)
                    .frame(height: 182).accessibilityHidden(true)
            }
            .frame(width: 90, height: 214)
            .frame(maxWidth: type.isAccessibilitySize ? .infinity : nil)
            VStack(alignment: .leading, spacing: 10) {
                if !identity.vintage.isEmpty { Text(identity.vintage).font(.headline).foregroundStyle(Color.cuveeWine) }
                Text(bottle.displayName)
                    .font(.cuveeSerif(.title).bold())
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                let details = [identity.producer, identity.appellation, identity.region, identity.grape]
                    .filter { !$0.isEmpty && $0 != bottle.displayName }
                if !details.isEmpty {
                    Text(details.joined(separator: " · ")).font(.subheadline)
                        .foregroundStyle(Color.cuveeMuted).fixedSize(horizontal: false, vertical: true)
                }
                if let score = bottle.cabinetScore {
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text("\(score)").font(.title.bold())
                        Text("/ 10").font(.subheadline.weight(.semibold))
                    }
                    .foregroundStyle(Color.cuveeWine)
                    .accessibilityElement(children: .combine)
                }
                if let image = store.originalImage(for: bottle) {
                    Button { photo = true } label: {
                        HStack {
                            Image(uiImage: image).resizable().scaledToFill()
                                .frame(width: 38, height: 38).clipShape(RoundedRectangle(cornerRadius: 9))
                            Text("View photo").font(.subheadline.weight(.medium))
                            Image(systemName: "arrow.up.left.and.arrow.down.right").font(.caption2)
                        }
                        .foregroundStyle(Color.cuveeWine)
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("View original photo")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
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
                Text(LocalizedStringKey(value)).font(.subheadline).foregroundStyle(Color.cuveeMuted)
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
                        .font(.headline)
                    Text(NSLocalizedString(bottle.identity.lessonSentence, comment: "Region and grape")).font(.body).lineSpacing(3)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
                .background(Color.ochre.opacity(0.07), in: RoundedRectangle(cornerRadius: 16))
                .padding(.top, 10)
            } label: {
                Label("Region & grape", systemImage: "book").font(.subheadline.weight(.semibold))
            }
        }
    }
}
