import Testing

@testable import DODIntelligence

@Suite("Live Heat Coach") struct LiveHeatCoachTests {
    @Test func instructionsRequireTheCoalTool() {
        let instructions = LiveDODIntelligenceService.heatCoachInstructions
        #expect(instructions.contains("you MUST call the coalAdjustment tool"))
        #expect(instructions.contains("never calculate or guess them"))
    }
}
