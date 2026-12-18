import Foundation
import Testing
import UIKit
@testable import Cuvee

struct WineKindTests {
    @Test func fourCatalogKindsAndAbbreviatedProducers() throws {
        let labels: [([String], String, WineKind)] = [
            (["Château Lafite Rothschild", "PAUILLAC"], "1011872", .red),
            (["William Fèvre", "Chablis"], "1068111", .white),
            (["Domaine William Fevre", "Chablis"], "1068111", .white),
            (["Château d’Esclans", "Whispering Angel"], "1119161", .rose),
            (["Bollinger", "Special Cuvée"], "1081819", .sparkling),
            (["MOËT & CHANDON", "Impérial Brut"], "1488100", .sparkling),
            (["Cloudy Bay", "Pelorus Rosé"], "1538586", .sparkling)
        ]
        for (lines, code, expected) in labels {
            let match = try #require(WineCatalog.match(lines), "Missing match for \(lines)")
            #expect(match.lwin == code)
            #expect(match.kind == expected)
        }
    }

    @Test func doNotGuessFromAPartialProducerOrConflictingColor() {
        #expect(WineCatalog.match(["William Fèvre"]) == nil)
        #expect(WineCatalog.match(["Fèvre", "Chablis"]) == nil)
        #expect(WineCatalog.match(["Cloudy Bay", "Pinot Noir", "VIN BLANC"]) == nil)
        let result = WineCatalog.lookup(["TRIMBACH", "RIESLING", "2021"])
        #expect(result.producer == "Trimbach")
        #expect(result.match == nil)
        #expect(LabelReading.parse(["Pinot Noir"]).wineType == nil)
        #expect(LabelReading.parse(["Vin rouge", "Vin blanc"]).wineType == nil)
        #expect(LabelReading.parse(["Château La Rose", "2018"]).wineType == nil)
    }

    @Test func handlesPhrasesAccentsAndBlends() {
        for (line, expected) in [
            ("MARLBOROUGH SAUVIGNON BLANC", "Sauvignon Blanc"),
            ("Riesling Reserve", "Riesling"),
            ("Chardonnay Barrel Aged", "Chardonnay"),
            ("80% Cabernet Sauvignon / 20% Merlot", "Cabernet Sauvignon, Merlot"),
            ("Gewurztraminer - Alsace", "Gewürztraminer"),
            ("Semillon & Sauvignon Blanc", "Sémillon, Sauvignon Blanc"),
            ("VIOGNIER", "Viognier"), ("Albarino", "Albariño"),
            ("Gruner Veltliner", "Grüner Veltliner"), ("Sauvignon Gris", "Sauvignon Gris"),
            ("Garganega / Vermentino", "Garganega, Vermentino"),
            ("Moscato d'Asti", "Moscato"), ("Tokaji Furmint", "Furmint"),
            ("甲州白葡萄酒", "甲州"), ("霞多丽干白葡萄酒", "霞多丽"),
            ("SHIRAZ / SYRAH", "Shiraz"), ("Pinot Meunier", "Pinot Meunier")
        ] {
            #expect(LabelReading.parse([line]).grape == expected, "Grape on \(line)")
        }
        #expect(LabelReading.parse(["Merlotville", "Since 1952"]).grape.isEmpty)
    }

    @Test func genericWineDescriptionsDoNotBecomeTitles() {
        let groups: [(WineKind, [String])] = [
            (.white, ["White Wine", "Vin Blanc", "Vino Bianco", "Weißwein", "干白葡萄酒"]),
            (.red, ["Red wine", "Vin rouge", "Vino Tinto", "干红葡萄酒"]),
            (.rose, ["Rosé", "Rosado", "Vino Rosato", "桃红葡萄酒", "桃紅葡萄酒", "粉红葡萄酒"]),
            (.sparkling, ["Sparkling Wine", "Crémant", "Champagne", "起泡葡萄酒", "Prosecco"])
        ]
        for (type, words) in groups {
            for word in words {
                let result = LabelReading.parse([word, "Maison du Lac", "750ml"], fields: LabelFields(name: word))
                #expect(result.wineType == type, "Type on \(word)")
                #expect(result.names == ["Maison du Lac"], "Title on \(word)")
            }
        }
        #expect(LabelReading.parse(["Rosé", "Champagne"]).wineType == .sparkling)
        #expect(LabelReading.parse(["桃红起泡酒"]).wineType == .sparkling)
        #expect(LabelReading.parse(["红葡萄酒", "桃红葡萄酒"]).wineType == nil)
        let white = LabelReading.parse(["VIN BLANC", "MAISON DU LAC", "VIOGNIER", "2022"])
        #expect(white.wineType == .white)
        #expect(white.grape == "Viognier")
        #expect(white.names == ["MAISON DU LAC"])
    }

    @Test func replacingPhotoResetsOnlyAutomaticClassification() {
        var fill = PhotoAutofill()
        var identity = IdentityBlock()
        fill.fill(IdentityBlock(wineType: .red), into: &identity)
        #expect(identity.wineType == .red)
        fill.reset(&identity)
        #expect(identity.wineType == nil)
        fill.fill(IdentityBlock(wineType: .white), into: &identity)
        identity.wineType = .rose
        fill.reset(&identity)
        #expect(identity.wineType == .rose)
    }

    @Test @MainActor func visionToWineTypeAndDraft() async throws {
        let labels: [([String], WineKind, String, String)] = [
            (["PENFOLDS", "GRANGE", "SHIRAZ"], .red, "1004285", "Shiraz"),
            (["CLOUDY BAY", "MARLBOROUGH SAUVIGNON BLANC"], .white, "1107058", "Sauvignon Blanc"),
            (["CHATEAU D'ESCLANS", "WHISPERING ANGEL"], .rose, "1119161", ""),
            (["BOLLINGER", "SPECIAL CUVEE", "CHAMPAGNE"], .sparkling, "1081819", "")
        ]
        for (lines, type, lwin, grape) in labels {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            let renderer = UIGraphicsImageRenderer(size: CGSize(width: 900, height: 440), format: format)
            let image = renderer.image { context in
                UIColor.white.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 900, height: 440))
                for (index, line) in lines.enumerated() {
                    (line as NSString).draw(at: CGPoint(x: 40, y: 50 + index * 110), withAttributes: [
                        .font: UIFont.boldSystemFont(ofSize: 40), .foregroundColor: UIColor.black
                    ])
                }
            }
            let data = try #require(image.jpegData(compressionQuality: 0.95))
            let result = try await LabelReader.read(data)
            var identity = IdentityBlock()
            result.apply(to: &identity, name: result.names.first)
            #expect(result.lwin == lwin, "Label \(lines) read as \(result)")
            #expect(identity.wineType == type)
            #expect(identity.grape == grape)
        }
    }
}

extension BottleStoreTests {
    @Test func recognitionTypeSurvivesSwiftDataReopenAndNoteEdit() throws {
        let store = BottleStore(directory: directory)
        var ids: [UUID: WineKind] = [:]
        for kind in [WineKind.red, .white, .rose, .sparkling] {
            var draft = MemoryDraft()
            draft.bottle.identity = IdentityBlock(wineName: "Sample", wineType: kind)
            try store.saveMemory(draft)
            ids[draft.bottle.id] = kind
        }
        let reopened = BottleStore(directory: directory)
        for (id, kind) in ids {
            let bottle = try #require(reopened.bottle(id: id))
            #expect(bottle.identity.wineType == kind)
            var edit = MemoryDraft(editing: bottle)
            edit.bottle.memory.line = "A memory"
            try reopened.saveMemory(edit)
        }
        let db = try CuveeDatabase(directory: directory)
        for (id, kind) in ids {
            #expect(try db.entry(id).wine?.wineType == kind.rawValue)
        }
    }
}
