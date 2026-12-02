import Foundation

/// One plain sentence for a region and grape.
/// A chosen sentence is kept until the region or grape changes.
enum LessonLibrary {
    static func sentence(region: String, grape: String) -> String? {
        let region = normalize(region)
        let grape = normalize(grape)
        guard !region.isEmpty, !grape.isEmpty else { return nil }
        return entries.first { entry in
            matches(region, aliases: entry.regions) && matches(grape, aliases: entry.grapes)
        }?.sentence
    }

    static func sentenceToKeep(
        stored: String,
        wasChosen: Bool,
        baselineRegion: String,
        baselineGrape: String,
        region: String,
        grape: String
    ) -> String {
        if wasChosen,
           region.trimmed == baselineRegion.trimmed,
           grape.trimmed == baselineGrape.trimmed {
            return stored
        }
        return sentence(region: region, grape: grape) ?? ""
    }

    private struct Entry {
        var regions: [String]
        var grapes: [String]
        var sentence: String
    }

    private static func matches(_ text: String, aliases: [String]) -> Bool {
        aliases.contains { text.contains($0) }
    }

    private static func normalize(_ value: String) -> String {
        let folded = value.trimmed.folding(
            options: [.diacriticInsensitive, .caseInsensitive],
            locale: Locale(identifier: "en_US_POSIX")
        )
        let cleaned = folded.map { character -> Character in
            if character.isLetter || character.isNumber {
                return character
            }
            return " "
        }
        return String(cleaned).split(separator: " ").joined(separator: " ")
    }

    private static let entries: [Entry] = [
        Entry(
            regions: ["burgundy", "bourgogne", "cote d or", "cote de nuits", "cote de beaune"],
            grapes: ["pinot noir", "pinot nero"],
            sentence: "Pinot Noir from Burgundy often tastes of red cherry and earth, with a lighter body than Pinot grown somewhere warm."
        ),
        Entry(
            regions: ["burgundy", "bourgogne", "cote d or", "cote de nuits", "cote de beaune"],
            grapes: ["chardonnay"],
            sentence: "Chardonnay from Burgundy often tastes of apple and citrus, with a medium body and a clean finish."
        ),
        Entry(
            regions: ["champagne"],
            grapes: ["chardonnay"],
            sentence: "Chardonnay in Champagne often tastes of lemon and toasted bread, with fine bubbles and a dry finish."
        ),
        Entry(
            regions: ["champagne"],
            grapes: ["pinot noir", "pinot nero"],
            sentence: "Pinot Noir in Champagne often tastes of red apple and brioche, with a fuller feel than Chardonnay champagne."
        ),
        Entry(
            regions: ["bordeaux", "medoc", "haut medoc", "pauillac", "margaux", "saint julien", "saint estephe", "graves", "pessac"],
            grapes: ["cabernet sauvignon"],
            sentence: "Cabernet Sauvignon from Bordeaux often tastes of blackcurrant and cedar, with a firm, drying finish."
        ),
        Entry(
            regions: ["bordeaux", "saint emilion", "st emilion", "pomerol"],
            grapes: ["merlot"],
            sentence: "Merlot from Bordeaux often tastes of plum, with a softer body than Cabernet from the same place."
        ),
        Entry(
            regions: ["napa", "napa valley"],
            grapes: ["cabernet sauvignon"],
            sentence: "Cabernet Sauvignon from Napa often tastes of ripe blackberry, with a fuller, rounder body than Cabernet from a cooler place."
        ),
        Entry(
            regions: ["mosel", "moselle"],
            grapes: ["riesling"],
            sentence: "Riesling from the Mosel often tastes of peach and lime, and the body stays light even when a little sweetness remains."
        ),
        Entry(
            regions: ["alsace"],
            grapes: ["riesling"],
            sentence: "Riesling from Alsace often tastes of ripe peach, and the glass is usually drier and fuller than Mosel Riesling."
        ),
        Entry(
            regions: ["rioja"],
            grapes: ["tempranillo"],
            sentence: "Tempranillo from Rioja often tastes of red cherry, with a soft vanilla note and a medium body."
        ),
        Entry(
            regions: ["tuscany", "toscana", "chianti", "montalcino"],
            grapes: ["sangiovese"],
            sentence: "Sangiovese from Tuscany often tastes of sour cherry and dried herbs, with a drying finish."
        ),
        Entry(
            regions: ["marlborough"],
            grapes: ["sauvignon blanc"],
            sentence: "Sauvignon Blanc from Marlborough often tastes of grapefruit and fresh-cut herbs, with a bright, light body."
        ),
        Entry(
            regions: ["loire", "sancerre", "pouilly fume"],
            grapes: ["sauvignon blanc"],
            sentence: "Sauvignon Blanc from the Loire often tastes of gooseberry, with a lighter, drier body than Marlborough Sauvignon."
        ),
        Entry(
            regions: ["loire", "vouvray", "savennieres"],
            grapes: ["chenin blanc"],
            sentence: "Chenin Blanc from the Loire often tastes of quince and honey, and it can be dry or a little sweet."
        ),
        Entry(
            regions: ["barossa", "barossa valley"],
            grapes: ["shiraz", "syrah"],
            sentence: "Shiraz from the Barossa often tastes of blackberry and spice, with a full body and a long finish."
        ),
        Entry(
            regions: ["willamette", "willamette valley"],
            grapes: ["pinot noir", "pinot nero"],
            sentence: "Pinot Noir from the Willamette Valley often tastes of red cherry, with a soft, silky body."
        ),
        Entry(
            regions: ["rhone", "northern rhone", "cotes du rhone", "hermitage", "cote rotie"],
            grapes: ["syrah", "shiraz"],
            sentence: "Syrah from the Rhône often tastes of blackberry, olive, and pepper, with a medium to full body."
        ),
        Entry(
            regions: ["piedmont", "piemonte", "barolo", "barbaresco"],
            grapes: ["nebbiolo"],
            sentence: "Nebbiolo from Piedmont often tastes of red cherry and rose, with a firm, drying finish."
        ),
    ]
}
