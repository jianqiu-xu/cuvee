import Foundation
import Vision

struct LabelReading: Equatable, Sendable {
    var names: [String] = []
    var vintage = ""
    var grape = ""
    var producer = ""
    var region = ""
    var appellation = ""
    var lwin: String?
    var wineType: WineKind?
    var isEmpty: Bool {
        wineType == nil && names.isEmpty && [vintage, grape, producer, region, appellation].allSatisfy(\.isEmpty)
    }

    static func parse(_ lines: [String], fields: LabelFields = LabelFields(),
                      match: WineCatalog.Match? = nil) -> LabelReading {
        let content = lines.filter { !LabelVocabulary.isBoilerplate($0) }
        let grapes = LabelVocabulary.grapes(in: content)
        var reading = LabelReading()
        reading.producer = match?.producer ?? fields.producer
        reading.region = match?.region ?? fields.region
        reading.appellation = match?.appellation ?? fields.appellation
        reading.lwin = match?.lwin
        reading.wineType = match?.kind ?? WineKind.printed(on: content)
        reading.grape = grapes.isEmpty ? fields.grape : grapes.joined(separator: ", ")
        if let match {
            reading.names.append(match.name)
        } else if LabelVocabulary.validTitle(fields.name) {
            reading.names.append(fields.name)
        }
        let maxYear = Calendar(identifier: .gregorian).component(.year, from: Date())
        var years: Set<String> = []
        for raw in content {
            var line = raw.trimmed
            guard !line.isEmpty, !line.contains("%") else { continue }
            if let year = line.firstMatch(of: #/(?:19|20)[0-9]{2}(?![0-9])/#),
               line[..<year.range.lowerBound].last?.isNumber != true,
               let number = Int(year.output), number <= maxYear,
               line.hasPrefix(year.output) || line.hasSuffix(year.output) || line.hasSuffix("\(year.output)年") {
                years.insert(String(year.output))
                line.removeSubrange(year.range)
                line = line.trimmed
                if ["vintage", "millesime", "年份", "年", "年份 年", "年份年"].contains(line.labelKey) { continue }
            }
            guard reading.names.count < 6, LabelVocabulary.validTitle(line),
                  !reading.names.contains(line) else { continue }
            reading.names.append(line)
        }
        if years.count == 1 { reading.vintage = years.first ?? "" }
        if reading.producer.isEmpty {
            reading.producer = reading.names.first { name in
                let parts = name.labelKey.split(separator: " ", maxSplits: 1)
                return parts.count == 2 && LabelVocabulary.producerPrefixes.contains(String(parts[0]))
            } ?? ""
        }
        return reading
    }

    func apply(to identity: inout IdentityBlock, name: String?) {
        if identity.wineName.trimmed.isEmpty, let name, names.contains(name) { identity.wineName = name }
        if identity.vintage.trimmed.isEmpty { identity.vintage = vintage }
        if identity.wineType == nil { identity.wineType = wineType }
        if identity.grape.trimmed.isEmpty { identity.grape = grape }
        if identity.producer.trimmed.isEmpty { identity.producer = producer }
        if identity.region.trimmed.isEmpty { identity.region = region }
        if identity.appellation.trimmed.isEmpty { identity.appellation = appellation }
    }
}

enum LabelReader {
    static func read(_ jpeg: Data, allowPCC: Bool = false) async throws -> LabelReading {
        try Task.checkCancellation()
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.automaticallyDetectsLanguage = true
        request.usesLanguageCorrection = false
        try VNImageRequestHandler(data: jpeg).perform([request])
        try Task.checkCancellation()
        let observations = (request.results ?? []).filter { $0.topCandidates(1).first?.confidence ?? 0 > 0.35 }
        let lines = observations.compactMap { $0.topCandidates(1).first?.string }
        let prominent = observations.sorted { $0.boundingBox.height > $1.boundingBox.height }
            .compactMap { $0.topCandidates(1).first?.string }
        return try await RecognitionCoordinator.configured.recognize(
            lines: lines, prominent: prominent, allowPCC: allowPCC
        )
    }
}
