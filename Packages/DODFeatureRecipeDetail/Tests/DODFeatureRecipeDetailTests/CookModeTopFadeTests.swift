import Testing

@testable import DODFeatureRecipeDetail

/// DUT-2947 — the backdrop behind Cook Mode's floating controls stays hidden
/// while the hero is under them and fades in as the hero scrolls away.
@MainActor
struct CookModeTopFadeTests {

    @Test func hiddenWhileHeroIsWellBelowTheButtons() {
        #expect(CookModeView.topFadeOpacity(heroBottom: 320, barBottom: 110) == 0)
    }

    @Test func fullyShownOnceHeroBottomReachesTheButtons() {
        #expect(CookModeView.topFadeOpacity(heroBottom: 110, barBottom: 110) == 1)
        #expect(CookModeView.topFadeOpacity(heroBottom: -200, barBottom: 110) == 1)
    }

    @Test func rampsInBetween() {
        let halfway = CookModeView.topFadeOpacity(heroBottom: 130, barBottom: 110)
        #expect(halfway == 0.5)
    }

    @Test func hiddenWhenNoHeroIsOnScreen() {
        #expect(CookModeView.topFadeOpacity(heroBottom: .infinity, barBottom: 110) == 0)
    }
}
