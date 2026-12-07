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

/// Reads identity fields from a bottle photo.
/// The camera, wine sheet, and cabinet call this protocol.
/// Another provider replaces the implementation, not those screens.
protocol BottleIdentifying: Sendable {
    func identify(originalPhoto: Data) async throws -> IdentitySuggestion
}
