import SwiftUI
import UIKit

/// The plate on the shared bottle. Pass an image when a later step has drawn one.
/// With no image, the plate uses only this record's own name, vintage, and region.
struct CabinetBottleLabel: Equatable {
    var image: UIImage?
    var producer: String
    var vintage: String
    var region: String

    static func fromRecord(_ bottle: Bottle, image: UIImage? = nil) -> CabinetBottleLabel {
        CabinetBottleLabel(
            image: image,
            producer: bottle.identity.producer.trimmed,
            vintage: bottle.identity.vintage.trimmed,
            region: bottle.identity.region.trimmed
        )
    }
}

/// Where a bottle's plate comes from. The record source does not invent words.
protocol CabinetBottleLabelSource {
    func label(for bottle: Bottle) -> CabinetBottleLabel
}

struct RecordTextBottleLabel: CabinetBottleLabelSource {
    var image: (Bottle) -> UIImage? = { _ in nil }

    func label(for bottle: Bottle) -> CabinetBottleLabel {
        CabinetBottleLabel.fromRecord(bottle, image: image(bottle))
    }
}

/// One flat Bordeaux used for every record.
/// A cabinet slot fits the whole bottle, so the body fills the lower part of the cell
/// and the capsule stays visible. `showsFullBottle` is false when a caller wants only the lower half.
struct BordeauxBottleView: View {
    var label: CabinetBottleLabel
    var showsFullBottle: Bool = false

    /// Full-bottle height divided by width. Tall enough that a slot cell is filled vertically.
    private let naturalRatio: CGFloat = 2.55

    var body: some View {
        GeometryReader { geo in
            let full = drawingSize(in: geo.size)
            Color.clear
                .overlay(alignment: .bottom) {
                    ZStack {
                        BordeauxBottleArt()
                        CabinetBottleLabelPlate(label: label)
                            .frame(width: full.width * 0.46, height: full.height * 0.24)
                            .position(x: full.width * 0.5, y: full.height * 0.67)
                    }
                    .frame(width: full.width, height: full.height)
                }
                .clipped()
        }
        .accessibilityHidden(true)
    }

    private func drawingSize(in cell: CGSize) -> CGSize {
        let width = max(cell.width, 1)
        let height = max(cell.height, 1)
        if showsFullBottle {
            let fittedWidth = min(width, height / naturalRatio)
            return CGSize(width: fittedWidth, height: fittedWidth * naturalRatio)
        }
        let fullHeight = height * 2
        return CGSize(width: fullHeight / naturalRatio, height: fullHeight)
    }
}

/// Flat glass, capsule, side band, and the single shoulder highlight. The label plate is separate.
private struct BordeauxBottleArt: View {
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            ZStack {
                ZStack {
                    BordeauxSilhouette()
                        .fill(Self.glass)
                    BordeauxSideBand()
                        .fill(Self.glassSide)
                    Capsule()
                        .fill(Self.highlight)
                        .frame(width: width * 0.035, height: height * 0.055)
                        .rotationEffect(.degrees(-40))
                        .position(x: width * 0.36, y: height * 0.325)
                }
                .mask(BordeauxSilhouette())

                CapsuleFoil()
                    .fill(Self.capsule)
                CapsuleTop()
                    .fill(Self.capsuleTop)
                CapsuleBand()
                    .fill(Self.cream)
                CapsuleMerlons()
                    .fill(Self.cream)
            }
        }
    }

    /// Near-black burgundy glass #2E1A22.
    private static let glass = Color(red: 46.0 / 255, green: 26.0 / 255, blue: 34.0 / 255)
    /// Flat lighter band along the left of the body.
    private static let glassSide = Color(red: 82.0 / 255, green: 54.0 / 255, blue: 64.0 / 255)
    /// Deep red capsule #A3302E.
    private static let capsule = Color(red: 163.0 / 255, green: 48.0 / 255, blue: 46.0 / 255)
    /// Slightly lighter flat top of the capsule.
    private static let capsuleTop = Color(red: 190.0 / 255, green: 78.0 / 255, blue: 72.0 / 255)
    private static let cream = Color(red: 239.0 / 255, green: 227.0 / 255, blue: 200.0 / 255)
    private static let highlight = Color(red: 236.0 / 255, green: 220.0 / 255, blue: 204.0 / 255)
}

/// Straight cylindrical body, high rounded shoulders, medium neck, flat base with rounded corners.
private struct BordeauxSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: point(0.435, 0.010, in: rect))
        path.addLine(to: point(0.565, 0.010, in: rect))
        path.addQuadCurve(to: point(0.595, 0.042, in: rect), control: point(0.600, 0.012, in: rect))
        path.addQuadCurve(to: point(0.555, 0.068, in: rect), control: point(0.590, 0.064, in: rect))
        path.addLine(to: point(0.555, 0.188, in: rect))
        path.addCurve(
            to: point(0.735, 0.385, in: rect),
            control1: point(0.555, 0.292, in: rect),
            control2: point(0.735, 0.292, in: rect)
        )
        path.addLine(to: point(0.735, 0.925, in: rect))
        path.addQuadCurve(to: point(0.690, 0.978, in: rect), control: point(0.735, 0.978, in: rect))
        path.addLine(to: point(0.310, 0.978, in: rect))
        path.addQuadCurve(to: point(0.265, 0.925, in: rect), control: point(0.265, 0.978, in: rect))
        path.addLine(to: point(0.265, 0.385, in: rect))
        path.addCurve(
            to: point(0.445, 0.188, in: rect),
            control1: point(0.265, 0.292, in: rect),
            control2: point(0.445, 0.292, in: rect)
        )
        path.addLine(to: point(0.445, 0.068, in: rect))
        path.addQuadCurve(to: point(0.405, 0.042, in: rect), control: point(0.410, 0.064, in: rect))
        path.addQuadCurve(to: point(0.435, 0.010, in: rect), control: point(0.400, 0.012, in: rect))
        path.closeSubpath()
        return path
    }

    private func point(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
    }
}

/// A flat vertical strip on the left of the body. No gradient.
private struct BordeauxSideBand: Shape {
    func path(in rect: CGRect) -> Path {
        let band = CGRect(
            x: rect.minX + rect.width * 0.295,
            y: rect.minY + rect.height * 0.42,
            width: rect.width * 0.07,
            height: rect.height * 0.50
        )
        return Path(band)
    }
}

/// Red foil over the neck, with a castle cut along the bottom edge.
private struct CapsuleFoil: Shape {
    func path(in rect: CGRect) -> Path {
        let left: CGFloat = 0.405
        let right: CGFloat = 0.595
        let neck: CGFloat = 0.118
        let foot: CGFloat = 0.148
        let merlons = 4
        let gaps = merlons - 1
        let span = right - left
        let merlonWidth = span * 0.16
        let gapWidth = (span - merlonWidth * CGFloat(merlons)) / CGFloat(gaps)

        var path = Path()
        path.move(to: point(left, 0.018, in: rect))
        path.addQuadCurve(to: point(right, 0.018, in: rect), control: point(0.50, 0.0, in: rect))
        path.addLine(to: point(right, neck, in: rect))

        var x = right
        for index in 0..<merlons {
            let next = x - merlonWidth
            path.addLine(to: point(x, foot, in: rect))
            path.addLine(to: point(next, foot, in: rect))
            path.addLine(to: point(next, neck, in: rect))
            x = next
            if index < gaps {
                x -= gapWidth
                path.addLine(to: point(x, neck, in: rect))
            }
        }
        path.addLine(to: point(left, 0.018, in: rect))
        path.closeSubpath()
        return path
    }

    private func point(_ x: CGFloat, _ y: CGFloat, in rect: CGRect) -> CGPoint {
        CGPoint(x: rect.minX + rect.width * x, y: rect.minY + rect.height * y)
    }
}

/// Slightly lighter flat top of the capsule.
private struct CapsuleTop: Shape {
    func path(in rect: CGRect) -> Path {
        let top = CGRect(
            x: rect.minX + rect.width * 0.418,
            y: rect.minY + rect.height * 0.006,
            width: rect.width * 0.164,
            height: rect.height * 0.026
        )
        return Path(roundedRect: top, cornerRadius: rect.width * 0.02)
    }
}

/// Cream band across the capsule.
private struct CapsuleBand: Shape {
    func path(in rect: CGRect) -> Path {
        let band = CGRect(
            x: rect.minX + rect.width * 0.408,
            y: rect.minY + rect.height * 0.072,
            width: rect.width * 0.184,
            height: max(rect.height * 0.012, 1.2)
        )
        return Path(band)
    }
}

/// Small cream merlons sitting in the castle cut at the capsule base.
private struct CapsuleMerlons: Shape {
    func path(in rect: CGRect) -> Path {
        let left: CGFloat = 0.405
        let right: CGFloat = 0.595
        let merlons = 4
        let span = right - left
        let merlonWidth = span * 0.16
        let gapWidth = (span - merlonWidth * CGFloat(merlons)) / CGFloat(merlons - 1)
        var path = Path()
        var x = left
        for _ in 0..<merlons {
            let piece = CGRect(
                x: rect.minX + rect.width * x,
                y: rect.minY + rect.height * 0.118,
                width: rect.width * merlonWidth,
                height: rect.height * 0.030
            )
            path.addRect(piece)
            x += merlonWidth + gapWidth
        }
        return path
    }
}

struct CabinetBottleLabelPlate: View {
    let label: CabinetBottleLabel

    var body: some View {
        GeometryReader { geo in
            let height = geo.size.height
            let nameSize = min(max(height * 0.16, 7), 15)
            let vintageSize = min(max(height * 0.15, 7), 14)
            let regionSize = min(max(height * 0.12, 6), 11)
            let rule = max(height * 0.012, 0.6)
            ZStack {
                Self.parchment
                if let image = label.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    VStack(spacing: 0) {
                        Rectangle()
                            .fill(Self.rule)
                            .frame(height: rule)
                        Capsule()
                            .fill(Self.caption)
                            .frame(width: geo.size.width * 0.36, height: max(rule, 1))
                            .padding(.top, height * 0.03)
                        if height >= 48 {
                            NeutralVignette()
                                .frame(height: height * 0.34)
                                .padding(.top, height * 0.04)
                                .padding(.bottom, height * 0.02)
                        }
                        if !label.producer.isEmpty {
                            Text(label.producer)
                                .font(.system(size: nameSize, weight: .semibold, design: .serif))
                                .foregroundStyle(Self.ink)
                                .lineLimit(2)
                                .minimumScaleFactor(0.5)
                        }
                        if !label.vintage.isEmpty {
                            Text(label.vintage)
                                .font(.system(size: vintageSize, weight: .semibold, design: .serif))
                                .foregroundStyle(Self.caption)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }
                        if !label.region.isEmpty {
                            Text(label.region)
                                .font(.system(size: regionSize, weight: .regular, design: .serif))
                                .foregroundStyle(Self.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.5)
                        }
                        Spacer(minLength: 0)
                        Rectangle()
                            .fill(Self.rule)
                            .frame(height: rule)
                    }
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 2)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
        .accessibilityHidden(true)
    }

    private static let parchment = Color(red: 239.0 / 255, green: 227.0 / 255, blue: 200.0 / 255)
    private static let ink = Color(red: 46.0 / 255, green: 32.0 / 255, blue: 36.0 / 255)
    private static let rule = Color(red: 92.0 / 255, green: 70.0 / 255, blue: 62.0 / 255)
    /// The red mark where a caption would sit. The plate does not invent caption words.
    private static let caption = Color(red: 163.0 / 255, green: 48.0 / 255, blue: 46.0 / 255)
}

/// A flat stand-in for an engraved scene. No lettering.
private struct NeutralVignette: View {
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            ZStack {
                Capsule()
                    .fill(Self.ink)
                    .frame(width: width * 0.78, height: max(height * 0.045, 0.6))
                    .position(x: width * 0.5, y: height * 0.86)
                VignetteTree()
                    .fill(Self.ink)
                    .frame(width: width * 0.16, height: height * 0.46)
                    .position(x: width * 0.26, y: height * 0.52)
                VignetteTree()
                    .fill(Self.ink)
                    .frame(width: width * 0.13, height: height * 0.36)
                    .position(x: width * 0.76, y: height * 0.58)
                Rectangle()
                    .fill(Self.ink)
                    .frame(width: width * 0.22, height: height * 0.22)
                    .position(x: width * 0.50, y: height * 0.68)
                VignetteTree()
                    .fill(Self.ink)
                    .frame(width: width * 0.32, height: height * 0.16)
                    .position(x: width * 0.50, y: height * 0.50)
            }
        }
    }

    private static let ink = Color(red: 122.0 / 255, green: 104.0 / 255, blue: 90.0 / 255)
}

private struct VignetteTree: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
