import Foundation

/// Fixed sample fields. Does not read the photo and does not call a model.
struct SampleBottleIdentifier: BottleIdentifying {
    func identify(originalPhoto: Data) async -> IdentitySuggestion {
        _ = originalPhoto
        return IdentitySuggestion(
            producer: "Domaine Sample",
            vintage: "2019",
            region: "Burgundy",
            appellation: "Volnay",
            grape: "Pinot Noir",
            matchConfidence: 0.62,
            isSample: true
        )
    }
}
