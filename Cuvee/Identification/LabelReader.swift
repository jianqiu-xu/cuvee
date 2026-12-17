import Foundation
import Vision

/// On-device label assistance. A prominent line is a *candidate* for the name,
/// never a claim about the producer. Let the user review it before applying.
struct LabelReading: Equatable, Sendable {
    var names: [String]
    var vintage: String
    var grape: String
    var isEmpty: Bool { names.isEmpty && vintage.isEmpty && grape.isEmpty }

    static func parse(_ lines: [String]) -> LabelReading {
        let varieties = ["Cabernet Sauvignon", "Pinot Noir", "Sauvignon Blanc", "Chardonnay",
                         "Riesling", "Pinot Grigio", "Pinot Gris", "Chenin Blanc", "Malbec", "Merlot",
                         "Gamay", "Syrah", "Shiraz", "Nebbiolo", "Grenache", "Tempranillo",
                         "黑皮诺", "赤霞珠", "霞多丽", "长相思", "雷司令"]
        var reading = LabelReading(names: [], vintage: "", grape: "")
        let maxYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        for raw in lines {
            let line = raw.trimmed
            if let year = line.firstMatch(of: #/\b(?:19|20)\d{2}\b/#),
               let number = Int(year.output), number <= maxYear, reading.vintage.isEmpty,
               line.wholeMatch(of: #/(?i)(?:vintage|millesime|millésime|年份)?\s*(?:19|20)\d{2}年?/#) != nil {
                reading.vintage = String(year.output)
                continue
            }
            if let grape = varieties.first(where: { $0.caseInsensitiveCompare(line) == .orderedSame }) {
                if reading.grape.isEmpty { reading.grape = grape }
                continue
            }
            guard reading.names.count < 6, (2...65).contains(line.count),
                  line.contains(where: \.isLetter), !line.contains("%"),
                  !["750", "75 cl", "bottled", "contains", "product of", "www.", "vol.", "sulfite"]
                    .contains(where: { line.localizedCaseInsensitiveContains($0) }),
                  !reading.names.contains(line) else { continue }
            reading.names.append(line)
        }
        return reading
    }

    func apply(to identity: inout IdentityBlock, name: String?) {
        if identity.wineName.trimmed.isEmpty, let name, names.contains(name) { identity.wineName = name }
        if identity.vintage.trimmed.isEmpty { identity.vintage = vintage }
        if identity.grape.trimmed.isEmpty { identity.grape = grape }
    }
}

enum LabelReader {
    static func read(_ jpeg: Data) async throws -> LabelReading {
        try Task.checkCancellation()
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        request.usesLanguageCorrection = false
        let handler = VNImageRequestHandler(data: jpeg)
        try handler.perform([request])
        try Task.checkCancellation()
        let observations = (request.results ?? []).sorted { $0.boundingBox.height > $1.boundingBox.height }
        let lines = observations.compactMap { item -> String? in
            guard let choice = item.topCandidates(1).first, choice.confidence > 0.35 else { return nil }
            return choice.string
        }
        return LabelReading.parse(lines)
    }
}
