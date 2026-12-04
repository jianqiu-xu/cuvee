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
