import DODSupport
import Observation
import SwiftUI

/// DUT-126: backs the dietary section; every mutation persists immediately.
@MainActor @Observable
public final class DietarySettingsModel {
    public private(set) var profile: DietaryProfile
    private let store: DietaryProfileStore

    public init(store: DietaryProfileStore = DietaryProfileStore()) {
        self.store = store
        self.profile = store.load()
    }
}
