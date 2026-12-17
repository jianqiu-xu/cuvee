// Run from the repository root with "swift Design/ImportBottle.swift".
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let width = 1000, height = 1500
let canvas = CGRect(x: 0, y: 0, width: width, height: height)
let catalog = root.appendingPathComponent("Cuvee/Assets.xcassets")
let info = """
{
  "images" : [{ "filename" : "image.png", "idiom" : "universal" }],
  "info" : { "author" : "xcode", "version" : 1 }
}

"""

func load(_ name: String) -> CGContext {
    let url = root.appendingPathComponent("Design/Assets/Bottles/\(name)")
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
          image.width == width, image.height == height,
          let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8,
                                  bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { fatalError("Expected a 1000 × 1500 image at \(url.path)") }
    context.draw(image, in: canvas)
    return context
}

func save(_ context: CGContext, as name: String, crop: CGRect) throws {
    let folder = catalog.appendingPathComponent("\(name).imageset")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let output = folder.appendingPathComponent("image.png")
    guard let image = context.makeImage()?.cropping(to: crop),
          let writer = CGImageDestinationCreateWithURL(output as CFURL, UTType.png.identifier as CFString, 1, nil)
    else { fatalError("Cannot encode \(name)") }
    CGImageDestinationAddImage(writer, image, nil)
    guard CGImageDestinationFinalize(writer) else { fatalError("Cannot write \(name)") }
    try info.write(to: folder.appendingPathComponent("Contents.json"), atomically: true, encoding: .utf8)
}

// Project each flat layer's distance from white onto its ink color to recover
// anti-aliased edges and suppress the JPEG noise at both ends.
func removeWhiteBackground(_ context: CGContext, ink: Int) {
    let pixels = context.data!.assumingMemoryBound(to: UInt8.self)
    let rgb = [ink >> 16, (ink >> 8) & 255, ink & 255]
    let delta = rgb.map { 255 - $0 }
    let norm = delta.reduce(0) { $0 + $1 * $1 }
    for i in stride(from: 0, to: width * height * 4, by: 4) {
        var dot = 0
        for c in 0..<3 { dot += (255 - Int(pixels[i+c])) * delta[c] }
        let coverage = min(255, dot * 255 / norm)
        let alpha = max(0, min(255, (coverage - 40) * 255 / 175))
        pixels[i+3] = UInt8(alpha)
        for c in 0..<3 {
            pixels[i+c] = UInt8((rgb[c] * alpha + 127) / 255)
        }
    }
}

func importBottle(folder: String, prefix: String, crop: CGRect, artwork: String,
                  layers: [(file: String, name: String, ink: Int)]) throws {
    var silhouette = [UInt8](repeating: 0, count: width * height)
    for layer in layers {
        let context = load("\(folder)/\(layer.file)")
        removeWhiteBackground(context, ink: layer.ink)
        // The standing foil extends past the neck. The reclining glass already
        // includes the whole silhouette, including the foil.
        if layer.name == "Glass" || (folder == "Standing" && layer.name == "Capsule") {
            let pixels = context.data!.assumingMemoryBound(to: UInt8.self)
            for i in silhouette.indices {
                silhouette[i] = max(silhouette[i], pixels[i * 4 + 3])
            }
        }
        try save(context, as: prefix + layer.name, crop: crop)
    }

    let master = load("\(folder)/\(artwork)")
    let full = master.data!.assumingMemoryBound(to: UInt8.self)
    for i in silhouette.indices {
        let alpha = silhouette[i]
        for c in 0..<3 {
            let index = i * 4 + c
            full[index] = UInt8(max(0, Int(full[index]) - (255 - Int(alpha))))
        }
        full[i * 4 + 3] = alpha
    }
    try save(master, as: prefix + "Artwork", crop: crop)
}

try importBottle(
    folder: "Reclining", prefix: "Bottle", crop: CGRect(x: 135, y: 100, width: 700, height: 1344),
    artwork: "Artwork.png",
    layers: [
        ("Glass.png", "Glass", 0x383234), ("GlassShade.png", "GlassShade", 0x6B625B),
        ("Base.png", "Base", 0x191516), ("Capsule.png", "Capsule", 0xA14C40),
        ("CapsuleShade.png", "CapsuleShade", 0x67231A), ("CapsuleHighlight.png", "CapsuleHighlight", 0xC48179),
        ("Label.png", "Label", 0xEEE0C5), ("LabelShade.png", "LabelShade", 0xDBCEAF)
    ]
)

try importBottle(
    folder: "Standing", prefix: "StandingBottle", crop: CGRect(x: 332, y: 104, width: 336, height: 1340),
    artwork: "Artwork.jpg",
    layers: [
        ("Glass.png", "Glass", 0x373233),
        ("GlassShade.jpg", "GlassShade", 0x6B6359),
        ("Capsule.jpg", "Capsule", 0x965144),
        ("CapsuleShade.jpg", "CapsuleShade", 0x602720),
        ("CapsuleHighlight.jpg", "CapsuleHighlight", 0xBC817B),
        ("Label.jpg", "Label", 0xEDE1C7),
        ("LabelShade.jpg", "LabelShade", 0xD9CEB2)
    ]
)
