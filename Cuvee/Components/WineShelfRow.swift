import SwiftUI

struct WineShelfRow: View {
    let shelf: MemoryShelf
    var onSelect: (UUID) -> Void = { _ in }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<MemoryCabinet.slotsPerShelf, id: \.self) { index in
                column(index)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .leading) {
                        CabinetGridLine(axis: .vertical)
                    }
            }
        }
        .overlay(alignment: .trailing) {
            CabinetGridLine(axis: .vertical)
        }
        .background(Color.cuveeRecess)
    }

    @ViewBuilder
    private func column(_ index: Int) -> some View {
        let bottle = shelf.slots.indices.contains(index) ? shelf.slots[index] : nil
        if let bottle {
            Button {
                onSelect(bottle.id)
            } label: {
                CabinetBottleSlot(bottle: bottle)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(bottle.cabinetAccessibilityLabel)
                    .accessibilityHint("Shows the bottle card")
            }
            .buttonStyle(CabinetPressButtonStyle())
        } else {
            CabinetBottleSlot(bottle: nil)
                .accessibilityHidden(true)
        }
    }
}
