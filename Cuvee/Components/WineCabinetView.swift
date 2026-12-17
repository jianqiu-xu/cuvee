import SwiftUI

struct WineCabinetView: View {
    @Environment(\.dynamicTypeSize) private var type
    let bottles: [Bottle]
    let width: CGFloat
    let viewport: CGFloat
    var highlight: UUID?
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
                                Text(bottle.displayName).font(.cuveeSerif(.headline)).foregroundStyle(Color.cuveeInk)
                                if !bottle.identity.vintage.isEmpty {
                                    Text(bottle.identity.vintage).font(.body).foregroundStyle(Color.cuveeMuted)
                                }
                                if let score = bottle.cabinetScore {
                                    Text("Score \(score)").font(.body.bold()).foregroundStyle(Color.cuveeWine)
                                }
                                if !bottle.memory.line.isEmpty {
                                    Text(bottle.memory.line).font(.body).foregroundStyle(Color.cuveeInk).lineLimit(2)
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
                                 highlight: highlight, onSelect: onSelect)
                        .frame(width: width, height: height)
                        .id(i)
                }
            }
        }
    }
}
