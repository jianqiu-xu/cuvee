import AppKit
import Foundation

/// Traces Design/References/bottle-reference.jpg and writes the Bordeaux master layers.
/// Geometry is the measured silhouette (body 212px wide, capsule top to base 833px, aspect 3.929).
/// Run from the repo: swift Design/Bottles/bordeaux/extract-master.swift

let repo = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let referenceURL = repo.appending(path: "Design/References/bottle-reference.jpg")
let outDir = repo.appending(path: "Design/Bottles/bordeaux/layers")
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

// Measured on the reference, in pixels. Body sides x=233...445, capsule crest y=113, base y=946.
let refBodyLeft = 233.0
let refBodyWidth = 212.0
let refTop = 113.0
let refHeight = 833.0

struct Sample {
    var y: Double
    var left: Double
    var right: Double
}

/// Clean edge samples, normalized to the body box. Shoulder points skip the chateau leak.
let samples: [Sample] = [
    Sample(y: 0.000, left: 0.434, right: 0.557),
    Sample(y: 0.007, left: 0.302, right: 0.689),
    Sample(y: 0.031, left: 0.264, right: 0.722),
    Sample(y: 0.086, left: 0.288, right: 0.708),
    Sample(y: 0.188, left: 0.278, right: 0.712),
    Sample(y: 0.236, left: 0.274, right: 0.722),
    Sample(y: 0.265, left: 0.241, right: 0.755),
    Sample(y: 0.294, left: 0.156, right: 0.840),
    Sample(y: 0.323, left: 0.075, right: 0.920),
    Sample(y: 0.352, left: 0.019, right: 0.976),
    Sample(y: 0.381, left: 0.000, right: 0.995),
    Sample(y: 0.937, left: 0.000, right: 1.000),
    Sample(y: 0.955, left: 0.014, right: 0.976),
    Sample(y: 0.972, left: 0.052, right: 0.953),
    Sample(y: 0.983, left: 0.104, right: 0.896),
    Sample(y: 0.993, left: 0.203, right: 0.792),
    Sample(y: 1.000, left: 0.392, right: 0.608)
]

let label = (x0: 0.02, x1: 0.98, y0: 0.473, y1: 0.810)

func point(_ x: Double, _ y: Double, in rect: CGRect) -> CGPoint {
    CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
}

/// Right-hand edge of B, symmetrized. y=0 is the capsule crest, y=1 is the base.
let rightEdge: [(Double, Double)] = [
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

func silhouette(in rect: CGRect) -> CGPath {
    let path = CGMutablePath()
    func p(_ x: Double, _ y: Double) -> CGPoint { point(x, y, in: rect) }
    path.move(to: p(rightEdge[0].0, rightEdge[0].1))
    for point in rightEdge.dropFirst() {
        path.addLine(to: p(point.0, point.1))
    }
    for point in rightEdge.dropLast().reversed() {
        path.addLine(to: p(1 - point.0, point.1))
    }
    path.closeSubpath()
    return path
}

let scale = 4.0
let width = Int(refBodyWidth * scale)
let height = Int(refHeight * scale)
let canvas = CGRect(x: 0, y: 0, width: width, height: height)
let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!

func context(opaque: Bool = false) -> CGContext {
    let alpha: CGImageAlphaInfo = opaque ? .noneSkipLast : .premultipliedLast
    let ctx = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: colorSpace, bitmapInfo: alpha.rawValue
    )!
    // CoreGraphics origin is bottom-left. Flip so y=0 is the capsule top.
    ctx.translateBy(x: 0, y: CGFloat(height))
    ctx.scaleBy(x: 1, y: -1)
    return ctx
}

func save(_ ctx: CGContext, name: String) {
    let image = ctx.makeImage()!
    let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
    let url = outDir.appending(path: name)
    try! png.write(to: url)
    print("wrote", url.path)
}

// Silhouette mask
let maskCtx = context()
maskCtx.addPath(silhouette(in: canvas))
maskCtx.setFillColor(CGColor(gray: 1, alpha: 1))
maskCtx.fillPath()
save(maskCtx, name: "silhouette.png")

// Glass shade: 1.0 body, lighter shoulder facet, darker right plane.
let glassCtx = context()
glassCtx.addPath(silhouette(in: canvas))
glassCtx.setFillColor(CGColor(gray: 0.42, alpha: 1))
glassCtx.fillPath()
glassCtx.saveGState()
glassCtx.addPath(silhouette(in: canvas))
glassCtx.clip()
let right = CGRect(
    x: canvas.width * 0.86, y: canvas.height * 0.20,
    width: canvas.width * 0.16, height: canvas.height * 0.78
)
glassCtx.setFillColor(CGColor(gray: 0.30, alpha: 1))
glassCtx.fill(right)
// Shoulder facet, the measured pale plane.
let facet = CGMutablePath()
facet.move(to: point(0.18, 0.300, in: canvas))
facet.addLine(to: point(0.40, 0.305, in: canvas))
facet.addLine(to: point(0.30, 0.355, in: canvas))
facet.addLine(to: point(0.14, 0.348, in: canvas))
facet.closeSubpath()
glassCtx.setFillColor(CGColor(gray: 0.72, alpha: 1))
glassCtx.addPath(facet)
glassCtx.fillPath()
glassCtx.restoreGState()
save(glassCtx, name: "glass-shade.png")

// Capsule shade, white = full color, clipped later by the app to the foil.
let capCtx = context()
let foil = CGMutablePath()
foil.move(to: point(0.50, 0.004, in: canvas))
foil.addQuadCurve(to: point(0.722, 0.032, in: canvas), control: point(0.70, 0.000, in: canvas))
foil.addLine(to: point(0.708, 0.188, in: canvas))
foil.addLine(to: point(0.292, 0.188, in: canvas))
foil.addLine(to: point(0.278, 0.032, in: canvas))
foil.addQuadCurve(to: point(0.50, 0.004, in: canvas), control: point(0.30, 0.000, in: canvas))
foil.closeSubpath()
capCtx.addPath(foil)
capCtx.setFillColor(CGColor(gray: 0.55, alpha: 1))
capCtx.fillPath()
capCtx.saveGState()
capCtx.addPath(foil)
capCtx.clip()
capCtx.setFillColor(CGColor(gray: 0.40, alpha: 1))
capCtx.fill(CGRect(x: canvas.width * 0.60, y: canvas.height * 0.02, width: canvas.width * 0.16, height: canvas.height * 0.17))
capCtx.restoreGState()
save(capCtx, name: "capsule-shade.png")

let topCtx = context()
let top = CGRect(x: canvas.width * 0.33, y: canvas.height * 0.004, width: canvas.width * 0.34, height: canvas.height * 0.028)
topCtx.setFillColor(CGColor(gray: 0.78, alpha: 1))
topCtx.fillEllipse(in: top)
save(topCtx, name: "capsule-top.png")

let labelCtx = context()
let labelRect = CGRect(
    x: canvas.width * label.x0, y: canvas.height * label.y0,
    width: canvas.width * (label.x1 - label.x0),
    height: canvas.height * (label.y1 - label.y0)
)
labelCtx.setFillColor(CGColor(gray: 1, alpha: 1))
labelCtx.fill(labelRect)
save(labelCtx, name: "label-mask.png")

let hiCtx = context()
hiCtx.setFillColor(CGColor(gray: 1, alpha: 1))
hiCtx.addPath(facet)
hiCtx.fillPath()
save(hiCtx, name: "highlight.png")

let shadowCtx = context()
shadowCtx.setFillColor(CGColor(gray: 0, alpha: 0.22))
let shadow = CGRect(
    x: canvas.width * 0.18, y: canvas.height * 0.985,
    width: canvas.width * 1.15, height: canvas.height * 0.045
)
shadowCtx.translateBy(x: canvas.width * 0.15, y: 0)
shadowCtx.fillEllipse(in: shadow)
save(shadowCtx, name: "contact-shadow.png")

// Composite at the reference's pixel size, beside a crop of B.
let refRep = NSBitmapImageRep(data: NSImage(contentsOf: referenceURL)!.tiffRepresentation!)!
let cropW = Int(refBodyWidth)
let cropH = Int(refHeight)
func refPixel(_ x: Int, _ y: Int) -> (UInt8, UInt8, UInt8) {
    var p = [0, 0, 0, 0]
    refRep.getPixel(&p, atX: x, y: y)
    return (UInt8(p[0]), UInt8(p[1]), UInt8(p[2]))
}

let compareW = cropW * 2 + 24
let compareH = cropH
let compare = CGContext(
    data: nil, width: compareW, height: compareH, bitsPerComponent: 8, bytesPerRow: 0,
    space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
)!
compare.setFillColor(CGColor(srgbRed: 0.93, green: 0.91, blue: 0.88, alpha: 1))
compare.fill(CGRect(x: 0, y: 0, width: compareW, height: compareH))
// Reference crop, flipped into the top-left of this bottom-left context.
if let data = compare.data {
    let buf = data.bindMemory(to: UInt8.self, capacity: compareW * compareH * 4)
    for y in 0..<cropH {
        for x in 0..<cropW {
            let c = refPixel(Int(refBodyLeft) + x, Int(refTop) + y)
            let dy = y
            let i = (dy * compareW + x) * 4
            buf[i] = c.0
            buf[i + 1] = c.1
            buf[i + 2] = c.2
            buf[i + 3] = 255
        }
    }
}

// Vector on the right, same pixel size. Draw in a flipped sub-context by translating.
compare.saveGState()
compare.translateBy(x: CGFloat(cropW + 24), y: CGFloat(compareH))
compare.scaleBy(x: 1, y: -1)
let box = CGRect(x: 0, y: 0, width: cropW, height: cropH)
compare.setFillColor(CGColor(srgbRed: 0.15, green: 0.14, blue: 0.15, alpha: 0.20))
compare.fillEllipse(in: CGRect(x: Double(cropW) * 0.05, y: Double(cropH) * 0.97, width: Double(cropW) * 1.2, height: Double(cropH) * 0.035))
compare.addPath(silhouette(in: box))
compare.setFillColor(CGColor(srgbRed: 54/255, green: 50/255, blue: 52/255, alpha: 1))
compare.fillPath()
let facetSmall = CGMutablePath()
facetSmall.move(to: point(0.16, 0.300, in: box))
facetSmall.addLine(to: point(0.38, 0.308, in: box))
facetSmall.addLine(to: point(0.28, 0.358, in: box))
facetSmall.addLine(to: point(0.13, 0.346, in: box))
facetSmall.closeSubpath()
compare.saveGState()
compare.addPath(silhouette(in: box))
compare.clip()
compare.setFillColor(CGColor(srgbRed: 42/255, green: 38/255, blue: 40/255, alpha: 1))
compare.fill(CGRect(x: box.width * 0.88, y: box.height * 0.39, width: box.width * 0.14, height: box.height * 0.56))
compare.setFillColor(CGColor(srgbRed: 122/255, green: 116/255, blue: 124/255, alpha: 1))
compare.addPath(facetSmall)
compare.fillPath()
compare.restoreGState()
let foilSmall = CGMutablePath()
foilSmall.move(to: point(0.50, 0.000, in: box))
foilSmall.addLine(to: point(0.722, 0.031, in: box))
foilSmall.addLine(to: point(0.708, 0.195, in: box))
foilSmall.addLine(to: point(0.292, 0.195, in: box))
foilSmall.addLine(to: point(0.278, 0.031, in: box))
foilSmall.closeSubpath()
compare.addPath(foilSmall)
compare.setFillColor(CGColor(srgbRed: 151/255, green: 61/255, blue: 61/255, alpha: 1))
compare.fillPath()
compare.setFillColor(CGColor(srgbRed: 176/255, green: 84/255, blue: 78/255, alpha: 1))
compare.fillEllipse(in: CGRect(x: box.width * 0.34, y: box.height * 0.004, width: box.width * 0.32, height: box.height * 0.026))
compare.setFillColor(CGColor(srgbRed: 233/255, green: 214/255, blue: 189/255, alpha: 1))
compare.fill(CGRect(x: box.width * 0.30, y: box.height * 0.140, width: box.width * 0.40, height: box.height * 0.026))
compare.setFillColor(CGColor(srgbRed: 236/255, green: 226/255, blue: 200/255, alpha: 1))
compare.fill(CGRect(x: box.width * 0.03, y: box.height * 0.473, width: box.width * 0.94, height: box.height * 0.337))
compare.restoreGState()

let compareImage = compare.makeImage()!
let comparePNG = NSBitmapImageRep(cgImage: compareImage).representation(using: .png, properties: [:])!
try! comparePNG.write(to: outDir.appending(path: "compare-reference.png"))
print("wrote compare")

let metrics: [String: Any] = [
    "source": "Design/References/bottle-reference.jpg",
    "sourcePixels": ["width": 682, "height": 1024],
    "body": [
        "left": refBodyLeft, "width": refBodyWidth,
        "top": refTop, "height": refHeight,
        "aspectHeightOverWidth": refHeight / refBodyWidth
    ],
    "label": ["x0": label.x0, "x1": label.x1, "y0": label.y0, "y1": label.y1],
    "rightEdge": rightEdge.map { ["x": $0.0, "y": $0.1] },
    "note": "Aspect is 3.93 from the pixels in B. The 4.5 guide does not match this file. The runtime path in BordeauxMaster matches rightEdge."
]
let data = try JSONSerialization.data(withJSONObject: metrics, options: [.prettyPrinted, .sortedKeys])
try data.write(to: repo.appending(path: "Design/Bottles/bordeaux/metrics.json"))
print("metrics aspect", refHeight / refBodyWidth)
