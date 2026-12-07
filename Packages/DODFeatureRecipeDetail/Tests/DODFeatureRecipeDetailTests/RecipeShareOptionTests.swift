import Testing

@testable import DODFeatureRecipeDetail

/// DUT-2945 — L1 coverage for the recipe-detail Share menu's option list.
@Suite("RecipeShareOption")
struct RecipeShareOptionTests {

    @Test("Recipe PDF leads by default")
    func defaultOrder() {
        #expect(
            RecipeShareOption.options(prefersImageCard: false)
                == [.recipePDF, .photoCard, .tentCard, .passItDown, .link]
        )
    }

    @Test("Photo Card leads when the image card share format is preferred")
    func imageCardOrder() {
        #expect(
            RecipeShareOption.options(prefersImageCard: true)
                == [.photoCard, .recipePDF, .tentCard, .passItDown, .link]
        )
    }

    @Test("every option is offered exactly once", arguments: [false, true])
    func offersEveryOptionOnce(prefersImageCard: Bool) {
        let options = RecipeShareOption.options(prefersImageCard: prefersImageCard)
        #expect(options.count == RecipeShareOption.allCases.count)
        #expect(Set(options) == Set(RecipeShareOption.allCases))
    }

    @Test("titles are the Title Case menu labels")
    func titles() {
        #expect(RecipeShareOption.recipePDF.title == "Recipe PDF")
        #expect(RecipeShareOption.photoCard.title == "Photo Card")
        #expect(RecipeShareOption.tentCard.title == "Table Tent Card")
        #expect(RecipeShareOption.passItDown.title == "Pass It Down")
        #expect(RecipeShareOption.link.title == "Link")
    }

    @Test("copy has no em dashes", arguments: RecipeShareOption.allCases)
    func noEmDashes(option: RecipeShareOption) {
        #expect(!option.title.contains("\u{2014}"))
        #expect(!option.subtitle.contains("\u{2014}"))
    }

    @Test("identifiers are unique and namespaced")
    func identifiers() {
        let ids = RecipeShareOption.allCases.map(\.accessibilityIdentifier)
        #expect(Set(ids).count == ids.count)
        #expect(ids.allSatisfy { $0.hasPrefix("dod.detail.share.option.") })
        #expect(RecipeShareOption.tentCard.accessibilityIdentifier == "dod.detail.share.option.tentCard")
    }
}
