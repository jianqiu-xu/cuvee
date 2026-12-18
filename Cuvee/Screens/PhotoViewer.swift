import SwiftUI
import UIKit
import AVFoundation

struct PhotoViewer: View {
    let image: UIImage
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZoomPhoto(image: image)
            .background(.black)
            .ignoresSafeArea()
            .overlay(alignment: .topTrailing) {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(width: 46, height: 46)
                        .floatingGlass(Circle(), interactive: true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Close photo")
                .padding()
            }
            .preferredColorScheme(.dark)
    }
}

private struct ZoomPhoto: UIViewRepresentable {
    let image: UIImage

    func makeUIView(context: Context) -> Scroller { Scroller(image: image) }
    func updateUIView(_ view: Scroller, context: Context) {}

    final class Scroller: UIScrollView, UIScrollViewDelegate {
        let photo: UIImageView
        private var lastSize = CGSize.zero

        init(image: UIImage) {
            photo = UIImageView(image: image)
            super.init(frame: .zero)
            delegate = self
            photo.contentMode = .scaleAspectFit
            photo.isAccessibilityElement = true
            photo.accessibilityLabel = String(localized: "Original photo")
            addSubview(photo)
            showsVerticalScrollIndicator = false
            showsHorizontalScrollIndicator = false
            maximumZoomScale = 6
            contentInsetAdjustmentBehavior = .never
            let tap = UITapGestureRecognizer(target: self, action: #selector(toggleZoom))
            tap.numberOfTapsRequired = 2
            addGestureRecognizer(tap)
        }
        required init?(coder: NSCoder) { nil }

        override func layoutSubviews() {
            super.layoutSubviews()
            guard lastSize != bounds.size, bounds.width > 0, let size = photo.image?.size else { return }
            lastSize = bounds.size
            zoomScale = 1
            let rect = AVMakeRect(aspectRatio: size, insideRect: CGRect(origin: .zero, size: bounds.size))
            photo.frame = CGRect(origin: .zero, size: rect.size)
            contentSize = rect.size
            centerPhoto()
        }

        private func centerPhoto() {
            photo.center = CGPoint(x: max(bounds.width, contentSize.width) / 2,
                                   y: max(bounds.height, contentSize.height) / 2)
        }
        func viewForZooming(in scrollView: UIScrollView) -> UIView? { photo }
        func scrollViewDidZoom(_ scrollView: UIScrollView) { centerPhoto() }

        @objc private func toggleZoom(_ tap: UITapGestureRecognizer) {
            let animate = !UIAccessibility.isReduceMotionEnabled
            if zoomScale > 1.01 { setZoomScale(1, animated: animate); return }
            let point = tap.location(in: photo)
            let w = bounds.width / 3, h = bounds.height / 3
            zoom(to: CGRect(x: point.x-w/2, y: point.y-h/2, width: w, height: h), animated: animate)
        }
    }
}
