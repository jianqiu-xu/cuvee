// swift Design/Cabinet.swift --draw   (create missing source layers)
// swift Design/Cabinet.swift          (import the artist's layers and update guides)
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let catalog = root.appendingPathComponent("Cuvee/Assets.xcassets")
let home = root.appendingPathComponent("Design/Assets/Cabinet")
let layers = home.appendingPathComponent("Layers")
let guides = home.appendingPathComponent("Guides")
let fileManager = FileManager.default
for url in [layers, guides] { try fileManager.createDirectory(at: url, withIntermediateDirectories: true) }

let shelf = CGRect(x: 0, y: 0, width: 1600, height: 780)
let cell = CGRect(x: 0, y: 0, width: 400, height: 780)
let bottle = CGRect(x: 25, y: 0, width: 350, height: 672)
let front: CGFloat = 680
let slope: CGFloat = (571.1 - 277.7) / (1094.7 - 111.9)
let space = CGColorSpace(name: CGColorSpace.sRGB)!
typealias Point = (CGFloat, CGFloat)
func canvas(_ bounds: CGRect, _ draw: (CGContext) -> Void) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(bounds.width), height: Int(bounds.height), bitsPerComponent: 8,
                        bytesPerRow: Int(bounds.width)*4, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.translateBy(x: 0, y: bounds.height)
    ctx.scaleBy(x: 1, y: -1)
    draw(ctx)
    return ctx.makeImage()!
}
func write(_ image: CGImage, _ url: URL) throws {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { fatalError("Can't create \(url)") }
    CGImageDestinationAddImage(dest, image, nil)
    guard CGImageDestinationFinalize(dest) else { fatalError("Can't save \(url)") }
}
func read(_ url: URL, _ bounds: CGRect) -> CGImage {
    guard let src = CGImageSourceCreateWithURL(url as CFURL, nil),
          let img = CGImageSourceCreateImageAtIndex(src, 0, nil),
          img.width == Int(bounds.width), img.height == Int(bounds.height)
    else { fatalError("\(url.lastPathComponent) must be \(Int(bounds.width)) × \(Int(bounds.height))") }
    return img
}
extension CGContext {
    func ink(_ rgb: Int, _ alpha: CGFloat) {
        setFillColor(red: CGFloat(rgb >> 16)/255, green: CGFloat((rgb >> 8) & 255)/255, blue: CGFloat(rgb & 255)/255, alpha: alpha)
    }
    func shape(_ rgb: Int, _ points: [Point], _ alpha: CGFloat = 1) {
        ink(rgb,alpha)
        addLines(between: points.map { CGPoint(x:$0.0, y:$0.1) })
        closePath()
        fillPath()
    }
    func band(_ rgb: Int, _ y: CGFloat, _ height: CGFloat, _ alpha: CGFloat = 1) {
        ink(rgb,alpha)
        fill(CGRect(x:0,y:y,width:1600,height:height))
    }
    func image(_ image: CGImage, _ rect: CGRect) {
        saveGState()
        translateBy(x: 0, y: rect.minY + rect.maxY)
        scaleBy(x:1,y:-1)
        draw(image,in:rect)
        restoreGState()
    }
    func oval(_ rgb: Int, _ bounds: CGRect, _ alpha: CGFloat, angle: CGFloat = 0) {
        saveGState()
        translateBy(x:bounds.midX,y:bounds.midY)
        rotate(by:angle)
        ink(rgb,alpha)
        fillEllipse(in:bounds.offsetBy(dx:-bounds.midX,dy:-bounds.midY))
        restoreGState()
    }
}

var originals = [CGImage]()
func layer(_ name: String, _ bounds: CGRect = shelf, draw: (CGContext) -> Void) throws {
    let url = layers.appendingPathComponent(name+".png")
    if CommandLine.arguments.contains("--draw"), !fileManager.fileExists(atPath:url.path) {
        try write(canvas(bounds, draw), url)
    }
    originals.append(read(url,bounds))
}
// x at the divider centre is half a slot left of the bottle axis.
func divider(_ n: Int, _ y: CGFloat) -> CGFloat {
    CGFloat(n)*cell.width + bottle.minX + 277.7*0.5 - cell.width/2 + (1094.7*0.5 - y)*slope
}
try layer("01-Back") { c in
    c.band(0x67442F,0,780)
    c.band(0x503328,0,34)
    c.band(0x58392A,34,23)
}
try layer("02-Deck") { c in
    c.band(0xC89059,136,544)
    c.band(0xD49E65,400,280)
    for n in -1...4 {
        let x = divider(n,680)
        c.shape(0xE3AA70,[(x,680),(x+88,382),(x+488,382),(x+400,680)],0.48)
        c.shape(0xF1BE80,[(x,680),(x+42,537),(x+441,537),(x+400,680)],0.47)
    }
}
try layer("03-Recess") { c in
    c.band(0x845637,136,94)
    c.band(0xA16C44,230,112)
    for n in -1...4 {
        let a = divider(n,136), b = divider(n,680)
        c.shape(0x51291B,[(a-10,136),(a+154,136),(b+96,680),(b-10,680)],0.27)
        c.shape(0x5D3523,[(a-6,136),(a+52,136),(b+46,680),(b-6,680)],0.34)
        c.shape(0xFFE4A8,[(b+286,625),(b+365,624),(b+351,629)],0.4)
    }
}
try layer("04-Dividers") { c in
    for n in -1...4 {
        let a = divider(n,24), b = divider(n,680)
        c.shape(0xCB8951,[(a-16,24),(a+18,24),(b+19,680),(b-19,680)])
    }
}
try layer("05-Edges") { c in
    for n in -1...4 {
        let a = divider(n,24), b = divider(n,680)
        c.shape(0xEBB577,[(a-16,24),(a+11,24),(b+11,680),(b-19,680)])
        c.shape(0xFFD9A0,[(a-16,24),(a-10,24),(b-12,680),(b-19,680)])
        c.shape(0xF9CB90,[(a-16,24),(a+18,24),(a+16,32),(a-18,32)])
    }
}
try layer("06-Sides") { c in
    for n in -1...4 {
        let a = divider(n,24), b = divider(n,680)
        c.shape(0x996036,[(a+14,24),(a+25,137),(b+30,680),(b+12,680)])
        c.shape(0x75452A,[(a+14,24),(a+25,137),(divider(n,320)+24,320),(divider(n,320)+14,320)],0.44)
    }
}
try layer("07-Rail") { c in
    c.band(0xE6A565,front,81)
    c.band(0xF8C98B,front,14)
    c.band(0xFFDEA3,694,5)
    c.band(0xC78C54,700,56)
    c.band(0xB67945,741,15)
    for x:CGFloat in [32,632,1210] {
        c.shape(0xE2AB72,[(x,715),(x+134,716),(x+200,719),(x+40,719)],0.75)
        c.shape(0xAE7249,[(x+160,727),(x+172,724),(x+242,726),(x+172,730)],0.57)
    }
}
try layer("08-RailShade") { c in
    c.band(0x8C5430,755,10)
    c.band(0x573527,765,15)
}
try layer("09-Cast",cell) { c in
    let a = divider(1,24) - 17, b = divider(1,680) - 20
    c.addLines(between: [CGPoint(x: 0,y: 0), CGPoint(x: a,y:24), CGPoint(x:b,y:680), CGPoint(x:0,y:680)])
    c.closePath()
    c.clip()
    c.shape(0x311B17,[(88,556),(164,267),(275,84),(350,80),(352,185),(395,233),(359,564),(300,644),(169,650)],0.29)
    c.oval(0x321913,CGRect(x:83,y:470,width:276,height:192),0.22,angle:0.18)
}
try layer("10-Contact",cell) { c in
    c.oval(0x341F19,CGRect(x:42,y:575,width:274,height:98),0.52,angle:0.12)
    c.oval(0x2C1816,CGRect(x:58,y:606,width:234,height:58),0.65,angle:0.125)
}

func composite(_ range: Range<Int>, _ bounds: CGRect) -> CGImage {
    canvas(bounds) { c in for index in range { c.image(originals[index],bounds) } }
}
func asset(_ name: String, _ image: CGImage) throws {
    let folder = catalog.appendingPathComponent(name+".imageset")
    try fileManager.createDirectory(at:folder,withIntermediateDirectories:true)
    try write(image,folder.appendingPathComponent("image.png"))
    let info = """
    {
      "images" : [{ "filename" : "image.png", "idiom" : "universal" }],
      "info" : { "author" : "Cuvee", "version" : 1 }
    }
    """
    try (info+"\n").write(to:folder.appendingPathComponent("Contents.json"),atomically:true,encoding:.utf8)
}
let back = composite(0..<6,shelf)
let rail = composite(6..<8,shelf)
let shadow = composite(8..<10,cell)
try asset("CabinetBack",back)
try asset("CabinetRail",rail)
try asset("CabinetShadow",shadow)
let art = read(catalog.appendingPathComponent("BottleArtwork.imageset/image.png"), CGRect(x:0,y:0,width:700,height:1344))
for mode in ["Empty","Bottles","Alignment"] {
    let preview = canvas(shelf) { c in
        c.image(back,shelf)
        for i in 0..<4 {
            let x = CGFloat(i)*cell.width
            if mode != "Empty" {
                c.image(shadow, cell.offsetBy(dx:x,dy:0))
                c.image(art, bottle.offsetBy(dx:x,dy:0))
            }
            if mode == "Alignment" {
                let a = divider(i,0)+200, b = divider(i,680)+200
                c.shape(0x46E6DD,[(a-2,0),(a+2,0),(b+2,680),(b-2,680)])
                c.shape(0xFFFFFF,[(x,0),(x+2,0),(x+2,680),(x,680)],0.7)
            }
        }
        c.image(rail,shelf)
    }
    try write(preview,guides.appendingPathComponent(mode+".png"))
}
