import Foundation

/// These are catalog types, separate from the user's sensory description of the color.
enum WineKind: String, Sendable {
    case red = "Red", white = "White", rose = "Rosé", sparkling = "Sparkling"

    init?(code: String) {
        switch code {
        case "r": self = .red
        case "w": self = .white
        case "p": self = .rose
        case "s": self = .sparkling
        default: return nil
        }
    }

    private static let markers: [WineKind: [String]] = [
        .red: ["red wine", "vin rouge", "vino tinto", "vino rosso", "vinho tinto", "rotwein",
               "红葡萄酒", "紅葡萄酒", "干红", "乾紅", "赤ワイン"],
        .white: ["white wine", "vin blanc", "vino blanco", "vino bianco", "vinho branco", "weisswein",
                 "白葡萄酒", "干白", "乾白", "白ワイン"],
        .rose: ["rose wine", "vin rose", "vino rosato", "vino rosado", "rosado", "rosato", "rosewein",
                "桃红", "桃紅", "粉红葡萄酒", "粉紅葡萄酒", "ロゼ"],
        .sparkling: ["sparkling", "champagne", "prosecco", "cava", "cremant", "spumante", "sekt", "mousseux",
                     "espumante", "espumoso", "pet nat", "petillant naturel", "franciacorta", "起泡", "气泡酒",
                     "氣泡酒", "香槟", "香檳", "シャンパン"]
    ]

    static func printed(on lines: [String]) -> WineKind? {
        var kinds = Set<WineKind>()
        for line in lines {
            let key = line.labelKey
            // 桃红葡萄酒 contains 红葡萄酒. Remove only the overlapping
            // characters so a separate, contradictory color still counts.
            let redKey = key.replacingOccurrences(of: "桃红", with: "桃")
                .replacingOccurrences(of: "桃紅", with: "桃")
                .replacingOccurrences(of: "粉红", with: "粉")
                .replacingOccurrences(of: "粉紅", with: "粉")
            for (kind, phrases) in markers {
                let source = kind == .red ? redKey : key
                if phrases.contains(where: { source.containsLabelPhrase($0) }) { kinds.insert(kind) }
            }
            switch key {
            case "rouge", "rosso", "tinto", "red": kinds.insert(.red)
            case "blanc", "bianco", "blanco", "white": kinds.insert(.white)
            case "rose", "dry rose", "brut rose", "rose brut": kinds.insert(.rose)
            default:
                if key.hasSuffix(" rose") && line.lowercased().contains("rosé") { kinds.insert(.rose) }
            }
        }
        // LWIN groups sparkling rosé with other sparkling wines.
        if kinds.contains(.sparkling) { return .sparkling }
        return kinds.count == 1 ? kinds.first : nil
    }

    static var descriptors: Set<String> { Set(markers.values.flatMap { $0 }) }
}

extension String {
    /// The receiver and phrase are already folded. Chinese and Japanese labels
    /// often have no spaces between variety, sweetness and wine type.
    func containsLabelPhrase(_ phrase: String) -> Bool {
        if phrase.first?.isASCII == false { return contains(phrase) }
        return (" " + self + " ").contains(" " + phrase + " ")
    }
}

enum LabelVocabulary {
    /// Preserve the spelling on the label. Group synonyms to avoid duplicates.
    private static let varieties = [
        ["Cabernet Sauvignon", "赤霞珠"], ["Cabernet Franc", "品丽珠", "品麗珠"],
        ["Pinot Noir", "Spätburgunder", "黑皮诺", "黑皮諾"], ["Merlot", "梅洛", "美乐"],
        ["Syrah", "Shiraz", "西拉", "设拉子"], ["Malbec", "马尔贝克", "馬爾貝克"],
        ["Gamay", "佳美"], ["Nebbiolo", "内比奥罗"], ["Grenache", "Garnacha", "歌海娜"],
        ["Tempranillo", "丹魄"], ["Sangiovese", "桑娇维塞"], ["Zinfandel", "Primitivo", "仙粉黛"],
        ["Mourvèdre", "Monastrell", "慕合怀特"], ["Carménère", "佳美娜"], ["Pinotage", "皮诺塔吉"],
        ["Petit Verdot", "小维多"], ["Cinsault", "神索"], ["Barbera", "巴贝拉"],
        ["Carignan", "佳丽酿"], ["Nerello Mascalese"], ["Nero d'Avola"], ["Touriga Nacional"],
        ["Chardonnay", "霞多丽", "霞多麗"], ["Sauvignon Blanc", "长相思", "長相思", "白苏维翁"],
        ["Riesling", "雷司令", "丽丝玲"], ["Pinot Grigio", "Pinot Gris", "Grauburgunder", "灰皮诺", "灰皮諾"],
        ["Chenin Blanc", "白诗南", "白詩南"], ["Viognier", "维欧尼", "维奥涅", "維歐尼"],
        ["Gewürztraminer", "Gewuerztraminer", "琼瑶浆", "瓊瑤漿"], ["Sémillon", "赛美蓉", "赛美容"],
        ["Sauvignon Gris", "灰苏维翁"], ["Albariño", "Alvarinho", "阿尔巴利诺"],
        ["Grüner Veltliner", "Gruener Veltliner", "绿维特利纳", "绿维特林纳"],
        ["Moscato", "Muscat", "Moscatel", "麝香葡萄"], ["Vermentino", "维蒙蒂诺"],
        ["Garganega", "卡尔卡耐卡"], ["Furmint", "富尔民特"], ["Koshu", "甲州"],
        ["Pinot Blanc", "Weissburgunder", "白皮诺"], ["Melon de Bourgogne"], ["Verdejo", "弗德乔"],
        ["Glera", "格雷拉"], ["Pinot Meunier", "Meunier", "莫尼耶"], ["Macabeo", "Macabeu", "Viura"],
        ["Xarel·lo", "Xarello"], ["Parellada"], ["Aligoté", "阿里高特"], ["Marsanne", "玛珊"],
        ["Roussanne", "瑚珊"], ["Assyrtiko"], ["Torrontés"], ["Silvaner"], ["Trebbiano"],
    ]

    private static let aliases = varieties.enumerated().flatMap { index, spellings in
        spellings.map { (id: index, key: $0.labelKey, display: $0) }
    }

    static func grapes(in lines: [String]) -> [String] {
        var result: [String] = []
        var seen = Set<Int>()
        for line in lines {
            let key = line.labelKey
            let padded = " " + key + " "
            var hits: [(offset: String.Index, id: Int, display: String)] = []
            for alias in aliases where !seen.contains(alias.id) {
                let phrase = alias.key.first?.isASCII == false ? alias.key : " " + alias.key + " "
                if let range = padded.range(of: phrase) {
                    hits.append((range.lowerBound, alias.id, alias.display))
                }
            }
            hits.sort { $0.offset < $1.offset }
            for hit in hits where seen.insert(hit.id).inserted { result.append(hit.display) }
        }
        return result
    }

    static let producerPrefixes: Set<String> = [
        "chateau", "domaine", "maison", "bodega", "bodegas", "tenuta", "weingut", "cantina", "quinta"
    ]

    private static let descriptors: Set<String> = WineKind.descriptors.union(producerPrefixes).union([
        "wine", "vin", "vino", "葡萄酒", "干白葡萄酒", "干红葡萄酒", "干型白葡萄酒", "干型红葡萄酒",
        "桃红葡萄酒", "桃紅葡萄酒", "粉红葡萄酒", "粉紅葡萄酒", "干型桃红葡萄酒", "起泡酒", "起泡葡萄酒", "桃红起泡酒", "香槟酒",
        "香檳酒", "干型", "半干型", "red", "white", "rouge", "blanc", "rosso", "tinto", "rose", "bianco",
        "blanco", "dry red wine", "dry white wine", "dry rose", "dry rose wine", "dry", "trocken",
        "sparkling wine", "sparkling white wine", "sparkling rose", "sparkling rose wine",
        "vin mousseux", "vino spumante", "brut", "brut nature", "extra brut", "extra dry", "demi sec",
        "brut rose", "rose brut", "rose champagne", "champagne rose", "champagne brut rose", "blanc de blancs", "blanc de noirs", "champagne brut", "nv", "non vintage",
        "grand cru", "grand cru classe", "premier cru", "premier cru classe", "reserve", "reserva", "riserva",
        "france", "italia", "italy", "espana", "spain", "germany", "australia", "new zealand"
    ])

    static func isDescriptor(_ key: String) -> Bool { descriptors.contains(key) }

    static func isBoilerplate(_ line: String) -> Bool {
        let key = line.labelKey
        return ["bottled", "contains", "product of", "produit de", "sulfite", "sulphite", "sulfitos",
                "mis en bouteille", "imbottigliato", "embotellado", "abgefullt", "imported by",
                "government warning", "depuis", "since", "founded", "established", "fonde", "est",
                "净含量", "保质期", "灌装", "生产日期", "原产国", "进口商", "酒精度"]
            .contains { key.containsLabelPhrase($0) } || line.lowercased().contains("www.")
    }

    static func validTitle(_ line: String) -> Bool {
        let key = line.labelKey
        if key.wholeMatch(of: #/(?:[0-9]+)(?: [0-9]+)? ?(?:ml|cl|l|毫升)/#) != nil { return false }
        if key.contains("葡萄酒") && aliases.contains(where: { key.hasPrefix($0.key) }) { return false }
        return (2...100).contains(line.count) && line.contains(where: \.isLetter)
            && !isDescriptor(key) && !isBoilerplate(line)
            && !aliases.contains { $0.key == key }
            && !line.contains("%") && !key.hasPrefix("appellation ")
            && !["750", "75 cl", "75cl", "vol", "alc"].contains { key.containsLabelPhrase($0) }
    }
}
