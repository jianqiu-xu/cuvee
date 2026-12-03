import Foundation

struct Bottle: Codable, Hashable, Identifiable {
    var id: UUID
    var createdAt: Date
    var savedAt: Date?
    var identity: IdentityBlock
    var impression: ImpressionBlock
    var memory: MemoryBlock
    var picture: PictureBlock
    /// Visual overrides. Missing on older records, which keep the Bordeaux defaults.
    var appearance: BottleAppearance? = nil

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

struct IdentityBlock: Codable, Hashable {
    var producer: String = ""
    var vintage: String = ""
    var region: String = ""
    var appellation: String = ""
    var grape: String = ""
    var matchConfidence: Double?
    var suggestionApplied: Bool = false
    var suggestionIsSample: Bool = false
    /// Chosen when the wine screen saves. Opening a card does not write this again.
    var lessonSentence: String = ""
    var lessonChosen: Bool = false
}

struct ImpressionBlock: Codable, Hashable {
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

struct MemoryBlock: Codable, Hashable {
    var line: String = ""
    var tags: [String] = []
    var place: String?
    var occasion: String?
}

/// Original photo and flat image, stored as separate files.
/// Screens read the flat image. The original stays in the app's private folder.
struct PictureBlock: Codable, Hashable {
    var originalPhotoFilename: String?
    var flatImageFilename: String?
}
