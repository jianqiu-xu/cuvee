import SwiftUI
import UIKit

/// Measured from Design/References/bottle-reference.jpg.
/// Body is 212px wide and the bottle from capsule crest to base is 833px, aspect 3.93.
/// Coordinates: x 0...1 across the body, y 0 at the capsule crest and 1 at the base.
enum BordeauxMaster {
    static let aspect: CGFloat = 833.0 / 212.0
    static let glassHex = "363234"
    static let capsuleHex = "973D3D"
    static let bandHex = "E9D6BD"
    static let vintageHex = "8E2E2C"
    static let inkHex = "3A2C2A"
    static let labelHex = "EFE3C8"

    /// Right edge, then the builder mirrors it. Matches Design/Bottles/bordeaux/metrics.json.
    static let rightEdge: [(CGFloat, CGFloat)] = [
        (0.580, 0.000),
        (0.690, 0.008),
        (0.722, 0.031),
        (0.708, 0.086),
        (0.712, 0.198),
        (0.722, 0.236),
        (0.755, 0.265),
        (0.840, 0.294),
        (0.920, 0.323),
        (0.976, 0.352),
        (0.998, 0.385),
        (0.998, 0.945),
        (0.970, 0.962),
        (0.900, 0.980),
        (0.760, 0.993),
        (0.500, 1.000)
    ]

    static let label = (x0: CGFloat(0.02), x1: CGFloat(0.98), y0: CGFloat(0.473), y1: CGFloat(0.810))

    static func silhouette(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: point(rightEdge[0].0, rightEdge[0].1, in: rect))
        for edge in rightEdge.dropFirst() {
            path.addLine(to: point(edge.0, edge.1, in: rect))
        }
        for edge in rightEdge.dropLast().reversed() {
            path.addLine(to: point(1 - edge.0, edge.1, in: rect))
        }
        path.closeSubpath()
        return path
    }

    static func point(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
    }
}

/// What the shared bottle draws. Colors and the label are swappable; the silhouette is not.
struct BottleVisual {
    var glassHex: String = BordeauxMaster.glassHex
    var capsuleHex: String = BordeauxMaster.capsuleHex
    var bandHex: String = BordeauxMaster.bandHex
    var producer: String = ""
    var vintage: String = ""
    var region: String = ""
    var appellation: String = ""
    var capsuleImage: UIImage?
    var capsuleToken: String = ""
    var labelImage: UIImage?
    var labelToken: String = ""

    var glass: Color { Color(bottleHex: glassHex) ?? Color(bottleHex: BordeauxMaster.glassHex)! }
    var capsule: Color { Color(bottleHex: capsuleHex) ?? Color(bottleHex: BordeauxMaster.capsuleHex)! }
    var band: Color { Color(bottleHex: bandHex) ?? Color(bottleHex: BordeauxMaster.bandHex)! }

    static func from(_ bottle: Bottle, labelImage: UIImage? = nil, capsuleImage: UIImage? = nil) -> BottleVisual {
        BottleVisual(
            glassHex: bottle.appearance?.glassHex ?? BordeauxMaster.glassHex,
            capsuleHex: bottle.appearance?.capsuleHex ?? BordeauxMaster.capsuleHex,
            bandHex: bottle.appearance?.bandHex ?? BordeauxMaster.bandHex,
            producer: bottle.identity.producer.trimmed,
            vintage: bottle.identity.vintage.trimmed,
            region: bottle.identity.region.trimmed,
            appellation: bottle.identity.appellation.trimmed,
            capsuleImage: capsuleImage,
            capsuleToken: bottle.appearance?.capsuleFilename ?? "",
            labelImage: labelImage,
            labelToken: bottle.appearance?.labelFilename ?? ""
        )
    }

    var cacheKey: String {
        "\(glassHex)|\(capsuleHex)|\(bandHex)|\(producer)|\(vintage)|\(region)|\(appellation)|\(labelToken)|\(capsuleToken)"
    }
}

/// The one Bordeaux used everywhere. It keeps its measured aspect and is never stretched.
struct MasterBottleView: View {
    var visual: BottleVisual
    var alignment: Alignment = .bottom

    var body: some View {
        GeometryReader { geo in
            let layout = layout(in: geo.size)
            let plate = BottleLabelCompositor.image(
                for: visual,
                pointSize: CGSize(
                    width: layout.bottle.width * (BordeauxMaster.label.x1 - BordeauxMaster.label.x0),
                    height: layout.bottle.height * (BordeauxMaster.label.y1 - BordeauxMaster.label.y0)
                )
            )
            Canvas { context, _ in
                drawBottle(context: context, bottle: layout.bottle, visual: visual, plate: plate)
            }
            .frame(width: layout.canvas.width, height: layout.canvas.height)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
        }
        .accessibilityHidden(true)
    }

    /// Room to the lower right for the contact shadow, inside the same proposal.
    private func layout(in proposal: CGSize) -> (bottle: CGSize, canvas: CGSize) {
        let padX: CGFloat = 0.08
        let padY: CGFloat = 0.02
        let widthLimit = max(proposal.width, 1)
        let heightLimit = max(proposal.height, 1)
        let bottleWidth = min(widthLimit / (1 + padX), heightLimit / (BordeauxMaster.aspect * (1 + padY)))
        let bottle = CGSize(width: bottleWidth, height: bottleWidth * BordeauxMaster.aspect)
        let canvas = CGSize(width: bottle.width * (1 + padX), height: bottle.height * (1 + padY))
        return (bottle, canvas)
    }
}

private func drawBottle(context: GraphicsContext, bottle: CGSize, visual: BottleVisual, plate: UIImage) {
    let rect = CGRect(origin: .zero, size: bottle)
    let glass = visual.glass
    let capsule = visual.capsule
    let band = visual.band
    let silhouette = BordeauxMaster.silhouette(in: rect)

    var shadow = context
    shadow.fill(
        Path(ellipseIn: CGRect(
            x: bottle.width * 0.18,
            y: bottle.height * 0.972,
            width: bottle.width * 0.92,
            height: bottle.height * 0.042
        )),
        with: .color(Color.black.opacity(0.16))
    )

    var body = context
    body.fill(silhouette, with: .color(glass))
    body.drawLayer { layer in
        layer.clip(to: silhouette)
        layer.fill(
            Path(CGRect(x: bottle.width * 0.86, y: bottle.height * 0.39, width: bottle.width * 0.16, height: bottle.height * 0.56)),
            with: .color(glass.bottleScaled(0.78))
        )
        var facet = Path()
        facet.move(to: BordeauxMaster.point(0.15, 0.300, in: rect))
        facet.addLine(to: BordeauxMaster.point(0.38, 0.308, in: rect))
        facet.addLine(to: BordeauxMaster.point(0.28, 0.360, in: rect))
        facet.addLine(to: BordeauxMaster.point(0.12, 0.348, in: rect))
        facet.closeSubpath()
        layer.fill(facet, with: .color(glass.bottleScaled(2.15)))
    }

    let foil = CGRect(x: 0, y: 0, width: bottle.width, height: bottle.height * 0.198)
    body.drawLayer { layer in
        layer.clip(to: silhouette)
        if let capsuleImage = visual.capsuleImage {
            layer.draw(Image(uiImage: capsuleImage), in: foil)
            layer.fill(
                Path(CGRect(x: 0, y: 0, width: bottle.width, height: bottle.height * 0.038)),
                with: .color(Color.white.opacity(0.22))
            )
            layer.fill(
                Path(CGRect(x: bottle.width * 0.62, y: bottle.height * 0.02, width: bottle.width * 0.16, height: bottle.height * 0.17)),
                with: .color(Color.black.opacity(0.18))
            )
        } else {
            layer.fill(Path(foil), with: .color(capsule))
            // The reference's cap is a lighter plane across the flared crest.
            layer.fill(
                Path(CGRect(x: 0, y: 0, width: bottle.width, height: bottle.height * 0.038)),
                with: .color(capsule.bottleScaled(1.22))
            )
            layer.fill(
                Path(CGRect(x: bottle.width * 0.62, y: bottle.height * 0.02, width: bottle.width * 0.16, height: bottle.height * 0.17)),
                with: .color(capsule.bottleScaled(0.78))
            )
        }
        drawCastle(&layer, bottle: bottle, color: band)
    }

    let labelRect = CGRect(
        x: bottle.width * BordeauxMaster.label.x0,
        y: bottle.height * BordeauxMaster.label.y0,
        width: bottle.width * (BordeauxMaster.label.x1 - BordeauxMaster.label.x0),
        height: bottle.height * (BordeauxMaster.label.y1 - BordeauxMaster.label.y0)
    )
    body.draw(Image(uiImage: plate), in: labelRect)
}

/// Cream castle and neck band, traced from the reference. The cabinet projection uses the same path.
enum BordeauxCastle {
    static func path(map: (CGFloat, CGFloat) -> CGPoint) -> Path {
        let teeth: [(CGFloat, CGFloat, CGFloat)] = [
            (0.340, 0.373, 0.128),
            (0.396, 0.429, 0.128),
            (0.462, 0.580, 0.124),
            (0.632, 0.660, 0.124)
        ]
        let baseY: CGFloat = 0.138
        var path = Path()
        path.move(to: map(0.335, baseY))
        path.addLine(to: map(0.335, 0.152))
        path.addLine(to: map(0.283, 0.154))
        path.addLine(to: map(0.283, 0.168))
        path.addLine(to: map(0.708, 0.168))
        path.addLine(to: map(0.708, 0.154))
        path.addLine(to: map(0.665, 0.152))
        path.addLine(to: map(0.665, baseY))
        for tooth in teeth.reversed() {
            path.addLine(to: map(tooth.1, baseY))
            path.addLine(to: map(tooth.1, tooth.2))
            path.addLine(to: map(tooth.0, tooth.2))
            path.addLine(to: map(tooth.0, baseY))
        }
        path.closeSubpath()
        return path
    }
}

/// Cream castle and neck band, traced from the reference. x0, x1, tip y, in body coordinates.
private func drawCastle(_ layer: inout GraphicsContext, bottle: CGSize, color: Color) {
    let rect = CGRect(origin: .zero, size: bottle)
    let path = BordeauxCastle.path { BordeauxMaster.point($0, $1, in: rect) }
    layer.fill(path, with: .color(color))
    layer.drawLayer { shade in
        shade.clip(to: path)
        shade.fill(
            Path(CGRect(x: bottle.width * 0.56, y: bottle.height * 0.12, width: bottle.width * 0.16, height: bottle.height * 0.06)),
            with: .color(color.bottleScaled(0.84))
        )
    }
}

extension Color {
    init?(bottleHex: String) {
        var hex = bottleHex.trimmingCharacters(in: .whitespacesAndNewlines)
        if hex.hasPrefix("#") { hex.removeFirst() }
        guard hex.count == 6, let value = UInt64(hex, radix: 16) else { return nil }
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }

    func bottleScaled(_ factor: CGFloat) -> Color {
        let ui = UIColor(self)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        var alpha: CGFloat = 0
        guard ui.getRed(&red, green: &green, blue: &blue, alpha: &alpha) else { return self }
        return Color(
            red: min(1, red * factor),
            green: min(1, green * factor),
            blue: min(1, blue * factor),
            opacity: alpha
        )
    }
}

/// Draws the record's label, then projects it onto the cylinder. Cached. No network.
@MainActor
enum BottleLabelCompositor {
    private static var cache: [String: UIImage] = [:]

    static func image(for visual: BottleVisual, pointSize: CGSize) -> UIImage {
        let width = max(12, (Int(pointSize.width) / 4) * 4)
        let height = max(16, (Int(pointSize.height) / 4) * 4)
        let key = "\(width)x\(height)|\(visual.cacheKey)"
        if let cached = cache[key] { return cached }
        let flat = flatImage(for: visual, pointSize: CGSize(width: width, height: height))
        let warped = warp(flat)
        cache[key] = warped
        return warped
    }

    /// The label plate before the upright cylinder warp. The reclining bottle maps this into its own curve.
    static func flatImage(for visual: BottleVisual, pointSize: CGSize) -> UIImage {
        let width = max(12, (Int(pointSize.width) / 4) * 4)
        let height = max(16, (Int(pointSize.height) / 4) * 4)
        let key = "flat|\(width)x\(height)|\(visual.cacheKey)"
        if let cached = cache[key] { return cached }
        let flat = drawFlat(visual, CGSize(width: width, height: height))
        cache[key] = flat
        return flat
    }

    private static func drawFlat(_ visual: BottleVisual, _ size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            let parchment = UIColor(red: 239 / 255, green: 227 / 255, blue: 200 / 255, alpha: 1)
            parchment.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            if let labelImage = visual.labelImage {
                drawProjectedPhoto(labelImage, in: CGRect(origin: .zero, size: size))
                drawRules(in: size)
                return
            }
            drawRules(in: size)
            drawTemplate(visual, in: size)
        }
    }

    private static func drawRules(in size: CGSize) {
        let ink = UIColor(red: 92 / 255, green: 70 / 255, blue: 62 / 255, alpha: 1)
        ink.setFill()
        let thickness = max(1, size.height * 0.012)
        UIRectFill(CGRect(x: 0, y: 0, width: size.width, height: thickness))
        UIRectFill(CGRect(x: 0, y: size.height - thickness, width: size.width, height: thickness))
    }

    private static func drawProjectedPhoto(_ image: UIImage, in rect: CGRect) {
        let fitted = aspectFit(image.size, in: rect.insetBy(dx: rect.width * 0.04, dy: rect.height * 0.06))
        image.draw(in: fitted)
    }

    private static func aspectFit(_ image: CGSize, in rect: CGRect) -> CGRect {
        let scale = min(rect.width / max(image.width, 1), rect.height / max(image.height, 1))
        let size = CGSize(width: image.width * scale, height: image.height * scale)
        return CGRect(
            x: rect.midX - size.width / 2,
            y: rect.midY - size.height / 2,
            width: size.width,
            height: size.height
        )
    }

    private static func drawTemplate(_ visual: BottleVisual, in size: CGSize) {
        let ink = UIColor(red: 58 / 255, green: 44 / 255, blue: 42 / 255, alpha: 1)
        let red = UIColor(red: 142 / 255, green: 46 / 255, blue: 44 / 255, alpha: 1)
        var cursor = size.height * 0.05
        if !visual.appellation.isEmpty {
            cursor = drawCentered(
                visual.appellation.uppercased(),
                y: cursor,
                size: size,
                fontSize: max(4, size.height * 0.08),
                color: red,
                weight: .medium
            )
        }
        if size.height > 70 {
            let vignetteHeight = size.height * 0.30
            drawVignette(in: CGRect(x: size.width * 0.12, y: cursor, width: size.width * 0.76, height: vignetteHeight))
            cursor += vignetteHeight + size.height * 0.02
        }
        if !visual.producer.isEmpty {
            cursor = drawCentered(
                visual.producer,
                y: cursor,
                size: size,
                fontSize: max(5, size.height * 0.15),
                color: ink,
                weight: .semibold
            )
        }
        if !visual.vintage.isEmpty {
            cursor = drawCentered(
                visual.vintage,
                y: cursor,
                size: size,
                fontSize: max(5, size.height * 0.14),
                color: red,
                weight: .semibold
            )
        }
        if !visual.region.isEmpty {
            _ = drawCentered(
                visual.region.uppercased(),
                y: cursor,
                size: size,
                fontSize: max(4, size.height * 0.09),
                color: ink,
                weight: .regular
            )
        }
    }

    @discardableResult
    private static func drawCentered(
        _ text: String,
        y: CGFloat,
        size: CGSize,
        fontSize: CGFloat,
        color: UIColor,
        weight: UIFont.Weight
    ) -> CGFloat {
        let font = serifFont(size: fittedFontSize(text, requested: fontSize, maxWidth: size.width * 0.90, weight: weight), weight: weight)
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .center
        paragraph.lineBreakMode = .byTruncatingTail
        let string = NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ])
        let bounds = string.boundingRect(
            with: CGSize(width: size.width * 0.92, height: size.height),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        )
        let rect = CGRect(x: size.width * 0.04, y: y, width: size.width * 0.92, height: ceil(bounds.height))
        string.draw(with: rect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        return rect.maxY + size.height * 0.015
    }

    private static func serifFont(size: CGFloat, weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        return UIFont(descriptor: base.fontDescriptor.withDesign(.serif) ?? base.fontDescriptor, size: size)
    }

    private static func fittedFontSize(_ text: String, requested: CGFloat, maxWidth: CGFloat, weight: UIFont.Weight) -> CGFloat {
        var size = requested
        let floor = max(4, requested * 0.45)
        while size > floor {
            let font = serifFont(size: size, weight: weight)
            let width = (text as NSString).size(withAttributes: [.font: font]).width
            if width <= maxWidth { return size }
            size *= 0.92
        }
        return floor
    }

    /// Neutral stand-in. It is not a winery engraving.
    private static func drawVignette(in rect: CGRect) {
        let ink = UIColor(red: 122 / 255, green: 104 / 255, blue: 90 / 255, alpha: 1)
        ink.setFill()
        let ground = UIBezierPath(
            roundedRect: CGRect(x: rect.minX, y: rect.maxY - rect.height * 0.08, width: rect.width, height: max(1, rect.height * 0.045)),
            cornerRadius: 1
        )
        ground.fill()
        triangle(
            apex: CGPoint(x: rect.minX + rect.width * 0.22, y: rect.minY + rect.height * 0.18),
            base: rect.maxY - rect.height * 0.12,
            half: rect.width * 0.10
        )
        triangle(
            apex: CGPoint(x: rect.maxX - rect.width * 0.18, y: rect.minY + rect.height * 0.28),
            base: rect.maxY - rect.height * 0.12,
            half: rect.width * 0.08
        )
        UIBezierPath(rect: CGRect(
            x: rect.midX - rect.width * 0.10,
            y: rect.midY,
            width: rect.width * 0.20,
            height: rect.height * 0.28
        )).fill()
        triangle(
            apex: CGPoint(x: rect.midX, y: rect.minY + rect.height * 0.28),
            base: rect.midY + rect.height * 0.04,
            half: rect.width * 0.16
        )
    }

    private static func triangle(apex: CGPoint, base: CGFloat, half: CGFloat) {
        let path = UIBezierPath()
        path.move(to: apex)
        path.addLine(to: CGPoint(x: apex.x + half, y: base))
        path.addLine(to: CGPoint(x: apex.x - half, y: base))
        path.close()
        path.fill()
    }

    /// Horizontal compression toward the edges, plus flat side shades. Light is from the upper left.
    private static func warp(_ image: UIImage) -> UIImage {
        guard let source = image.cgImage else { return image }
        let width = source.width
        let height = source.height
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerRow = width * 4
        var sourcePixels = [UInt8](repeating: 0, count: height * bytesPerRow)
        var destPixels = [UInt8](repeating: 0, count: height * bytesPerRow)
        guard let srcCtx = CGContext(
            data: &sourcePixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return image }
        srcCtx.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        let maxAngle = 68 * CGFloat.pi / 180
        let sine = sin(maxAngle)
        for x in 0..<width {
            let centered = (CGFloat(x) + 0.5) / CGFloat(width) * 2 - 1
            let theta = asin(min(1, max(-1, centered)) * sine)
            let u = (theta / maxAngle + 1) / 2
            let sourceX = min(width - 1, max(0, Int(u * CGFloat(width - 1))))
            let shade = edgeShade(centered)
            for y in 0..<height {
                let from = (y * width + sourceX) * 4
                let to = (y * width + x) * 4
                destPixels[to] = UInt8(min(255, CGFloat(sourcePixels[from]) * shade))
                destPixels[to + 1] = UInt8(min(255, CGFloat(sourcePixels[from + 1]) * shade))
                destPixels[to + 2] = UInt8(min(255, CGFloat(sourcePixels[from + 2]) * shade))
                destPixels[to + 3] = sourcePixels[from + 3]
            }
        }
        guard let destCtx = CGContext(
            data: &destPixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: bytesPerRow,
            space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let output = destCtx.makeImage() else { return image }
        return UIImage(cgImage: output, scale: image.scale, orientation: .up)
    }

    private static func edgeShade(_ centered: CGFloat) -> CGFloat {
        let magnitude = abs(centered)
        if magnitude > 0.72 {
            return centered > 0 ? 0.78 : 0.88
        }
        if magnitude > 0.42 {
            return centered > 0 ? 0.88 : 0.94
        }
        return 1
    }
}
