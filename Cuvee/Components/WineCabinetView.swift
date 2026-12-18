import SwiftUI

struct WineCabinetView: View {
    private var typography = WineTypography()
    @Environment(\.dynamicTypeSize) private var type
    let bottles: [Bottle]
    let width: CGFloat
    let viewport: CGFloat
    let onSelect: (UUID) -> Void

    var body: some View {
        if type.isAccessibilitySize && !bottles.isEmpty {
            LazyVStack(spacing: 10) {
                ForEach(bottles) { bottle in
                    Button {
                        onSelect(bottle.id)
                    } label: {
                        PaperRow {
                            VStack(alignment: .leading) {
                                Text(bottle.displayName).font(typography.title(bottle.displayName, compact: true)).foregroundStyle(Color.cuveeInk)
                                if !bottle.identity.vintage.isEmpty {
                                    Text(bottle.identity.vintage).font(typography.vintage).foregroundStyle(Color.cuveeMuted)
                                }
                                if let score = bottle.cabinetScore {
                                    Text("Score \(score)").font(typography.score).foregroundStyle(Color.cuveeWine)
                                }
                                if !bottle.memory.line.isEmpty {
                                    Text(bottle.memory.line).font(.memoryText(for: bottle.memory.line)).foregroundStyle(Color.cuveeInk).lineLimit(2)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .id(bottle.id)
                }
            }
            .padding(16)
        } else {
            let height = max(1, width * CabinetGeometry.height / CabinetGeometry.width)
            let shelves = MemoryCabinet.shelves(from: bottles)
            let count = max(shelves.count, Int(ceil((viewport + 112) / height)))
            LazyVStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                    let empty = MemoryShelf(index: i, slots: Array(repeating: nil, count: CabinetGeometry.columns))
                    WineShelfRow(shelf: i < shelves.count ? shelves[i] : empty,
                                 onSelect: onSelect)
                        .frame(width: width, height: height)
                        .id(i)
                }
            }
        }
    }
}
