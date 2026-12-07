import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

/// The capture screen opened by the corkscrew. A photo from the camera or the album
/// returns through the same callback, and Confirm is unchanged after that.
struct CabinetCameraScreen: View {
    @Binding var isPresented: Bool
    var onImage: (UIImage) -> Void
    var onUnreadable: () -> Void = {}

    @StateObject private var camera = CabinetCameraSession()
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            CabinetCameraPreview(session: camera.session)
                .ignoresSafeArea()
            if !camera.isRunning {
                Text("The camera is unavailable here. Choose a photo from the album.")
                    .font(.subheadline)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }
            VStack {
                HStack {
                    Button {
                        isPresented = false
                    } label: {
                        Image(systemName: "xmark")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Close camera")
                    Spacer()
                }
                .padding(.horizontal, 12)
                Spacer()
                HStack(alignment: .center, spacing: 28) {
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        VStack(spacing: 4) {
                            Image(systemName: "photo.on.rectangle")
                                .font(.title2)
                            Text("Album")
                                .font(.caption.weight(.semibold))
                        }
                        .foregroundStyle(.white)
                        .frame(width: 64, height: 64)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Choose a photo from the album")

                    Button {
                        camera.capture(onImage)
                    } label: {
                        Circle()
                            .strokeBorder(.white, lineWidth: 3)
                            .background(Circle().fill(.white.opacity(camera.isRunning ? 1 : 0.35)))
                            .frame(width: 68, height: 68)
                    }
                    .buttonStyle(.plain)
                    .disabled(!camera.isRunning)
                    .accessibilityLabel("Take photo")

                    Color.clear.frame(width: 64, height: 64)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
        .onAppear { camera.start() }
        .onDisappear { camera.stop() }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            Task { await loadAlbum(item) }
        }
    }

    private func loadAlbum(_ item: PhotosPickerItem) async {
        defer { pickerItem = nil }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data) else {
            onUnreadable()
            return
        }
        onImage(image)
    }
}

/// Solid burgundy circle and a white corkscrew, the same accent as the rest of Cuvee.
struct CorkscrewButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CorkscrewGlyph()
                .stroke(.white, style: StrokeStyle(lineWidth: 2.4, lineCap: .round, lineJoin: .round))
                .frame(width: 28, height: 28)
                .frame(width: 60, height: 60)
                .background(Color.cuveeWine, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Add a memory")
        .accessibilityHint("Opens the camera")
    }
}

struct CorkscrewGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + side * x, y: origin.y + side * y)
        }
        var path = Path()
        path.move(to: point(0.16, 0.14))
        path.addLine(to: point(0.84, 0.14))
        path.move(to: point(0.50, 0.14))
        path.addLine(to: point(0.50, 0.38))
        let steps = 56
        let turns = 3.0
        for index in 0...steps {
            let t = CGFloat(index) / CGFloat(steps)
            let angle = t * turns * 2 * .pi
            let x = 0.50 + sin(angle) * 0.20
            let y = 0.38 + t * 0.52
            let next = point(x, y)
            if index == 0 {
                path.move(to: next)
            } else {
                path.addLine(to: next)
            }
        }
        return path
    }
}

final class CabinetCameraSession: NSObject, ObservableObject, AVCapturePhotoCaptureDelegate {
    let session = AVCaptureSession()
    @Published var isRunning = false
    private let output = AVCapturePhotoOutput()
    private var onPhoto: ((UIImage) -> Void)?

    func start() {
        guard !session.isRunning else { return }
        session.beginConfiguration()
        session.sessionPreset = .photo
        defer { session.commitConfiguration() }
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else { return }
        session.addInput(input)
        guard session.canAddOutput(output) else { return }
        session.addOutput(output)
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            self.session.startRunning()
            DispatchQueue.main.async { self.isRunning = self.session.isRunning }
        }
    }

    func stop() {
        guard session.isRunning else { return }
        session.stopRunning()
        isRunning = false
    }

    func capture(_ onPhoto: @escaping (UIImage) -> Void) {
        guard isRunning else { return }
        self.onPhoto = onPhoto
        output.capturePhoto(with: AVCapturePhotoSettings(), delegate: self)
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishProcessingPhoto photo: AVCapturePhoto,
        error: Error?
    ) {
        guard error == nil,
              let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else { return }
        let deliver = onPhoto
        DispatchQueue.main.async { deliver?(image) }
    }
}

struct CabinetCameraPreview: UIViewRepresentable {
    let session: AVCaptureSession

    func makeUIView(context: Context) -> PreviewView {
        let view = PreviewView()
        view.previewLayer.session = session
        return view
    }

    func updateUIView(_ view: PreviewView, context: Context) {
        view.previewLayer.session = session
    }

    final class PreviewView: UIView {
        override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }
        var previewLayer: AVCaptureVideoPreviewLayer { layer as! AVCaptureVideoPreviewLayer }

        override init(frame: CGRect) {
            super.init(frame: frame)
            backgroundColor = .black
            previewLayer.videoGravity = .resizeAspectFill
        }

        required init?(coder: NSCoder) { nil }
    }
}
