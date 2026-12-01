import Foundation

enum TastingWords {
    static let colors = ["Straw", "Gold", "Pink", "Ruby", "Purple", "Garnet", "Tawny"]
    static let aromas = [
        "Citrus", "Apple", "Stone fruit", "Red berry", "Dark berry",
        "Floral", "Herbs", "Spice", "Earth", "Oak", "Bread", "Honey",
    ]
    static let bodies = ["Light", "Medium", "Full"]
    static let sweetnesses = ["Dry", "Off-dry", "Sweet"]
    static let finishes = ["Short", "Medium", "Long"]
    static let tags = ["Weeknight", "Celebration", "Gift", "Again"]
    static let places = ["Home", "Friend", "Restaurant"]
    static let occasions = ["Dinner", "A glass", "A toast"]

    static func ordered(_ vocabulary: [String], selected: Set<String>) -> [String] {
        let known = vocabulary.filter { selected.contains($0) }
        let extras = selected.subtracting(vocabulary).sorted()
        return known + extras
    }
}
