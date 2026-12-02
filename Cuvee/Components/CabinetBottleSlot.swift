import SwiftUI

struct CabinetPressButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let lifted = configuration.isPressed && !reduceMotion
        configuration.label
            .scaleEffect(lifted ? 0.97 : 1, anchor: .bottom)
            .offset(y: lifted ? -3 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: configuration.isPressed)
    }
}

struct CabinetBottleSlot: View {
    let bottle: Bottle?
    let flatImageData: Data?
    var showsDivider: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Rectangle()
                    .fill(Color.cuveeShelf.opacity(0.22))
                if let bottle {
                    CabinetBottleIllustration(
                        filename: bottle.picture.flatImageFilename,
                        data: flatImageData
                    )
                    .padding(.horizontal, 2)
                } else {
                    CabinetEmptySlot()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .clipped()

            labelBand
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .top)
                .padding(.top, 4)
        }
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .trailing) {
            if showsDivider {
                Rectangle()
                    .fill(Color.cuveeShelf.opacity(0.7))
                    .frame(width: 3)
                    .padding(.bottom, 12)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var labelBand: some View {
        if let bottle {
            labels(bottle)
        } else {
            Color.clear
        }
    }

    private func labels(_ bottle: Bottle) -> some View {
        VStack(spacing: 2) {
            Text(bottle.cabinetProducer)
                .font(.cuveeSerif(.caption))
                .foregroundStyle(Color.cuveeInk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
            HStack(spacing: 4) {
                let vintage = bottle.identity.vintage.trimmed
                if !vintage.isEmpty {
                    Text(vintage)
                        .font(.caption2)
                        .foregroundStyle(Color.cuveeMuted)
                        .lineLimit(1)
                }
                if let score = bottle.cabinetScore {
                    Text("\(score)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Color.cuveePaper)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.cuveeWine, in: Capsule())
                        .accessibilityHidden(true)
                }
            }
            .frame(minHeight: 16)
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .padding(.horizontal, 2)
    }
}
