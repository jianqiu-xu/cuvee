import SwiftUI

/// Coordinates match Design/Cabinet.swift. Only the whole shelf scales.
enum CabinetGeometry {
    static let width: CGFloat = 1600
    static let height: CGFloat = 780
    static let bottleWidth: CGFloat = 350
    static let bottleHeight: CGFloat = 672
    static let columns = MemoryCabinet.slotsPerShelf
}

struct WineShelfRow: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let shelf: MemoryShelf
    var highlight: UUID?
    let onSelect: (UUID) -> Void

    var body: some View {
        Image(.cabinetBack)
            .resizable()
            .aspectRatio(CabinetGeometry.width / CabinetGeometry.height, contentMode: .fit)
            .accessibilityHidden(true)
            .overlay {
                GeometryReader { geo in
                    let scale = geo.size.width / CabinetGeometry.width
                    HStack(spacing: 0) {
                        ForEach(0..<CabinetGeometry.columns, id: \.self) { index in
                            ZStack(alignment: .top) {
                                if let bottle = shelf.slots[index] {
                                    Image(.cabinetShadow).resizable().accessibilityHidden(true)
                                    Button {
                                        onSelect(bottle.id)
                                    } label: {
                                        BottleArtworkView(visual: store.visual(for: bottle))
                                            .frame(width: CabinetGeometry.bottleWidth * scale,
                                                   height: CabinetGeometry.bottleHeight * scale)
                                            .shadow(color: .yellow.opacity(highlight == bottle.id ? 0.7 : 0),
                                                    radius: 10)
                                            .scaleEffect(!reduceMotion && highlight == bottle.id ? 1.03 : 1)
                                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                                            .contentShape(Rectangle())
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityIdentifier("bottle-\(bottle.id)")
                                    .accessibilityLabel(bottle.cabinetAccessibilityLabel)
                                    .accessibilityHint("Shows the memory")
                                    .transition(reduceMotion ? .opacity : .offset(y: -12).combined(with: .opacity))
                                }
                            }
                            .frame(width: geo.size.width / CGFloat(CabinetGeometry.columns), height: geo.size.height)
                        }
                    }
                }
            }
            .overlay {
                Image(.cabinetRail).resizable().allowsHitTesting(false).accessibilityHidden(true)
            }
    }
}
