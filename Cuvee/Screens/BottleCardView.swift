import SwiftUI
import UIKit

struct BottleCardView: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let bottleID: UUID

    @State private var editingImpression = false
    @State private var editingWine = false
    @State private var confirmingRemove = false
    @State private var shareURL: URL?

    private var bottle: Bottle? {
        store.bottle(id: bottleID)
    }

    var body: some View {
        ScrollView {
            if let bottle {
                card(bottle)
            }
        }
        .journalScreen()
        .navigationTitle(navigationTitle)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editingImpression) {
            NavigationStack {
                ImpressionSheet(bottleID: bottleID)
            }
            .environment(store)
            .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $editingWine) {
            NavigationStack {
                WineView(bottleID: bottleID)
            }
            .environment(store)
            .presentationDragIndicator(.visible)
        }
        .confirmationDialog(
            "Remove this bottle?",
            isPresented: $confirmingRemove,
            titleVisibility: .visible
        ) {
            Button("Remove", role: .destructive) {
                store.delete(bottleID)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The photo and the card are deleted from this phone.")
        }
        .task(id: bottle) {
            guard let bottle else { return }
            shareURL = ShareCardRenderer.writeTemporaryPNG(bottle: bottle, flat: flatImage(for: bottle))
        }
    }

    private var navigationTitle: String {
        let producer = bottle?.identity.producer ?? ""
        return producer.isEmpty ? "Bottle" : producer
    }

    private func card(_ bottle: Bottle) -> some View {
        VStack(spacing: 22) {
            FlatBottleView(
                filename: bottle.picture.flatImageFilename,
                data: store.flatImageData(for: bottle)
            )
            .frame(height: 340)

            VStack(spacing: 6) {
                if !bottle.producerAndVintage.isEmpty {
                    Text(bottle.producerAndVintage)
                        .font(.cuveeSerif(.title2))
                        .foregroundStyle(Color.cuveeInk)
                        .multilineTextAlignment(.center)
                }
                if !bottle.identity.region.isEmpty {
                    Text(bottle.identity.region)
                        .font(.subheadline)
                        .foregroundStyle(Color.cuveeMuted)
                }
            }

            if let score = bottle.impression.score {
                VStack(spacing: 2) {
                    Text("\(score)")
                        .font(.system(size: 44, weight: .regular, design: .serif))
                        .foregroundStyle(Color.cuveeInk)
                    Text("out of 10")
                        .font(.caption)
                        .foregroundStyle(Color.cuveeMuted)
                }
            }

            if !bottle.cardMemory.isEmpty {
                Text(bottle.cardMemory)
                    .font(.cuveeSerif(.title3))
                    .foregroundStyle(Color.cuveeInk)
                    .multilineTextAlignment(.center)
            }

            if let place = bottle.memory.place, !place.isEmpty {
                Text(place)
                    .font(.subheadline)
                    .foregroundStyle(Color.cuveeMuted)
            }

            // Stored with the wine. Opening this card does not choose a new sentence.
            if !bottle.identity.lessonSentence.isEmpty {
                LessonRow(chips: bottle.impression.chipWords, sentence: bottle.identity.lessonSentence)
                    .frame(maxWidth: 420, alignment: .leading)
            }

            VStack(spacing: 12) {
                Button {
                    editingImpression = true
                } label: {
                    SecondaryLabel(title: "Edit impression")
                }
                .buttonStyle(.plain)

                Button {
                    editingWine = true
                } label: {
                    SecondaryLabel(title: "Edit the wine")
                }
                .buttonStyle(.plain)

                if let shareURL {
                    ShareLink(item: shareURL) {
                        SecondaryLabel(title: "Share")
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    confirmingRemove = true
                } label: {
                    Text("Remove from Memories")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color.cuveeWine)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .liquidGlassSurface()
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
        }
        .padding(24)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
    }

    private func flatImage(for bottle: Bottle) -> UIImage? {
        FlatBottleImage.uiImage(
            filename: bottle.picture.flatImageFilename,
            data: store.flatImageData(for: bottle)
        )
    }
}
