import Foundation

/// Shareable or printable note that goes with a Comfort Cook meal (DUT-994, part 6/6).
/// A later UI ticket can hand its text to `ShareLink` or a print renderer.
public struct ComfortNoteCard: Sendable, Equatable {
    public let greeting: String
    public let body: String
    public let signoff: String

    /// `recipient` and `from` are optional; blanks are dropped so the copy never shows an empty name.
    public init(dishTitle: String, recipient: String?, from: String?) {
        let toName = recipient?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let fromName = from?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self.greeting = toName.isEmpty ? "Thinking of you," : "Thinking of you, \(toName),"
        self.body =
            "I made \(dishTitle) for you. No need to do a thing tonight. "
            + "Just eat, rest, and know you're loved."
        self.signoff = fromName.isEmpty ? "With love" : "With love, \(fromName)"
    }

    /// Plain-text form for sharing or printing.
    public var plainText: String {
        [greeting, "", body, "", signoff].joined(separator: "\n")
    }
}
