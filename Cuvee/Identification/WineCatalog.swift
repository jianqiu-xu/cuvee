import Foundation
import SQLite3

extension String {
    var labelKey: String {
        folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
                locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "œ", with: "oe")
            .replacingOccurrences(of: "æ", with: "ae")
            .split { !$0.isLetter && !$0.isNumber }.joined(separator: " ")
    }
}

/// Query only producers whose distinctive tokens occur in the photo. A producer alone
/// is not sufficient evidence to select one of its wines or to infer a vintage.
enum WineCatalog {
    struct Match: Equatable, Sendable {
        let lwin: String
        let kind: WineKind?
        let name: String
        let producer: String
        let region: String
        let appellation: String
    }

    struct Lookup {
        var match: Match?
        var producer: String?
    }

    private static let generic: Set<String> = [
        "chateau", "domaine", "estate", "winery", "wines", "wine", "vineyards", "della",
        "bodega", "bodegas", "casa", "tenuta", "rouge", "blanc", "reserve", "reserva",
        "grand", "cru", "classe", "premier", "vintage", "france", "italia", "the", "des",
        "cabernet", "sauvignon", "merlot", "pinot", "noir", "syrah", "chardonnay", "malbec",
        "riesling", "rose", "brut", "champagne", "prosecco", "sparkling", "white", "red", "cuvee"
    ]

    static func match(_ lines: [String], url: URL? = Bundle.main.url(forResource: "LWIN", withExtension: "sqlite")) -> Match? {
        lookup(lines, url: url).match
    }

    /// A matched producer is useful even when the cuvée is ambiguous.
    static func lookup(_ lines: [String], url: URL? = Bundle.main.url(forResource: "LWIN", withExtension: "sqlite")) -> Lookup {
        let keys = lines.prefix(35).map(\.labelKey).filter { !$0.isEmpty }
        let words = Set(keys.flatMap { $0.components(separatedBy: " ") })
        let tokens = words.subtracting(generic).subtracting(LabelVocabulary.producerPrefixes).filter { $0.count >= 3 && $0.contains(where: \.isLetter) }
        guard !tokens.isEmpty, let url else { return Lookup() }
        var db: OpaquePointer?
        defer { sqlite3_close(db) }
        guard sqlite3_open_v2(url.path, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return Lookup() }
        var query: OpaquePointer?
        defer { sqlite3_finalize(query) }
        let sql = """
            SELECT p.name, w.lwin, w.name, r.region, r.appellation, w.kind
            FROM token t JOIN producer p ON p.id=t.producer JOIN wine w ON w.producer=p.id
            LEFT JOIN place r ON r.id=w.place WHERE t.word=?
            """
        guard sqlite3_prepare_v2(db, sql, -1, &query, nil) == SQLITE_OK else { return Lookup() }
        func field(_ index: Int32) -> String {
            sqlite3_column_text(query, index).map { String(cString: $0) } ?? ""
        }

        var candidates: [String: (Match, Int)] = [:]
        let printed = WineKind.printed(on: lines)
        var verified: [String: ProducerEvidence] = [:]
        var exactProducers = Set<String>()
        let text = " " + keys.joined(separator: " ") + " "
        for token in tokens.sorted(by: { $0.count == $1.count ? $0 < $1 : $0.count > $1.count }).prefix(24) {
            if Task.isCancelled { return Lookup() }
            sqlite3_reset(query)
            sqlite3_bind_text(query, 1, token, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            while sqlite3_step(query) == SQLITE_ROW {
                let producer = field(0)
                let evidence: ProducerEvidence
                if let known = verified[producer] {
                    evidence = known
                } else {
                    evidence = ProducerEvidence(producer, text: text, lines: keys)
                    verified[producer] = evidence
                    if evidence == .full { exactProducers.insert(producer) }
                }
                guard evidence != .absent else { continue }
                let id = field(1)
                guard candidates[id] == nil else { continue }
                let wine = field(2), region = field(3), appellation = field(4)
                let kind = WineKind(code: field(5))
                // A rosé can be sparkling. Otherwise reject contradictory type evidence.
                if let printed, let kind, printed != kind, !(printed == .rose && kind == .sparkling) { continue }
                let name = wine.labelKey, brand = producer.labelKey
                let locationOnly = name == appellation.labelKey || name == region.labelKey
                let flagship = name == brand || name == brand + " premier cru classe"
                let shortName = name.hasSuffix(" nv") ? String(name.dropLast(3)) : name
                let exact = !shortName.isEmpty && text.contains(" " + shortName + " ")
                // E.g. "Pavillon Blanc" may be on a separate line from "Château Margaux".
                let suffix = " du " + brand
                let cuvee = name.hasSuffix(suffix) ? String(name.dropLast(suffix.count)) : ""
                let printedCuvee = cuvee.count >= 6 && keys.contains(cuvee)
                guard exact || (flagship && evidence == .full) || printedCuvee else { continue }
                // Never expand an abbreviated producer on the strength of a generic color or grade.
                if evidence == .abbreviated && (flagship || LabelVocabulary.isDescriptor(name)) { continue }
                // Prefer a printed cuvée over the estate's flagship. Do not
                // accidentally treat an appellation on its own as the brand.
                if locationOnly && brand == name { continue }
                let area = !appellation.isEmpty && keys.contains(appellation.labelKey)
                let labelScore = (exact || printedCuvee) && !locationOnly ? 50 + shortName.count : 0
                let score = labelScore + (evidence == .full ? 15 : 0) + (area ? 5 : 0)
                let title = flagship || locationOnly || LabelVocabulary.isDescriptor(name) ? producer : wine
                candidates[id] = (Match(lwin: id, kind: kind, name: title, producer: producer,
                                        region: region, appellation: appellation), score)
            }
        }
        let ranked = candidates.values.sorted { $0.1 > $1.1 }
        guard let first = ranked.first, ranked.dropFirst().first?.1 != first.1 else {
            return Lookup(producer: exactProducers.count == 1 ? exactProducers.first : nil)
        }
        return Lookup(match: first.0, producer: first.0.producer)
    }

    private enum ProducerEvidence {
        case full, abbreviated, absent

        init(_ producer: String, text: String, lines: [String]) {
            let key = producer.labelKey
            if key.count >= 4 && text.contains(" " + key + " ") {
                self = .full
                return
            }
            let parts = key.split(separator: " ", maxSplits: 1)
            guard parts.count == 2, LabelVocabulary.producerPrefixes.contains(String(parts[0])) else {
                self = .absent
                return
            }
            let short = String(parts[1])
            // Whole lines only. Never match a fragment inside another estate's name.
            self = short.count >= 5 && lines.contains(short) ? .abbreviated : .absent
        }
    }
}
