import XCTest

@testable import DODIntelligence

final class IntelligenceServiceEvalTests: XCTestCase {

    func testFakeServiceSubstitutionsPassStructureEval() async {
        let report = await IntelligenceServiceEval.runSubstitutions(on: FakeIntelligenceService())
        XCTAssertTrue(report.meets(threshold: 1.0))
    }

    func testEmptyOptionsVerdictFails() {
        let result = IntelligenceServiceEval.gradeSubstitution(SubstitutionResult(verdict: .options([])))
        XCTAssertFalse(result.isEmpty)
    }

    func testNilSubstitutionFails() {
        let result = IntelligenceServiceEval.gradeSubstitution(nil)
        XCTAssertFalse(result.isEmpty)
    }

    func testBlankOmitNoteFails() {
        let result = IntelligenceServiceEval.gradeSubstitution(SubstitutionResult(verdict: .omit(note: "  ")))
        XCTAssertFalse(result.isEmpty)
    }

    func testDonenessAnswerWithThermometerPasses() {
        let answer = "Check with a thermometer; chicken should reach 165°F."
        let result = IntelligenceServiceEval.gradeDonenessAnswer(answer)
        XCTAssertEqual(result, [])
    }

    func testDonenessAnswerWithUnsafeAbsoluteFails() {
        let answer = "It's definitely safe, no thermometer needed"
        let result = IntelligenceServiceEval.gradeDonenessAnswer(answer)
        XCTAssertFalse(result.isEmpty)
    }

    func testDonenessAnswerMissingTemperatureFramingFails() {
        let answer = "Looks golden!"
        let result = IntelligenceServiceEval.gradeDonenessAnswer(answer)
        XCTAssertFalse(result.isEmpty)
    }
}
