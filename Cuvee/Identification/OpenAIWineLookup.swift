import Foundation
import UIKit

/// Why a photo did not become wine fields. The sheet shows this and leaves the fields empty.
enum WineLookupFailure: Error, Equatable {
    case missingKey
    case rejectedKey
    case unreadablePhoto
    case couldNotRead

    var message: String {
        switch self {
        case .missingKey:
            return "No lookup key is set. Cuvee reads CUVEE_OPENAI_API_KEY, or a gitignored OpenAI.local file. These fields were left empty."
        case .rejectedKey:
            return "The lookup key was rejected. These fields were left empty."
        case .unreadablePhoto:
            return "That photo could not be read. These fields were left empty."
        case .couldNotRead:
            return "Cuvee could not read the producer, vintage, and region from this photo. These fields were left empty."
        }
    }
}

/// `CUVEE_OPENAI_API_KEY` in the process environment, or one line in a gitignored `OpenAI.local` file in the app bundle.
enum OpenAICredential {
    static let environmentVariable = "CUVEE_OPENAI_API_KEY"

    static func value() -> String? {
        if let environment = ProcessInfo.processInfo.environment[environmentVariable]?.trimmed, !environment.isEmpty {
            return environment
        }
        return bundledFile()
    }

    private static func bundledFile() -> String? {
        guard let url = Bundle.main.url(forResource: "OpenAI", withExtension: "local"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return nil }
        for line in text.split(whereSeparator: \.isNewline) {
            var trimmed = String(line).trimmed
            if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
            if trimmed.hasPrefix("export ") {
                trimmed = String(trimmed.dropFirst("export ".count)).trimmed
            }
            let prefix = "\(environmentVariable)="
            if trimmed.hasPrefix(prefix) {
                trimmed = String(trimmed.dropFirst(prefix.count)).trimmed
                if trimmed.hasPrefix("\""), trimmed.hasSuffix("\""), trimmed.count >= 2 {
                    trimmed = String(trimmed.dropFirst().dropLast())
                }
            }
            if !trimmed.isEmpty { return trimmed }
        }
        return nil
    }
}

/// OpenAI vision reading of a bottle photo. Swap this type to change provider.
struct OpenAIWineLookup: BottleIdentifying {
    static let model = "gpt-4.1-mini"

    private static let endpoint = URL(string: "https://api.openai.com/v1/chat/completions")!
    private static let prompt = """
    Read the wine label in this photo. Return a JSON object with string fields producer, vintage, region, appellation, and grape. \
    producer is the winery or producer printed on the label. \
    vintage is the four-digit harvest year if one is printed, otherwise an empty string. \
    region, appellation, and grape are the place and variety printed on the label. \
    Use an empty string for any field you cannot read. Do not guess, and do not invent a producer, year, or region.
    """

    var credential: @Sendable () -> String?
    var session: URLSession

    init(
        credential: @escaping @Sendable () -> String? = OpenAICredential.value,
        session: URLSession = .shared
    ) {
        self.credential = credential
        self.session = session
    }

    func identify(originalPhoto: Data) async throws -> IdentitySuggestion {
        guard let key = credential()?.trimmed, !key.isEmpty else {
            throw WineLookupFailure.missingKey
        }
        guard let jpeg = Self.preparedJPEG(originalPhoto) else {
            throw WineLookupFailure.unreadablePhoto
        }

        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 45
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        let body: [String: Any] = [
            "model": Self.model,
            "max_tokens": 300,
            "response_format": ["type": "json_object"],
            "messages": [
                [
                    "role": "user",
                    "content": [
                        ["type": "text", "text": Self.prompt],
                        [
                            "type": "image_url",
                            "image_url": [
                                "url": "data:image/jpeg;base64,\(jpeg.base64EncodedString())",
                                "detail": "high"
                            ]
                        ]
                    ]
                ]
            ]
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw WineLookupFailure.couldNotRead
        }

        guard let http = response as? HTTPURLResponse else {
            throw WineLookupFailure.couldNotRead
        }
        if http.statusCode == 401 || http.statusCode == 403 {
            throw WineLookupFailure.rejectedKey
        }
        guard (200..<300).contains(http.statusCode) else {
            throw WineLookupFailure.couldNotRead
        }
        guard let fields = Self.fields(from: data) else {
            throw WineLookupFailure.couldNotRead
        }
        return IdentitySuggestion(
            producer: fields.producer,
            vintage: Self.vintage(fields.vintage),
            region: fields.region,
            appellation: fields.appellation,
            grape: fields.grape,
            matchConfidence: nil,
            isSample: false
        )
    }

    private static func preparedJPEG(_ data: Data) -> Data? {
        guard !data.isEmpty, let image = UIImage(data: data) else { return nil }
        return ImageEncoding.jpeg(image, maxEdge: 1600, quality: 0.8)
    }

    private struct Fields {
        var producer: String
        var vintage: String
        var region: String
        var appellation: String
        var grape: String
    }

    private static func fields(from data: Data) -> Fields? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = root["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any],
              let content = contentString(message["content"]),
              let object = jsonObject(from: content) else { return nil }
        return Fields(
            producer: field(object, "producer"),
            vintage: field(object, "vintage"),
            region: field(object, "region"),
            appellation: field(object, "appellation"),
            grape: field(object, "grape")
        )
    }

    private static func contentString(_ value: Any?) -> String? {
        if let text = value as? String { return text }
        if let parts = value as? [[String: Any]] {
            let text = parts.compactMap { $0["text"] as? String }.joined()
            return text.isEmpty ? nil : text
        }
        return nil
    }

    private static func jsonObject(from content: String) -> [String: Any]? {
        var text = content.trimmed
        if text.hasPrefix("```") {
            text = text.replacingOccurrences(of: "```json", with: "")
            text = text.replacingOccurrences(of: "```", with: "")
            text = text.trimmed
        }
        guard let data = text.data(using: .utf8),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        return object
    }

    private static func field(_ object: [String: Any], _ key: String) -> String {
        if let string = object[key] as? String { return string.trimmed }
        if let number = object[key] as? Int { return String(number) }
        if let number = object[key] as? Double { return String(Int(number)) }
        return ""
    }

    private static func vintage(_ raw: String) -> String {
        let trimmed = raw.trimmed
        if trimmed.isEmpty || trimmed.count <= 12 { return trimmed }
        guard let match = trimmed.range(of: #"(?:19|20)\d{2}"#, options: .regularExpression) else { return "" }
        return String(trimmed[match])
    }
}
