import AVFoundation
import PhotosUI
import SwiftUI

struct RecordMemoryView: View {
    private var typography = WineTypography()
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @State private var draft: MemoryDraft
    @State private var showDetails = false
    @State private var showPhoto = false
    @State private var showCamera = false
    @State private var showAlbum = false
    @State private var denied = false
    @State private var autofill = PhotoAutofill()
    @State private var height: PresentationDetent = .fraction(0.75)
    private let online: (any BottleIdentifying)?
    @State private var albumItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var newImage: UIImage?
    @State private var photoID = UUID()
    @State private var completed = false
    @State private var confirmDiscard = false
    @State private var problem: LocalizedStringKey?
    @State private var requestScan = false
    private let inline: Bool
    private let onFinish: (UUID?) -> Void

    init(editing bottle: Bottle? = nil, online: (any BottleIdentifying)? = nil,
         onFinish: @escaping (UUID?) -> Void) {
        _draft = State(initialValue: MemoryDraft(editing: bottle))
        inline = bottle != nil
        self.onFinish = onFinish
        #if DEBUG
        self.online = online ?? (OpenAICredential.value() == nil ? nil : OpenAIWineLookup())
        #else
        self.online = online
        #endif
    }

    private var image: UIImage? { newImage ?? store.originalImage(for: draft.initial) }

    private var canSave: Bool { draft.canSave && !loadingPhoto && !completed }

    var body: some View {
        Group {
            if inline { editingCard } else { newRecord }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                }
            }
        }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.light)
        .foregroundStyle(Color.cuveeInk)
        .background(DismissGuard(needsConfirmation: inline || draft.changed, requestDiscard: cancel))
        .alert("Discard your changes?", isPresented: $confirmDiscard) {
            Button("Discard changes", role: .destructive) { finish() }
            Button("Keep editing", role: .cancel) {}
        }
        .alert("Cuvee", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { if let problem { Text(problem) } }
        .fullScreenCover(isPresented: $showPhoto) {
            if let image { PhotoViewer(image: image) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            LabelCamera(onPhoto: accept) { item in
                showCamera = false
                albumItem = item
            }
        }
        .photosPicker(isPresented: $showAlbum, selection: $albumItem, matching: .images)
        .alert("Camera access is off. Choose a photo, or enable camera access in Settings.", isPresented: $denied) {
            Button("Album") { showAlbum = true }
            Button("Cancel", role: .cancel) {}
        }
        .task(id: albumItem) {
            guard let item = albumItem else { return }
            loadingPhoto = true
            defer { if !Task.isCancelled { loadingPhoto = false; albumItem = nil } }
            let bytes = try? await item.loadTransferable(type: Data.self)
            guard !Task.isCancelled else { return }
            accept(bytes.flatMap { UIImage(data: $0) })
        }
    }

    private var newRecord: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    wine
                    suggestions
                    ScorePicker(score: $draft.bottle.impression.score)
                    memory
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 24)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Color.cuveePaper.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PrimaryButton(title: "Save memory",
                              isEnabled: canSave, action: save)
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.cuveePaper.opacity(0.96))
            }
            .navigationTitle(Text("New memory"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { cancel() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    cameraButton
                }
            }
        }
        .presentationDetents([.fraction(0.75), .large], selection: $height)
        .onAppear { if type.isAccessibilitySize { height = .large } }
    }

    private var editingCard: some View {
        VStack(spacing: 0) {
            editToolbar
            WineCardScroll { width in
                if type >= .xxLarge { datePicker }
                WineCardHeading(bottle: draft.bottle, width: width) {
                    VStack(alignment: .leading, spacing: 8) {
                        wineName
                        Divider()
                        detailsButton
                        ScorePicker(score: $draft.bottle.impression.score, compact: true)
                    }
                }
                suggestions
                memory
                    .padding(.leading, 16)
                    .overlay(alignment: .leading) { Capsule().fill(Color.cuveeWine).frame(width: 3) }
                Divider()
                DisclosureGroup {
                    TastingFields(impression: $draft.bottle.impression, memory: $draft.bottle.memory)
                } label: {
                    Label("Detailed tasting", systemImage: "slider.horizontal.3")
                        .font(.primaryAction)
                }
                if let image {
                    CardPhotoButton(image: image) { showPhoto = true }
                }
            }
        }
    }

    private var editToolbar: some View {
        HStack(spacing: 10) {
            if type < .xxLarge { datePicker }
            Spacer(minLength: 0)
            cameraButton
                .floatingGlass(Circle(), interactive: true)
            Button(action: cancel) {
                Image(systemName: "xmark").frame(width: 44, height: 44)
                    .floatingGlass(Circle(), interactive: true)
            }
            .accessibilityLabel("Cancel")
            Button(action: save) {
                Image(systemName: "checkmark").frame(width: 44, height: 44)
                    .foregroundStyle(.white)
                    .background(Color.cuveeWine, in: Circle())
            }
            .accessibilityLabel("Save changes")
            .disabled(!canSave)
            .opacity(canSave ? 1 : 0.4)
        }
        .font(.headline)
        .buttonStyle(.plain)
        .padding(.horizontal, 22)
        .padding(.top, 17)
        .padding(.bottom, 8)
    }

    private var cameraButton: some View {
        Button(action: openCamera) {
            Image(systemName: "camera")
                .frame(width: inline ? 44 : nil, height: inline ? 44 : nil)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Take or choose a photo")
        .accessibilityIdentifier("recordCamera")
        .disabled(loadingPhoto)
    }

    @ViewBuilder private var suggestions: some View {
        if loadingPhoto { ProgressView() }
        if let data = draft.replacement ?? (requestScan ? store.originalPhotoData(for: draft.bottle.id) : nil) {
            let scan = photoID
            LabelSuggestions(data: data, online: online) { fields in
                guard scan == photoID, !completed else { return }
                autofill.fill(fields, into: &draft.bottle.identity)
                withAnimation {
                    showDetails = true
                    if !inline { height = .large }
                }
            }
            .id(scan)
        }
        if showDetails { fields }
    }

    private var wineName: some View {
        TextField("Wine name or nickname", text: $draft.bottle.identity.wineName,
                  prompt: Text("Wine name or nickname").font(.wineInfo).foregroundColor(.cuveeMuted), axis: .vertical)
            .accessibilityIdentifier("wineName")
            .font(typography.title(draft.bottle.identity.wineName, compact: !inline))
            .autocorrectionDisabled()
            .lineLimit(1...4)
    }

    private var datePicker: some View {
        DatePicker("Tasted on", selection: Binding(
            get: { draft.bottle.drinkingDate },
            set: { draft.bottle.tastedAt = $0 }
        ), displayedComponents: .date)
        .labelsHidden()
        .accessibilityLabel("Tasted on")
        .fixedSize()
    }

    private var detailsButton: some View {
        Button {
            showDetails.toggle()
            if showDetails && !inline { height = .large }
        } label: {
            HStack {
                if inline {
                    inlineDetails
                } else {
                    let identity = draft.bottle.identity
                    let summary = [identity.producer, identity.vintage, identity.region, identity.grape]
                        .filter { !$0.isEmpty }.joined(separator: " · ")
                    if summary.isEmpty || showDetails { Text("Wine details") }
                    else { Text(summary).lineLimit(2).multilineTextAlignment(.leading) }
                }
                Spacer(minLength: 0)
                Image(systemName: showDetails ? "chevron.up" : "chevron.down").font(.caption.bold())
            }
            .font(.compactAction)
            .foregroundStyle(Color.cuveeMuted)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("wineDetails")
    }

    @ViewBuilder private var inlineDetails: some View {
        let wine = WineCardText(draft.bottle, editing: true)
        if [wine.producer, wine.vintage, wine.origin, wine.grapes].allSatisfy(\.isEmpty) {
            Text("Wine details")
        } else {
            VStack(alignment: .leading, spacing: 4) {
                if !wine.producer.isEmpty { Text(wine.producer).font(.wineProducer).foregroundStyle(Color.cuveeInk) }
                if !wine.vintage.isEmpty { Text(wine.vintage).font(typography.vintage) }
                if !wine.origin.isEmpty { Text(wine.origin) }
                if !wine.grapes.isEmpty { Text(wine.grapes) }
            }
            .lineLimit(2)
            .multilineTextAlignment(.leading)
            .font(.wineInfo)
        }
    }

    private var noteInput: some View {
        MemoryInput(text: $draft.bottle.memory.line, original: draft.initial.memory.line)
            .frame(height: type.isAccessibilitySize ? 168 : 76)
            .overlay(alignment: .topLeading) {
                if draft.bottle.memory.line.isEmpty {
                    Text("A taste, a place, a moment…")
                        .font(.memoryText(for: ""))
                        .foregroundStyle(Color.cuveeMuted)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
    }

    private var wine: some View {
        VStack(alignment: .leading, spacing: 14) {
            let layout = type.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
                : AnyLayout(HStackLayout(alignment: .center, spacing: 17))
            layout {
                if let image {
                    Button { showPhoto = true } label: {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: 88, height: 116).clipped()
                            .overlay(alignment: .bottomTrailing) {
                                Image(systemName: "arrow.up.left.and.arrow.down.right")
                                    .font(.caption.bold()).foregroundStyle(.white)
                                    .padding(7).background(.black.opacity(0.5), in: Circle()).padding(5)
                            }
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .accessibilityLabel("View original photo")
                    .buttonStyle(.plain)
                } else {
                    BottleArtworkView(visual: store.visual(for: draft.bottle), pose: .standing)
                        .frame(height: 106)
                        .frame(width: 88, height: 128)
                        .background(Color.cuveeChip, in: RoundedRectangle(cornerRadius: 18))
                        .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 8) {
                    SectionMark("The wine")
                    wineName
                    Divider()
                    datePicker
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            detailsButton
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 13) {
            if draft.replacement == nil && draft.hasPhoto && !requestScan {
                Button("Read label on this device") { requestScan = true }
            }
            JournalField(title: "Producer", text: $draft.bottle.identity.producer, valueFont: .wineProducer)
            let pair = type >= .xxLarge
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 13))
                : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
            pair {
                JournalField(title: "Vintage", text: $draft.bottle.identity.vintage,
                             capitalization: .never, keyboard: .numbersAndPunctuation, valueFont: typography.vintage)
                JournalField(title: "Grape", text: $draft.bottle.identity.grape)
            }
            pair {
                JournalField(title: "Region", text: $draft.bottle.identity.region)
                JournalField(title: "Appellation", text: $draft.bottle.identity.appellation)
            }
        }
    }

    private var memory: some View {
        let count = draft.bottle.memory.line.count
        return VStack(alignment: .leading, spacing: inline ? 9 : 12) {
            HStack {
                SectionMark("Your memory")
                Spacer()
                Text("\(count) / \(MemoryDraft.limit)")
                    .font(.supportingText.monospacedDigit())
                    .foregroundStyle(count >= MemoryDraft.limit ? Color.cuveeWine : Color.cuveeMuted)
            }
            if inline {
                noteInput
            } else {
                PaperRow { noteInput }
            }
            if count > MemoryDraft.limit && draft.bottle.memory.line != draft.initial.memory.line {
                Text("Shorten your edited memory to 140 characters to save.")
                    .font(.footnote).foregroundStyle(Color.cuveeWine)
            }
        }
    }

    private func cancel() {
        if draft.changed { confirmDiscard = true } else { finish() }
    }

    private func finish(savedID: UUID? = nil) {
        onFinish(savedID)
        if !inline { dismiss() }
    }

    private func save() {
        guard !completed, !loadingPhoto, draft.canSave else { return }
        do {
            try store.saveMemory(draft)
            completed = true
            finish(savedID: draft.bottle.id)
        } catch {
            problem = "Couldn’t save the memory. Your changes are still here. Please try again."
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            showAlbum = true
            return
        }
        Task { @MainActor in
            if await AVCaptureDevice.requestAccess(for: .video) {
                showCamera = true
            } else {
                denied = true
            }
        }
    }

    private func accept(_ photo: UIImage?) {
        guard let photo, let data = ImageEncoding.jpeg(photo), let preview = UIImage(data: data) else {
            problem = "Couldn’t read that photo. Try another image."
            return
        }
        autofill.reset(&draft.bottle.identity)
        newImage = preview
        draft.replacement = data
        photoID = UUID()
    }
}
