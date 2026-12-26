import DODIntelligence
import Foundation
import Testing

@testable import DODFeatureFeed

@MainActor
@Suite("HeatCoachAskModel")
struct HeatCoachAskModelTests {

    private let canned = "Add 3 coals."

    @Test func hiddenWithoutService() {
        #expect(!HeatCoachAskModel(intelligence: nil).isAvailable)
    }

    @Test func hiddenWhenUnavailable() {
        #expect(!HeatCoachAskModel(intelligence: FakeIntelligenceService(isAvailable: false)).isAvailable)
    }

    @Test func answerComesFromService() async {
        let model = HeatCoachAskModel(intelligence: FakeIntelligenceService(heatCoachAnswer: canned))
        model.question = "What if it is windy?"
        await model.ask(ovenDiameterInches: 12, isBaking: false)
        #expect(model.answer == canned)
        #expect(!model.didFail)
        #expect(!model.isResponding)
    }

    @Test func blankQuestionIsIgnored() async {
        let model = HeatCoachAskModel(intelligence: FakeIntelligenceService(heatCoachAnswer: canned))
        model.question = "   \n "
        await model.ask(ovenDiameterInches: 12, isBaking: true)
        #expect(model.answer == nil)
        #expect(!model.didFail)
    }

    @Test func veryLongQuestionStillAnswers() async {
        let model = HeatCoachAskModel(intelligence: FakeIntelligenceService(heatCoachAnswer: canned))
        model.question = String(repeating: "windy ", count: 2000)
        await model.ask(ovenDiameterInches: 14, isBaking: false)
        #expect(model.answer == canned)
    }

    @Test func nilAnswerMarksFailure() async {
        let model = HeatCoachAskModel(intelligence: FakeIntelligenceService(heatCoachAnswer: nil))
        model.question = "What if it rains?"
        await model.ask(ovenDiameterInches: 12, isBaking: false)
        #expect(model.answer == nil)
        #expect(model.didFail)
    }

    @Test func unavailableServiceDoesNothing() async {
        let model = HeatCoachAskModel(intelligence: FakeIntelligenceService(isAvailable: false))
        model.question = "What if it is cold?"
        await model.ask(ovenDiameterInches: 12, isBaking: false)
        #expect(model.answer == nil)
        #expect(!model.didFail)
    }
}
