import SwiftUI
import UIKit

struct BottleVisual {
    var producer = ""
    var vintage = ""
    var region = ""
    var appellation = ""
}

extension BottleStore {
    func visual(for bottle: Bottle) -> BottleVisual {
        BottleVisual(
            producer: bottle.displayName,
            vintage: bottle.identity.vintage.trimmed,
            region: bottle.identity.region.trimmed,
            appellation: bottle.identity.appellation.trimmed
        )
    }
}

/// Bounds are fractions of each pose's cropped artboard in Design/ImportBottle.swift.
struct BottlePose {
    let artwork, glass, glassShade, capsule, capsuleShade, capsuleHighlight, label, labelShade: ImageResource
    let base: ImageResource?
    let capsuleBounds: CGRect
    let labelBounds: CGRect
    let labelAngle: Angle

    static let reclining = BottlePose(
        artwork: .bottleArtwork, glass: .bottleGlass, glassShade: .bottleGlassShade,
        capsule: .bottleCapsule, capsuleShade: .bottleCapsuleShade, capsuleHighlight: .bottleCapsuleHighlight,
        label: .bottleLabel, labelShade: .bottleLabelShade, base: .bottleBase,
        capsuleBounds: CGRect(x: 0.645, y: 0.003, width: 0.30, height: 0.19),
        labelBounds: CGRect(x: 0.285, y: 0.395, width: 0.48, height: 0.19),
        labelAngle: .degrees(15)
    )

    static let standing = BottlePose(
        artwork: .standingBottleArtwork, glass: .standingBottleGlass, glassShade: .standingBottleGlassShade,
        capsule: .standingBottleCapsule, capsuleShade: .standingBottleCapsuleShade,
        capsuleHighlight: .standingBottleCapsuleHighlight, label: .standingBottleLabel,
        labelShade: .standingBottleLabelShade, base: nil,
        capsuleBounds: CGRect(x: 0.295, y: 0.005, width: 0.41, height: 0.192),
        labelBounds: CGRect(x: 0.095, y: 0.485, width: 0.81, height: 0.27),
        labelAngle: .zero
    )
}

struct BottleArtworkView: View {
    let visual: BottleVisual
    var pose: BottlePose = .reclining

    var body: some View {
        artwork
            .overlay {
                GeometryReader { geometry in
                    let bounds = pose.labelBounds
                    let size = geometry.size
                    let width = size.width * bounds.width
                    label(width: width)
                        .frame(width: width, height: size.height * bounds.height)
                        .rotationEffect(pose.labelAngle)
                        .position(x: size.width * bounds.midX, y: size.height * bounds.midY)
                }
            }
            .accessibilityLabel("Wine bottle")
    }

    private var artwork: some View {
        Image(pose.artwork)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
    }

    private func label(width: CGFloat) -> some View {
        VStack(spacing: width * 0.017) {
            if !visual.appellation.isEmpty {
                Text(visual.appellation.uppercased())
                    .font(.system(size: width * 0.09, weight: .medium, design: .serif))
                    .foregroundStyle(Color.cuveeWine)
            }
            if !visual.producer.isEmpty {
                Text(visual.producer)
                    .font(.system(size: width * 0.177, weight: .semibold, design: .serif))
            }
            if !visual.vintage.isEmpty {
                Text(visual.vintage)
                    .font(.system(size: width * 0.156, weight: .semibold, design: .serif))
                    .foregroundStyle(Color.cuveeWine)
            }
            if !visual.region.isEmpty {
                Text(visual.region.uppercased())
                    .font(.system(size: width * 0.096, design: .serif))
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .foregroundStyle(Color.cuveeInk)
    }
}
