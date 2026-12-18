import Foundation
import SwiftData

extension WineEntry {
    func photo(_ type: WinePhotoType) -> WinePhoto? {
        photos?.first { $0.type == type.rawValue }
    }

    var snapshot: Bottle {
        Bottle(
            id: id, createdAt: createdAt, savedAt: savedAt,
            identity: IdentityBlock(
                wineName: wine?.wineName ?? "", producer: wine?.producer ?? "", vintage: wine?.vintage ?? "",
                region: wine?.region ?? "", appellation: wine?.appellation ?? "",
                grape: wine?.grape ?? "", wineType: wine?.wineType.flatMap(WineKind.init(rawValue:)),
                matchConfidence: matchConfidence,
                suggestionApplied: suggestionApplied, suggestionIsSample: suggestionIsSample,
                lessonSentence: lessonSentence, lessonChosen: lessonChosen
            ),
            impression: ImpressionBlock(
                color: color, aromas: aromas, body: body, sweetness: sweetness, finish: finish, score: score
            ),
            memory: MemoryBlock(line: memoryLine, tags: tags, place: place, occasion: occasion),
            picture: PictureBlock(
                originalPhotoFilename: photo(.original)?.filename,
                labelFilename: photo(.label)?.filename, capsuleFilename: photo(.capsule)?.filename,
                thumbnailFilename: photo(.thumbnail)?.filename
            ),
            tastedAt: tastedAt, appearance: appearance.map {
                AppearanceSnapshot(
                    shape: $0.shape.flatMap(BottleShape.init(rawValue:)),
                    glassHex: $0.glassHex, capsuleHex: $0.capsuleHex, bandHex: $0.bandHex,
                    labelHex: $0.labelHex, labelTextHex: $0.labelTextHex, labelStyle: $0.labelStyle,
                    assetVersion: $0.assetVersion, isCustomized: $0.isCustomized
                )
            }
        )
    }

    func apply(_ identity: IdentityBlock, in context: ModelContext) {
        matchConfidence = identity.matchConfidence
        suggestionApplied = identity.suggestionApplied
        suggestionIsSample = identity.suggestionIsSample
        lessonSentence = identity.lessonSentence
        lessonChosen = identity.lessonChosen

        // Keep existing metadata (including legacy values) when there is no new evidence.
        let type = identity.wineType?.rawValue ?? wine?.wineType
        if let wine, wine.wineName == identity.wineName, wine.producer == identity.producer, wine.vintage == identity.vintage,
           wine.region == identity.region, wine.appellation == identity.appellation,
           wine.grape == identity.grape, wine.wineType == type { return }

        // Editing one card must never change the identity of a different tasting.
        let target: Wine
        if let wine, !(wine.entries ?? []).contains(where: { $0.id != id }) {
            target = wine
        } else {
            target = Wine()
            target.country = wine?.country ?? ""
            target.alcohol = wine?.alcohol
            context.insert(target)
            wine = target
        }
        target.wineName = identity.wineName
        target.producer = identity.producer
        target.vintage = identity.vintage
        target.region = identity.region
        target.appellation = identity.appellation
        target.grape = identity.grape
        target.wineType = type
        target.updatedAt = Date()
    }

    func apply(_ impression: ImpressionBlock, _ memory: MemoryBlock) {
        color = impression.color
        aromas = impression.aromas
        body = impression.body
        sweetness = impression.sweetness
        finish = impression.finish
        score = impression.score
        memoryLine = memory.line
        tags = memory.tags
        place = memory.place
        occasion = memory.occasion
    }

    func apply(_ style: AppearanceSnapshot, in context: ModelContext) {
        let target = appearance ?? BottleAppearance()
        if appearance == nil {
            context.insert(target)
            appearance = target
        }
        target.shape = style.shape?.rawValue
        target.glassHex = style.glassHex
        target.capsuleHex = style.capsuleHex
        target.bandHex = style.bandHex
        target.labelHex = style.labelHex
        target.labelTextHex = style.labelTextHex
        target.labelStyle = style.labelStyle
        target.assetVersion = style.assetVersion
        target.isCustomized = style.isCustomized
    }
}
