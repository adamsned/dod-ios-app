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

    public func toggle(_ pattern: DietaryPattern) {
        if profile.patterns.contains(pattern) {
            profile.patterns.remove(pattern)
        } else {
            profile.patterns.insert(pattern)
        }
        store.save(profile)
    }

    public func toggle(_ allergen: Allergen) {
        if profile.allergens.contains(allergen) {
            profile.allergens.remove(allergen)
        } else {
            profile.allergens.insert(allergen)
        }
        store.save(profile)
    }

    public func setOnlyShowFitting(_ on: Bool) {
        profile.onlyShowFitting = on
        store.save(profile)
    }
}

public struct DietarySettingsSection: View {
    @Bindable var model: DietarySettingsModel

    public init(model: DietarySettingsModel) {
        self.model = model
    }

    public var body: some View {
        Section("Dietary Patterns") {
            ForEach(DietaryPattern.allCases, id: \.self) { pattern in
                Toggle(
                    pattern.displayName,
                    isOn: Binding(
                        get: { model.profile.patterns.contains(pattern) },
                        set: { _ in model.toggle(pattern) }
                    )
                )
            }
        }

        Section("Allergens to Avoid") {
            ForEach(Allergen.allCases, id: \.self) { allergen in
                Toggle(
                    allergen.displayName,
                    isOn: Binding(
                        get: { model.profile.allergens.contains(allergen) },
                        set: { _ in model.toggle(allergen) }
                    )
                )
            }
        }

        Section {
            Toggle(
                "Only show recipes that fit my preferences",
                isOn: Binding(
                    get: { model.profile.onlyShowFitting },
                    set: { model.setOnlyShowFitting($0) }
                )
            )
        }
    }
}
