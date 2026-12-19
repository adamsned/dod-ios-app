import Testing

@testable import DODIntelligence

@Suite("Live Heat Coach") struct LiveHeatCoachTests {
    @Test func promptStatesOvenAndBaking() {
        let prompt = LiveDODIntelligenceService.heatCoachPrompt(
            for: "windy?",
            ovenDiameterInches: 12,
            isBaking: true
        )
        #expect(prompt == "Oven: 12 inch, baking. Question: windy?")
    }

    @Test func promptStatesRoastingWithNoText() {
        let prompt = LiveDODIntelligenceService.heatCoachPrompt(
            for: "",
            ovenDiameterInches: 10,
            isBaking: false
        )
        #expect(prompt == "Oven: 10 inch, roasting. Question: ")
    }

    @Test func promptKeepsVeryLongQuestion() {
        let question = String(repeating: "wind ", count: 2_000)
        let prompt = LiveDODIntelligenceService.heatCoachPrompt(
            for: question,
            ovenDiameterInches: 14,
            isBaking: false
        )
        #expect(prompt.hasSuffix(question))
    }
    @Test func instructionsRequireTheCoalTool() {
        let instructions = LiveDODIntelligenceService.heatCoachInstructions
        #expect(instructions.contains("you MUST call the coalAdjustment tool"))
        #expect(instructions.contains("never calculate or guess them"))
    }
}
