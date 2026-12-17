import Foundation
import SwiftData
import Testing
import UIKit
@testable import Cuvee

struct MemoryTests {
    @Test func limitUsesWholeCharacters() {
        for token in ["🍷","👨‍👩‍👧","e\u{301}","记"] {
            let full = String(repeating: token, count: 140)
            #expect(MemoryDraft.limitInput(full + "a", original: "") == full)
            var draft = MemoryDraft()
            draft.bottle.memory.line = full
            #expect(draft.canSave)
            draft.bottle.memory.line += "!"
            #expect(!draft.canSave)
        }
    }

    @Test func photoOrOnePersonalDetailIsEnough() {
        var draft = MemoryDraft()
        #expect(!draft.canSave)
        draft.bottle.memory.line = " \n "
        #expect(!draft.canSave)
        draft.bottle.impression.score = 8
        #expect(draft.canSave)
        draft.bottle.impression.score = 0
        #expect(!draft.canSave)
        draft.bottle.impression.score = nil
        draft.bottle.identity.wineName = "First glass"
        #expect(draft.canSave)
        #expect(MemoryDraft(photo: Data([1])).canSave)
    }

    @Test func existingLongMemoryNotLostWhenChangingAnotherField() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.memory.line = String(repeating: "旧", count: 180)
        var draft = MemoryDraft(editing: bottle)
        draft.bottle.impression.score = 10
        #expect(draft.canSave)
        #expect(draft.prepared(at: Date()).memory.line == bottle.memory.line)
        draft.bottle.memory.line += "!"
        #expect(!draft.canSave)
    }

    @Test func localReadingNeedsReviewAndRespectsManualFields() {
        let result = LabelReading.parse(["Château des Fleurs", "Since 1952", "2021", "12.5% vol.", "750 ml", "Pinot noir"])
        #expect(result.names.first == "Château des Fleurs")
        #expect(result.vintage == "2021")
        #expect(result.grape == "Pinot Noir")
        #expect(!result.names.contains("750 ml"))
        var identity = IdentityBlock(wineName: "My label", producer: "Me", vintage: "2018")
        result.apply(to: &identity, name: result.names.first)
        #expect(identity.wineName == "My label")
        #expect(identity.producer == "Me")
        #expect(identity.vintage == "2018")
        #expect(identity.grape == "Pinot Noir")
        #expect(LabelReading.parse(["12%", "750 ml"]).isEmpty)
    }

    @Test func recallByTasteOrScene() {
        var bottle = CabinetPreviewData.samples(1)[0]
        bottle.identity.wineName = "Château du Lac"
        bottle.impression.aromas = ["Red berry"]
        bottle.memory = MemoryBlock(line: "一家人一起看日落", tags: ["Gift"], place: "Home", occasion: "Dinner")
        for q in ["日落", "chateau berry", "dinner gift", "home"] {
            #expect(MemoryCabinet.displayed(memories: [bottle], query: q, sort: .oldest).count == 1)
        }
    }

    @Test @MainActor func cabinetAlignment() {
        #expect(UIImage(resource: .cabinetBack).size == CGSize(width: 1600,height: 780))
        #expect(UIImage(resource: .cabinetRail).size == UIImage(resource: .cabinetBack).size)
        #expect(UIImage(resource: .cabinetShadow).size == CGSize(width: 400,height: 780))
        #expect(CabinetGeometry.bottleWidth * 1344 == CabinetGeometry.bottleHeight * 700)
    }
}

extension BottleStoreTests {
    @Test func saveAllFieldsInOneTransactionThenReopen() throws {
        var count = 0
        let db = try CuveeDatabase(directory: directory) { context in
            count += 1
            try context.save()
        }
        let store = BottleStore(database: db)
        var draft = MemoryDraft(photo: Data([1]))
        draft.bottle.identity = IdentityBlock(wineName: " Harvest ", producer: "Quiet Farm", vintage: "2019")
        draft.bottle.tastedAt = Date(timeIntervalSince1970: 1765000000)
        draft.bottle.memory.line = "A late dinner."
        draft.bottle.impression.score = 7
        try store.saveMemory(draft)
        #expect(count == 1)
        #expect(throws: CuveeDatabase.Failure.duplicateEntry) { try store.saveMemory(draft) }
        let reloaded = BottleStore(directory: directory)
        let bottle = try #require(reloaded.memories.first)
        #expect(bottle.tastedAt == draft.bottle.tastedAt)
        #expect(bottle.identity.wineName == "Harvest")
        #expect(bottle.impression.score == 7)
        #expect(bottle.memory.line == draft.bottle.memory.line)
        #expect(reloaded.originalPhotoData(for: bottle.id) == Data([1]))
        #expect(reloaded.memories.count == 1)
    }

    @Test func noWritesBeforeSaveAndCancelledReplacementKeepsOriginal() throws {
        let store = BottleStore(directory: directory)
        let draft = MemoryDraft(photo: Data([1]))
        #expect(store.bottles.isEmpty)
        try store.saveMemory(draft)
        let before = try #require(store.memories.first)
        var edit = MemoryDraft(editing: before)
        edit.bottle.identity.wineName = "Not saved"
        edit.replacement = Data([2])
        #expect(edit.changed)
        #expect(BottleStore(directory: directory).memories.first == before)
        #expect(store.originalPhotoData(for: before.id) == Data([1]))
        try store.saveMemory(edit)
        #expect(store.memories.first?.savedAt == before.savedAt)
        #expect(store.originalPhotoData(for: before.id) == Data([2]))
        #expect(throws: CuveeDatabase.Failure.staleEntry) { try store.saveMemory(edit) }
    }

    @Test func rollbackCombinedPhotoAndNotes() throws {
        let initial = BottleStore(directory: directory)
        try initial.saveMemory(MemoryDraft(photo: Data([1])))
        let db = try CuveeDatabase(directory: directory) { _ in throw CocoaError(.fileWriteOutOfSpace) }
        let store = BottleStore(database: db)
        let original = try #require(store.memories.first)
        var edit = MemoryDraft(editing: original, photo: Data([2]))
        edit.bottle.identity.wineName = "Test"
        edit.bottle.memory.line = "Please keep this until I retry."
        edit.bottle.impression.score = 10
        #expect(throws: CocoaError.self) { try store.saveMemory(edit) }
        #expect(try db.entry(original.id).snapshot == original)
        #expect(store.memories.first == original)
        #expect(store.originalPhotoData(for: original.id) == Data([1]))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.appending(path:"Photos/\(original.id)").path).count == 1)
        #expect(throws: CocoaError.self) { try store.saveMemory(MemoryDraft(photo: Data([3]))) }
        #expect(try db.context.fetchCount(FetchDescriptor<Wine>()) == 1)
        #expect(try db.context.fetchCount(FetchDescriptor<WineEntry>()) == 1)
        #expect(try db.context.fetchCount(FetchDescriptor<WinePhoto>()) == 1)
    }

    @Test func detailsPersistWithoutKnowledgeSentence() throws {
        let store = BottleStore(directory: directory)
        var draft = MemoryDraft()
        draft.bottle.memory.line = "The rain stopped."
        try store.saveMemory(draft)
        let original = try #require(store.memories.first)
        var edit = MemoryDraft(editing: original)
        edit.bottle.impression = ImpressionBlock(color: "Ruby", aromas: ["Spice", "Earth"], body: "Light")
        edit.bottle.memory.place = "Home"
        try store.saveMemory(edit)
        let saved = try #require(BottleStore(directory: directory).memories.first)
        #expect(saved.identity.lessonSentence.isEmpty)
        #expect(saved.impression.chipWords == ["Ruby","Spice","Earth","Light"])
        #expect(saved.memory.place == "Home")
    }
}

struct VisionTests {
    @Test @MainActor func offlineLabelReadsSampleWithoutAnAPI() async throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 500, height: 430))
        let image = renderer.image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: 500, height: 430))
            for (i, word) in ["CHATEAU SAMPLE", "2021", "Pinot Noir"].enumerated() {
                (word as NSString).draw(at: CGPoint(x: 45, y: 70+i*100), withAttributes: [
                    .font: UIFont.boldSystemFont(ofSize: 38), .foregroundColor: UIColor.black
                ])
            }
        }
        let data = try #require(image.jpegData(compressionQuality: 0.9))
        let result = try await LabelReader.read(data)
        #expect(result.vintage == "2021")
        #expect(result.names.contains { $0.uppercased().contains("SAMPLE") })
    }
}
