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

    var body: some View {
        columns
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
        HStack(alignment: .bottom, spacing: 0) {
            ForEach(0..<MemoryCabinet.slotsPerShelf, id: \.self) { index in
                column(index)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    .clipped()
            }
        }
        .padding(.horizontal, 14)
        .overlay(alignment: .bottom) {
            CabinetFrontLip()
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
                showsDivider: index < MemoryCabinet.slotsPerShelf - 1
            )
            .accessibilityHidden(true)
        }
    }
}
