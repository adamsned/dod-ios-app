import Testing

@testable import DODFeatureRecipeDetail

/// DUT-2965 — the Gear Check identifiers are a contract with the UI tests
/// (SmokeTests, GearCheckCookModeJourneyE2ETests), so pin their exact values.
@Suite("GearReadyCheckAccessibilityID (DUT-2965)")
struct GearReadyCheckAccessibilityIDTests {

    @Test func keepsIdentifiersUITestsUse() {
        #expect(GearReadyCheckAccessibilityID.start == "gear-check-start")
        #expect(GearReadyCheckAccessibilityID.cancel == "gear-check-cancel")
    }

    @Test func identifiersAreDistinctAndNonEmpty() {
        let ids = [GearReadyCheckAccessibilityID.start, GearReadyCheckAccessibilityID.cancel]
        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { !$0.isEmpty && !$0.contains(" ") })
    }
}
