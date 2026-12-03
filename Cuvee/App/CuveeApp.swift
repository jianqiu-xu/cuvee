import SwiftUI

@main
struct CuveeApp: App {
    @State private var store: BottleStore

    init() {
        JournalNavigation.apply()
        let store = Self.makeStore()
        _store = State(initialValue: store)
    }

    private static func makeStore() -> BottleStore {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewStudio") {
            return BottleStore(previewBottles: [])
        }
        if ProcessInfo.processInfo.arguments.contains("-previewCabinet") {
            return BottleStore(previewBottles: CabinetPreviewData.samples(14))
        }
        #endif
        return BottleStore()
    }

    @ViewBuilder
    private var root: some View {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-previewStudio") {
            BottleStudioView()
        } else {
            MemoriesView()
        }
        #else
        MemoriesView()
        #endif
    }

    var body: some Scene {
        WindowGroup {
            root
                .environment(store)
                // Swap this for a real identifier later. The sample does not call a model.
                .environment(\.bottleIdentifier, SampleBottleIdentifier())
                .preferredColorScheme(.light)
                .tint(Color.cuveeWine)
        }
    }
}
