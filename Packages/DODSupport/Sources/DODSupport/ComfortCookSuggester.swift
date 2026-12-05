import Foundation

/// DUT-994 (Comfort Cook, part 5/6) — pure logic behind the "Who needs this
/// tonight?" entry point. Picks forgiving, comforting dishes by matching
/// keywords in recipe titles, so no recipe ids need hardcoding.
public enum ComfortCookSuggester {

    /// Title keywords for forgiving, comforting dishes (lowercased).
    static let keywords = [
        "soup", "stew", "chili", "chicken and dumplings", "pot roast",
        "mac", "lasagna", "casserole", "chowder", "cobbler", "pot pie",
    ]

    /// Candidates whose title contains a comfort keyword, in input order.
    /// Matching ignores case; an empty title never matches.
    public static func candidates(from recipes: [(id: Int, title: String)]) -> [Int] {
        let matches = recipes.filter { recipe in
            let lowered = recipe.title.lowercased()
            return keywords.contains { lowered.contains($0) }
        }
        return matches.map { $0.id }
    }
}
