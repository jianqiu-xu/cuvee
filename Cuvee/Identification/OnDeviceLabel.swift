import Foundation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum OnDeviceLabel {
    static func extract(_ request: WineExtraction) async -> LabelFields {
        #if canImport(FoundationModels)
        if #available(iOS 26.0, *), !request.prompt.isEmpty, !Task.isCancelled,
           SystemLanguageModel.default.availability == .available {
            let session = LanguageModelSession(instructions: WineExtraction.instructions)
            return (try? await request.generate(using: session)) ?? LabelFields()
        }
        #endif
        return LabelFields()
    }
}
