import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum CloudLabelStatus: Sendable {
    case available, unavailable, quotaReached
}

protocol CloudLabelExtracting: Sendable {
    var status: CloudLabelStatus { get async }
    func extract(_ request: WineExtraction) async throws -> LabelFields
}

/// Creating the model starts system authentication. Keep it lazy and shared,
/// and create a separate session for each label.
#if canImport(FoundationModels) && compiler(>=6.4)
@available(iOS 27.0, *)
struct PCCLabel: CloudLabelExtracting {
    private static let model = PrivateCloudComputeLanguageModel()

    var status: CloudLabelStatus {
        guard Self.model.isAvailable else { return .unavailable }
        return Self.model.quotaUsage.isLimitReached ? .quotaReached : .available
    }

    func extract(_ request: WineExtraction) async throws -> LabelFields {
        let session = LanguageModelSession(model: Self.model, instructions: WineExtraction.instructions)
        return try await request.generate(using: session)
    }
}
#endif
