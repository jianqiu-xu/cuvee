import SwiftUI

/// Photo is already stored. Identify with the sample reader, then confirm to save.
struct CreateBottleFlow: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let bottleID: UUID

    var body: some View {
        NavigationStack {
            WineView(
                bottleID: bottleID,
                primaryTitle: "Confirm",
                onContinue: confirm,
                onClose: close
            )
        }
    }

    private func confirm() {
        store.includeInMemories(bottleID)
        dismiss()
    }

    private func close() {
        store.discardIfUnsaved(bottleID)
        dismiss()
    }
}
