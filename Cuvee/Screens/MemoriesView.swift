import SwiftUI

struct DraftBottle: Identifiable {
    let id: UUID
}

struct MemoriesView: View {
    @Environment(BottleStore.self) private var store
    @State private var draft: DraftBottle?

    private let columns = [GridItem(.adaptive(minimum: 156), spacing: 16)]

    var body: some View {
        NavigationStack {
            Group {
                if store.memories.isEmpty {
                    empty
                } else {
                    grid
                }
            }
            .journalScreen()
            .navigationTitle("Memories")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: startDraft) {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Photograph a bottle")
                }
            }
        }
        .fullScreenCover(item: $draft) { draft in
            CreateBottleFlow(bottleID: draft.id)
                .environment(store)
        }
        .alert(
            "Could not save",
            isPresented: Binding(
                get: { store.saveError != nil },
                set: { if !$0 { store.saveError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.saveError ?? "")
        }
    }

    private var empty: some View {
        VStack(spacing: 20) {
            Spacer()
            Text("Photograph a bottle to keep a memory of it.")
                .font(.body)
                .foregroundStyle(Color.cuveeMuted)
                .multilineTextAlignment(.center)
            PrimaryButton(title: "Photograph a bottle", action: startDraft)
                .frame(maxWidth: 280)
            Spacer()
        }
        .padding(32)
    }

    private var grid: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(store.memories) { bottle in
                    NavigationLink {
                        BottleCardView(bottleID: bottle.id)
                    } label: {
                        MemoryTile(bottle: bottle)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(20)
        }
    }

    private func startDraft() {
        let bottle = store.createDraft()
        draft = DraftBottle(id: bottle.id)
    }
}

private struct MemoryTile: View {
    @Environment(BottleStore.self) private var store
    let bottle: Bottle

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            FlatBottleView(
                filename: bottle.picture.flatImageFilename,
                data: store.flatImageData(for: bottle)
            )
            .frame(height: 200)
            .frame(maxWidth: .infinity)

            if !title.isEmpty {
                Text(title)
                    .font(.cuveeSerif(.headline))
                    .foregroundStyle(Color.cuveeInk)
                    .lineLimit(2)
            }
            if let score = bottle.impression.score {
                Text("\(score)")
                    .font(.cuveeSerif(.subheadline))
                    .foregroundStyle(Color.cuveeMuted)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cuveeCard)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color.cuveeInk.opacity(0.08), lineWidth: 1)
        )
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var title: String {
        bottle.producerAndVintage
    }

    private var accessibilityLabel: String {
        var parts: [String] = []
        if !title.isEmpty {
            parts.append(title)
        }
        if let score = bottle.impression.score {
            parts.append("Score \(score)")
        }
        return parts.isEmpty ? "Bottle" : parts.joined(separator: ", ")
    }
}

#Preview("Memories") {
    MemoriesPreviewHost()
}

private struct MemoriesPreviewHost: View {
    @State private var store = BottleStore()

    var body: some View {
        MemoriesView()
            .environment(store)
            .environment(\.bottleIdentifier, SampleBottleIdentifier())
            .preferredColorScheme(.light)
    }
}
