import Foundation
import Testing

@testable import DODSupport

/// L1 unit tests for `ComfortNoteCard` (DUT-994 Comfort Cook, part 6/6).
@Suite("ComfortNoteCard (DUT-994)") struct ComfortNoteCardTests {

    @Test func includesRecipientAndSender() {
        let card = ComfortNoteCard(dishTitle: "Beef Stew", recipient: "Mom", from: "Ned")
        #expect(card.greeting == "Thinking of you, Mom,")
        #expect(card.signoff == "With love, Ned")
    }

    @Test func blankNamesAreDropped() {
        let card = ComfortNoteCard(dishTitle: "Beef Stew", recipient: "  ", from: nil)
        #expect(card.greeting == "Thinking of you,")
        #expect(card.signoff == "With love")
    }

    @Test func emptyNamesAreDropped() {
        let card = ComfortNoteCard(dishTitle: "Soup", recipient: "", from: "\n\t")
        #expect(card.greeting == "Thinking of you,")
        #expect(card.signoff == "With love")
    }

    @Test func missingRecipientKeepsSender() {
        let card = ComfortNoteCard(dishTitle: "Soup", recipient: nil, from: "Ned")
        #expect(card.greeting == "Thinking of you,")
        #expect(card.signoff == "With love, Ned")
    }

    @Test func namesAreTrimmed() {
        let card = ComfortNoteCard(dishTitle: "Soup", recipient: "  Mom \n", from: " Ned ")
        #expect(card.greeting == "Thinking of you, Mom,")
        #expect(card.signoff == "With love, Ned")
    }

    @Test func bodyNamesTheDish() {
        let card = ComfortNoteCard(dishTitle: "Beef Stew", recipient: nil, from: nil)
        #expect(card.body.hasPrefix("I made Beef Stew for you."))
        #expect(card.body.hasSuffix("Just eat, rest, and know you're loved."))
    }

    @Test func emptyDishTitleStillBuilds() {
        let card = ComfortNoteCard(dishTitle: "", recipient: nil, from: nil)
        #expect(card.body.hasPrefix("I made  for you."))
    }

    @Test func veryLongNamesAreKept() {
        let longName = String(repeating: "a", count: 5_000)
        let card = ComfortNoteCard(dishTitle: longName, recipient: longName, from: longName)
        #expect(card.greeting == "Thinking of you, \(longName),")
        #expect(card.signoff == "With love, \(longName)")
        #expect(card.body.contains(longName))
    }
}
