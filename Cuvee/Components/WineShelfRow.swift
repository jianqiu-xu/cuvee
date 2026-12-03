import SwiftUI

/// Wood colors sampled from Design/References/angled-cellar-mockup.png.
enum CabinetWood {
    static let back = Color(bottleHex: "69492E")!
    static let floorFar = Color(bottleHex: "8F653E")!
    static let floorNear = Color(bottleHex: "D09A62")!
    static let floorShadow = Color(bottleHex: "A77548")!
    static let dividerFace = Color(bottleHex: "E8B478")!
    static let dividerEdge = Color(bottleHex: "C9945E")!
    static let railTop = Color(bottleHex: "F4C48A")!
    static let railFace = Color(bottleHex: "C18C56")!
    static let railShadow = Color(bottleHex: "65462D")!
}

/// One oblique projection for a whole shelf. Dividers and the beam share it.
enum CabinetProjection {
    static let railFraction: CGFloat = 0.155
    /// How far the back of a divider sits to the right of its front.
    static let slant: CGFloat = 0.055

    static func draw(_ context: GraphicsContext, size: CGSize) {
        let width = size.width
        let height = size.height
        let rail = height * railFraction
        let bayBottom = height - rail
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func fill(_ points: [CGPoint], _ color: Color) {
            guard let first = points.first else { return }
            var path = Path()
            path.move(to: first)
            for point in points.dropFirst() { path.addLine(to: point) }
            path.closeSubpath()
            context.fill(path, with: .color(color))
        }

        fill([point(0, 0), point(width, 0), point(width, height), point(0, height)], CabinetWood.back)

        let bays = MemoryCabinet.slotsPerShelf
        func frontX(_ index: Int) -> CGFloat { width * CGFloat(index) / CGFloat(bays) }
        func backX(_ index: Int) -> CGFloat { frontX(index) + width * slant }

        for bay in 0..<bays {
            let leftFront = frontX(bay)
            let rightFront = frontX(bay + 1)
            let leftBack = backX(bay)
            let rightBack = backX(bay + 1)
            let floorTop = bayBottom * 0.20
            let floorMid = bayBottom * 0.56
            fill(
                [point(leftBack, floorTop), point(rightBack, floorTop), point(rightFront, floorMid), point(leftFront, floorMid)],
                CabinetWood.floorFar
            )
            fill(
                [point(leftFront, floorMid), point(rightFront, floorMid), point(rightFront, bayBottom), point(leftFront, bayBottom)],
                CabinetWood.floorNear
            )
            let shadowLeftBack = leftBack * 0.28 + rightBack * 0.72
            let shadowLeftFront = leftFront * 0.42 + rightFront * 0.58
            fill(
                [point(shadowLeftBack, floorTop), point(rightBack, floorTop * 0.92), point(rightFront, bayBottom), point(shadowLeftFront, bayBottom)],
                CabinetWood.floorShadow
            )
        }

        let face = width * 0.034
        let edge = width * 0.012
        for index in 0...bays {
            let front = frontX(index)
            let back = backX(index)
            fill(
                [point(back - face, 0), point(back, 0), point(front, bayBottom), point(front - face, bayBottom)],
                CabinetWood.dividerFace
            )
            fill(
                [point(back, 0), point(back + edge, 0), point(front + edge, bayBottom), point(front, bayBottom)],
                CabinetWood.dividerEdge
            )
        }

        let top = bayBottom
        let faceTop = top + rail * 0.28
        let shadowTop = height - rail * 0.16
        fill([point(0, top), point(width, top), point(width, faceTop), point(0, faceTop)], CabinetWood.railTop)
        fill([point(0, faceTop), point(width, faceTop), point(width, shadowTop), point(0, shadowTop)], CabinetWood.railFace)
        fill([point(0, shadowTop), point(width, shadowTop), point(width, height), point(0, height)], CabinetWood.railShadow)
    }
}

struct WineShelfRow: View {
    let shelf: MemoryShelf
    var onSelect: (UUID) -> Void = { _ in }

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                CabinetProjection.draw(context, size: size)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
            HStack(spacing: 0) {
                ForEach(0..<MemoryCabinet.slotsPerShelf, id: \.self) { index in
                    column(index)
                }
            }
            .padding(.bottom, geo.size.height * CabinetProjection.railFraction)
        }
        .background(CabinetWood.back)
    }

    @ViewBuilder
    private func column(_ index: Int) -> some View {
        let bottle = shelf.slots.indices.contains(index) ? shelf.slots[index] : nil
        Group {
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
                Color.clear
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
