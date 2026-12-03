import PhotosUI
import SwiftUI
import UIKit

struct CaptureView: View {
    @Environment(BottleStore.self) private var store

    let bottleID: UUID
    var onContinue: () -> Void
    var onClose: () -> Void

    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var errorMessage: String?

    private var cameraAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    private var bottle: Bottle? {
        store.bottle(id: bottleID)
    }

    private var hasPicture: Bool {
        bottle?.picture.flatImageFilename != nil
    }

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 12)
            frame
            Spacer(minLength: 12)
            Text(hasPicture
                 ? "The photo stays on this phone. This flat bottle is what the app shows."
                 : "Photograph the whole bottle, or choose one from your album.")
                .font(.subheadline)
                .foregroundStyle(Color.cuveeMuted)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
                .padding(.bottom, 20)

            HStack(spacing: 12) {
                if cameraAvailable {
                    Button {
                        showCamera = true
                    } label: {
                        SecondaryLabel(title: "Camera")
                    }
                    .buttonStyle(.plain)
                }
                PhotosPicker(selection: $pickerItem, matching: .images) {
                    SecondaryLabel(title: "Album")
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)

            if hasPicture {
                PrimaryButton(title: "Continue", action: onContinue)
                    .padding(20)
            } else {
                Color.clear.frame(height: 20)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .journalScreen()
        .navigationTitle("Capture")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: onClose)
                    .liquidGlassButton()
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(isPresented: $showCamera) { image in
                save(image)
            }
            .ignoresSafeArea()
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadAlbum(item) }
        }
        .alert(
            errorMessage ?? "Could not use that photo",
            isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
    }

    @ViewBuilder
    private var frame: some View {
        if hasPicture {
            FlatBottleView(
                filename: bottle?.picture.flatImageFilename,
                data: bottle.flatMap { store.flatImageData(for: $0) }
            )
            .frame(height: 380)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .stroke(Color.cuveeInk.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [6, 6]))
                    .frame(width: 220, height: 400)
                Text("The whole bottle")
                    .font(.subheadline)
                    .foregroundStyle(Color.cuveeMuted)
            }
        }
    }

    private func loadAlbum(_ item: PhotosPickerItem) async {
        defer { pickerItem = nil }
        do {
            guard let data = try await item.loadTransferable(type: Data.self),
                  let image = UIImage(data: data) else {
                errorMessage = "That photo could not be read."
                return
            }
            save(image)
        } catch {
            errorMessage = "That photo could not be read."
        }
    }

    private func save(_ image: UIImage) {
        guard let jpeg = ImageEncoding.jpeg(image) else {
            errorMessage = "That photo could not be read."
            return
        }
        do {
            try store.storeOriginalPhoto(bottleID, jpeg: jpeg)
        } catch {
            errorMessage = "The photo could not be saved on this phone."
        }
    }
}
