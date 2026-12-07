import Foundation

/// Fixed sample fields for cabinet previews. The camera path does not use this.
struct SampleBottleIdentifier: BottleIdentifying {
    func identify(originalPhoto: Data) async throws -> IdentitySuggestion {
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
