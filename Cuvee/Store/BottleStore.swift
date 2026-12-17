import Foundation
import ImageIO
import Observation
import UIKit

/// SwiftUI only sees detached values from successful transactions.
@MainActor
@Observable
final class BottleStore {
    private(set) var bottles: [Bottle] = []
    var saveError: String?

    private let database: CuveeDatabase?
    private let images = NSCache<NSString, UIImage>()
    @ObservationIgnored private var pendingCleanup = Set<PictureFiles.Removal>()
    private static let readFailure = "Cuvee could not read saved bottles. Saving is disabled to protect your journal."
    private static let writeFailure = "Cuvee could not save on this phone."

    convenience init() {
        let support = try? FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true
        )
        self.init(directory: support?.appending(path: "Cuvee", directoryHint: .isDirectory))
    }

    convenience init(previewBottles: [Bottle]) {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("CuveePreview-\(UUID())")
        self.init(database: try? CuveeDatabase(directory: folder, inMemory: true), seed: previewBottles)
    }

    convenience init(directory: URL?) {
        self.init(database: try? directory.map { try CuveeDatabase(directory: $0) })
    }

    init(database: CuveeDatabase?, seed: [Bottle] = []) {
        images.countLimit = 64
        images.totalCostLimit = 32 * 1024 * 1024
        guard let database else {
            self.database = nil
            saveError = Self.readFailure
            return
        }
        do {
            if !seed.isEmpty {
                try database.commit { seed.forEach { database.insert($0) } }
            }
            let entries = try database.entries()
            let drafts = entries.filter { $0.savedAt == nil }
            let removals = drafts.map { PictureFiles.Removal.folder($0.id) }
            let saved = entries.filter { $0.savedAt != nil }.map(\.snapshot)
            if !drafts.isEmpty { try database.commit { database.delete(drafts) } }
            self.database = database
            bottles = saved
            clean(removals, in: database)
        } catch {
            self.database = nil
            saveError = Self.readFailure
        }
    }

    func takeSaveError() -> String {
        defer { saveError = nil }
        return saveError ?? Self.writeFailure
    }

    var memories: [Bottle] {
        bottles
            .filter { $0.savedAt != nil }
            .sorted { ($0.savedAt ?? .distantPast) > ($1.savedAt ?? .distantPast) }
    }

    func bottle(id: UUID) -> Bottle? {
        bottles.first { $0.id == id }
    }

    func createDraft() -> Bottle? {
        let draft = Bottle(id: UUID(), createdAt: Date(), savedAt: nil,
                           identity: IdentityBlock(), impression: ImpressionBlock(),
                           memory: MemoryBlock(), picture: PictureBlock())
        guard commit({ $0.insert(draft) }) else { return nil }
        bottles.append(draft)
        return draft
    }

    @discardableResult
    func updateIdentity(_ id: UUID, _ identity: IdentityBlock, confirm: Bool = false) -> Bool {
        guard let current = bottle(id: id) else { return false }
        if current.identity == identity && (!confirm || current.savedAt != nil) { return true }
        return edit(id) { row, database in
            row.apply(identity, in: database.context)
            if confirm && row.savedAt == nil { row.savedAt = Date() }
        }
    }

    func updateTasting(_ id: UUID, impression: ImpressionBlock, memory: MemoryBlock) -> Bool {
        guard let current = bottle(id: id) else { return false }
        if current.impression == impression && current.memory == memory { return true }
        return edit(id) { row, _ in row.apply(impression, memory) }
    }

    func updateAppearance(_ id: UUID, style: AppearanceSnapshot) -> Bool {
        edit(id) { row, database in row.apply(style, in: database.context) }
    }

    func includeInMemories(_ id: UUID) -> Bool {
        if bottle(id: id)?.savedAt != nil { return true }
        return edit(id) { row, _ in row.savedAt = Date() }
    }

    @discardableResult
    func discardIfUnsaved(_ id: UUID) -> Bool {
        guard let bottle = bottle(id: id), bottle.savedAt == nil else { return true }
        return delete(id)
    }

    func delete(_ id: UUID) -> Bool {
        guard let index = bottles.firstIndex(where: { $0.id == id }) else { return false }
        guard commit(removing: [.folder(id)], { database in
            database.delete([try database.entry(id)])
        }) else { return false }
        bottles.remove(at: index)
        return true
    }

    /// One commit covers wine, tasting, memory and the new photo reference.
    /// Reject a second submit or an edit based on a deleted/stale card.
    func saveMemory(_ draft: MemoryDraft) throws {
        guard let database else { throw CuveeDatabase.Failure.unavailable }
        guard draft.canSave else { throw CuveeDatabase.Failure.invalidEntry }
        let value = draft.prepared(at: Date())
        let index = bottles.firstIndex { $0.id == value.id }
        if draft.isNew {
            guard index == nil else { throw CuveeDatabase.Failure.duplicateEntry }
        } else {
            guard let index, bottles[index] == draft.initial else { throw CuveeDatabase.Failure.staleEntry }
            if !draft.changed { return }
        }

        let row = try writePhotoIfNeeded(value.id, type: .original, jpeg: draft.replacement, in: database) {
            if draft.isNew { return database.insert(value) }
            let entry = try database.entry(value.id)
            entry.apply(value.identity, in: database.context)
            entry.apply(value.impression, value.memory)
            entry.tastedAt = value.tastedAt
            entry.updatedAt = Date()
            return entry
        }
        if let index {
            bottles[index] = row.snapshot
        } else {
            bottles.append(row.snapshot)
        }
    }

    func storeOriginalPhoto(_ id: UUID, jpeg: Data) throws {
        try storePhoto(id, type: .original, jpeg: jpeg)
    }

    func storePhoto(_ id: UUID, type: WinePhotoType, jpeg: Data) throws {
        guard let database, let index = bottles.firstIndex(where: { $0.id == id }) else {
            throw PictureStoreError.missingBottle
        }
        let row = try writePhotoIfNeeded(id, type: type, jpeg: jpeg, in: database) {
            try database.entry(id)
        }
        bottles[index] = row.snapshot
    }

    private func writePhotoIfNeeded(_ id: UUID, type: WinePhotoType, jpeg: Data?,
                                    in database: CuveeDatabase, change: () throws -> WineEntry) throws -> WineEntry {
        guard let jpeg else {
            let row = try database.commit(change)
            clean([], in: database)
            return row
        }
        let filename = try database.pictures.writePhoto(id, type: type, jpeg: jpeg)
        var old: String?
        do {
            let row = try database.commit {
                let row = try change()
                let existing = row.photo(type)
                old = existing?.filename
                let photo = existing ?? WinePhoto(type: type, filename: filename)
                if existing == nil {
                    database.context.insert(photo)
                    photo.entry = row
                }
                photo.filename = filename
                photo.createdAt = Date()
                photo.fileSize = Int64(jpeg.count)
                let properties = CGImageSourceCreateWithData(jpeg as CFData, nil).flatMap {
                    CGImageSourceCopyPropertiesAtIndex($0, 0, nil) as? [CFString: Any]
                }
                photo.pixelWidth = properties?[kCGImagePropertyPixelWidth] as? Int
                photo.pixelHeight = properties?[kCGImagePropertyPixelHeight] as? Int
                row.updatedAt = Date()
                return row
            }
            clean(old.map { [.photo(id, $0)] } ?? [], in: database)
            return row
        } catch {
            clean([.photo(id, filename)], in: database)
            throw error
        }
    }

    func originalImage(for bottle: Bottle) -> UIImage? {
        cachedImage(bottle.picture.originalPhotoFilename)
    }

    func originalPhotoData(for id: UUID) -> Data? {
        guard let name = bottle(id: id)?.picture.originalPhotoFilename else { return nil }
        return database?.pictures.data(relative: name)
    }

    func labelImage(for bottle: Bottle) -> UIImage? {
        cachedImage(bottle.picture.labelFilename)
    }

    func capsuleImage(for bottle: Bottle) -> UIImage? {
        cachedImage(bottle.picture.capsuleFilename)
    }

    private func cachedImage(_ name: String?) -> UIImage? {
        guard let name else { return nil }
        let key = name as NSString
        if let cached = images.object(forKey: key) { return cached }
        guard let data = database?.pictures.data(relative: name), let image = UIImage(data: data) else { return nil }
        let cost = image.cgImage.map { $0.bytesPerRow * $0.height } ?? data.count
        images.setObject(image, forKey: key, cost: cost)
        return image
    }

    private func edit(_ id: UUID, _ change: (WineEntry, CuveeDatabase) -> Void) -> Bool {
        guard let index = bottles.firstIndex(where: { $0.id == id }) else { return false }
        var updated = bottles[index]
        guard commit({ database in
            let row = try database.entry(id)
            change(row, database)
            row.updatedAt = Date()
            updated = row.snapshot
        }) else { return false }
        bottles[index] = updated
        return true
    }

    private func commit(removing: [PictureFiles.Removal] = [],
                        _ change: (CuveeDatabase) throws -> Void) -> Bool {
        guard let database else {
            saveError = Self.readFailure
            return false
        }
        do {
            try database.commit { try change(database) }
            clean(removing, in: database)
            return true
        } catch {
            saveError = Self.writeFailure
            return false
        }
    }

    private func clean(_ removals: [PictureFiles.Removal], in database: CuveeDatabase) {
        pendingCleanup.formUnion(removals)
        guard !pendingCleanup.isEmpty else { return }
        do {
            try database.pictures.clean(pendingCleanup, keeping: database.referencedFiles())
            pendingCleanup.removeAll()
        } catch {
            saveError = "Your changes were saved, but Cuvee could not remove an old photo."
        }
    }
}
