import SwiftUI

struct CabinetSidePanel: View {
    enum Edge {
        case leading
        case trailing
    }

    let edge: Edge

    var body: some View {
        Rectangle()
            .fill(Color.cuveeOak)
            .frame(width: 14)
            .frame(maxHeight: .infinity)
            .overlay(alignment: edge == .leading ? .trailing : .leading) {
                Rectangle()
                    .fill(Color.cuveeShelf.opacity(0.55))
                    .frame(width: 4)
                    .frame(maxHeight: .infinity)
            }
            .accessibilityHidden(true)
    }
}

struct WineCabinetView: View {
    let bottles: [Bottle]
    let flatImageData: (Bottle) -> Data?
    var viewportHeight: CGFloat

    private var shelves: [MemoryShelf] {
        let content = MemoryCabinet.shelves(from: bottles)
        let minimumRow: CGFloat = 168
        let fitting = max(Int(floor(max(viewportHeight, 0) / minimumRow)), 1)
        let count = max(content.count, fitting)
        guard count > content.count else { return content }
        var padded = content
        for offset in content.count..<count {
            padded.append(
                MemoryShelf(
                    index: 10_000 + offset,
                    slots: Array(repeating: Bottle?.none, count: MemoryCabinet.slotsPerShelf)
                )
            )
        }
        return padded
    }

    private var rowHeight: CGFloat {
        let contentCount = MemoryCabinet.shelves(from: bottles).count
        let count = CGFloat(max(shelves.count, 1))
        guard viewportHeight > 0 else { return 196 }
        let height = viewportHeight / count
        let minimumRow: CGFloat = 168
        let fitting = max(Int(floor(viewportHeight / minimumRow)), 1)
        return contentCount > fitting ? minimumRow : height
    }

    var body: some View {
        let cabinet = LazyVStack(spacing: 0) {
            ForEach(shelves) { shelf in
                WineShelfRow(shelf: shelf, flatImageData: flatImageData)
                    .frame(height: rowHeight)
            }
        }
        .frame(maxWidth: .infinity, minHeight: max(viewportHeight, 0), alignment: .top)

        if bottles.isEmpty {
            cabinet
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Empty wine cabinet")
        } else {
            cabinet
        }
    }
}
