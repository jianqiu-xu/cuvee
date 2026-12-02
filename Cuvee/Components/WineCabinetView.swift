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

struct CabinetTopCap: View {
    var body: some View {
        VStack(spacing: 0) {
            CabinetCapFace()
                .fill(Color.cuveeOak)
                .frame(height: 22)
            Rectangle()
                .fill(Color.cuveeShelf.opacity(0.7))
                .frame(height: 4)
        }
        .accessibilityHidden(true)
    }
}

struct CabinetCapFace: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: 0, y: rect.maxY))
        path.addLine(to: CGPoint(x: 0, y: 8))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: 6),
            control: CGPoint(x: rect.midX, y: 1)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}

struct CabinetPlinth: View {
    var body: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.cuveeShelf)
                .frame(height: 8)
            Rectangle()
                .fill(Color.cuveeOak)
                .frame(height: 16)
        }
        .accessibilityHidden(true)
    }
}

struct WineCabinetView: View {
    let bottles: [Bottle]
    let flatImageData: (Bottle) -> Data?

    var body: some View {
        let shelves = MemoryCabinet.shelves(from: bottles)
        let cabinet = LazyVStack(spacing: 0) {
            CabinetTopCap()
            ForEach(shelves) { shelf in
                WineShelfRow(shelf: shelf, flatImageData: flatImageData)
            }
            CabinetPlinth()
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 24)
        .frame(maxWidth: 720)
        .frame(maxWidth: .infinity)

        if bottles.isEmpty {
            cabinet
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("Empty wine cabinet")
        } else {
            cabinet
        }
    }
}
