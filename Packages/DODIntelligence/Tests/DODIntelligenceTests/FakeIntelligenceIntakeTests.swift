import DODSupport
import Foundation
import Testing

@testable import DODIntelligence

/// DUT-1032 — the fake returns a canned intake profile.
@Suite("FakeIntelligenceService intake")
struct FakeIntelligenceIntakeTests {

    private let answers = [IntakeAnswer(question: "Any worries?", answer: "Seasoning")]

    @Test func fakeIntakeReturnsCannedProfileWhenAvailable() async {
        let profile = await FakeIntelligenceService().extractIntakeProfile(from: answers)
        #expect(profile?.householdSize == 4)
    }

    @Test func existentialCallUsesFakeProfile() async {
        let service: any DODIntelligenceService = FakeIntelligenceService()
        let profile = await service.extractIntakeProfile(from: answers)
        #expect(profile?.householdSize == 4)
        #expect(profile?.biggestWorry == "ruining the seasoning")
    }

    @Test func existentialCallNilWhenEmptyOrOff() async {
        let service: any DODIntelligenceService = FakeIntelligenceService()
        let unavailable: any DODIntelligenceService = FakeIntelligenceService(isAvailable: false)
        let longAnswers = [IntakeAnswer(question: "Any worries?", answer: String(repeating: "rust ", count: 2_000))]
        #expect(await service.extractIntakeProfile(from: []) == nil)
        #expect(await unavailable.extractIntakeProfile(from: answers) == nil)
        #expect(await service.extractIntakeProfile(from: longAnswers)?.householdSize == 4)
    }

    @Test func fakeIntakeIsNilWhenUnavailableOrEmpty() async {
        let unavailable = FakeIntelligenceService(isAvailable: false)
        #expect(await unavailable.extractIntakeProfile(from: answers) == nil)
        #expect(await FakeIntelligenceService().extractIntakeProfile(from: []) == nil)
    }
}
