import Foundation
import NaturalLanguage

/// DUT-3101: a source of "words that mean something close to this word", used
/// to widen a described query ("something sweet") into the words recipes are
/// actually tagged and titled with ("dessert", "chocolate", "cobbler").
public protocol WordNeighborProvider: Sendable {
    /// Up to `count` related words with a 0...1 similarity, best first.
    func neighbors(of word: String, count: Int) -> [(word: String, similarity: Double)]
}

/// On-device word embedding (`NLEmbedding.wordEmbedding(for: .english)`), the
/// "meaning-based" layer Spencer picked for DUT-3101. Ships with iOS, runs
/// offline in about a millisecond per word, and needs no Apple Intelligence.
/// `nil` neighbours when the OS has no English word model.
public final class NLWordNeighbors: WordNeighborProvider, @unchecked Sendable {
    // `NLEmbedding` is read-only after load. `SearchCatalogStore` (an actor) is
    // the only caller, so lookups are serialized anyway.
    private let embedding = NLEmbedding.wordEmbedding(for: .english)

    public init() {}

    public func neighbors(of word: String, count: Int) -> [(word: String, similarity: Double)] {
        guard let embedding, embedding.contains(word) else { return [] }
        return embedding.neighbors(for: word, maximumCount: count, distanceType: .cosine).map { neighbor in
            (SearchText.normalize(neighbor.0), max(0, 1 - neighbor.1))
        }
    }
}

/// DUT-3101: hand-picked cooking vocabulary for cues a general-purpose word
/// model reads poorly ("crowd" → "cheering", not "dip"). Each cue widens to
/// WPRM course tags plus title / ingredient words. Culinary only: it
/// deliberately has no caretaking or mood words, so Search doesn't duplicate
/// Comfort Cook's "Who needs this tonight?" picker (DUT-994).
enum CulinaryLexicon {

    struct Concept {
        /// Normalized WPRM course tags ("dessert", "main course").
        let courses: Set<String>
        /// Normalized words or phrases to look for in titles / tags / ingredients.
        let terms: [String]
    }

    static func concept(for token: String) -> Concept? {
        for form in SearchText.variants(of: token) {
            if let key = cueIndex[form] { return concepts[key] }
        }
        return nil
    }

    private static let cueIndex: [String: String] = {
        var index: [String: String] = [:]
        for (key, cues) in cues {
            for cue in cues { index[cue] = key }
        }
        return index
    }()

    private static let cues: [String: [String]] = [
        "dessert": ["sweet", "dessert", "treat", "sugary"],
        "breakfast": ["breakfast", "brunch", "morning"],
        "spicy": ["spicy", "hot", "heat", "kick", "fiery"],
        "camping": ["camping", "campfire", "campsite", "outdoor", "outdoors", "camp"],
        "crowd": ["crowd", "party", "potluck", "gathering", "tailgate", "tailgating", "gameday", "game"],
        "healthy": ["healthy", "light", "lighter", "fresh", "lean"],
        "vegetarian": ["vegetarian", "meatless", "veggie", "vegetable"],
        "holiday": ["holiday", "christmas", "thanksgiving", "easter", "festive"],
        "dinner": ["dinner", "supper", "entree", "main"],
        "side": ["side", "sides"],
        "appetizer": ["appetizer", "starter", "snack", "finger"],
        "kids": ["kids", "kid", "children", "family", "picky"],
        "seafood": ["seafood", "fish"],
        "bread": ["bread", "baking", "loaf"],
    ]

    private static let concepts: [String: Concept] = [
        "dessert": Concept(
            courses: ["dessert"],
            terms: [
                "cobbler", "cake", "brownie", "cookie", "pie", "crisp", "cinnamon", "chocolate", "caramel",
                "pudding", "s mores", "apple", "peach", "berry", "fudge",
            ]
        ),
        "breakfast": Concept(
            courses: ["breakfast"],
            terms: [
                "egg", "bacon", "pancake", "biscuit", "hash", "sausage gravy", "french toast", "kolache",
                "aebleskiver", "cinnamon roll", "frittata", "quiche",
            ]
        ),
        "spicy": Concept(
            courses: [],
            terms: [
                "jalapeno", "chipotle", "cayenne", "chili", "hot sauce", "red pepper flakes", "sriracha",
                "buffalo", "cajun", "poblano", "habanero", "hot honey", "pepper jack",
            ]
        ),
        "camping": Concept(
            courses: [],
            terms: [
                "campfire", "foil", "s mores", "coals", "camping", "mountain man", "cowboy", "hobo",
            ]
        ),
        "crowd": Concept(
            courses: ["appetizer"],
            terms: [
                "dip", "sliders", "casserole", "wings", "chili", "nachos", "pulled pork", "meatballs",
            ]
        ),
        "healthy": Concept(
            courses: ["salad"],
            terms: [
                "salad", "vegetable", "roasted", "grilled", "chicken breast", "salmon", "asparagus",
                "broccoli", "zucchini", "green bean",
            ]
        ),
        "vegetarian": Concept(
            courses: [],
            terms: [
                "vegetarian", "vegetable", "potato", "corn", "zucchini", "mushroom", "cheese", "bean",
            ]
        ),
        "holiday": Concept(
            courses: [],
            terms: [
                "turkey", "ham", "stuffing", "cranberry", "pumpkin", "pie", "rolls", "prime rib",
                "sweet potato",
            ]
        ),
        "dinner": Concept(
            courses: ["main course", "main dish", "dinner"],
            terms: []
        ),
        "side": Concept(
            courses: ["side dish"],
            terms: []
        ),
        "appetizer": Concept(
            courses: ["appetizer", "snack"],
            terms: ["dip"]
        ),
        "kids": Concept(
            courses: [],
            terms: [
                "pizza", "mac and cheese", "taco", "sloppy joe", "tenders", "s mores", "grilled cheese",
                "hot dog",
            ]
        ),
        "seafood": Concept(
            courses: [],
            terms: [
                "seafood", "shrimp", "salmon", "cod", "crab", "fish", "scallop",
            ]
        ),
        "bread": Concept(
            courses: ["bread"],
            terms: [
                "bread", "rolls", "biscuit", "cornbread", "focaccia",
            ]
        ),
    ]
}
