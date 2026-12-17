import Foundation
import SwiftData
import Testing
import UIKit
@testable import Cuvee

@MainActor
final class BottleStoreTests {
    // SQLite can hold files open past the lifetime of a ModelContext. Remove
    // the previous process's fixtures once, never unlink a live store on teardown.
    private static let testRoot: URL = {
        let folder = FileManager.default.temporaryDirectory.appending(path: "CuveeStoreTests")
        try? FileManager.default.removeItem(at: folder)
        return folder
    }()
    let directory = BottleStoreTests.testRoot.appendingPathComponent(UUID().uuidString)
    var root: URL { directory.appending(path: "SwiftData") }
    var sample: Bottle { CabinetPreviewData.samples(1)[0] }

    init() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    private func open() -> BottleStore { BottleStore(directory: directory) }
    private func database() throws -> CuveeDatabase { try CuveeDatabase(directory: directory) }

    private func jpeg() throws -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 12, height: 24), format: format)
        return try #require(renderer.image { $0.fill(CGRect(x: 0, y: 0, width: 12, height: 24)) }
            .jpegData(compressionQuality: 0.8))
    }

    @Test func freshStoreIgnoresPreviousJournalAndPhotos() throws {
        let old = directory.appending(path: "Photos")
        try FileManager.default.createDirectory(at: old, withIntermediateDirectories: true)
        let files = ["bottles.json", "bottles.backup.json", "Photos/old.jpg"].map { directory.appending(path: $0) }
        let bytes = Data("legacy".utf8)
        for file in files { try bytes.write(to: file) }
        let store = open()
        #expect(store.saveError == nil)
        #expect(store.bottles.isEmpty)
        let id = try #require(store.createDraft()?.id)
        #expect(store.includeInMemories(id))
        #expect(open().memories.map(\.id) == [id])
        #expect(FileManager.default.fileExists(atPath: root.appending(path: "Cuvee.store").path))
        for file in files { #expect(try Data(contentsOf: file) == bytes) }
    }

    @Test func roundTripKeepsAllCardFieldsAndConfirmationDate() throws {
        let store = open()
        let draft = try #require(store.createDraft())
        #expect(store.memories.isEmpty)
        var identity = sample.identity
        identity.lessonChosen = true
        identity.lessonSentence = "山坡"
        identity.suggestionApplied = true
        identity.suggestionIsSample = true
        identity.matchConfidence = 0.95
        let impression = ImpressionBlock(color: "red", aromas: ["rose", "plum"], body: "light",
                                         sweetness: "dry", finish: "long", score: 8)
        let memory = MemoryBlock(line: "晚餐", tags: ["🍷", "A"], place: "上海", occasion: "Birthday")
        #expect(store.updateIdentity(draft.id, identity, confirm: true))
        let saved = try #require(store.memories.first?.savedAt)
        #expect(store.updateIdentity(draft.id, identity, confirm: true))
        #expect(store.updateTasting(draft.id, impression: impression, memory: memory))
        let style = AppearanceSnapshot(shape: .burgundy, glassHex: "003322", capsuleHex: "123456",
                                       bandHex: "999999", labelHex: "FFFFFF", labelTextHex: "000000",
                                       labelStyle: "serif", assetVersion: 2, isCustomized: true)
        #expect(store.updateAppearance(draft.id, style: style))
        let reopened = open()
        let item = try #require(reopened.memories.first)
        #expect(item.id == draft.id)
        #expect(item.savedAt == saved)
        #expect(item.identity == identity)
        #expect(item.impression == impression)
        #expect(item.memory == memory)
        #expect(item.appearance == style)
        #expect(!FileManager.default.fileExists(atPath: directory.appending(path: "bottles.json").path))
    }

    @Test func identicalLabelsCreateIndependentEntries() throws {
        let db = try database()
        let store = BottleStore(database: db)
        for _ in 0..<2 {
            let id = try #require(store.createDraft()?.id)
            #expect(store.updateIdentity(id, sample.identity, confirm: true))
        }
        #expect(try db.context.fetchCount(FetchDescriptor<Wine>()) == 2)
        #expect(store.memories.count == 2)
        #expect(open().memories.map(\.id) == store.memories.map(\.id))
    }

    @Test func photoRolesAndMetadataSurviveRelaunchAndCascade() throws {
        let store = open()
        let id = try #require(store.createDraft()?.id)
        #expect(store.includeInMemories(id))
        #expect(store.updateAppearance(id, style: AppearanceSnapshot(shape: .alsace)))
        let bytes = try jpeg()
        for type in WinePhotoType.allCases { try store.storePhoto(id, type: type, jpeg: bytes) }
        let db = try database()
        let reopened = BottleStore(database: db)
        let bottle = try #require(reopened.bottle(id: id))
        #expect(reopened.labelImage(for: bottle) != nil)
        #expect(reopened.capsuleImage(for: bottle) != nil)
        #expect(reopened.originalPhotoData(for: id) == bytes)
        let row = try db.entry(id)
        #expect(row.photos?.count == 4)
        for type in WinePhotoType.allCases {
            let photo = try #require(row.photo(type))
            #expect(photo.pixelWidth == 12)
            #expect(photo.pixelHeight == 24)
            #expect(photo.fileSize == Int64(bytes.count))
            #expect(photo.entry?.id == id)
            #expect(photo.filename.hasPrefix("Photos/\(id)/\(type.rawValue)-"))
        }
        #expect(reopened.delete(id))
        let check = try database()
        #expect(try check.context.fetchCount(FetchDescriptor<Wine>()) == 0)
        #expect(try check.context.fetchCount(FetchDescriptor<WineEntry>()) == 0)
        #expect(try check.context.fetchCount(FetchDescriptor<WinePhoto>()) == 0)
        #expect(try check.context.fetchCount(FetchDescriptor<BottleAppearance>()) == 0)
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: "Photos/\(id)").path))
    }

    @Test func replacingOriginalPreservesLabel() throws {
        let store = open()
        let id = try #require(store.createDraft()?.id)
        #expect(store.includeInMemories(id))
        try store.storeOriginalPhoto(id, jpeg: Data([1]))
        try store.storePhoto(id, type: .label, jpeg: jpeg())
        let old = try #require(store.bottle(id: id)?.picture.originalPhotoFilename)
        try store.storeOriginalPhoto(id, jpeg: Data([2]))
        #expect(!FileManager.default.fileExists(atPath: root.appending(path: old).path))
        let db = try database()
        let reopened = BottleStore(database: db)
        #expect(try db.entry(id).photos?.count == 2)
        #expect(reopened.originalPhotoData(for: id) == Data([2]))
        let bottle = try #require(reopened.bottle(id: id))
        #expect(reopened.labelImage(for: bottle) != nil)
    }

    @Test func cancellationAndRelaunchCleanOnlyDrafts() throws {
        let store = open()
        let saved = try #require(store.createDraft()?.id)
        let cancelled = try #require(store.createDraft()?.id)
        let abandoned = try #require(store.createDraft()?.id)
        for id in [saved, cancelled, abandoned] { try store.storeOriginalPhoto(id, jpeg: Data([1])) }
        #expect(store.includeInMemories(saved))
        #expect(store.discardIfUnsaved(saved))
        #expect(store.discardIfUnsaved(cancelled))
        #expect(store.bottle(id: cancelled) == nil)
        let db = try database()
        let reopened = BottleStore(database: db)
        #expect(reopened.bottles.map(\.id) == [saved])
        #expect(try db.context.fetchCount(FetchDescriptor<Wine>()) == 1)
        #expect(try db.context.fetchCount(FetchDescriptor<WinePhoto>()) == 1)
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.appending(path: "Photos").path) == [saved.uuidString])
    }

    private func sharedEntries(_ db: CuveeDatabase) throws -> [UUID] {
        try db.commit {
            let wine = Wine()
            db.context.insert(wine)
            wine.producer = "A"
            wine.wineName = "Reserve"
            wine.country = "France"
            wine.wineType = "Red"
            wine.alcohol = 13.5
            return (0..<2).map { _ in
                let row = WineEntry()
                db.context.insert(row)
                row.wine = wine
                row.savedAt = Date()
                row.tastedAt = Date(timeIntervalSince1970: 1_660_000_000)
                return row.id
            }
        }
    }

    @Test func editingSharedWineSplitsOnlyWhenWineDetailsChange() throws {
        let db = try database()
        let ids = try sharedEntries(db)
        let store = BottleStore(database: db)
        var identity = IdentityBlock(wineName: "Reserve", producer: "A", lessonSentence: "Lesson", lessonChosen: true)
        #expect(store.updateIdentity(ids[0], identity))
        #expect(try db.context.fetchCount(FetchDescriptor<Wine>()) == 1)
        identity.producer = "B"
        #expect(store.updateIdentity(ids[0], identity))
        let check = try database()
        let edited = try check.entry(ids[0])
        let other = try check.entry(ids[1])
        #expect(edited.wine?.id != other.wine?.id)
        #expect(edited.wine?.producer == "B")
        #expect(edited.wine?.wineName == "Reserve")
        #expect(edited.wine?.country == "France")
        #expect(edited.wine?.wineType == "Red")
        #expect(edited.wine?.alcohol == 13.5)
        #expect(edited.tastedAt == other.tastedAt)
        #expect(other.wine?.producer == "A")
        #expect(!other.lessonChosen)
    }

    @Test func deletingEntryPreservesSharedWineUntilLastEntry() throws {
        let db = try database()
        let ids = try sharedEntries(db)
        let store = BottleStore(database: db)
        #expect(store.delete(ids[0]))
        #expect(try db.entry(ids[1]).wine?.producer == "A")
        #expect(store.delete(ids[1]))
        #expect(try db.context.fetchCount(FetchDescriptor<Wine>()) == 0)
    }

    @Test func deletingWineDoesNotCascadeToTastings() throws {
        let db = try database()
        let ids = try sharedEntries(db)
        let wine = try #require(try db.entry(ids[0]).wine)
        try db.commit { db.context.delete(wine) }
        let rows = try database().entries()
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.wine == nil })
    }

    @Test func failedSaveRollsBackMetadataAndFileReplacement() throws {
        let initial = open()
        let id = try #require(initial.createDraft()?.id)
        #expect(initial.includeInMemories(id))
        try initial.storeOriginalPhoto(id, jpeg: Data([1]))
        let db = try CuveeDatabase(directory: directory) { _ in throw CocoaError(.fileWriteOutOfSpace) }
        let store = BottleStore(database: db)
        let previous = store.bottles
        #expect(!store.updateTasting(id, impression: ImpressionBlock(score: 10), memory: MemoryBlock(line: "Lost")))
        #expect(store.saveError != nil)
        #expect(!store.delete(id))
        #expect(throws: CocoaError.self) { try store.storeOriginalPhoto(id, jpeg: Data([2])) }
        #expect(store.bottles == previous)
        #expect(try db.entry(id).snapshot == previous.first)
        #expect(!db.context.hasChanges)
        #expect(open().originalPhotoData(for: id) == Data([1]))
        #expect(try FileManager.default.contentsOfDirectory(atPath: root.appending(path: "Photos/\(id)").path).count == 1)
    }

    @Test func duplicateEntryIDsBlockDraftCleanup() throws {
        let db = try database()
        let id = UUID()
        try db.commit {
            db.context.insert(WineEntry(id: id))
            db.context.insert(WineEntry(id: id))
        }
        let store = open()
        #expect(store.saveError != nil)
        _ = store.takeSaveError()
        #expect(store.createDraft() == nil)
        #expect(try database().context.fetchCount(FetchDescriptor<WineEntry>()) == 2)
    }

    @Test func unavailableDirectoryStaysLocked() throws {
        try Data([1]).write(to: root)
        for store in [open(), BottleStore(directory: nil)] {
            #expect(store.saveError != nil)
            _ = store.takeSaveError()
            #expect(store.createDraft() == nil)
            #expect(store.saveError != nil)
        }
        #expect(try Data(contentsOf: root) == Data([1]))
    }

    @Test func previewIsEditableAndIsolated() throws {
        let store = BottleStore(previewBottles: [sample])
        #expect(store.memories == [sample])
        #expect(store.updateIdentity(sample.id, IdentityBlock(producer: "B")))
        #expect(store.memories.first?.identity.producer == "B")
        #expect(store.delete(sample.id))
        #expect(store.bottles.isEmpty)
        #expect(BottleStore(previewBottles: [sample]).memories == [sample])
    }

    @Test func failedPhotoWriteDoesNotCommitMetadata() throws {
        let db = try database()
        let store = BottleStore(database: db)
        let id = try #require(store.createDraft()?.id)
        try Data([1]).write(to: root.appending(path: "Photos"))
        #expect(throws: (any Error).self) {
            try store.storeOriginalPhoto(id, jpeg: Data([1, 2]))
        }
        #expect(store.bottle(id: id)?.picture.originalPhotoFilename == nil)
        #expect(try db.context.fetchCount(FetchDescriptor<WinePhoto>()) == 0)
    }

    @Test func referencedFilesSurviveCleanup() throws {
        let db = try database()
        let store = BottleStore(database: db)
        let first = try #require(store.createDraft()?.id)
        let second = try #require(store.createDraft()?.id)
        try store.storeOriginalPhoto(first, jpeg: Data([1]))
        let original = try #require(store.bottle(id: first)?.picture.originalPhotoFilename)
        try db.commit {
            let label = WinePhoto(type: .label, filename: original)
            db.context.insert(label)
            label.entry = try db.entry(second)
        }
        try store.storeOriginalPhoto(first, jpeg: Data([2]))
        #expect(db.pictures.data(relative: original) == Data([1]))
        #expect(store.delete(first))
        #expect(db.pictures.data(relative: original) == Data([1]))
    }

    @Test func unchangedFieldsDoNotTriggerSave() throws {
        let setup = open()
        let id = try #require(setup.createDraft()?.id)
        #expect(setup.updateIdentity(id, sample.identity, confirm: true))
        let db = try CuveeDatabase(directory: directory) { _ in throw CocoaError(.fileWriteOutOfSpace) }
        let store = BottleStore(database: db)
        #expect(store.updateIdentity(id, sample.identity, confirm: true))
        #expect(store.updateTasting(id, impression: ImpressionBlock(), memory: MemoryBlock()))
        #expect(store.saveError == nil)
    }

    @Test func pathsOutsidePhotoDirectoryAreRejected() throws {
        let files = PictureFiles(directory: root)
        let other = directory.appending(path: "old.jpg")
        try Data([1]).write(to: other)
        #expect(files.data(relative: "../old.jpg") == nil)
        #expect(files.data(relative: "Photos/../../old.jpg") == nil)
        #expect(files.data(relative: "/old.jpg") == nil)
        #expect(files.data(relative: "Cuvee.store") == nil)
    }
}
