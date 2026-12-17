import Foundation

/// The editor owns this value. Neither a draft nor a replacement photo is
/// persisted before Save. Existing metadata that isn't edited travels with it.
struct MemoryDraft {
    static let limit = 140
    let initial: Bottle
    var bottle: Bottle
    var replacement: Data?

    init(editing existing: Bottle? = nil, photo: Data? = nil) {
        let original = existing ?? Bottle(id: UUID(), createdAt: Date(), identity: IdentityBlock(),
            impression: ImpressionBlock(), memory: MemoryBlock(), picture: PictureBlock())
        initial = original
        bottle = original
        replacement = photo
    }

    var isNew: Bool { initial.savedAt == nil }
    var changed: Bool { initial != bottle || replacement != nil }
    var hasPhoto: Bool { replacement != nil || initial.picture.originalPhotoFilename != nil }

    var canSave: Bool {
        let text = bottle.memory.line
        // Older memories can exceed the new limit. Never shorten them on read or unrelated edits.
        guard text.count <= Self.limit || text == initial.memory.line else { return false }
        if let score = bottle.impression.score, !(1...10).contains(score) { return false }
        let info = bottle.identity
        let words = [info.wineName, info.producer, info.vintage, info.region, info.appellation, info.grape, text]
        return hasPhoto || bottle.impression.score != nil || words.contains { !$0.trimmed.isEmpty }
            || !bottle.impression.chipWords.isEmpty || !bottle.memory.tags.isEmpty
            || bottle.memory.place != nil || bottle.memory.occasion != nil
    }

    func prepared(at now: Date) -> Bottle {
        var value = bottle
        value.savedAt = initial.savedAt ?? now
        value.tastedAt = bottle.drinkingDate
        if value.memory.line != initial.memory.line { value.memory.line = value.memory.line.trimmed }
        var identity = value.identity
        identity.wineName = identity.wineName.trimmed
        identity.producer = identity.producer.trimmed
        identity.vintage = identity.vintage.trimmed
        identity.region = identity.region.trimmed
        identity.appellation = identity.appellation.trimmed
        identity.grape = identity.grape.trimmed
        identity.lessonSentence = LessonLibrary.sentenceToKeep(
            stored: initial.identity.lessonSentence, wasChosen: initial.identity.lessonChosen,
            baselineRegion: initial.identity.region.trimmed, baselineGrape: initial.identity.grape.trimmed,
            region: identity.region, grape: identity.grape)
        identity.lessonChosen = true
        value.identity = identity
        return value
    }
}

extension MemoryDraft {
    static func limitInput(_ input: String, original: String) -> String {
        // Permit editing a legacy long note down to 140 without silently losing its tail.
        if original.count > limit { return input }
        return String(input.prefix(limit))
    }
}
