import Testing
import SwiftUI
import CoreText
@testable import Cuvee

struct WineCardTextTests {
    @Test @MainActor func chineseMemoryUsesBundledSerifWithRealGlyphs() throws {
        let text = "露台上的最后一杯"
        let name = try #require(Font.songFaceName(for: text))
        #expect(name == "NotoSerifSC-Regular")
        let face = CTFontCreateWithName(name as CFString, 20, nil)
        #expect(CTFontCopyPostScriptName(face) as String == name)
        let characters = Array(text.utf16)
        var glyphs = [CGGlyph](repeating: 0, count: characters.count)
        let supportsText = CTFontGetGlyphsForCharacters(face, characters, &glyphs, characters.count)
        #expect(supportsText)
        #expect(Font.songFaceName(for: "在 Bordeaux 的夏天") == name)
        #expect(Font.songFaceName(for: "On the terrace.") == nil)
    }

    @Test func groupsOriginAndKeepsTheBlendTogether() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.identity = IdentityBlock(wineName: "Les Ormes", producer: "Château Bellevue",
                                        vintage: "2019", region: " 波尔多 ", appellation: "玛歌",
                                        grape: "赤霞珠、梅洛")
        let card = WineCardText(bottle)
        #expect(card.title == "Les Ormes")
        #expect(card.producer == "Château Bellevue")
        #expect(card.vintage == "2019")
        #expect(card.origin == "波尔多 · 玛歌")
        #expect(card.grapes == "赤霞珠、梅洛")
    }

    @Test func leavesOutEmptyAndRepeatedDetails() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.identity = IdentityBlock(producer: "Maison du Lac", region: "Chablis", appellation: "CHABLIS")
        let card = WineCardText(bottle)
        #expect(card.title == "Maison du Lac")
        #expect(card.producer.isEmpty)
        #expect(card.vintage.isEmpty)
        #expect(card.origin == "Chablis")
        #expect(card.grapes.isEmpty)
    }

    @Test func inlineEditKeepsFallbackDetailsUntilANameIsEntered() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.identity = IdentityBlock(producer: "Maison du Lac", region: "Chablis")
        var draft = MemoryDraft(editing: bottle)
        #expect(WineCardText(draft.bottle, editing: true).producer == "Maison du Lac")
        draft.bottle.identity.wineName = "Maison du Lac"
        #expect(WineCardText(draft.bottle, editing: true).producer.isEmpty)
        #expect(bottle.identity.wineName.isEmpty)
        #expect(draft.prepared(at: .now).id == bottle.id)
    }

    @Test func skipsFallbackTitleWithoutLeavingASeparator() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.identity = IdentityBlock(region: "Burgundy", appellation: "Volnay")
        #expect(WineCardText(bottle).title == "Volnay")
        #expect(WineCardText(bottle).origin == "Burgundy")

        bottle.identity = IdentityBlock(grape: "Pinot Noir")
        #expect(WineCardText(bottle).title == "Pinot Noir")
        #expect(WineCardText(bottle).grapes.isEmpty)
    }
}
