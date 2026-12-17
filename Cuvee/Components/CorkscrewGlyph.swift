import SwiftUI

struct CorkscrewGlyph: Shape {
    func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        let origin = CGPoint(x: rect.midX - side / 2, y: rect.midY - side / 2)
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: origin.x + side * x, y: origin.y + side * y)
        }
        var path = Path()
        path.move(to: point(0.16, 0.14))
        path.addLine(to: point(0.84, 0.14))
        path.move(to: point(0.50, 0.14))
        path.addLine(to: point(0.50, 0.38))
        let steps = 56
        let turns = 3.0
        for index in 0...steps {
            let t = CGFloat(index) / CGFloat(steps)
            let angle = t * turns * 2 * .pi
            let x = 0.50 + sin(angle) * 0.20
            let y = 0.38 + t * 0.52
            let next = point(x, y)
            if index == 0 {
                path.move(to: next)
            } else {
                path.addLine(to: next)
            }
        }
        return path
    }
}
