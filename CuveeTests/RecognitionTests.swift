import Foundation
import Testing
import UIKit
@testable import Cuvee

struct RecognitionTests {
    @Test func realCatalogDistinguishesEstateAndSecondWine() throws {
        let main = try #require(WineCatalog.match(["CHÂTEAU", "LAFITE ROTHSCHILD", "Pauillac", "2019"]))
        #expect(main.lwin == "1011872")
        #expect(main.region == "Bordeaux")
        #expect(main.appellation == "Pauillac")
        let second = try #require(WineCatalog.match(["Carruades de Lafite", "Chateau Lafite Rothschild", "Pauillac"]))
        #expect(second.lwin == "1007840")
        #expect(second.name == "Carruades de Lafite")
        let white = WineCatalog.match(["Château Margaux", "Pavillon Blanc", "2018"])
        #expect(white?.lwin == "1017379")
    }

    @Test func requiresWineEvidence() {
        #expect(WineCatalog.match(["PENFOLDS", "Grange", "2020"])?.lwin == "1004285")
        #expect(WineCatalog.match(["PENFOLDS", "2019"]) == nil)
        #expect(WineCatalog.match(["2021", "Cabernet Sauvignon", "GRAND CRU"]) == nil)
        #expect(WineCatalog.match(["PENFOLDS", "Grange"], url: nil) == nil)
    }

    @Test func modelCannotInventFields() {
        let result = LabelFields(name: "GRANGE", producer: "Penfolds", region: "Barossa", grape: "Shiraz")
            .grounded(in: ["Penfolds", "Grange", "2020"])
        #expect(result.name == "GRANGE")
        #expect(result.producer == "Penfolds")
        #expect(result.region.isEmpty && result.grape.isEmpty)
    }

    @Test func preservesManualEditsAcrossPhotoChanges() {
        var fill = PhotoAutofill()
        var fields = IdentityBlock(wineName: "My nickname")
        fill.fill(IdentityBlock(wineName: "A", producer: "Producer", vintage: "2016"), into: &fields)
        fields.vintage = "2017"
        fill.reset(&fields)
        #expect(fields.producer.isEmpty)
        fill.fill(IdentityBlock(wineName: "B", region: "Bordeaux"), into: &fields)
        #expect(fields.wineName == "My nickname")
        #expect(fields.vintage == "2017")
        #expect(fields.region == "Bordeaux")
    }

    @Test func avoidsFoundationYearsAndConflictingVintages() {
        #expect(LabelReading.parse(["Since 1952", "年份2021年", "12.5%"]).vintage == "2021")
        #expect(LabelReading.parse(["2017", "2018"]).vintage.isEmpty)
        #expect(LabelReading.parse(["750 ml", "Mis en bouteille au château", "Since 1999"]).isEmpty)
        #expect(LabelReading.parse(["19991234"]).vintage.isEmpty)
    }

    @Test @MainActor func visionToCatalogToDraft() async throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 550, height: 450))
        let image = renderer.image { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 550, height: 450))
            for (i, word) in ["PENFOLDS", "GRANGE", "2019", "Shiraz"].enumerated() {
                (word as NSString).draw(at: CGPoint(x: 45, y: 40+i*95), withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 44), .foregroundColor: UIColor.black
                ])
            }
        }
        let jpeg = try #require(image.jpegData(compressionQuality: 0.95))
        let result = try await LabelReader.read(jpeg)
        var draft = MemoryDraft()
        result.apply(to: &draft.bottle.identity, name: result.names.first)
        #expect(result.lwin == "1004285")
        #expect(draft.bottle.identity.wineName == "Grange")
        #expect(draft.bottle.identity.producer == "Penfolds")
        #expect(draft.bottle.identity.vintage == "2019")
        #expect(draft.bottle.identity.grape == "Shiraz")
        #expect(draft.canSave)
    }
}
