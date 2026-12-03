import SwiftUI

struct WineCabinetView: View {
    let bottles: [Bottle]
    var viewportHeight: CGFloat
    var onSelect: (UUID) -> Void = { _ in }

    /// A phone the size of an iPhone 16 Pro shows three and a half rows.
    static func rowHeight(for viewportHeight: CGFloat) -> CGFloat {
        let proposed = max(viewportHeight, 0) / 3.5
        return min(max(proposed, 150), 260)
    }

    private var shelves: [MemoryShelf] {
        let content = MemoryCabinet.shelves(from: bottles)
        let count = max(content.count, 4)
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

    var body: some View {
        let rowHeight = Self.rowHeight(for: viewportHeight)
        let cabinet = VStack(spacing: 0) {
            ForEach(shelves) { shelf in
                WineShelfRow(shelf: shelf, onSelect: onSelect)
                    .frame(height: rowHeight)
                    .overlay(alignment: .bottom) {
                        CabinetGridLine(axis: .horizontal)
                    }
            }
        }
        .background(Color.cuveeRecess)
        .overlay(alignment: .top) {
            CabinetGridLine(axis: .horizontal)
        }
        .frame(maxWidth: .infinity, alignment: .top)

        if bottles.isEmpty {
            cabinet
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Empty wine cabinet")
        } else {
            cabinet
        }
    }
}

enum CabinetGridAxis {
    case horizontal
    case vertical
}

struct CabinetGridLine: View {
    var axis: CabinetGridAxis

    var body: some View {
        Rectangle()
            .fill(Color.cuveeInk.opacity(0.78))
            .frame(
                width: axis == .vertical ? 1 : nil,
                height: axis == .horizontal ? 1 : nil
            )
            .accessibilityHidden(true)
    }
}
