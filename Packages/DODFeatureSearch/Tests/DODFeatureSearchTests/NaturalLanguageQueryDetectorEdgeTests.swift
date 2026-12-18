import Testing

@testable import DODFeatureSearch

@Suite("NaturalLanguageQueryDetector edges (DUT-1027)") struct NaturalLanguageQueryDetectorEdgeTests {
    @Test func whitespaceOnlyIsNotNL() {
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("   \n\t "))
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("!!! ???"))
    }

    @Test func punctuationIsIgnored() {
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("soup, for dinner!"))
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("easy;quick;cheap;dinner"))
    }

    @Test func caseIsIgnored() {
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage("SOUP FOR DINNER"))
    }

    @Test func threeWordsNoConnectiveIsNot() {
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("grandma's apple pie"))
    }

    @Test func digitsAreNotWords() {
        #expect(!NaturalLanguageQueryDetector.isNaturalLanguage("30 minute dinner"))
    }

    @Test func veryLongQueryIsNL() {
        let long = Array(repeating: "chicken", count: 500).joined(separator: " ")
        #expect(NaturalLanguageQueryDetector.isNaturalLanguage(long))
    }
}
