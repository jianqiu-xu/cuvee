import SwiftUI

struct SlotWell: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let topInset = rect.width * 0.2
        path.move(to: CGPoint(x: rect.minX + topInset, y: rect.minY + rect.height * 0.1))
        path.addLine(to: CGPoint(x: rect.maxX - topInset * 0.92, y: rect.minY + rect.height * 0.07))
        path.addLine(to: CGPoint(x: rect.maxX - rect.width * 0.05, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX + rect.width * 0.06, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

/// An open slot. Decorative, so the shelf still reads when a record is absent.
struct CabinetEmptySlot: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            SlotWell()
                .fill(Color.cuveeShelf.opacity(0.28))
                .padding(.horizontal, 5)
                .padding(.top, 8)
                .padding(.bottom, 14)
            RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                .fill(Color.cuveeShelf.opacity(0.75))
                .frame(width: 16, height: 5)
                .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .accessibilityHidden(true)
    }
}
