import SwiftUI

struct TastingFields: View {
    @Binding var impression: ImpressionBlock
    @Binding var memory: MemoryBlock

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            single("Color", TastingWords.colors, $impression.color)
            multiple("Aroma", TastingWords.aromas, $impression.aromas)
            single("Body", TastingWords.bodies, $impression.body)
            single("Sweetness", TastingWords.sweetnesses, $impression.sweetness)
            single("Finish", TastingWords.finishes, $impression.finish)
            multiple("Tags", TastingWords.tags, $memory.tags)
            single("Place", TastingWords.places, $memory.place)
            single("Occasion", TastingWords.occasions, $memory.occasion)
        }
        .padding(.top, 14)
    }

    private func single(_ label: String, _ words: [String], _ value: Binding<String?>) -> some View {
        JournalSection(title: label) {
            ChipRow(choices: words, selection: Set([value.wrappedValue].compactMap { $0 })) { choice in
                value.wrappedValue = value.wrappedValue == choice ? nil : choice
            }
        }
    }

    private func multiple(_ label: String, _ words: [String], _ value: Binding<[String]>) -> some View {
        JournalSection(title: label) {
            ChipRow(choices: words, selection: Set(value.wrappedValue)) { choice in
                var updated = Set(value.wrappedValue)
                if !updated.insert(choice).inserted { updated.remove(choice) }
                value.wrappedValue = TastingWords.ordered(words, selected: updated)
            }
        }
    }
}
