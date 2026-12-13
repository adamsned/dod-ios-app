import Testing

@testable import DODFeatureSearch

@Suite("NaturalLanguageQueryDetector (DUT-1027)") struct NaturalLanguageQueryDetectorTests {
    @Test func sentencesAreNaturalLanguage() {
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("something hearty with chicken for a cold night"))
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("easy dinner with chicken"))
    }

    @Test func keywordsAreNot() {
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("chicken"))
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("ground beef"))
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("ground beef tacos"))
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage(""))
    }

    @Test func threeWordsWithConnectiveCount() {
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("soup for dinner"))
    }
}
