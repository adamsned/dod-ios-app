import Foundation

/// DUT-3101: the text normalization + word matching shared by the on-device
/// search catalog (`SearchCatalogIndex`) and its meaning layer. Pure; no I/O.
enum SearchText {

    /// Lowercase, fold diacritics ("jalapeño" → "jalapeno"), turn punctuation
    /// into spaces, and collapse runs of whitespace.
    static func normalize(_ input: String) -> String {
        let folded = input.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacingOccurrences(of: "\u{2019}", with: "'")
            .replacingOccurrences(of: "'", with: "")
        var output = ""
        output.reserveCapacity(folded.count)
        var lastWasSpace = true
        for scalar in folded.unicodeScalars {
            if CharacterSet.alphanumerics.contains(scalar) {
                output.unicodeScalars.append(scalar)
                lastWasSpace = false
            } else if !lastWasSpace {
                output.append(" ")
                lastWasSpace = true
            }
        }
        return output.trimmingCharacters(in: .whitespaces)
    }

    static func words(_ normalized: String) -> [String] {
        normalized.split(separator: " ").map(String.init)
    }

    /// Spellings a typed token should also match: the token itself plus its
    /// singular forms ("tomatoes" → "tomato", "berries" → "berry"), so a
    /// plural query finds a singular title and vice versa.
    static func variants(of token: String) -> [String] {
        guard token.count > 3 else { return [token] }
        var forms = [token]
        if token.hasSuffix("ies") { forms.append(String(token.dropLast(3)) + "y") }
        if token.hasSuffix("es") { forms.append(String(token.dropLast(2))) }
        if token.hasSuffix("s") { forms.append(String(token.dropLast())) }
        return forms
    }

    /// Whether `token` matches inside a field. Short tokens (under 4 letters)
    /// must start a word, so "ham" finds "ham" and "hamburger" but "pie" does
    /// not light up "copied"; longer tokens may sit anywhere, so "bread" still
    /// finds "cornbread". Multi-word terms match as a phrase.
    static func matches(_ token: String, words: [String], text: String) -> Bool {
        if token.contains(" ") { return text.contains(token) }
        for form in variants(of: token) {
            if form.count >= 4 {
                if text.contains(form) { return true }
            } else if words.contains(where: { $0.hasPrefix(form) }) {
                return true
            }
        }
        return false
    }

    /// Edit distance counting a swapped pair of letters as one edit
    /// ("chikcen" → "chicken" is 1), early-exiting once it exceeds `limit`.
    static func distance(_ lhs: String, _ rhs: String, limit: Int) -> Int {
        let left = Array(lhs)
        let right = Array(rhs)
        if abs(left.count - right.count) > limit { return limit + 1 }
        guard !left.isEmpty, !right.isEmpty else { return max(left.count, right.count) }
        var table = Array(repeating: Array(repeating: 0, count: right.count + 1), count: left.count + 1)
        for row in 0...left.count { table[row][0] = row }
        for col in 0...right.count { table[0][col] = col }
        for row in 1...left.count {
            var rowMin = Int.max
            for col in 1...right.count {
                let cost = left[row - 1] == right[col - 1] ? 0 : 1
                var value = min(table[row - 1][col] + 1, table[row][col - 1] + 1, table[row - 1][col - 1] + cost)
                if row > 1, col > 1, left[row - 1] == right[col - 2], left[row - 2] == right[col - 1] {
                    value = min(value, table[row - 2][col - 2] + 1)
                }
                table[row][col] = value
                rowMin = min(rowMin, value)
            }
            if rowMin > limit { return limit + 1 }
        }
        return table[left.count][right.count]
    }

    /// Filler words that carry no search meaning ("something", "for", "a").
    static let stopWords: Set<String> = [
        "a", "an", "the", "and", "or", "of", "for", "with", "to", "in", "on", "at", "by", "from",
        "i", "im", "me", "my", "we", "us", "our", "you", "want", "need", "make", "making", "cook",
        "cooking", "some", "something", "anything", "that", "this", "is", "are", "be", "can",
        "recipe", "recipes", "dish", "dishes", "idea", "ideas", "good", "great", "best", "really",
        "like", "would", "should", "what", "whats", "how", "please", "show", "find", "give",
        "food", "foods", "meal", "meals", "eat", "eats", "tonight", "today", "lets",
    ]
}
