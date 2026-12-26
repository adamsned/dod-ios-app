import DODDomain
import XCTest

@testable import DODApp

/// On iPad the Search sheet is a small centered card, so a recipe picked in it
/// must open full page in the tab's stack, not inside the sheet
/// (``TabStack/searchRouteOpensFullPage(_:isRegularWidth:)``). iPhone keeps the
/// recipe inside the (full-screen) sheet.
final class SearchRouteFullPageTests: XCTestCase {

    private let item = RecipeListItem(
        id: 7,
        title: "Easy Creamy Alfredo Sauce",
        excerpt: "",
        heroImage: nil,
        publishedAt: .distantPast,
        totalTimeDisplay: nil,
        canonicalURL: nil
    )

    func test_iPad_recipeFromSearch_opensFullPage() {
        XCTAssertTrue(TabStack.searchRouteOpensFullPage(.recipe(item: item), isRegularWidth: true))
        XCTAssertTrue(
            TabStack.searchRouteOpensFullPage(
                .recipeSeries(items: [item], startID: item.id),
                isRegularWidth: true
            )
        )
    }

    func test_iPhone_recipeFromSearch_staysInSheet() {
        XCTAssertFalse(TabStack.searchRouteOpensFullPage(.recipe(item: item), isRegularWidth: false))
    }

    func test_categoryFromSearch_staysInSheet_onBothWidths() {
        let category = DODDomain.Category(id: 1, name: "Breads", slug: "breads", count: 3)
        XCTAssertFalse(TabStack.searchRouteOpensFullPage(.category(category), isRegularWidth: true))
        XCTAssertFalse(TabStack.searchRouteOpensFullPage(.category(category), isRegularWidth: false))
    }
}
