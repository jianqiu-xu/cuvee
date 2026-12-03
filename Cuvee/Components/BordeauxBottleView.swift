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

/// One flat Bordeaux used for every record. The lower half is what a cabinet slot shows.
struct BordeauxBottleView: View {
    var label: CabinetBottleLabel
    var showsFullBottle: Bool = false

    /// Full-bottle height divided by width.
    private let naturalRatio: CGFloat = 2.25

    var body: some View {
        GeometryReader { geo in
            let full = drawingSize(in: geo.size)
            Color.clear
                .overlay(alignment: .bottom) {
                    ZStack {
                        BordeauxBottleArt()
                        CabinetBottleLabelPlate(label: label)
                            .frame(width: full.width * 0.62, height: full.height * 0.18)
                            .position(x: full.width * 0.5, y: full.height * 0.66)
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

/// Glass, capsule, and the single shoulder highlight. The label plate is separate.
private struct BordeauxBottleArt: View {
    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let height = geo.size.height
            ZStack {
                BordeauxSilhouette()
                    .fill(Self.glass)

                RoundedRectangle(cornerRadius: width * 0.04, style: .continuous)
                    .fill(Self.capsule)
                    .frame(width: width * 0.24, height: height * 0.075)
                    .position(x: width * 0.5, y: height * 0.055)

                Rectangle()
                    .fill(Self.band)
                    .frame(width: width * 0.22, height: max(height * 0.016, 1.5))
                    .position(x: width * 0.5, y: height * 0.098)

                Capsule()
                    .fill(Color.white.opacity(0.16))
                    .frame(width: width * 0.04, height: height * 0.10)
                    .rotationEffect(.degrees(-36))
                    .position(x: width * 0.35, y: height * 0.31)
            }
        }
    }

    private static let glass = Color(red: 0.11, green: 0.04, blue: 0.055)
    private static let capsule = Color(red: 0.48, green: 0.09, blue: 0.13)
    private static let band = Color(red: 0.93, green: 0.89, blue: 0.80)
}

private struct BordeauxSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let width = rect.width
        let height = rect.height
        var path = Path()
        path.move(to: CGPoint(x: width * 0.20, y: height * 0.975))
        path.addLine(to: CGPoint(x: width * 0.80, y: height * 0.975))
        path.addLine(to: CGPoint(x: width * 0.80, y: height * 0.40))
        path.addLine(to: CGPoint(x: width * 0.63, y: height * 0.24))
        path.addLine(to: CGPoint(x: width * 0.61, y: height * 0.09))
        path.addLine(to: CGPoint(x: width * 0.66, y: height * 0.075))
        path.addLine(to: CGPoint(x: width * 0.63, y: height * 0.018))
        path.addLine(to: CGPoint(x: width * 0.37, y: height * 0.018))
        path.addLine(to: CGPoint(x: width * 0.34, y: height * 0.075))
        path.addLine(to: CGPoint(x: width * 0.39, y: height * 0.09))
        path.addLine(to: CGPoint(x: width * 0.37, y: height * 0.24))
        path.addLine(to: CGPoint(x: width * 0.20, y: height * 0.40))
        path.closeSubpath()
        return path
    }
}

struct CabinetBottleLabelPlate: View {
    let label: CabinetBottleLabel

    var body: some View {
        GeometryReader { geo in
            let nameSize = min(max(geo.size.height * 0.28, 8), 18)
            let detailSize = min(max(geo.size.height * 0.2, 7), 14)
            ZStack {
                if let image = label.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    VStack(spacing: 1) {
                        if !label.producer.isEmpty {
                            Text(label.producer)
                                .font(.system(size: nameSize, weight: .semibold, design: .serif))
                                .lineLimit(2)
                                .minimumScaleFactor(0.55)
                        }
                        let detail = [label.vintage, label.region]
                            .filter { !$0.isEmpty }
                            .joined(separator: " · ")
                        if !detail.isEmpty {
                            Text(detail)
                                .font(.system(size: detailSize, design: .serif))
                                .lineLimit(1)
                                .minimumScaleFactor(0.45)
                        }
                    }
                    .foregroundStyle(Self.ink)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 3)
                    .padding(.vertical, 2)
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Self.paper)
        .overlay {
            Rectangle()
                .strokeBorder(Self.ink.opacity(0.55), lineWidth: 0.75)
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private static let paper = Color(red: 0.95, green: 0.91, blue: 0.82)
    private static let ink = Color(red: 0.16, green: 0.11, blue: 0.09)
}
