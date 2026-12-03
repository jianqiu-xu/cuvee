import SwiftUI
import UIKit

struct ShareCardView: View {
    @Environment(BottleStore.self) private var store

    let bottleID: UUID
    var offersSave = false
    var onClose: () -> Void

    @State private var shareURL: URL?

    private var bottle: Bottle? {
        store.bottle(id: bottleID)
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                if let bottle {
                    ShareCardContent(bottle: bottle, flat: flatImage(for: bottle))
                        .frame(maxWidth: ShareCardContent.width)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                }
            }
            if let shareURL {
                ShareLink(item: shareURL) {
                    SecondaryLabel(title: "Share")
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 20)
                .padding(.top, 8)
            }
            if offersSave {
                PrimaryButton(title: "Save in Memories") {
                    store.includeInMemories(bottleID)
                    onClose()
                }
                .padding(20)
            }
        }
        .journalScreen()
        .navigationTitle("Save and share")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", action: onClose)
                    .liquidGlassButton()
            }
        }
        .task(id: bottle) {
            guard let bottle else { return }
            shareURL = ShareCardRenderer.writeTemporaryPNG(bottle: bottle, flat: flatImage(for: bottle))
        }
    }

    private func flatImage(for bottle: Bottle) -> UIImage? {
        FlatBottleImage.uiImage(
            filename: bottle.picture.flatImageFilename,
            data: store.flatImageData(for: bottle)
        )
    }
}

struct ShareCardContent: View {
    static let width: CGFloat = 340

    let bottle: Bottle
    let flat: UIImage?

    var body: some View {
        VStack(spacing: 18) {
            if let flat {
                Image(uiImage: flat)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 280)
                    .accessibilityLabel("Flat bottle")
            }
            if let score = bottle.impression.score {
                VStack(spacing: 2) {
                    Text("\(score)")
                        .font(.system(size: 48, weight: .regular, design: .serif))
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
                    .lineLimit(4)
                    .frame(maxWidth: .infinity)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .background(Color.cuveeCard)
        .overlay(
            Rectangle().stroke(Color.cuveeInk.opacity(0.08), lineWidth: 1)
        )
        .preferredColorScheme(.light)
    }
}

@MainActor
enum ShareCardRenderer {
    static func writeTemporaryPNG(bottle: Bottle, flat: UIImage?) -> URL? {
        guard let data = png(bottle: bottle, flat: flat) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appending(path: "Cuvee-\(bottle.id.uuidString).png")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func png(bottle: Bottle, flat: UIImage?) -> Data? {
        let content = ShareCardContent(bottle: bottle, flat: flat)
            .frame(width: ShareCardContent.width)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        renderer.proposedSize = ProposedViewSize(width: ShareCardContent.width, height: nil)
        return renderer.uiImage?.pngData()
    }
}
