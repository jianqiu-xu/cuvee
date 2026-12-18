import Foundation

/// A detached value for SwiftUI. Edits stay local until BottleStore commits them.
struct Bottle: Hashable, Identifiable {
    var id: UUID
    var createdAt: Date
    var savedAt: Date?
    var identity: IdentityBlock
    var impression: ImpressionBlock
    var memory: MemoryBlock
    var picture: PictureBlock
    var tastedAt: Date? = nil
    /// Preserved for future customization. Both poses use the original artwork.
    var appearance: AppearanceSnapshot? = nil

    var drinkingDate: Date { tastedAt ?? savedAt ?? createdAt }

    var displayName: String {
        [identity.wineName, identity.producer, identity.appellation, identity.region, identity.grape]
            .map(\.trimmed).first { !$0.isEmpty } ?? drinkingDate.formatted(date: .abbreviated, time: .omitted)
    }

    var producerAndVintage: String {
        [identity.producer, identity.vintage]
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// The line the card shows, or the tags when the line was left empty.
    var cardMemory: String {
        if !memory.line.isEmpty {
            return memory.line
        }
        return memory.tags.joined(separator: " · ")
    }
}

struct IdentityBlock: Hashable {
    var wineName: String = ""
    var producer: String = ""
    var vintage: String = ""
    var region: String = ""
    var appellation: String = ""
    var grape: String = ""
    var wineType: WineKind?
    var matchConfidence: Double?
    var suggestionApplied: Bool = false
    var suggestionIsSample: Bool = false
    /// Chosen when the wine screen saves. Opening a card does not write this again.
    var lessonSentence: String = ""
    var lessonChosen: Bool = false
}

struct ImpressionBlock: Hashable {
    var color: String?
    var aromas: [String] = []
    var body: String?
    var sweetness: String?
    var finish: String?
    var score: Int?

    var chipWords: [String] {
        var words: [String] = []
        if let color, !color.isEmpty {
            words.append(color)
        }
        words.append(contentsOf: aromas.filter { !$0.isEmpty })
        if let body, !body.isEmpty {
            words.append(body)
        }
        if let sweetness, !sweetness.isEmpty {
            words.append(sweetness)
        }
        if let finish, !finish.isEmpty {
            words.append(finish)
        }
        return words
    }
}

struct MemoryBlock: Hashable {
    var line: String = ""
    var tags: [String] = []
    var place: String?
    var occasion: String?
}

struct PictureBlock: Hashable {
    var originalPhotoFilename: String?
    var labelFilename: String?
    var capsuleFilename: String?
    var thumbnailFilename: String?
}

struct AppearanceSnapshot: Hashable {
    var shape: BottleShape?
    var glassHex: String?
    var capsuleHex: String?
    var bandHex: String?
    var labelHex: String?
    var labelTextHex: String?
    var labelStyle: String?
    var assetVersion: Int?
    var isCustomized: Bool = false
}
