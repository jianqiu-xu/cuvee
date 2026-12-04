import AppKit
import Foundation

// Rasterizes the approved reclining-bottle SVGs. Asset catalogs drop clip-path,
// group opacity and strokes, so the app uses these PNGs and keeps the vectors here.

let folder = URL(fileURLWithPath: CommandLine.arguments[1])
let outDir = URL(fileURLWithPath: CommandLine.arguments[2])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

let viewW: CGFloat = 145
let viewH: CGFloat = 258
let viewMinY: CGFloat = 12

func parsePath(_ d: String) -> CGPath {
    let path = CGMutablePath()
    var i = d.startIndex
    func skip() {
        while i < d.endIndex, " \n\t\r,".contains(d[i]) { i = d.index(after: i) }
    }
    func readNum() -> CGFloat? {
        skip()
        guard i < d.endIndex else { return nil }
        let start = i
        if d[i] == "+" || d[i] == "-" { i = d.index(after: i) }
        var saw = false
        while i < d.endIndex, d[i].isNumber || d[i] == "." {
            saw = true
            i = d.index(after: i)
        }
        if i < d.endIndex, d[i] == "e" || d[i] == "E" {
            i = d.index(after: i)
            if i < d.endIndex, d[i] == "+" || d[i] == "-" { i = d.index(after: i) }
            while i < d.endIndex, d[i].isNumber { i = d.index(after: i) }
        }
        guard saw, let value = Double(d[start..<i]) else {
            i = start
            return nil
        }
        return CGFloat(value)
    }

    var cmd: Character = "M"
    var cx: CGFloat = 0, cy: CGFloat = 0
    var sx: CGFloat = 0, sy: CGFloat = 0
    while true {
        skip()
        if i >= d.endIndex { break }
        if d[i].isLetter {
            cmd = d[i]
            i = d.index(after: i)
        }
        let relative = cmd.isLowercase
        switch Character(cmd.uppercased()) {
        case "M":
            guard let x = readNum(), let y = readNum() else { return path }
            let px = relative ? cx + x : x
            let py = relative ? cy + y : y
            path.move(to: CGPoint(x: px, y: py))
            cx = px; cy = py; sx = px; sy = py
            cmd = relative ? "l" : "L"
        case "L":
            guard let x = readNum(), let y = readNum() else { return path }
            let px = relative ? cx + x : x
            let py = relative ? cy + y : y
            path.addLine(to: CGPoint(x: px, y: py))
            cx = px; cy = py
        case "H":
            guard let x = readNum() else { return path }
            let px = relative ? cx + x : x
            path.addLine(to: CGPoint(x: px, y: cy))
            cx = px
        case "V":
            guard let y = readNum() else { return path }
            let py = relative ? cy + y : y
            path.addLine(to: CGPoint(x: cx, y: py))
            cy = py
        case "C":
            guard let x1 = readNum(), let y1 = readNum(),
                  let x2 = readNum(), let y2 = readNum(),
                  let x = readNum(), let y = readNum() else { return path }
            let p1 = CGPoint(x: relative ? cx + x1 : x1, y: relative ? cy + y1 : y1)
            let p2 = CGPoint(x: relative ? cx + x2 : x2, y: relative ? cy + y2 : y2)
            let p = CGPoint(x: relative ? cx + x : x, y: relative ? cy + y : y)
            path.addCurve(to: p, control1: p1, control2: p2)
            cx = p.x; cy = p.y
        case "Q":
            guard let x1 = readNum(), let y1 = readNum(),
                  let x = readNum(), let y = readNum() else { return path }
            let c = CGPoint(x: relative ? cx + x1 : x1, y: relative ? cy + y1 : y1)
            let p = CGPoint(x: relative ? cx + x : x, y: relative ? cy + y : y)
            path.addQuadCurve(to: p, control: c)
            cx = p.x; cy = p.y
        case "Z":
            path.closeSubpath()
            cx = sx; cy = sy
        default:
            return path
        }
    }
    return path
}

func color(_ raw: String?, alpha: CGFloat) -> CGColor? {
    guard var hex = raw, hex != "none" else { return nil }
    if hex == "white" { hex = "#ffffff" }
    guard hex.hasPrefix("#") else { return nil }
    let body = String(hex.dropFirst())
    let expanded = body.count == 3 ? body.map { "\($0)\($0)" }.joined() : body
    guard expanded.count == 6, let value = UInt32(expanded, radix: 16) else { return nil }
    return CGColor(
        red: CGFloat((value >> 16) & 0xff) / 255,
        green: CGFloat((value >> 8) & 0xff) / 255,
        blue: CGFloat(value & 0xff) / 255,
        alpha: alpha
    )
}

func urlID(_ value: String?) -> String? {
    guard let value, value.hasPrefix("url(#"), value.hasSuffix(")") else { return nil }
    return String(value.dropFirst(5).dropLast())
}

final class Drawer: NSObject, XMLParserDelegate {
    let context: CGContext
    let skipIDs: Set<String>
    var clips: [String: CGPath] = [:]
    var inDefs = 0
    var clipName: String?
    var opacity: [CGFloat] = [1]
    var fill: [String?] = [nil]
    var clip: [CGPath?] = [nil]

    init(context: CGContext, skipIDs: Set<String>) {
        self.context = context
        self.skipIDs = skipIDs
    }

    func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String] = [:]) {
        switch name {
        case "defs":
            inDefs += 1
        case "clipPath":
            clipName = attributes["id"]
        case "g":
            var nextOpacity = opacity.last ?? 1
            if let raw = attributes["opacity"], let value = Double(raw) { nextOpacity *= CGFloat(value) }
            var nextFill = fill.last ?? nil
            if let raw = attributes["fill"] { nextFill = raw }
            var nextClip = clip.last ?? nil
            if let id = urlID(attributes["clip-path"]) { nextClip = clips[id] }
            opacity.append(nextOpacity)
            fill.append(nextFill)
            clip.append(nextClip)
        case "path":
            let path = parsePath(attributes["d"] ?? "")
            if let clipName {
                clips[clipName] = path
                return
            }
            if inDefs > 0 { return }
            if let id = attributes["id"], skipIDs.contains(id) { return }
            var alpha = opacity.last ?? 1
            if let raw = attributes["opacity"], let value = Double(raw) { alpha *= CGFloat(value) }
            context.saveGState()
            if let mask = clip.last ?? nil { context.addPath(mask); context.clip() }
            let fillName = attributes["fill"] ?? fill.last ?? nil
            if let paint = color(fillName, alpha: alpha) {
                context.addPath(path)
                context.setFillColor(paint)
                context.fillPath()
            }
            if let paint = color(attributes["stroke"], alpha: alpha) {
                context.addPath(path)
                context.setStrokeColor(paint)
                context.setLineWidth(CGFloat(Double(attributes["stroke-width"] ?? "1") ?? 1))
                context.setLineCap(attributes["stroke-linecap"] == "round" ? .round : .butt)
                context.strokePath()
            }
            context.restoreGState()
        default:
            break
        }
    }

    func parser(_ parser: XMLParser, didEndElement name: String, namespaceURI: String?, qualifiedName: String?) {
        if name == "defs" { inDefs -= 1 }
        if name == "clipPath" { clipName = nil }
        if name == "g" {
            opacity.removeLast()
            fill.removeLast()
            clip.removeLast()
        }
    }
}

func render(svg: String, scale: CGFloat, skipIDs: Set<String> = []) -> NSImage {
    let width = Int(viewW * scale)
    let height = Int(viewH * scale)
    let colorSpace = CGColorSpaceCreateDeviceRGB()
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
        space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.clear(CGRect(x: 0, y: 0, width: width, height: height))
    context.translateBy(x: 0, y: CGFloat(height))
    context.scaleBy(x: scale, y: -scale)
    context.translateBy(x: 0, y: -viewMinY)
    context.setAllowsAntialiasing(true)
    context.setShouldAntialias(true)
    context.interpolationQuality = .high
    let drawer = Drawer(context: context, skipIDs: skipIDs)
    let parser = XMLParser(data: Data(svg.utf8))
    parser.delegate = drawer
    guard parser.parse() else { fatalError("SVG parse failed") }
    let cg = context.makeImage()!
    return NSImage(cgImage: cg, size: NSSize(width: width, height: height))
}

func writePNG(_ image: NSImage, _ name: String) {
    guard let tiff = image.tiffRepresentation,
          let rep = NSBitmapImageRep(data: tiff),
          let data = rep.representation(using: .png, properties: [:]) else { fatalError(name) }
    try! data.write(to: outDir.appendingPathComponent(name))
    print(name, rep.pixelsWide, rep.pixelsHigh, data.count)
}

let scale: CGFloat = 8
let names = [
    "contact_shadow", "glass_mask", "glass_shading", "capsule_mask", "capsule",
    "label_mask", "label_paper", "label_artwork", "bottle_base", "bottle_master"
]
for name in names {
    let svg = try String(contentsOf: folder.appendingPathComponent("\(name).svg"), encoding: .utf8)
    if name == "capsule" {
        writePNG(render(svg: svg, scale: scale), "capsule.png")
        writePNG(render(svg: svg, scale: scale, skipIDs: ["capsule-fill"]), "capsule_shade.png")
    } else if name == "label_paper" {
        writePNG(render(svg: svg, scale: scale), "label_paper.png")
        writePNG(render(svg: svg, scale: scale, skipIDs: ["label-paper"]), "label_shade.png")
    } else if name == "bottle_master" {
        writePNG(render(svg: svg, scale: 4), "bottle_master_rendered.png")
    } else {
        writePNG(render(svg: svg, scale: scale), "\(name).png")
    }
}

// Compare the renderer against the supplied master PNG at the SVG export size.
let master = NSImage(contentsOf: folder.appendingPathComponent("bottle_master.png"))!
let rendered = NSImage(contentsOf: outDir.appendingPathComponent("bottle_master_rendered.png"))!
func pixels(_ image: NSImage) -> (UnsafeMutablePointer<UInt8>, Int, Int) {
    let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
    var cg = rep.cgImage!
    if cg.width != rep.pixelsWide || cg.bitsPerPixel != 32 {
        let context = CGContext(
            data: nil, width: cg.width, height: cg.height, bitsPerComponent: 8,
            bytesPerRow: cg.width * 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        context.draw(cg, in: CGRect(x: 0, y: 0, width: cg.width, height: cg.height))
        cg = context.makeImage()!
    }
    let w = cg.width
    let h = cg.height
    let raw = UnsafeMutablePointer<UInt8>.allocate(capacity: w * h * 4)
    let context = CGContext(
        data: raw, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
        space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    )!
    context.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
    return (raw, w, h)
}
let (a, aw, ah) = pixels(master)
let (b, bw, bh) = pixels(rendered)
print("sizes", aw, ah, bw, bh)
var sum = 0
var n = 0
if aw == bw && ah == bh {
    for i in 0..<(aw * ah * 4) {
        sum += abs(Int(a[i]) - Int(b[i]))
        n += 1
    }
    print(String(format: "mean abs delta %.2f", Double(sum) / Double(n)))
}
