import SwiftUI

struct CabinetFrontLip: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.cuveeOak)
                .frame(height: 2)
            Rectangle()
                .fill(Color.cuveeShelf)
                .frame(height: 8)
            Rectangle()
                .fill(Color.cuveeInk.opacity(0.14))
                .frame(height: 2)
        }
        .accessibilityHidden(true)
    }
}

struct WineShelfRow: View {
    let shelf: MemoryShelf
    let flatImageData: (Bottle) -> Data?

    @Environment(\.horizontalSizeClass) private var sizeClass
    @ScaledMetric(relativeTo: .body) private var compactArt: CGFloat = 112
    @ScaledMetric(relativeTo: .body) private var regularArt: CGFloat = 148

    private var artHeight: CGFloat {
        sizeClass == .regular ? regularArt : compactArt
    }

    var body: some View {
        columns
            .padding(.horizontal, 14)
            .background {
                HStack(spacing: 0) {
                    CabinetSidePanel(edge: .leading)
                    Color.cuveeRecess
                    CabinetSidePanel(edge: .trailing)
                }
                .accessibilityHidden(true)
            }
    }

    private var columns: some View {
        HStack(alignment: .top, spacing: 0) {
            ForEach(0..<MemoryCabinet.slotsPerShelf, id: \.self) { index in
                column(index)
                    .frame(maxWidth: .infinity, alignment: .top)
            }
        }
        .overlay(alignment: .top) {
            CabinetFrontLip()
                .padding(.top, max(artHeight - 12, 0))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func column(_ index: Int) -> some View {
        let bottle = shelf.slots.indices.contains(index) ? shelf.slots[index] : nil
        if let bottle {
            NavigationLink(value: bottle.id) {
                CabinetBottleSlot(
                    bottle: bottle,
                    flatImageData: flatImageData(bottle),
                    artHeight: artHeight,
                    showsDivider: index < MemoryCabinet.slotsPerShelf - 1
                )
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(bottle.cabinetAccessibilityLabel)
            }
            .buttonStyle(CabinetPressButtonStyle())
        } else {
            CabinetBottleSlot(
                bottle: nil,
                flatImageData: nil,
                artHeight: artHeight,
                showsDivider: index < MemoryCabinet.slotsPerShelf - 1
            )
            .accessibilityHidden(true)
        }
    }
}
