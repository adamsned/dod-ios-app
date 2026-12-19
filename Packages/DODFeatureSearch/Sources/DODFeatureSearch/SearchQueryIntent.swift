import Foundation

/// DUT-3101: what a typed query is asking for, read on device with no model
/// call. Splits "easy chicken dinner under 30 minutes without mushrooms" into
/// content words ("chicken", "dinner"), a cook-time cap (30 min) and an
/// exclusion ("mushrooms"). Pure; no I/O.
struct SearchQueryIntent: Equatable {
    /// Meaningful words, normalized, filler words removed, typos corrected.
    var tokens: [String]
    /// Hard cook-time cap from "under 30 minutes" / "in an hour".
    var maxMinutes: Int?
    /// Soft "make it quick" cue ("quick", "fast", "easy", "weeknight").
    var prefersQuick: Bool
    /// Words after "without" / "no" / "minus".
    var excluded: [String]

    static let quickWords: Set<String> = ["quick", "quickly", "fast", "easy", "simple", "weeknight", "busy"]
    static let exclusionWords: Set<String> = ["without", "no", "minus", "except", "skip"]
    static let noPhrases: Set<String> = ["bake", "knead", "boil", "fuss", "yeast", "churn"]
    static let timeUnits: [String: Int] = [
        "min": 1, "mins": 1, "minute": 1, "minutes": 1,
        "hr": 60, "hrs": 60, "hour": 60, "hours": 60,
    ]
    static let numberWords: [String: Int] = [
        "a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5,
        "ten": 10, "fifteen": 15, "twenty": 20, "thirty": 30, "forty": 40, "fortyfive": 45, "sixty": 60,
    ]

    /// Parse `query`. Needs no catalog; typo correction happens later.
    init(_ query: String) {
        let words = SearchText.words(SearchText.normalize(query))
        var tokens: [String] = []
        var excluded: [String] = []
        var maxMinutes: Int?
        var prefersQuick = false
        var index = 0
        while index < words.count {
            let word = words[index]
            if let minutes = Self.duration(in: words, at: index) {
                maxMinutes = minutes.value
                index = minutes.next
                continue
            }
            if Self.quickWords.contains(word) {
                prefersQuick = true
            } else if word == "no", index + 1 < words.count, Self.noPhrases.contains(words[index + 1]) {
                // "no bake", "no knead" name a style of recipe, not an exclusion.
                tokens.append("no \(words[index + 1])")
                index += 2
                continue
            } else if Self.exclusionWords.contains(word), index + 1 < words.count {
                excluded.append(words[index + 1])
                index += 2
                continue
            } else if !SearchText.stopWords.contains(word) {
                tokens.append(word)
            }
            index += 1
        }
        self.tokens = tokens
        self.maxMinutes = maxMinutes
        self.prefersQuick = prefersQuick
        self.excluded = excluded
    }

    /// Reads "under 30 minutes", "in an hour", "less than 2 hours", "30 min".
    /// Returns the cap in minutes and the index just past the phrase.
    static func duration(in words: [String], at index: Int) -> (value: Int, next: Int)? {
        var cursor = index
        let lead: Set<String> = ["under", "within", "in", "less", "than", "max", "about"]
        while cursor < words.count, lead.contains(words[cursor]) { cursor += 1 }
        guard cursor + 1 < words.count else { return nil }
        let amount = Int(words[cursor]) ?? numberWords[words[cursor]]
        guard let amount, let unit = timeUnits[words[cursor + 1]] else { return nil }
        // A bare "a minute" with no lead-in word isn't a time cap.
        if cursor == index, Int(words[cursor]) == nil { return nil }
        return (amount * unit, cursor + 2)
    }

    /// True when the query reads like a described need rather than a title
    /// lookup, which is when the meaning layer should lead.
    var isDescriptive: Bool {
        maxMinutes != nil || prefersQuick || !excluded.isEmpty
    }
}
