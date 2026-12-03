import Foundation

/// How a bottle is drawn. Kept apart from tasting notes.
/// Every field is optional so a record saved before this existed still decodes.
struct BottleAppearance: Codable, Hashable {
    var shape: String?
    var glassHex: String?
    var capsuleHex: String?
    var bandHex: String?
    /// Files already stored with the record. The renderer does not fetch or generate them.
    var capsuleFilename: String?
    var labelFilename: String?
    var assetVersion: Int?
}
