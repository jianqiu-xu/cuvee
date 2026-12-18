import Foundation

/// A routing decision, not a probability. Missing optional details alone
/// (such as the year on non-vintage Champagne) don't justify a cloud request.
enum RecognitionQuality: Equatable {
    case insufficientText, sufficient, needsHelp

    static func evaluate(_ local: LabelReading, lines: [String]) -> Self {
        if local.lwin != nil { return .sufficient }
        guard lines.contains(where: LabelVocabulary.validTitle) else { return .insufficientText }
        let producer = local.producer.labelKey
        guard !producer.isEmpty, let title = local.names.first else { return .needsHelp }
        if title.labelKey != producer { return .sufficient }
        // The most prominent line may be just the producer, ahead of the cuvée.
        return local.names.dropFirst().contains { $0.labelKey != producer } ? .needsHelp : .sufficient
    }
}
