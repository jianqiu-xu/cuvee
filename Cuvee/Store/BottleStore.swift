import Foundation
import Observation
import UIKit

/// Local journal. Each update writes one block and leaves the others as they are.
/// Use it from the main thread.
@Observable
final class BottleStore {
    private(set) var bottles: [Bottle] = []
    var saveError: String?

    private let directory: URL
    private let files: PictureFiles
    private var labelImages: [String: UIImage] = [:]

    init() {
        let directory: URL
        if let support = try? Self.applicationSupportDirectory() {
            directory = support
        } else {
            directory = FileManager.default.temporaryDirectory
                .appending(path: "Cuvee", directoryHint: .isDirectory)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        self.directory = directory
        self.files = PictureFiles(directory: directory)
        load()
        discardUnsavedDraftsFromPreviousLaunches()
    }

    /// Preview journal. Reads and writes a temporary directory, never the live journal.
    init(previewBottles: [Bottle], copyPlaceholderFlatImage: Bool = false) {
        let directory = FileManager.default.temporaryDirectory
            .appending(path: "CuveePreview-\(UUID().uuidString)", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.directory = directory
        self.files = PictureFiles(directory: directory)
        guard copyPlaceholderFlatImage else {
            bottles = previewBottles
            return
        }
        var copied = previewBottles
        for index in copied.indices {
            guard let filename = try? files.storeFlatImageOnce(copied[index].id) else { continue }
            copied[index].picture.flatImageFilename = filename
        }
        bottles = copied
    }

    var memories: [Bottle] {
        bottles
            .filter { $0.savedAt != nil }
            .sorted { ($0.savedAt ?? .distantPast) > ($1.savedAt ?? .distantPast) }
    }

    func bottle(id: UUID) -> Bottle? {
        bottles.first { $0.id == id }
    }

    func createDraft() -> Bottle {
        let bottle = Bottle(
            id: UUID(),
            createdAt: Date(),
            savedAt: nil,
            identity: IdentityBlock(),
            impression: ImpressionBlock(),
            memory: MemoryBlock(),
            picture: PictureBlock()
        )
        bottles = bottles + [bottle]
        persist()
        return bottle
    }

    func updateIdentity(_ id: UUID, _ identity: IdentityBlock) {
        replace(id) { $0.identity = identity }
    }

    func updateImpression(_ id: UUID, _ impression: ImpressionBlock) {
        replace(id) { $0.impression = impression }
    }

    func updateMemory(_ id: UUID, _ memory: MemoryBlock) {
        replace(id) { $0.memory = memory }
    }

    /// Writes the original photo and, once, the placeholder flat image. Picture only.
    func storeOriginalPhoto(_ id: UUID, jpeg: Data) throws {
        guard bottle(id: id) != nil else { throw PictureStoreError.missingBottle }
        let original = try files.writeOriginal(id, jpeg: jpeg)
        let flat = try files.storeFlatImageOnce(id)
        replace(id) { bottle in
            bottle.picture = PictureBlock(
                originalPhotoFilename: original,
                flatImageFilename: flat
            )
        }
    }

    func includeInMemories(_ id: UUID) {
        guard let index = bottles.firstIndex(where: { $0.id == id }) else { return }
        guard bottles[index].savedAt == nil else { return }
        var updated = bottles
        updated[index].savedAt = Date()
        bottles = updated
        persist()
    }

    func discardIfUnsaved(_ id: UUID) {
        guard let bottle = bottle(id: id), bottle.savedAt == nil else { return }
        files.deleteBottle(id)
        bottles = bottles.filter { $0.id != id }
        persist()
    }

    func delete(_ id: UUID) {
        files.deleteBottle(id)
        bottles = bottles.filter { $0.id != id }
        persist()
    }

    func originalPhotoData(for id: UUID) -> Data? {
        guard let name = bottle(id: id)?.picture.originalPhotoFilename else { return nil }
        return files.data(relative: name)
    }

    /// A label image already saved on this phone. Missing files use the text template.
    func labelImage(for bottle: Bottle) -> UIImage? {
        cachedImage(bottle.appearance?.labelFilename)
    }

    /// A capsule texture already saved on this phone. Missing files use the flat capsule color.
    func capsuleImage(for bottle: Bottle) -> UIImage? {
        cachedImage(bottle.appearance?.capsuleFilename)
    }

    private func cachedImage(_ name: String?) -> UIImage? {
        guard let name else { return nil }
        if let cached = labelImages[name] { return cached }
        guard let data = files.data(relative: name), let image = UIImage(data: data) else { return nil }
        labelImages[name] = image
        return image
    }

    func flatImageData(for bottle: Bottle) -> Data? {
        guard let name = bottle.picture.flatImageFilename else { return nil }
        return files.data(relative: name)
    }

    private func replace(_ id: UUID, _ change: (inout Bottle) -> Void) {
        guard let index = bottles.firstIndex(where: { $0.id == id }) else { return }
        var updated = bottles
        change(&updated[index])
        bottles = updated
        persist()
    }

    private func load() {
        let url = directory.appending(path: "bottles.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let data = try Data(contentsOf: url)
            bottles = try Self.decoder.decode([Bottle].self, from: data)
        } catch {
            saveError = "Cuvee could not read saved bottles."
        }
    }

    private func discardUnsavedDraftsFromPreviousLaunches() {
        let drafts = bottles.filter { $0.savedAt == nil }
        guard !drafts.isEmpty else { return }
        for draft in drafts {
            files.deleteBottle(draft.id)
        }
        bottles = bottles.filter { $0.savedAt != nil }
        persist()
    }

    private func persist() {
        do {
            let data = try Self.encoder.encode(bottles)
            let url = directory.appending(path: "bottles.json")
            try data.write(to: url, options: .atomic)
            saveError = nil
        } catch {
            saveError = "Cuvee could not save on this phone."
        }
    }

    private static func applicationSupportDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let directory = base.appending(path: "Cuvee", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
