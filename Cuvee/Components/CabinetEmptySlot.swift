import SwiftUI

/// Straight bay. The sides stay vertical so the shelf reads front-on.
struct SlotWell: Shape {
    func path(in rect: CGRect) -> Path {
        let inset = min(rect.width, rect.height) * 0.06
        return Path(rect.insetBy(dx: inset, dy: inset))
    }
}

/// An open slot. Decorative, so the shelf still reads when a record is absent.
struct CabinetEmptySlot: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            SlotWell()
                .fill(Color.cuveeShelf.opacity(0.28))
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Color.cuveeShelf.opacity(0.75))
                .frame(width: 16, height: 5)
                .padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }
}
