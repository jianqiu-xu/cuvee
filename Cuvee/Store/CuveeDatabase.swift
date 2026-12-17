import Foundation
import SwiftData

@MainActor
final class CuveeDatabase {
    enum Failure: Error { case duplicateEntry, missingEntry, staleEntry, unavailable, invalidEntry }

    private(set) var context: ModelContext
    let pictures: PictureFiles
    private let save: (ModelContext) throws -> Void

    init(directory: URL, inMemory: Bool = false,
         save: @escaping (ModelContext) throws -> Void = { try $0.save() }) throws {
        // Keep all files isolated from previous installations' JSON and Photos.
        let root = directory.appending(path: "SwiftData", directoryHint: .isDirectory)
        pictures = PictureFiles(directory: root)
        self.save = save
        let schema = Schema(versionedSchema: CuveeSchemaV1.self)
        let configuration: ModelConfiguration
        if inMemory {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        } else {
            try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
            configuration = ModelConfiguration(
                schema: schema, url: root.appending(path: "Cuvee.store"), cloudKitDatabase: .none
            )
        }
        let container = try ModelContainer(
            for: schema, migrationPlan: CuveeMigrationPlan.self, configurations: [configuration]
        )
        context = ModelContext(container)
        context.autosaveEnabled = false
    }

    func commit<T>(_ changes: () throws -> T) throws -> T {
        do {
            let result = try changes()
            if context.hasChanges { try save(context) }
            return result
        } catch {
            // On iOS 18.5 rollback() can trap when a cascade deletion failed.
            // Values in the UI are detached, so discard the unsaved context
            // and start again from the last committed transaction.
            context = ModelContext(context.container)
            context.autosaveEnabled = false
            throw error
        }
    }

    func entries() throws -> [WineEntry] {
        let rows = try context.fetch(FetchDescriptor<WineEntry>(sortBy: [SortDescriptor(\.createdAt)]))
        guard Set(rows.map(\.id)).count == rows.count else { throw Failure.duplicateEntry }
        return rows
    }

    func entry(_ id: UUID) throws -> WineEntry {
        let query = FetchDescriptor<WineEntry>(predicate: #Predicate { $0.id == id })
        let rows = try context.fetch(query)
        guard let row = rows.first else { throw Failure.missingEntry }
        guard rows.count == 1 else { throw Failure.duplicateEntry }
        return row
    }

    @discardableResult
    func insert(_ bottle: Bottle) -> WineEntry {
        let entry = WineEntry(id: bottle.id, createdAt: bottle.createdAt)
        context.insert(entry)
        entry.savedAt = bottle.savedAt
        entry.tastedAt = bottle.tastedAt
        entry.apply(bottle.identity, in: context)
        entry.apply(bottle.impression, bottle.memory)
        if let style = bottle.appearance { entry.apply(style, in: context) }
        return entry
    }

    func delete(_ rows: [WineEntry]) {
        let ids = Set(rows.map(\.id))
        let wines = Set(rows.compactMap(\.wine))
        for wine in wines where (wine.entries ?? []).allSatisfy({ ids.contains($0.id) }) {
            context.delete(wine)
        }
        for row in rows { context.delete(row) }
    }

    func referencedFiles() throws -> Set<String> {
        var query = FetchDescriptor<WinePhoto>()
        query.propertiesToFetch = [\WinePhoto.filename]
        return Set(try context.fetch(query).map(\.filename))
    }
}
