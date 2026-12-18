import Foundation
import Testing

@testable import DODFeatureRecipeDetail

@Suite("Localization bundle") struct LocalizationBundleTests {
    /// `locale:` only affects formatting, so resolve through the es.lproj bundle.
    private func spanishValue(for key: String) -> String? {
        let path = recipeDetailBundle.path(forResource: "es", ofType: "lproj")
        let esBundle = path.flatMap { Bundle(path: $0) }
        return esBundle?.localizedString(forKey: key, value: nil, table: nil)
    }

    @Test func spanishCatalogResolves() {
        #expect(spanishValue(for: "Related Recipes") == "Recetas relacionadas")
    }

    @Test func missingKeyFallsBackToKey() {
        let longKey = String(repeating: "missing ", count: 200)
        #expect(spanishValue(for: "Not A Seeded Key") == "Not A Seeded Key")
        #expect(spanishValue(for: longKey) == longKey)
    }
}
