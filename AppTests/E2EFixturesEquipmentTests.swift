import DODSupport
import XCTest

@testable import DODApp

/// DUT-2965 — the Peach Dump Cake fixture carries a WPRM equipment card so the
/// E2E suite can walk the Gear Check sheet; the other fixtures stay gear-free.
final class E2EFixturesEquipmentTests: XCTestCase {

    private func detailHTML(slug: String) throws -> String {
        let recipe = try XCTUnwrap(E2EFixtures.recipe(forSlug: slug))
        return try XCTUnwrap(String(data: E2EFixtures.detailHTML(for: recipe), encoding: .utf8))
    }

    func test_peachDetailListsEquipment() throws {
        let html = try detailHTML(slug: "peach-dump-cake")
        let card = WPRMRecipeCardParser.parse(html: html)
        XCTAssertEqual(card.equipment, ["12-inch Dutch oven", "Lid lifter"])
    }

    func test_cornDetailHasNoEquipment() throws {
        let html = try detailHTML(slug: "garlic-butter-skillet-corn")
        XCTAssertFalse(WPRMRecipeCardParser.hasRecipeCard(html: html))
        XCTAssertEqual(WPRMRecipeCardParser.parse(html: html).equipment, [])
    }

    func test_emptyEquipmentCardIsEmpty() {
        XCTAssertEqual(E2EFixtures.equipmentCardHTML([]), "")
    }

    func test_longEquipmentNameSurvives() {
        let name = Array(repeating: "Cast iron", count: 40).joined(separator: " ")
        let card = WPRMRecipeCardParser.parse(html: E2EFixtures.equipmentCardHTML([name]))
        XCTAssertEqual(card.equipment, [name])
    }
}
