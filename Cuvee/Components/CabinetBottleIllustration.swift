import SwiftUI
import UIKit

enum CabinetBottlePicture {
    /// The stored flat drawing, when it can sit in the rack. Missing, unreadable,
    /// or wide images fall back to the drawn bottle. Transparent padding is cropped
    /// for display only; the file on disk is left as it was.
    static func image(filename: String?, data: Data?) -> UIImage? {
        guard let image = FlatBottleImage.uiImage(filename: filename, data: data) else { return nil }
        guard image.size.width >= 8, image.size.height >= 8 else { return nil }
        guard image.size.height >= image.size.width * 1.15 else { return nil }
        let key = "\(filename ?? "image")-\(data?.count ?? 0)"
        return CabinetImageDisplay.prepared(image, key: key)
    }
}

/// A small, opaque-bounds crop of the stored drawing. Cached so shelves do not redo the work.
private enum CabinetImageDisplay {
    private static let cache = NSCache<NSString, UIImage>()
    private static let unsuitableKeys = NSCache<NSString, NSNumber>()
    private static let bitmapInfo = CGBitmapInfo.byteOrder32Big.rawValue
        | CGImageAlphaInfo.premultipliedLast.rawValue

    static func prepared(_ image: UIImage, key: String) -> UIImage? {
        let cacheKey = key as NSString
        if unsuitableKeys.object(forKey: cacheKey) != nil {
            return nil
        }
        if let cached = cache.object(forKey: cacheKey) {
            return cached
        }
        guard let prepared = makePrepared(image) else {
            unsuitableKeys.setObject(NSNumber(value: true), forKey: cacheKey)
            return nil
        }
        cache.setObject(prepared, forKey: cacheKey)
        return prepared
    }

    private static func makePrepared(_ image: UIImage) -> UIImage? {
        guard let cgImage = image.cgImage else { return image }
        switch inspect(cgImage) {
        case .unsuitable:
            return nil
        case .unknown:
            return downsample(cgImage, maxEdge: 480)
        case let .bounds(crop):
            guard let cropped = cgImage.cropping(to: crop) else {
                return downsample(cgImage, maxEdge: 480)
            }
            guard cropped.height >= Int(Double(cropped.width) * 1.15) else { return nil }
            return downsample(cropped, maxEdge: 480)
        }
    }

    private enum Inspection {
        case bounds(CGRect)
        case unsuitable
        case unknown
    }

    /// Top-left pixel bounds of non-transparent content.
    private static func inspect(_ image: CGImage) -> Inspection {
        let pixelWidth = image.width
        let pixelHeight = image.height
        guard pixelWidth > 0, pixelHeight > 0 else { return .unsuitable }
        let longest = max(pixelWidth, pixelHeight)
        let sampleScale = min(1, 220.0 / Double(longest))
        let sampleWidth = max(Int(Double(pixelWidth) * sampleScale), 1)
        let sampleHeight = max(Int(Double(pixelHeight) * sampleScale), 1)
        let bytesPerRow = ((sampleWidth * 4) + 15) & ~15
        let byteCount = sampleHeight * bytesPerRow
        let buffer = UnsafeMutableRawPointer.allocate(byteCount: byteCount, alignment: 16)
        defer { buffer.deallocate() }
        buffer.initializeMemory(as: UInt8.self, repeating: 0, count: byteCount)
        guard let context = CGContext(
            data: buffer,
            width: sampleWidth,
            height: sampleHeight,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo
        ) else { return .unknown }
        context.translateBy(x: 0, y: CGFloat(sampleHeight))
        context.scaleBy(x: 1, y: -1)
        context.draw(image, in: CGRect(x: 0, y: 0, width: sampleWidth, height: sampleHeight))

        let pixels = buffer.assumingMemoryBound(to: UInt8.self)
        var minX = sampleWidth
        var minY = sampleHeight
        var maxX = 0
        var maxY = 0
        var found = false
        for y in 0..<sampleHeight {
            let row = y * bytesPerRow
            for x in 0..<sampleWidth {
                if pixels[row + x * 4 + 3] > 16 {
                    found = true
                    minX = min(minX, x)
                    minY = min(minY, y)
                    maxX = max(maxX, x)
                    maxY = max(maxY, y)
                }
            }
        }
        guard found else { return .unsuitable }

        let scaleX = Double(pixelWidth) / Double(sampleWidth)
        let scaleY = Double(pixelHeight) / Double(sampleHeight)
        let pad = 2.0
        let originX = max(0, Int((Double(minX) - pad) * scaleX))
        let originY = max(0, Int((Double(minY) - pad) * scaleY))
        let endX = min(pixelWidth, Int(ceil((Double(maxX) + 1 + pad) * scaleX)))
        let endY = min(pixelHeight, Int(ceil((Double(maxY) + 1 + pad) * scaleY)))
        guard endX > originX, endY > originY else { return .unsuitable }
        return .bounds(CGRect(x: originX, y: originY, width: endX - originX, height: endY - originY))
    }

    private static func downsample(_ image: CGImage, maxEdge: Int) -> UIImage {
        let longest = max(image.width, image.height)
        guard longest > maxEdge else { return UIImage(cgImage: image) }
        let ratio = Double(maxEdge) / Double(longest)
        let width = max(Int(Double(image.width) * ratio), 1)
        let height = max(Int(Double(image.height) * ratio), 1)
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: bitmapInfo
        ) else { return UIImage(cgImage: image) }
        context.interpolationQuality = .medium
        context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let rendered = context.makeImage() else { return UIImage(cgImage: image) }
        return UIImage(cgImage: rendered)
    }
}

struct CabinetBottleIllustration: View {
    let filename: String?
    let data: Data?

    /// Height of a full upright bottle divided by its width.
    private let naturalRatio: CGFloat = 2.15

    var body: some View {
        GeometryReader { geo in
            let size = drawingSize(cellWidth: geo.size.width, cellHeight: geo.size.height)
            Color.clear
                .overlay(alignment: .bottom) {
                    bottle
                        .frame(width: size.width, height: size.height)
                }
                .clipped()
        }
        .accessibilityHidden(true)
    }

    /// The lower half of an upright bottle covers the bay. Scale stays close to the
    /// column width so the silhouette is not cropped into a plain block.
    private func drawingSize(cellWidth: CGFloat, cellHeight: CGFloat) -> CGSize {
        let width = max(cellWidth, 1)
        let height = max(cellHeight, 1)
        let fitted = CGSize(width: width, height: width * naturalRatio)
        if fitted.height / 2 >= height * 0.92 {
            return fitted
        }
        let fillHeight = height * 2
        let fillWidth = fillHeight / naturalRatio
        if fillWidth <= width * 1.5 {
            return CGSize(width: fillWidth, height: fillHeight)
        }
        return fitted
    }

    @ViewBuilder
    private var bottle: some View {
        if let image = CabinetBottlePicture.image(filename: filename, data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            CabinetFallbackBottle()
        }
    }
}

/// Same pose for every missing image. It does not invent a label from the wine.
struct CabinetFallbackBottle: View {
    var body: some View {
        Canvas { context, size in
            let width = size.width
            let height = size.height
            guard width > 2, height > 2 else { return }

            var silhouette = Path()
            silhouette.move(to: CGPoint(x: width * 0.18, y: height * 0.97))
            silhouette.addQuadCurve(
                to: CGPoint(x: width * 0.84, y: height * 0.96),
                control: CGPoint(x: width * 0.52, y: height * 0.995)
            )
            silhouette.addLine(to: CGPoint(x: width * 0.9, y: height * 0.4))
            silhouette.addQuadCurve(
                to: CGPoint(x: width * 0.62, y: height * 0.25),
                control: CGPoint(x: width * 0.94, y: height * 0.3)
            )
            silhouette.addLine(to: CGPoint(x: width * 0.6, y: height * 0.16))
            silhouette.addLine(to: CGPoint(x: width * 0.66, y: height * 0.15))
            silhouette.addLine(to: CGPoint(x: width * 0.63, y: height * 0.04))
            silhouette.addQuadCurve(
                to: CGPoint(x: width * 0.34, y: height * 0.05),
                control: CGPoint(x: width * 0.48, y: height * 0.012)
            )
            silhouette.addLine(to: CGPoint(x: width * 0.31, y: height * 0.15))
            silhouette.addLine(to: CGPoint(x: width * 0.4, y: height * 0.165))
            silhouette.addLine(to: CGPoint(x: width * 0.38, y: height * 0.26))
            silhouette.addQuadCurve(
                to: CGPoint(x: width * 0.1, y: height * 0.42),
                control: CGPoint(x: width * 0.06, y: height * 0.31)
            )
            silhouette.closeSubpath()
            context.fill(silhouette, with: .color(.cuveeOlive))

            let capsule = CGRect(x: width * 0.33, y: height * 0.025, width: width * 0.32, height: height * 0.085)
            context.fill(
                Path(roundedRect: capsule, cornerRadius: width * 0.08),
                with: .color(.cuveeWine)
            )

            let band = CGRect(x: width * 0.31, y: height * 0.108, width: width * 0.36, height: max(2, height * 0.026))
            context.fill(Path(roundedRect: band, cornerRadius: 1), with: .color(.cuveeOak))

            let label = CGRect(x: width * 0.28, y: height * 0.5, width: width * 0.44, height: height * 0.22)
            context.fill(Path(roundedRect: label, cornerRadius: 2), with: .color(.cuveePaper))

            let mark = CGRect(
                x: width * 0.43,
                y: height * 0.56,
                width: width * 0.14,
                height: width * 0.14
            )
            context.stroke(
                Path(ellipseIn: mark),
                with: .color(Color.cuveeInk.opacity(0.4)),
                lineWidth: 1
            )
        }
        .accessibilityHidden(true)
    }
}
