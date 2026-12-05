import Testing

@testable import DODFeatureRecipeDetail

/// DUT-2950 — the Cook Mode identifiers are a contract with the UI tests
/// (SmokeTests, RecipeInteractionJourneysE2ETests), so pin their exact values.
@Suite("CookModeAccessibilityID (DUT-2950)")
struct CookModeAccessibilityIDTests {

    @Test func keepsIdentifiersUITestsUse() {
        #expect(CookModeAccessibilityID.nextStep == "cook-mode-next")
        #expect(CookModeAccessibilityID.previousStep == "cook-mode-previous")
        #expect(CookModeAccessibilityID.stepCounter == "cook-mode-step-counter")
    }

    @Test func identifiersAreDistinctAndNonEmpty() {
        let ids = [
            CookModeAccessibilityID.nextStep,
            CookModeAccessibilityID.previousStep,
            CookModeAccessibilityID.stepCounter,
        ]
        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { !$0.isEmpty && !$0.contains(" ") })
    }
}
