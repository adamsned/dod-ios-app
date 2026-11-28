import DODSupport
import Foundation
import Testing

@testable import DODFeatureFeed

@MainActor
@Suite("DietarySettingsModel (DUT-126)") struct DietarySettingsModelTests {
    static func makeStore() throws -> DietaryProfileStore {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        return DietaryProfileStore(defaults: defaults)
    }

    @Test func freshModelIsEmptyAndFilterOff() throws {
        let model = DietarySettingsModel(store: try Self.makeStore())
        #expect(model.profile.isEmpty)
        #expect(model.profile.onlyShowFitting == false)
    }

    @Test func toggleVeganTwiceReturnsToEmpty() throws {
        let model = DietarySettingsModel(store: try Self.makeStore())
        model.toggle(DietaryPattern.vegan)
        #expect(model.profile.patterns == [.vegan])
        model.toggle(DietaryPattern.vegan)
        #expect(model.profile.isEmpty)
    }

    @Test func togglePatternPersists() throws {
        let store = try Self.makeStore()
        DietarySettingsModel(store: store).toggle(DietaryPattern.keto)
        #expect(DietarySettingsModel(store: store).profile.patterns == [.keto])
    }

    @Test func toggleAllergenAddsAndRemoves() throws {
        let store = try Self.makeStore()
        let model = DietarySettingsModel(store: store)
        model.toggle(Allergen.nuts)
        #expect(DietarySettingsModel(store: store).profile.allergens == [.nuts])
        model.toggle(Allergen.nuts)
        #expect(DietarySettingsModel(store: store).profile.isEmpty)
    }

    @Test func secondModelReadsBackSavedValues() throws {
        let store = try Self.makeStore()
        let model = DietarySettingsModel(store: store)
        model.toggle(DietaryPattern.vegan)
        model.toggle(Allergen.nuts)
        model.setOnlyShowFitting(true)
        let reread = DietarySettingsModel(store: store).profile
        #expect(reread.patterns == [.vegan])
        #expect(reread.allergens == [.nuts])
        #expect(reread.onlyShowFitting)
    }
}
