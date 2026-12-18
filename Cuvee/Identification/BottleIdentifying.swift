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
    var wineName = ""
}

/// Optional online lookup for developer builds. Local recognition uses LabelReader.
protocol BottleIdentifying: Sendable {
    func identify(originalPhoto: Data) async throws -> IdentitySuggestion
}

extension IdentityBlock {
    /// Merge into the editor's local copy so cancelling cannot commit a partial result.
    mutating func apply(_ suggestion: IdentitySuggestion) {
        if wineName.trimmed.isEmpty { wineName = suggestion.wineName }
        if producer.isEmpty { producer = suggestion.producer }
        if vintage.isEmpty { vintage = suggestion.vintage }
        if region.isEmpty { region = suggestion.region }
        if appellation.isEmpty { appellation = suggestion.appellation }
        if grape.isEmpty { grape = suggestion.grape }
        if matchConfidence == nil { matchConfidence = suggestion.matchConfidence }
        suggestionApplied = true
        suggestionIsSample = suggestion.isSample
    }
}
