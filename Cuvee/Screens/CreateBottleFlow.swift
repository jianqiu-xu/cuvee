import SwiftUI

enum CreateRoute: Hashable {
    case impression
    case wine
    case share
}

struct CreateBottleFlow: View {
    @Environment(BottleStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    let bottleID: UUID
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            CaptureView(
                bottleID: bottleID,
                onContinue: { path.append(CreateRoute.impression) },
                onClose: close
            )
            .navigationDestination(for: CreateRoute.self) { route in
                switch route {
                case .impression:
                    ImpressionSheet(
                        bottleID: bottleID,
                        onContinue: { path.append(CreateRoute.wine) },
                        onClose: close
                    )
                case .wine:
                    WineView(
                        bottleID: bottleID,
                        onContinue: { path.append(CreateRoute.share) },
                        onClose: close
                    )
                case .share:
                    ShareCardView(bottleID: bottleID, offersSave: true, onClose: close)
                }
            }
        }
    }

    private func close() {
        store.discardIfUnsaved(bottleID)
        dismiss()
    }
}
