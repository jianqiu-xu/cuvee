import SwiftUI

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
    let bottle: Bottle?

    var body: some View {
        ZStack {
            Color.cuveeRecess
            if let bottle {
                BordeauxBottleView(
                    label: CabinetBottleLabel.fromRecord(bottle),
                    showsFullBottle: true
                )
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .contentShape(Rectangle())
    }
}
