import Foundation

enum CabinetSort: String, CaseIterable, Identifiable {
    case newest
    case oldest
    case highestScore

    var id: String { rawValue }

    var title: String {
        switch self {
        case .newest: "Newest saved"
        case .oldest: "Oldest saved"
        case .highestScore: "Highest score"
        }
    }
}

struct MemoryShelf: Identifiable {
    let index: Int
    let slots: [Bottle?]

    var id: String {
        let present = slots.compactMap { $0?.id.uuidString }.joined(separator: "|")
        return "\(index)|\(present)"
    }
}

/// Shelf placement is derived from the records on screen. It is not stored on Bottle.
enum MemoryCabinet {
    static let slotsPerShelf = 4

    static func displayed(
        memories: [Bottle],
        query: String,
        ratedOnly: Bool,
        sort: CabinetSort
    ) -> [Bottle] {
        var bottles = memories.filter { matches($0, query: query) }
        if ratedOnly {
            bottles = bottles.filter { $0.cabinetScore != nil }
        }
        return sorted(bottles, by: sort)
    }

    static func shelves(from bottles: [Bottle]) -> [MemoryShelf] {
        if bottles.isEmpty {
            return [MemoryShelf(index: 0, slots: Array(repeating: Bottle?.none, count: slotsPerShelf))]
        }
        return stride(from: 0, to: bottles.count, by: slotsPerShelf).map { start in
            let slots: [Bottle?] = (0..<slotsPerShelf).map { offset in
                let index = start + offset
                return index < bottles.count ? bottles[index] : nil
            }
            return MemoryShelf(index: start / slotsPerShelf, slots: slots)
        }
    }

    static func controlsAreActive(query: String, ratedOnly: Bool, sort: CabinetSort) -> Bool {
        !query.trimmed.isEmpty || ratedOnly || sort != .newest
    }

    static func countLabel(saved: Int, shown: Int, controlsActive: Bool) -> String {
        if saved == 0 {
            return "No saved memories"
        }
        if !controlsActive {
            return saved == 1 ? "1 saved memory" : "\(saved) saved memories"
        }
        switch shown {
        case 0: return "No matching memories"
        case 1: return "1 matching memory"
        default: return "\(shown) matching memories"
        }
    }

    private static func matches(_ bottle: Bottle, query: String) -> Bool {
        let tokens = query.trimmed.split { $0.isWhitespace }.map(String.init)
        if tokens.isEmpty { return true }
        let fields = [
            bottle.identity.producer,
            bottle.identity.vintage,
            bottle.identity.region,
            bottle.identity.appellation,
            bottle.identity.grape
        ]
        return tokens.allSatisfy { token in
            fields.contains { $0.localizedStandardContains(token) }
        }
    }

    private static func sorted(_ bottles: [Bottle], by sort: CabinetSort) -> [Bottle] {
        bottles.sorted { lhs, rhs in
            switch sort {
            case .newest:
                return ordered(lhs, rhs, newestFirst: true)
            case .oldest:
                return ordered(lhs, rhs, newestFirst: false)
            case .highestScore:
                switch (lhs.cabinetScore, rhs.cabinetScore) {
                case let (left?, right?) where left != right:
                    return left > right
                case (.some, .none):
                    return true
                case (.none, .some):
                    return false
                default:
                    return ordered(lhs, rhs, newestFirst: true)
                }
            }
        }
    }

    /// Equal dates keep a stable UUID order in both directions.
    private static func ordered(_ lhs: Bottle, _ rhs: Bottle, newestFirst: Bool) -> Bool {
        let left = lhs.savedAt ?? .distantPast
        let right = rhs.savedAt ?? .distantPast
        if left != right {
            return newestFirst ? left > right : left < right
        }
        return lhs.id.uuidString < rhs.id.uuidString
    }
}

extension Bottle {
    /// A score of zero, or anything outside 1...10, is treated as unrated.
    var cabinetScore: Int? {
        guard let score = impression.score, (1...10).contains(score) else { return nil }
        return score
    }

    var cabinetProducer: String {
        let producer = identity.producer.trimmed
        return producer.isEmpty ? "Untitled bottle" : producer
    }

    var cabinetAccessibilityLabel: String {
        var parts = [cabinetProducer]
        let vintage = identity.vintage.trimmed
        if !vintage.isEmpty {
            parts.append(vintage)
        }
        if let cabinetScore {
            parts.append("Score \(cabinetScore)")
        }
        return parts.joined(separator: ", ")
    }
}

enum CabinetPreviewData {
    static func bottle(
        producer: String,
        vintage: String = "",
        region: String = "",
        appellation: String = "",
        grape: String = "",
        score: Int? = nil,
        minutesAgo: Int,
        index: Int
    ) -> Bottle {
        let saved = Date(timeIntervalSince1970: 1_700_000_000)
            .addingTimeInterval(TimeInterval(-minutesAgo * 60))
        let id = UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index)) ?? UUID()
        return Bottle(
            id: id,
            createdAt: saved,
            savedAt: saved,
            identity: IdentityBlock(
                producer: producer,
                vintage: vintage,
                region: region,
                appellation: appellation,
                grape: grape
            ),
            impression: ImpressionBlock(score: score),
            memory: MemoryBlock(),
            picture: PictureBlock()
        )
    }

    static func samples(_ count: Int) -> [Bottle] {
        let seeds: [(String, String, String, String, String, Int?)] = [
            ("Domaine Sample", "2019", "Burgundy", "Volnay", "Pinot Noir", 8),
            ("Quiet Farm", "2018", "Loire", "Sancerre", "Sauvignon Blanc", nil),
            ("", "2016", "Rhône", "", "Syrah", 6),
            ("Hill House", "", "Piedmont", "Barolo", "Nebbiolo", 9),
            ("River & Oak", "2020", "Oregon", "Willamette", "Pinot Noir", 7),
            ("Les Chaumes", "2015", "Burgundy", "Gevrey-Chambertin", "Pinot Noir", 10),
            ("Casa Luma", "2021", "Rioja", "", "Tempranillo", 4),
            ("North Slope", "2017", "Napa", "Oakville", "Cabernet Sauvignon", nil)
        ]
        return (0..<count).map { offset in
            let seed = seeds[offset % seeds.count]
            return bottle(
                producer: seed.0,
                vintage: seed.1,
                region: seed.2,
                appellation: seed.3,
                grape: seed.4,
                score: seed.5,
                minutesAgo: offset + 1,
                index: offset + 1
            )
        }
    }
}
