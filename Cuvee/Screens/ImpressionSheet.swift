import SwiftUI

/// One scroll for a new card and for editing one later.
/// Chips and score go to the impression block. The line, tags, place, and occasion go to the memory block.
struct ImpressionSheet: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let bottleID: UUID
    var onContinue: (() -> Void)?
    var onClose: (() -> Void)?

    @State private var didLoad = false
    @State private var color: String?
    @State private var aromas: Set<String> = []
    @State private var bodyFeel: String?
    @State private var sweetness: String?
    @State private var finish: String?
    @State private var score: Int?
    @State private var memoryLine = ""
    @State private var tags: Set<String> = []
    @State private var place: String?
    @State private var occasion: String?

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    JournalSection(title: "Color") {
                        ChipRow(choices: TastingWords.colors, selection: single(color)) { choice in
                            color = color == choice ? nil : choice
                        }
                    }
                    JournalSection(title: "Aroma") {
                        ChipRow(choices: TastingWords.aromas, selection: aromas) { choice in
                            if aromas.contains(choice) {
                                aromas.remove(choice)
                            } else {
                                aromas.insert(choice)
                            }
                        }
                    }
                    JournalSection(title: "Body") {
                        ChipRow(choices: TastingWords.bodies, selection: single(bodyFeel)) { choice in
                            bodyFeel = bodyFeel == choice ? nil : choice
                        }
                    }
                    JournalSection(title: "Sweetness") {
                        ChipRow(choices: TastingWords.sweetnesses, selection: single(sweetness)) { choice in
                            sweetness = sweetness == choice ? nil : choice
                        }
                    }
                    JournalSection(title: "Finish") {
                        ChipRow(choices: TastingWords.finishes, selection: single(finish)) { choice in
                            finish = finish == choice ? nil : choice
                        }
                    }
                    JournalSection(title: "Score") {
                        ScorePicker(score: $score)
                    }
                    JournalSection(title: "Memory", caption: "The line is what the card shows.") {
                        TextField("", text: $memoryLine)
                            .font(.cuveeSerif(.body))
                            .padding(12)
                            .background(Color.cuveeCard)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.cuveeInk.opacity(0.08), lineWidth: 1)
                            )
                    }
                    JournalSection(title: "Tags") {
                        ChipRow(choices: TastingWords.tags, selection: tags) { choice in
                            if tags.contains(choice) {
                                tags.remove(choice)
                            } else {
                                tags.insert(choice)
                            }
                        }
                    }
                    JournalSection(title: "Place") {
                        ChipRow(choices: TastingWords.places, selection: single(place)) { choice in
                            place = place == choice ? nil : choice
                        }
                    }
                    JournalSection(title: "Occasion") {
                        ChipRow(choices: TastingWords.occasions, selection: single(occasion)) { choice in
                            occasion = occasion == choice ? nil : choice
                        }
                    }
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)

            PrimaryButton(title: onContinue == nil ? "Save" : "Continue") {
                save()
                if let onContinue {
                    onContinue()
                } else {
                    dismiss()
                }
            }
            .padding(20)
        }
        .journalScreen()
        .navigationTitle("First impression")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button(onClose == nil ? "Close" : "Cancel") {
                    if let onClose {
                        onClose()
                    } else {
                        save()
                        dismiss()
                    }
                }
                .liquidGlassButton()
            }
        }
        .onAppear(perform: loadIfNeeded)
        .onDisappear {
            guard didLoad else { return }
            save()
        }
    }

    private func single(_ value: String?) -> Set<String> {
        guard let value else { return [] }
        return [value]
    }

    private func loadIfNeeded() {
        guard !didLoad, let bottle = store.bottle(id: bottleID) else { return }
        color = bottle.impression.color
        aromas = Set(bottle.impression.aromas)
        bodyFeel = bottle.impression.body
        sweetness = bottle.impression.sweetness
        finish = bottle.impression.finish
        score = bottle.impression.score
        memoryLine = bottle.memory.line
        tags = Set(bottle.memory.tags)
        place = bottle.memory.place
        occasion = bottle.memory.occasion
        didLoad = true
    }

    private func save() {
        guard didLoad, store.bottle(id: bottleID) != nil else { return }
        let validScore: Int?
        if let score, (1...10).contains(score) {
            validScore = score
        } else {
            validScore = nil
        }
        let impression = ImpressionBlock(
            color: color,
            aromas: TastingWords.ordered(TastingWords.aromas, selected: aromas),
            body: bodyFeel,
            sweetness: sweetness,
            finish: finish,
            score: validScore
        )
        let memory = MemoryBlock(
            line: memoryLine.trimmed,
            tags: TastingWords.ordered(TastingWords.tags, selected: tags),
            place: place,
            occasion: occasion
        )
        store.updateImpression(bottleID, impression)
        store.updateMemory(bottleID, memory)
    }
}
