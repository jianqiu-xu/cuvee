import SwiftUI

private struct BottleIdentifierKey: EnvironmentKey {
    static let defaultValue: any BottleIdentifying = OpenAIWineLookup()
}

extension EnvironmentValues {
    var bottleIdentifier: any BottleIdentifying {
        get { self[BottleIdentifierKey.self] }
        set { self[BottleIdentifierKey.self] = newValue }
    }
}
