import Foundation
import Testing

@testable import DODFeatureRecipeDetail

@Suite("RelatedRecipesStrip localization") struct RelatedRecipesStripLocalizationTests {
    /// `locale:` only affects formatting, so resolve through the es.lproj bundle.
    private func spanishValue(for key: String) throws -> String {
        let path = try #require(recipeDetailBundle.path(forResource: "es", ofType: "lproj"))
        let esBundle = try #require(Bundle(path: path))
        return esBundle.localizedString(forKey: key, value: nil, table: nil)
    }

    @Test func headerHasSpanishValue() throws {
        let value = try spanishValue(for: "Related Recipes")
        #expect(!value.isEmpty)
        #expect(value != "Related Recipes")
    }
}
