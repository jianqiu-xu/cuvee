import Foundation
import SwiftData

enum BottleShape: String {
    case bordeaux, burgundy, champagne, alsace, riesling, other
}

enum WinePhotoType: String, CaseIterable {
    case original, label, capsule, thumbnail
}

enum CuveeSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Wine.self, WineEntry.self, BottleAppearance.self, WinePhoto.self]
    }

    @Model final class Wine {
        var id: UUID = UUID()
        var producer: String = ""
        var wineName: String = ""
        var vintage: String = ""
        var country: String = ""
        var region: String = ""
        var appellation: String = ""
        var grape: String = ""
        var wineType: String?
        var alcohol: Double?
        var createdAt: Date = Date()
        var updatedAt: Date = Date()

        @Relationship(deleteRule: .nullify, inverse: \WineEntry.wine)
        var entries: [WineEntry]? = []

        init() {}
    }

    /// A single tasting or draft. Each saved entry occupies one cabinet slot.
    @Model final class WineEntry {
        var id: UUID = UUID()
        var createdAt: Date = Date()
        var updatedAt: Date = Date()
        var savedAt: Date?
        var tastedAt: Date?
        var wine: Wine?

        var color: String?
        var aromas: [String] = []
        var body: String?
        var sweetness: String?
        var finish: String?
        var score: Int?
        var memoryLine: String = ""
        var tags: [String] = []
        var place: String?
        var occasion: String?

        var matchConfidence: Double?
        var suggestionApplied: Bool = false
        var suggestionIsSample: Bool = false
        var lessonChosen: Bool = false
        var lessonSentence: String = ""

        @Relationship(deleteRule: .cascade, inverse: \BottleAppearance.entry)
        var appearance: BottleAppearance?
        @Relationship(deleteRule: .cascade, inverse: \WinePhoto.entry)
        var photos: [WinePhoto]? = []

        init(id: UUID = UUID(), createdAt: Date = Date()) {
            self.id = id
            self.createdAt = createdAt
            self.updatedAt = createdAt
        }
    }

    @Model final class BottleAppearance {
        var id: UUID = UUID()
        var shape: String?
        var glassHex: String?
        var capsuleHex: String?
        var bandHex: String?
        var labelHex: String?
        var labelTextHex: String?
        var labelStyle: String?
        var assetVersion: Int?
        var isCustomized: Bool = false
        var entry: WineEntry?

        init() {}
    }

    @Model final class WinePhoto {
        var id: UUID = UUID()
        var type: String = "original"
        var filename: String = ""
        var createdAt: Date = Date()
        var pixelWidth: Int?
        var pixelHeight: Int?
        var fileSize: Int64?
        var entry: WineEntry?

        init(type: WinePhotoType, filename: String) {
            self.type = type.rawValue
            self.filename = filename
        }
    }
}

typealias Wine = CuveeSchemaV1.Wine
typealias WineEntry = CuveeSchemaV1.WineEntry
typealias BottleAppearance = CuveeSchemaV1.BottleAppearance
typealias WinePhoto = CuveeSchemaV1.WinePhoto

enum CuveeMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [CuveeSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
