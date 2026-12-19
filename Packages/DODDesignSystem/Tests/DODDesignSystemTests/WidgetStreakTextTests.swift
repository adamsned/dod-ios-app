import Testing

@testable import DODDesignSystem

@Suite
struct WidgetStreakTextTests {
    @Test func sevenDotsPadsEmptyAndShort() {
        #expect(WidgetCard.StreakMedium.sevenDots([]) == Array(repeating: false, count: 7))
        let padded = [true, false, false, false, false, false, false]
        #expect(WidgetCard.StreakMedium.sevenDots([true]) == padded)
    }

    @Test func sevenDotsTrimsVeryLong() {
        let long = Array(repeating: true, count: 1_000)
        #expect(WidgetCard.StreakMedium.sevenDots(long) == Array(repeating: true, count: 7))
    }
    @Test func cooksTextSingular() {
        #expect(WidgetCard.StreakMedium.cooksText(1) == "1 cook this week")
    }

    @Test func cooksTextPlural() {
        #expect(WidgetCard.StreakMedium.cooksText(0) == "0 cooks this week")
        #expect(WidgetCard.StreakMedium.cooksText(3) == "3 cooks this week")
    }

    @Test func cooksTextVeryLarge() {
        #expect(WidgetCard.StreakMedium.cooksText(Int.max) == "\(Int.max) cooks this week")
    }
}
