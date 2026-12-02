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
    let artHeight: CGFloat
    var showsDivider: Bool = false

    var body: some View {
        VStack(spacing: 5) {
            art
                .frame(maxWidth: .infinity)
                .frame(height: artHeight)
                .clipped()
            if let bottle {
                labels(bottle)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        .contentShape(Rectangle())
    }

    private var art: some View {
        GeometryReader { geo in
            let width = min(max(geo.size.width - 8, 0), 100)
            let height = min(max(geo.size.height - 8, 0), width * 2.05)
            ZStack(alignment: .bottom) {
                if let bottle {
                    SlotWell()
                        .fill(Color.cuveeShelf.opacity(0.28))
                        .padding(.horizontal, 4)
                        .padding(.top, 6)
                        .padding(.bottom, 12)
                    Ellipse()
                        .fill(Color.cuveeInk.opacity(0.16))
                        .frame(width: max(width * 0.48, 0), height: 7)
                        .offset(y: -10)
                    CabinetBottleIllustration(
                        filename: bottle.picture.flatImageFilename,
                        data: flatImageData
                    )
                    .frame(width: width, height: height)
                    .padding(.bottom, 6)
                } else {
                    CabinetEmptySlot()
                }
            }
            .frame(width: geo.size.width, height: geo.size.height, alignment: .bottom)
            .overlay(alignment: .trailing) {
                if showsDivider {
                    Rectangle()
                        .fill(Color.cuveeShelf.opacity(0.5))
                        .frame(width: 3)
                        .padding(.vertical, 14)
                        .padding(.bottom, 8)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func labels(_ bottle: Bottle) -> some View {
        VStack(spacing: 2) {
            Text(bottle.cabinetProducer)
                .font(.cuveeSerif(.caption))
                .foregroundStyle(Color.cuveeInk)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            let vintage = bottle.identity.vintage.trimmed
            if !vintage.isEmpty {
                Text(vintage)
                    .font(.caption)
                    .foregroundStyle(Color.cuveeMuted)
                    .lineLimit(1)
            }
            if let score = bottle.cabinetScore {
                Text("\(score)")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.cuveePaper)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Color.cuveeWine, in: Capsule())
                    .padding(.top, 2)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 2)
        .padding(.bottom, 8)
    }
}
