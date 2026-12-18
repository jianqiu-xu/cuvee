import Foundation
import Testing
import UIKit
@testable import Cuvee

struct LookupTests {
    @Test func keyComesOnlyFromProvidedEnvironment() {
        #expect(OpenAICredential.value(in: [:]) == nil)
        #expect(OpenAICredential.value(in: ["CUVEE_OPENAI_API_KEY": "  \n "]) == nil)
        #expect(OpenAICredential.value(in: ["CUVEE_OPENAI_API_KEY": " test-value\n"]) == "test-value")
        #expect(Bundle.main.url(forResource: "OpenAI", withExtension: "local") == nil)
    }

    @Test func noCredentialFailsBeforeReadingOrSendingPhoto() async {
        let lookup = OpenAIWineLookup(credential: { nil })
        await #expect(throws: WineLookupFailure.missingKey) {
            _ = try await lookup.identify(originalPhoto: Data())
        }
    }

    @Test func invalidPhotoFailsLocally() async {
        let lookup = OpenAIWineLookup(credential: { "test-value" })
        await #expect(throws: WineLookupFailure.unreadablePhoto) {
            _ = try await lookup.identify(originalPhoto: Data())
        }
    }

    @Test func recognitionOnlyFillsBlankFields() {
        let suggestion = IdentitySuggestion(producer: "New", vintage: "2021", region: "Loire",
            appellation: "Sancerre", grape: "Sauvignon Blanc", matchConfidence: 0.8, isSample: false)
        var identity = IdentityBlock(producer: "Original", region: "Napa", matchConfidence: 0.9)
        identity.apply(suggestion)
        #expect(identity.producer == "Original")
        #expect(identity.region == "Napa")
        #expect(identity.vintage == "2021")
        #expect(identity.grape == suggestion.grape)
        #expect(identity.appellation == suggestion.appellation)
        #expect(identity.matchConfidence == 0.9)
        #expect(identity.suggestionApplied)
    }
}

struct CabinetTests {
    @Test func fourBottlesPerShelfAndEmptySlots() {
        let records = CabinetPreviewData.samples(9)
        let shelves = MemoryCabinet.shelves(from: records)
        #expect(shelves.map { $0.slots.count } == [4, 4, 4])
        #expect(shelves.flatMap { $0.slots.compactMap { $0 } } == records)
        #expect(shelves.last?.slots.compactMap { $0 }.count == 1)
    }

    @Test func newestSavedUsesSaveTimeEvenForBackdatedMemories() throws {
        var bottles = CabinetPreviewData.samples(3)
        let latest = try #require(bottles.max { ($0.savedAt ?? .distantPast) < ($1.savedAt ?? .distantPast) })
        let index = try #require(bottles.firstIndex { $0.id == latest.id })
        bottles[index].tastedAt = .distantPast
        let result = MemoryCabinet.displayed(memories: bottles, query: "", sort: .newest)
        #expect(result.first?.id == latest.id)
        #expect(result.map(\.id) == MemoryCabinet.shelves(from: result).first?.slots.compactMap { $0?.id })
    }

    @Test func searchAndScoreOrder() {
        let records = CabinetPreviewData.samples(8)
        let matches = MemoryCabinet.displayed(memories: records, query: "pinot BURGUNDY", sort: .highestScore)
        #expect(matches.map(\.cabinetScore) == [10, 8])
        let sorted = MemoryCabinet.displayed(memories: records, query: "", sort: .highestScore)
        #expect(sorted.first?.cabinetScore == 10)
        #expect(sorted.last?.cabinetScore == nil)
    }

    @Test func cardFallsBackToTagsAndKeepsExistingLesson() {
        var wine = CabinetPreviewData.samples(1)[0]
        wine.memory.tags = ["Dinner", "Again"]
        #expect(wine.cardMemory == "Dinner · Again")
        wine.memory.line = "With friends"
        #expect(wine.cardMemory == "With friends")
        #expect(LessonLibrary.sentenceToKeep(stored: "Saved", wasChosen: true,
            baselineRegion: "Burgundy", baselineGrape: "Pinot Noir",
            region: " Burgundy ", grape: "Pinot Noir") == "Saved")
    }

    @Test @MainActor func bothPosesAndAllLayersAreAvailable() throws {
        for pose in [BottlePose.standing, BottlePose.reclining] {
            let size = UIImage(resource: pose.artwork).size
            #expect(size.height > size.width)
            for layer in [pose.glass, pose.glassShade, pose.capsule, pose.capsuleShade,
                          pose.capsuleHighlight, pose.label, pose.labelShade] {
                #expect(UIImage(resource: layer).size == size)
            }
            if let base = pose.base { #expect(UIImage(resource: base).size == size) }
        }
        #expect(BottlePose.standing.labelAngle.degrees == 0)
        #expect(abs(BottlePose.reclining.labelAngle.degrees - 15) < 0.0001)
    }

    @Test @MainActor func shareCardExportsPNG() throws {
        var wine = CabinetPreviewData.samples(1)[0]
        wine.id = UUID()
        let store = BottleStore(previewBottles: [wine])
        let url = try #require(ShareCardRenderer.writeTemporaryPNG(bottle: wine, visual: store.visual(for: wine)))
        defer { try? FileManager.default.removeItem(at: url) }
        let data = try Data(contentsOf: url)
        #expect(data.starts(with: [137, 80, 78, 71, 13, 10, 26, 10]))
        let image = try #require(UIImage(data: data))
        #expect(image.size.width == ShareCardContent.width * 3)
        #expect(image.size.height > 0)
    }
}
