import Foundation

struct IdentitySuggestion: Equatable, Sendable {
    var producer: String
    var vintage: String
    var region: String
    var appellation: String
    var grape: String
    var matchConfidence: Double?
    /// True when the fields are a sample, not a reading of the photo.
    var isSample: Bool
}

/// Suggests identity fields from a bottle photo.
/// Version one ships `SampleBottleIdentifier`, which does not call a model.
protocol BottleIdentifying: Sendable {
    func identify(originalPhoto: Data) async -> IdentitySuggestion
}
