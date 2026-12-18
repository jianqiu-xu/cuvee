import SwiftUI
import UIKit

struct ShareCardContent: View {
    private var typography = WineTypography()
    static let width: CGFloat = 340

    let bottle: Bottle
    let visual: BottleVisual

    var body: some View {
        VStack(spacing: 18) {
            BottleArtworkView(visual: visual, pose: .standing)
                .frame(height: 280)
            if let score = bottle.impression.score {
                VStack(spacing: 2) {
                    Text("\(score)")
                        .font(typography.score)
                        .foregroundStyle(Color.cuveeInk)
                    Text("out of 10")
                        .font(.caption)
                        .foregroundStyle(Color.cuveeMuted)
                }
            }
            if !bottle.cardMemory.isEmpty {
                Text(bottle.cardMemory)
                    .font(.memoryText(for: bottle.cardMemory))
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
    static func writeTemporaryPNG(bottle: Bottle, visual: BottleVisual) -> URL? {
        guard let data = png(bottle: bottle, visual: visual) else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appending(path: "Cuvee-\(bottle.id.uuidString).png")
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    private static func png(bottle: Bottle, visual: BottleVisual) -> Data? {
        let content = ShareCardContent(bottle: bottle, visual: visual)
            .frame(width: ShareCardContent.width)
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        renderer.proposedSize = ProposedViewSize(width: ShareCardContent.width, height: nil)
        return renderer.uiImage?.pngData()
    }
}
