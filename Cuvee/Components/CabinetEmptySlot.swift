import SwiftUI

/// An empty rectangular bay. The grid lines around it are the edges.
struct CabinetEmptySlot: View {
    var body: some View {
        Color.cuveeRecess
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
    }
}
