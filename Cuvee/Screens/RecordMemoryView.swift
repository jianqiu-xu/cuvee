import AVFoundation
import PhotosUI
import SwiftUI

struct RecordMemoryView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var type
    @State private var draft: MemoryDraft
    @State private var showDetails = false
    @State private var showPhoto = false
    @State private var showCamera = false
    @State private var albumItem: PhotosPickerItem?
    @State private var loadingPhoto = false
    @State private var newImage: UIImage?
    @State private var photoID = UUID()
    @State private var completed = false
    @State private var confirmDiscard = false
    @State private var problem: LocalizedStringKey?
    @State private var requestScan = false
    private let onSave: (UUID) -> Void

    init(editing bottle: Bottle? = nil, onSave: @escaping (UUID) -> Void = { _ in }) {
        _draft = State(initialValue: MemoryDraft(editing: bottle))
        self.onSave = onSave
    }

    private var image: UIImage? { newImage ?? store.originalImage(for: draft.initial) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 23) {
                    wine
                    if let data = draft.replacement ?? (requestScan ? store.originalPhotoData(for: draft.bottle.id) : nil) {
                        LabelSuggestions(data: data, identity: $draft.bottle.identity) { showDetails = true }
                            .id(photoID)
                    }
                    if showDetails { fields }
                    VStack(alignment: .leading, spacing: 12) {
                        SectionMark("Your score")
                        ScorePicker(score: $draft.bottle.impression.score)
                    }
                    memory
                    if !draft.isNew {
                        Divider()
                        DisclosureGroup {
                            TastingFields(impression: $draft.bottle.impression, memory: $draft.bottle.memory)
                        } label: {
                            Label("Detailed tasting", systemImage: "slider.horizontal.3")
                                .font(.headline)
                        }
                    }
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
                PrimaryButton(title: draft.isNew ? "Save memory" : "Save changes",
                              isEnabled: draft.canSave && !loadingPhoto && !completed, action: save)
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(Color.cuveePaper.opacity(0.96))
            }
            .navigationTitle(draft.isNew ? Text("New memory") : Text("Edit memory"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { cancel() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
        }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.light)
        .foregroundStyle(Color.cuveeInk)
        .background(DismissGuard(needsConfirmation: draft.changed) { confirmDiscard = true })
        .alert("Discard your changes?", isPresented: $confirmDiscard) {
            Button("Discard changes", role: .destructive) { dismiss() }
            Button("Keep editing", role: .cancel) {}
        }
        .alert("Cuvee", isPresented: Binding(get: { problem != nil }, set: { if !$0 { problem = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { if let problem { Text(problem) } }
        .fullScreenCover(isPresented: $showPhoto) {
            if let image { PhotoViewer(image: image) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraCapture { accept($0) }.ignoresSafeArea()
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
                    TextField("Wine name or nickname", text: $draft.bottle.identity.wineName,
                              prompt: Text("Wine name or nickname").foregroundColor(.cuveeMuted), axis: .vertical)
                        .accessibilityIdentifier("wineName")
                        .font(.cuveeSerif(.title3).weight(.semibold))
                        .autocorrectionDisabled()
                        .lineLimit(1...4)
                    Divider()
                    DatePicker("Tasted on", selection: Binding(
                        get: { draft.bottle.drinkingDate },
                        set: { draft.bottle.tastedAt = $0 }
                    ), displayedComponents: .date)
                    .labelsHidden()
                    .accessibilityLabel("Tasted on")
                    .fixedSize()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack(spacing: 12) {
                Button(action: openCamera) {
                    Label("Camera", systemImage: "camera").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
                PhotosPicker(selection: $albumItem, matching: .images) {
                    Label("Album", systemImage: "photo").frame(maxWidth: .infinity, minHeight: 44).contentShape(Rectangle())
                }
            }
            .font(.subheadline.weight(.semibold))
            .buttonStyle(.plain)
            .foregroundStyle(Color.cuveeWine)
            .disabled(loadingPhoto)
            .overlay { Divider().frame(width: 1, height: 18).background(Color.cuveeInk.opacity(0.12)) }
            .floatingGlass(Capsule())
            .overlay { if loadingPhoto { ProgressView() } }

            Button {
                showDetails.toggle()
            } label: {
                HStack {
                    let identity = draft.bottle.identity
                    let summary = [identity.producer, identity.vintage, identity.region, identity.grape]
                        .filter { !$0.isEmpty }.joined(separator: " · ")
                    if summary.isEmpty || showDetails { Text("Wine details") }
                    else { Text(summary).lineLimit(2).multilineTextAlignment(.leading) }
                    Spacer()
                    Image(systemName: showDetails ? "chevron.up" : "chevron.down").font(.caption.bold())
                }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.cuveeMuted)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private var fields: some View {
        VStack(alignment: .leading, spacing: 13) {
            if draft.replacement == nil && draft.hasPhoto && !requestScan {
                Button("Read label on this device") { requestScan = true }
            }
            JournalField(title: "Producer", text: $draft.bottle.identity.producer)
            JournalField(title: "Vintage", text: $draft.bottle.identity.vintage,
                         capitalization: .never, keyboard: .numbersAndPunctuation)
            JournalField(title: "Region", text: $draft.bottle.identity.region)
            JournalField(title: "Appellation", text: $draft.bottle.identity.appellation)
            JournalField(title: "Grape", text: $draft.bottle.identity.grape)
        }
    }

    private var memory: some View {
        let count = draft.bottle.memory.line.count
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                SectionMark("Your memory")
                Spacer()
                Text("\(count) / \(MemoryDraft.limit)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(count >= MemoryDraft.limit ? Color.cuveeWine : Color.cuveeMuted)
            }
            PaperRow {
                MemoryInput(text: $draft.bottle.memory.line, original: draft.initial.memory.line)
                    .frame(height: type.isAccessibilitySize ? 168 : 98)
                    .overlay(alignment: .topLeading) {
                        if draft.bottle.memory.line.isEmpty {
                            Text("A taste, a place, a moment…")
                                .font(.body)
                                .foregroundStyle(Color.cuveeMuted)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
            }
            if count > MemoryDraft.limit && draft.bottle.memory.line != draft.initial.memory.line {
                Text("Shorten your edited memory to 140 characters to save.")
                    .font(.footnote).foregroundStyle(Color.cuveeWine)
            }
        }
    }

    private func cancel() {
        if draft.changed { confirmDiscard = true } else { dismiss() }
    }

    private func save() {
        guard !completed, !loadingPhoto, draft.canSave else { return }
        do {
            try store.saveMemory(draft)
            completed = true
            onSave(draft.bottle.id)
            dismiss()
        } catch {
            problem = "Couldn’t save the memory. Your changes are still here. Please try again."
        }
    }

    private func openCamera() {
        guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
            problem = "Camera unavailable. Choose a photo from the album or write a memory."
            return
        }
        Task { @MainActor in
            if await AVCaptureDevice.requestAccess(for: .video) {
                showCamera = true
            } else {
                problem = "Camera access is off. Choose a photo, or enable camera access in Settings."
            }
        }
    }

    private func accept(_ photo: UIImage?) {
        guard let photo, let data = ImageEncoding.jpeg(photo), let preview = UIImage(data: data) else {
            problem = "Couldn’t read that photo. Try another image."
            return
        }
        newImage = preview
        draft.replacement = data
        photoID = UUID()
    }
}
