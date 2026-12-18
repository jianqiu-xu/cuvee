import SwiftUI
import CoreText

struct WineTypography: DynamicProperty {
    @ScaledMetric(relativeTo: .title) var titleSize = 32.0
    @ScaledMetric(relativeTo: .title2) private var scoreSize = 26.0
    @ScaledMetric(relativeTo: .subheadline) private var vintageSize = 14.0

    var score: Font { .system(size: scoreSize, weight: .bold, design: .rounded) }
    var vintage: Font { .system(size: vintageSize, weight: .semibold, design: .rounded) }
    func title(_ text: String, compact: Bool = false) -> Font {
        .wineTitle(size: compact ? titleSize * 26 / 32 : titleSize, text: text)
    }
}

extension Font {
    static let wineProducer = Font.subheadline.weight(.medium)
    static let wineInfo = Font.subheadline
    static let fieldLabel = Font.caption2.weight(.semibold)
    static let primaryAction = Font.body.weight(.medium)
    static let compactAction = Font.subheadline.weight(.medium)
    static let supportingText = Font.footnote

    private static func registerFace(_ file: String, extension ext: String) -> String? {
        guard let url = Bundle.main.url(forResource: file, withExtension: ext),
              let data = CGDataProvider(url: url as CFURL),
              let face = CGFont(data), let name = face.postScriptName as String? else { return nil }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return UIFont(name: name, size: 20)?.fontName
    }

    // Songti SC is optional on iOS. Register our offline face only for text that needs it.
    private static let songFace = registerFace("NotoSerifSC-Regular", extension: "otf")

    static func songFaceName(for text: String) -> String? {
        guard text.unicodeScalars.contains(where: { $0.properties.isIdeographic }) else { return nil }
        return songFace
    }

    // Keep one font while typing so composing Chinese never resets the cursor.
    static var memoryInputFont: UIFont {
        let base = UIFont.systemFont(ofSize: 20).fontDescriptor
        var descriptor = base.withDesign(.serif) ?? base
        if let songFace {
            descriptor = descriptor.addingAttributes([
                .cascadeList: [UIFontDescriptor(name: songFace, size: 20)]
            ])
        }
        return UIFontMetrics(forTextStyle: .title3).scaledFont(for: UIFont(descriptor: descriptor, size: 20))
    }

    static func memoryText(for text: String) -> Font {
        if let name = songFaceName(for: text) {
            return .custom(name, size: 20, relativeTo: .title3)
        }
        return .cuveeSerif(.title3)
    }

    private static let wineFace: UIFontDescriptor? = {
        guard let name = registerFace("BodoniModa-Italic", extension: "ttf") else { return nil }
        return UIFontDescriptor(name: name, size: 30).addingAttributes([
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [
                0x77676874: 900, // wght
                0x6F70737A: 14   // opsz
            ]
        ])
    }()

    // The caller already scales the title for Dynamic Type.
    static func wineTitle(size: CGFloat, text: String) -> Font {
        if text.unicodeScalars.contains(where: { $0.properties.isIdeographic }) {
            return .system(size: size, weight: .semibold)
        }
        guard let wineFace else { return .system(size: size, weight: .black, design: .serif).italic() }
        return Font(UIFont(descriptor: wineFace, size: size))
    }
}
