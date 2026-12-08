import SwiftUI

/// Local preference. System Reduce Motion still applies when this is off.
enum ReduceAnimations {
    static let storageKey = "cuvee.reduceAnimations"
}

private struct CuveeReduceAnimationsKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var cuveeReduceAnimations: Bool {
        get { self[CuveeReduceAnimationsKey.self] }
        set { self[CuveeReduceAnimationsKey.self] = newValue }
    }
}
