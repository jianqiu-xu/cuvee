import SwiftUI

@main
struct CuveeApp: App {
    @State private var store: BottleStore

    init() {
        JournalNavigation.apply()
        _store = State(initialValue: BottleStore())
    }

    var body: some Scene {
        WindowGroup {
            MemoriesView()
                .environment(store)
                // Swap this for a real identifier later. The sample does not call a model.
                .environment(\.bottleIdentifier, SampleBottleIdentifier())
                .preferredColorScheme(.light)
                .tint(Color.cuveeWine)
        }
    }
}
