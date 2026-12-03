import SwiftUI
import UIKit

struct CabinetPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let lifted = configuration.isPressed && !reduceMotion
        configuration.label
            .scaleEffect(lifted ? 0.98 : 1, anchor: .center)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

struct CabinetBottleSlot: View {
    @Environment(BottleStore.self) private var store
    let bottle: Bottle?

    var body: some View {
        ZStack {
            if let bottle {
                RecliningBottleView(visual: .from(
                    bottle,
                    labelImage: store.labelImage(for: bottle),
                    capsuleImage: store.capsuleImage(for: bottle)
                ))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .contentShape(Rectangle())
    }
}

/// Cabinet-only projection of the existing master geometry. The detail/studio renderer
/// stays upright. Depth scales the cross-section; the exposed base faces the viewer.
private struct RecliningBottleView: View {
    let visual: BottleVisual

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width * 0.62
            let length = geo.size.height * 0.68
            // Rasterize at a readable size, then fit it on the front of the bottle.
            let plate = BottleLabelCompositor.image(for: visual, pointSize: CGSize(width: 180, height: 240))
            Canvas { original, size in
                guard width > 1, length > 1 else { return }
                var shadow = original
                shadow.fill(
                    Path(ellipseIn: CGRect(
                        x: size.width * 0.08,
                        y: size.height * 0.62,
                        width: size.width * 0.78,
                        height: size.height * 0.22
                    )),
                    with: .color(Color.black.opacity(0.16))
                )
                var c = original
                // Capsule sits up and to the right. Clockwise rotation swings the base down-left.
                c.translateBy(x: size.width * 0.58, y: size.height * 0.08)
                c.rotate(by: .degrees(11))
                drawProjectedBottle(c, width: width, length: length, plate: plate)
            }
        }
        .accessibilityHidden(true)
    }

    private func drawProjectedBottle(_ context: GraphicsContext, width w: CGFloat, length l: CGFloat, plate: UIImage) {
        // Cross-sections grow toward the viewer; the bottom is an actual ellipse.
        func scale(_ t: CGFloat) -> CGFloat { 0.76 + 0.24 * t }
        func p(_ x: CGFloat, _ t: CGFloat) -> CGPoint {
            CGPoint(x: (x - 0.5) * w * scale(t), y: t * l * 0.94)
        }
        func polygon(_ points: [CGPoint]) -> Path {
            var result = Path()
            if let first = points.first {
                result.move(to: first)
                for point in points.dropFirst() { result.addLine(to: point) }
                result.closeSubpath()
            }
            return result
        }
        let edges = BordeauxMaster.rightEdge
        let silhouette = polygon(edges.map { p($0.0, $0.1) } + edges.dropLast().reversed().map { p(1 - $0.0, $0.1) })
        let glass = visual.glass
        let capsule = visual.capsule
        let capRect = CGRect(x: -w * 0.27, y: 0, width: w * 0.54, height: l * 0.205)
        let endY = l * 0.92
        let ellipseH = max(6, w * 0.40)
        let base = CGRect(x: -w * 0.50, y: endY - ellipseH * 0.30, width: w * 1.02, height: ellipseH)

        // Long contact shadow rests on the same plane as the bottle.
        context.fill(Path(roundedRect: CGRect(x: -w * 0.32, y: l * 0.17, width: w * 0.91, height: l * 0.79), cornerRadius: w * 0.30), with: .color(Color.black.opacity(0.15)))
        context.fill(silhouette, with: .color(glass))
        context.drawLayer { layer in
            layer.clip(to: silhouette)
            layer.fill(polygon([p(0.78,0.25),p(1,0.36),p(1,1),p(0.82,1)]), with: .color(glass.bottleScaled(0.74)))
            layer.fill(polygon([p(0.17,0.32),p(0.31,0.29),p(0.26,0.41),p(0.15,0.53),p(0.12,0.76),p(0.07,0.65),p(0.08,0.42)]), with: .color(glass.bottleScaled(1.34)))
            if let image = visual.capsuleImage {
                layer.draw(Image(uiImage: image), in: capRect)
            } else {
                layer.fill(Path(capRect), with: .color(capsule))
                layer.fill(polygon([p(0.30,0),p(0.72,0),p(0.71,0.036),p(0.29,0.036)]), with: .color(capsule.bottleScaled(1.20)))
            }
            layer.fill(BordeauxCastle.path { p($0, $1) }, with: .color(visual.band))
            layer.fill(polygon([p(0.62,0),p(0.78,0),p(0.76,0.21),p(0.62,0.21)]), with: .color(Color.black.opacity(0.18)))
            drawFacingLabel(&layer, plate: plate, p: p)
        }
        // Thick dark heel and recessed punt, distinct from a rotated upright icon.
        context.fill(Path(ellipseIn: base), with: .color(glass.bottleScaled(0.72)))
        let punt = base.insetBy(dx: w * 0.105, dy: w * 0.075).offsetBy(dx: 0, dy: w * 0.026)
        context.fill(Path(ellipseIn: punt), with: .color(glass.bottleScaled(0.48)))
    }

    /// The whole plate stays on the face toward the viewer. Edge shade sits on the cylinder.
    private func drawFacingLabel(
        _ layer: inout GraphicsContext,
        plate: UIImage,
        p: (CGFloat, CGFloat) -> CGPoint
    ) {
        let y0: CGFloat = 0.40
        let y1: CGFloat = 0.76
        let x0: CGFloat = 0.12
        let x1: CGFloat = 0.88
        let corners = [p(x0, y0), p(x1, y0), p(x1, y1), p(x0, y1)]
        var quad = Path()
        quad.move(to: corners[0])
        for corner in corners.dropFirst() { quad.addLine(to: corner) }
        quad.closeSubpath()
        let minX = corners.map(\.x).min() ?? 0
        let maxX = corners.map(\.x).max() ?? 0
        let minY = corners.map(\.y).min() ?? 0
        let maxY = corners.map(\.y).max() ?? 0
        layer.drawLayer { face in
            face.clip(to: quad)
            face.draw(Image(uiImage: plate), in: CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY))
            var shade = Path()
            shade.move(to: p(0.72, y0))
            shade.addLine(to: p(x1, y0))
            shade.addLine(to: p(x1, y1))
            shade.addLine(to: p(0.74, y1))
            shade.closeSubpath()
            face.fill(shade, with: .color(Color.black.opacity(0.16)))
            var lift = Path()
            lift.move(to: p(x0, y0))
            lift.addLine(to: p(0.30, y0))
            lift.addLine(to: p(0.28, y1))
            lift.addLine(to: p(x0, y1))
            lift.closeSubpath()
            face.fill(lift, with: .color(Color.white.opacity(0.10)))
        }
    }
}
