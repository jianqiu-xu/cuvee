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
            let arguments = ProcessInfo.processInfo.arguments
            var count = 14
            if let index = arguments.firstIndex(of: "-cabinetCount"),
               arguments.indices.contains(index + 1),
               let requested = Int(arguments[index + 1]) {
                count = max(0, requested)
            }
            return BottleStore(previewBottles: CabinetPreviewData.samples(count))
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
