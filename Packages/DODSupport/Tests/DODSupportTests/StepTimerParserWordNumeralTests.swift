import Foundation
import Testing

@testable import DODSupport

/// Word-numeral coverage for ``StepTimerParser.firstDuration`` (DUT-1869).
@Suite("StepTimerParser Word Numerals") struct StepTimerParserWordNumeralTests {

    @Test func wordNumeralInsideWordIsIgnored() {
        // "often" contains "ten" but is not a numeral.
        #expect(StepTimerParser.firstDuration(in: "Stir often, minutes later") == nil)
    }

    @Test func wordNumeralFortyFiveHyphenated() {
        #expect(StepTimerParser.firstDuration(in: "Simmer forty-five minutes") == .seconds(2700))
    }

    @Test func articleAnHour() {
        #expect(StepTimerParser.firstDuration(in: "Rest an hour") == .seconds(3600))
    }

    @Test func articleSecondIsOrdinalNotDuration() {
        #expect(StepTimerParser.firstDuration(in: "Add a second layer and bake 30 minutes") == .seconds(1800))
    }

    @Test func hourAndAHalf() {
        #expect(StepTimerParser.firstDuration(in: "Bake for an hour and a half") == .seconds(5400))
        #expect(StepTimerParser.firstDuration(in: "Simmer 1 hour and a half") == .seconds(5400))
        #expect(StepTimerParser.firstDuration(in: "1 hour, then rest 30 minutes") == .seconds(3600))
    }
}
