import SwiftUI
import UIKit

/// The approved reclining bottle. Layers share one canvas (viewBox 0 12 145 258).
/// Geometry comes from the supplied artwork; only color, capsule art and the label change.
struct RecliningBottleView: View {
    var visual: BottleVisual
    /// The comparison screen uses the supplied label ornament. Records use their own label.
    var showsMasterArtwork: Bool = false

    var body: some View {
        GeometryReader { geo in
            let aspect = RecliningBottleCanvas.aspect
            let width = min(geo.size.width, max(geo.size.height, 1) * aspect)
            let height = width / aspect
            let image = RecliningBottleCompositor.image(
                for: visual,
                masterArtwork: showsMasterArtwork,
                pointSize: CGSize(width: max(width, 1), height: max(height, 1))
            )
            Image(uiImage: image)
                .resizable()
                .interpolation(.high)
                .aspectRatio(aspect, contentMode: .fit)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}

enum RecliningBottleCanvas {
    static let width: CGFloat = 145
    static let height: CGFloat = 258
    static let minY: CGFloat = 12
    static var aspect: CGFloat { width / height }
    /// Master glass from glass_body.svg. Unspecified records use this on the reclining bottle.
    static let glassHex = "3E3126"
    /// Master capsule from capsule.svg.
    static let capsuleHex = "BB874E"
}

@MainActor
enum RecliningBottleCompositor {
    private static var cache: [String: UIImage] = [:]

    static func image(for visual: BottleVisual, masterArtwork: Bool, pointSize: CGSize) -> UIImage {
        let scale = UIScreen.main.scale
        let pixelW = max(32, (Int(pointSize.width * scale) / 8) * 8)
        let pixelH = max(32, Int((CGFloat(pixelW) / RecliningBottleCanvas.aspect).rounded()))
        let key = "\(pixelW)x\(pixelH)|\(masterArtwork)|\(visual.cacheKey)"
        if let cached = cache[key] { return cached }
        let rendered = render(visual, masterArtwork: masterArtwork, width: pixelW, height: pixelH)
        cache[key] = rendered
        return rendered
    }

    private static func render(_ visual: BottleVisual, masterArtwork: Bool, width: Int, height: Int) -> UIImage {
        let canvas = CGSize(width: width, height: height)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return UIImage() }
        context.interpolationQuality = .high
        context.setAllowsAntialiasing(true)

        draw(RecliningBottleLayers.contactShadow, in: context, canvas: canvas)
        tint(RecliningBottleLayers.glassMask, color: glassColor(visual), in: context, canvas: canvas)
        draw(RecliningBottleLayers.glassShading, in: context, canvas: canvas)
        if let capsuleImage = visual.capsuleImage?.cgImage {
            drawMaskedPhoto(capsuleImage, mask: RecliningBottleLayers.capsuleMask, in: context, canvas: canvas)
        } else {
            tint(RecliningBottleLayers.capsuleMask, color: capsuleColor(visual), in: context, canvas: canvas)
        }
        draw(RecliningBottleLayers.capsuleShade, in: context, canvas: canvas)
        if masterArtwork {
            draw(RecliningBottleLayers.labelPaper, in: context, canvas: canvas)
            draw(RecliningBottleLayers.labelArtwork, in: context, canvas: canvas)
        } else {
            // The paper PNG already contains its edge shade. A record label replaces
            // the fill, then the shade layer is drawn once on top.
            tint(RecliningBottleLayers.labelMask, color: uiColor("EFD5AE", fallback: "EFD5AE"), in: context, canvas: canvas)
            let plate = BottleLabelCompositor.flatImage(for: visual, pointSize: CGSize(width: 200, height: 268))
            if let projected = project(plate, width: width, height: height) {
                context.draw(projected, in: CGRect(origin: .zero, size: canvas))
            }
            draw(RecliningBottleLayers.labelShade, in: context, canvas: canvas)
        }
        draw(RecliningBottleLayers.bottleBase, in: context, canvas: canvas)

        guard let cg = context.makeImage() else { return UIImage() }
        return UIImage(cgImage: cg, scale: UIScreen.main.scale, orientation: .up)
    }

    /// Records that never chose a glass color keep the approved brown. Any other saved hex is used as-is.
    private static func glassColor(_ visual: BottleVisual) -> UIColor {
        let hex = visual.glassHex.caseInsensitiveCompare(BordeauxMaster.glassHex) == .orderedSame
            ? RecliningBottleCanvas.glassHex
            : visual.glassHex
        return uiColor(hex, fallback: RecliningBottleCanvas.glassHex)
    }

    private static func capsuleColor(_ visual: BottleVisual) -> UIColor {
        uiColor(visual.capsuleHex, fallback: RecliningBottleCanvas.capsuleHex)
    }

    private static func draw(_ image: UIImage?, in context: CGContext, canvas: CGSize) {
        guard let cg = image?.cgImage else { return }
        context.draw(cg, in: CGRect(origin: .zero, size: canvas))
    }

    private static func tint(_ mask: UIImage?, color: UIColor, in context: CGContext, canvas: CGSize) {
        guard let cg = mask?.cgImage else { return }
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        context.setFillColor(color.cgColor)
        context.fill(CGRect(origin: .zero, size: canvas))
        context.setBlendMode(.destinationIn)
        context.draw(cg, in: CGRect(origin: .zero, size: canvas))
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// Fits a capsule photo inside the foil and clips it with the supplied mask.
    private static func drawMaskedPhoto(_ photo: CGImage, mask: UIImage?, in context: CGContext, canvas: CGSize) {
        guard let maskImage = mask?.cgImage else { return }
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        let bounds = CGRect(x: 86.6, y: 18.9, width: 42, height: 44)
        let dest = svgRect(bounds, canvas: canvas)
        let fitted = aspectFill(CGSize(width: photo.width, height: photo.height), in: dest)
        context.draw(photo, in: fitted)
        context.setBlendMode(.destinationIn)
        context.draw(maskImage, in: CGRect(origin: .zero, size: canvas))
        context.endTransparencyLayer()
        context.restoreGState()
    }

    /// Maps a flat label into the curved band, then clips it with label_mask.
    private static func project(_ plate: UIImage, width: Int, height: Int) -> CGImage? {
        guard let source = plate.cgImage else { return nil }
        let canvas = CGSize(width: width, height: height)
        guard let context = CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .high
        context.saveGState()
        context.beginTransparencyLayer(auxiliaryInfo: nil)
        drawCurved(source, in: context, canvas: canvas)
        if let mask = RecliningBottleLayers.labelMask?.cgImage {
            context.setBlendMode(.destinationIn)
            context.draw(mask, in: CGRect(origin: .zero, size: canvas))
        }
        context.endTransparencyLayer()
        context.restoreGState()
        return context.makeImage()
    }

    /// Top and bottom of the label, left to right, in the shared SVG coordinates.
    private static let topCurve = Cubic(
        CGPoint(x: 38.4, y: 126.1), CGPoint(x: 64.3, y: 103.4),
        CGPoint(x: 105.7, y: 105.7), CGPoint(x: 135.4, y: 142.5)
    )
    private static let bottomCurve = Cubic(
        CGPoint(x: 18.5, y: 193.8), CGPoint(x: 52.9, y: 160.0),
        CGPoint(x: 100.5, y: 174.0), CGPoint(x: 124.8, y: 209.3)
    )

    private static func drawCurved(_ source: CGImage, in context: CGContext, canvas: CGSize) {
        let columns = 48
        let plateAspect = CGFloat(source.width) / CGFloat(max(source.height, 1))
        let bandAspect: CGFloat = 100 / 78
        let uSpan = min(0.86, plateAspect / bandAspect)
        let u0 = (1 - uSpan) / 2
        let u1 = 1 - u0
        let v0: CGFloat = 0.10
        let v1: CGFloat = 0.90
        let maxAngle: CGFloat = 0.85
        func across(_ t: CGFloat) -> CGFloat {
            let x = (t - 0.5) * 2
            let sine = sin(maxAngle)
            return 0.5 + asin(min(1, max(-1, x * sine))) / (2 * maxAngle)
        }
        let imageWidth = CGFloat(source.width)
        let imageHeight = CGFloat(source.height)
        for column in 0..<columns {
            let start = CGFloat(column) / CGFloat(columns)
            let end = CGFloat(column + 1) / CGFloat(columns)
            let left = u0 + (u1 - u0) * start
            let right = u0 + (u1 - u0) * end
            let sampleLeft = across(start)
            let sampleRight = across(end)
            let fraction = max(0.0001, sampleRight - sampleLeft)
            let bottomLeft = point(mix(topCurve.point(left), bottomCurve.point(left), v1), canvas)
            let bottomRight = point(mix(topCurve.point(right), bottomCurve.point(right), v1), canvas)
            let innerTopLeft = point(mix(topCurve.point(left), bottomCurve.point(left), v0), canvas)
            let innerTopRight = point(mix(topCurve.point(right), bottomCurve.point(right), v0), canvas)
            context.saveGState()
            let clip = CGMutablePath()
            clip.move(to: innerTopLeft)
            clip.addLine(to: innerTopRight)
            clip.addLine(to: bottomRight)
            clip.addLine(to: bottomLeft)
            clip.closeSubpath()
            context.addPath(clip)
            context.clip()
            // CGContext draws an image with y = 0 at the bottom of the bitmap, so the
            // plate's top (high image y) lands on the upper edge of the curve.
            let acrossVector = CGPoint(x: bottomRight.x - bottomLeft.x, y: bottomRight.y - bottomLeft.y)
            let upVector = CGPoint(x: innerTopLeft.x - bottomLeft.x, y: innerTopLeft.y - bottomLeft.y)
            let origin = CGPoint(
                x: bottomLeft.x - acrossVector.x * (sampleLeft / fraction),
                y: bottomLeft.y - acrossVector.y * (sampleLeft / fraction)
            )
            context.concatenate(CGAffineTransform(
                a: (acrossVector.x / fraction) / imageWidth,
                b: (acrossVector.y / fraction) / imageWidth,
                c: upVector.x / imageHeight,
                d: upVector.y / imageHeight,
                tx: origin.x,
                ty: origin.y
            ))
            context.draw(source, in: CGRect(x: 0, y: 0, width: imageWidth, height: imageHeight))
            context.restoreGState()
        }
    }

    private static func point(_ svg: CGPoint, _ canvas: CGSize) -> CGPoint {
        CGPoint(
            x: svg.x / RecliningBottleCanvas.width * canvas.width,
            y: canvas.height - (svg.y - RecliningBottleCanvas.minY) / RecliningBottleCanvas.height * canvas.height
        )
    }

    private static func svgRect(_ rect: CGRect, canvas: CGSize) -> CGRect {
        let origin = point(CGPoint(x: rect.minX, y: rect.maxY), canvas)
        let size = CGSize(
            width: rect.width / RecliningBottleCanvas.width * canvas.width,
            height: rect.height / RecliningBottleCanvas.height * canvas.height
        )
        return CGRect(origin: origin, size: size)
    }

    private static func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
        CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
    }

    private static func aspectFill(_ image: CGSize, in rect: CGRect) -> CGRect {
        let scale = max(rect.width / max(image.width, 1), rect.height / max(image.height, 1))
        let size = CGSize(width: image.width * scale, height: image.height * scale)
        return CGRect(x: rect.midX - size.width / 2, y: rect.midY - size.height / 2, width: size.width, height: size.height)
    }

    private static func uiColor(_ hex: String, fallback: String) -> UIColor {
        func parse(_ raw: String) -> UIColor? {
            var text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if text.hasPrefix("#") { text.removeFirst() }
            guard text.count == 6, let value = UInt64(text, radix: 16) else { return nil }
            return UIColor(
                red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        }
        return parse(hex) ?? parse(fallback) ?? .black
    }
}

private struct Cubic {
    var p0, p1, p2, p3: CGPoint
    init(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint) {
        self.p0 = p0
        self.p1 = p1
        self.p2 = p2
        self.p3 = p3
    }

    func point(_ t: CGFloat) -> CGPoint {
        let u = 1 - t
        return CGPoint(
            x: u * u * u * p0.x + 3 * u * u * t * p1.x + 3 * u * t * t * p2.x + t * t * t * p3.x,
            y: u * u * u * p0.y + 3 * u * u * t * p1.y + 3 * u * t * t * p2.y + t * t * t * p3.y
        )
    }
}

private enum RecliningBottleLayers {
    static let contactShadow = UIImage(named: "RecliningContactShadow")
    static let glassMask = UIImage(named: "RecliningGlassMask")
    static let glassShading = UIImage(named: "RecliningGlassShading")
    static let capsuleMask = UIImage(named: "RecliningCapsuleMask")
    static let capsuleShade = UIImage(named: "RecliningCapsuleShade")
    static let labelMask = UIImage(named: "RecliningLabelMask")
    static let labelPaper = UIImage(named: "RecliningLabelPaper")
    static let labelShade = UIImage(named: "RecliningLabelShade")
    static let labelArtwork = UIImage(named: "RecliningLabelArtwork")
    static let bottleBase = UIImage(named: "RecliningBottleBase")
}
