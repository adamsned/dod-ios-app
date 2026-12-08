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

    @Test func cardLabelHasSpanishValue() throws {
        let format = try spanishValue(for: "%@, recipe")
        #expect(format == "%@, receta")
    }

    @Test func cardLabelKeepsAnyTitle() throws {
        let format = try spanishValue(for: "%@, recipe")
        let longTitle = String(repeating: "Cobbler ", count: 200)
        for title in ["", "100% Rye", longTitle] {
            #expect(String(format: format, title) == "\(title), receta")
        }
    }

    @Test func headerHasSpanishValue() throws {
        let value = try spanishValue(for: "Related Recipes")
        #expect(!value.isEmpty)
        #expect(value != "Related Recipes")
    }
}
