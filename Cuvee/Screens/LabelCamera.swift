import PhotosUI
import SwiftUI

/// Keep capture and focus in the system picker. Lay out the entire control row
/// together so Album and the shutter stay aligned across devices and rotations.
struct LabelCamera: View {
    let onPhoto: (UIImage?) -> Void
    let onAlbum: (PhotosPickerItem) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var picker = UIImagePickerController()
    @State private var selection: PhotosPickerItem?
    @State private var captured: UIImage?
    @State private var device: UIImagePickerController.CameraDevice = .rear
    @State private var flash: UIImagePickerController.CameraFlashMode = .auto

    var body: some View {
        ZStack {
            CameraCapture(picker: picker, device: device, flash: flash) { image in
                guard let image else {
                    onPhoto(nil)
                    dismiss()
                    return
                }
                captured = image
            } onCancel: {
                dismiss()
            }
            .ignoresSafeArea()

            if let captured {
                VStack {
                    Image(uiImage: captured)
                        .resizable().scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    HStack {
                        Button("Retake") { self.captured = nil }
                        Spacer()
                        Button("Use photo") {
                            onPhoto(captured)
                            dismiss()
                        }
                        .fontWeight(.semibold)
                    }
                    .frame(minHeight: 60)
                    .padding(.horizontal, 24)
                }
                .background(Color.black.ignoresSafeArea())
            } else {
                VStack {
                    HStack {
                        Button { dismiss() } label: {
                            Image(systemName: "xmark")
                                .frame(width: 44, height: 44)
                                .background(.black.opacity(0.55), in: Circle())
                        }
                        .accessibilityLabel("Cancel")
                        Spacer()
                        if UIImagePickerController.isFlashAvailable(for: device) {
                            Button {
                                flash = flash == .auto ? .off : (flash == .off ? .on : .auto)
                            } label: {
                                Image(systemName: flash == .auto ? "bolt.badge.a" : flash == .off ? "bolt.slash" : "bolt.fill")
                                    .frame(width: 44, height: 44)
                                    .background(.black.opacity(0.55), in: Circle())
                            }
                            .accessibilityLabel(flash == .auto ? Text("Flash automatic") :
                                                flash == .off ? Text("Flash off") : Text("Flash on"))
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    Spacer()
                    controls
                }
            }
        }
        .background(.black)
        .preferredColorScheme(.dark)
        .foregroundStyle(.white)
        .buttonStyle(.plain)
        .onChange(of: selection) { _, item in
            if let item { onAlbum(item) }
        }
    }

    private var controls: some View {
        HStack(spacing: 0) {
            PhotosPicker(selection: $selection, matching: .images) {
                Image(systemName: "photo.on.rectangle")
                    .font(.system(size: 21, weight: .medium))
                    .frame(width: 48, height: 48)
                    .floatingGlass(RoundedRectangle(cornerRadius: 13), interactive: true)
            }
            .accessibilityLabel("Album")
            .frame(maxWidth: .infinity)

            Button { picker.takePicture() } label: {
                Circle().fill(.white).padding(6)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 3))
                    .frame(width: 76, height: 76)
            }
            .accessibilityLabel("Take photo")

            Color.clear.frame(width: 48, height: 48)
                .overlay {
                    if UIImagePickerController.isCameraDeviceAvailable(.front)
                        && UIImagePickerController.isCameraDeviceAvailable(.rear) {
                        Button {
                            device = device == .rear ? .front : .rear
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera")
                                .font(.system(size: 22, weight: .medium))
                                .frame(width: 48, height: 48)
                                .floatingGlass(Circle(), interactive: true)
                        }
                        .accessibilityLabel("Switch camera")
                    }
                }
                .frame(maxWidth: .infinity)
        }
        .frame(maxWidth: 440)
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
        .background(.black.opacity(0.8), ignoresSafeAreaEdges: .bottom)
    }
}

private struct CameraCapture: UIViewControllerRepresentable {
    let picker: UIImagePickerController
    let device: UIImagePickerController.CameraDevice
    let flash: UIImagePickerController.CameraFlashMode
    let onPhoto: (UIImage?) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Delegate { Delegate(onPhoto: onPhoto, onCancel: onCancel) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        picker.sourceType = .camera
        picker.showsCameraControls = false
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ picker: UIImagePickerController, context: Context) {
        if picker.cameraDevice != device && UIImagePickerController.isCameraDeviceAvailable(device) {
            picker.cameraDevice = device
        }
        if UIImagePickerController.isFlashAvailable(for: device), picker.cameraFlashMode != flash {
            picker.cameraFlashMode = flash
        }
    }

    final class Delegate: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onPhoto: (UIImage?) -> Void
        let onCancel: () -> Void

        init(onPhoto: @escaping (UIImage?) -> Void, onCancel: @escaping () -> Void) {
            self.onPhoto = onPhoto
            self.onCancel = onCancel
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onCancel() }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onPhoto(info[.originalImage] as? UIImage)
        }
    }
}
