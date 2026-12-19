import DODDomain
import Foundation

@testable import DODFeatureSearch

/// DUT-3101 — made-up catalog rows for the on-device search tests. Synthetic on
/// purpose: no real site content in the repo.
enum SearchCatalogFixtures {

    static func entry(
        _ id: Int,
        _ title: String,
        ingredients: [String] = [],
        courses: [String] = ["Main Course"],
        cuisines: [String] = ["American"],
        keywords: [String] = [],
        summary: String = "",
        minutes: Int? = 45,
        categories: [Int] = [],
        daysAgo: Int = 0
    ) -> SearchCatalogEntry {
        SearchCatalogEntry(
            item: RecipeListItem(
                id: id,
                title: title,
                excerpt: "",
                publishedAt: Date(timeIntervalSince1970: 1_800_000_000 - Double(daysAgo) * 86_400),
                categoryIDs: categories
            ),
            ingredients: ingredients,
            courses: courses,
            cuisines: cuisines,
            keywords: keywords,
            summary: summary,
            totalMinutes: minutes
        )
    }

    static let entries: [SearchCatalogEntry] = [
        entry(
            1,
            "Skillet Chicken Thighs",
            ingredients: ["chicken thighs", "garlic", "butter"],
            minutes: 30,
            categories: [10]
        ),
        entry(
            2,
            "Chicken and Rice Casserole",
            ingredients: ["chicken breast", "rice", "cheddar"],
            minutes: 70
        ),
        entry(
            3,
            "Peach Cobbler",
            ingredients: ["peaches", "sugar", "butter"],
            courses: ["Dessert"],
            minutes: 60,
            daysAgo: 3
        ),
        entry(
            4,
            "Chocolate Lava Cakes",
            ingredients: ["chocolate", "eggs", "sugar"],
            courses: ["Dessert"],
            minutes: 25
        ),
        entry(
            5,
            "Jalapeno Cornbread",
            ingredients: ["cornmeal", "jalapeño", "buttermilk"],
            courses: ["Bread"],
            minutes: 35
        ),
        entry(
            6,
            "Beef Chili",
            ingredients: ["ground beef", "kidney beans", "tomatoes"],
            courses: ["Soup"],
            minutes: 90
        ),
        entry(
            7,
            "White Chicken Chili",
            ingredients: ["chicken", "white beans", "green chiles"],
            courses: ["Soup"],
            minutes: 50
        ),
        entry(
            8,
            "Tomato Basil Pasta",
            ingredients: ["pasta", "tomatoes", "basil"],
            cuisines: ["Italian"],
            minutes: 20
        ),
        entry(
            9,
            "Garlic Green Beans",
            ingredients: ["green beans", "garlic"],
            courses: ["Side Dish"],
            minutes: 15
        ),
        entry(
            10,
            "Campfire Breakfast Skillet",
            ingredients: ["eggs", "bacon", "potatoes"],
            courses: ["Breakfast"],
            keywords: ["camping breakfast"],
            minutes: 40
        ),
    ]

    static var index: SearchCatalogIndex { SearchCatalogIndex(entries: entries) }
}

/// A fixed word model for tests, standing in for `NLWordNeighbors`.
struct StubNeighbors: WordNeighborProvider {
    var table: [String: [(String, Double)]]

    func neighbors(of word: String, count: Int) -> [(word: String, similarity: Double)] {
        Array((table[word] ?? []).prefix(count)).map { (word: $0.0, similarity: $0.1) }
    }
}
