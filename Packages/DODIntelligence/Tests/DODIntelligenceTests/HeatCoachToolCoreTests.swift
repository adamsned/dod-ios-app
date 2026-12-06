import DODSupport
import Testing

@testable import DODIntelligence

@Suite("HeatCoachToolCore") struct HeatCoachToolCoreTests {
    @Test func ambientParsingIsCaseInsensitiveAndDefaultsToMild() {
        #expect(HeatCoachToolCore.ambientCondition(from: "HOT") == .hot)
        #expect(HeatCoachToolCore.ambientCondition(from: "cold") == .cold)
        #expect(HeatCoachToolCore.ambientCondition(from: "balmy") == .mild)
    }

    @Test func windyHighAltitudeUsesTrustedMath() {
        let summary = HeatCoachToolCore.adjustment(
            ovenDiameterInches: 12,
            isBaking: false,
            ambient: "mild",
            windy: true,
            elevationFeet: 6000
        )
        // 24 baseline + 3-4 for wind + 2 for 6,000 ft.
        #expect(summary.contains("29-30 coals"))
        #expect(summary.contains("every 20 min"))
    }

    @Test func calmSeaLevelKeepsBaseline() {
        let summary = HeatCoachToolCore.adjustment(
            ovenDiameterInches: 12,
            isBaking: false,
            ambient: "mild",
            windy: false,
            elevationFeet: 0
        )
        #expect(summary.contains("Adjusted total 24-24 coals"))
        #expect(summary.contains("Extra cook time 0-0 min"))
        #expect(summary.contains("every 30 min"))
    }

    @Test func emptyAndNegativeInputsClampToZero() {
        let summary = HeatCoachToolCore.adjustment(
            ovenDiameterInches: -5,
            isBaking: false,
            ambient: "",
            windy: false,
            elevationFeet: -1000
        )
        #expect(summary.contains("Baseline 0 coals"))
        #expect(summary.contains("Adjusted total 0-0 coals"))
        #expect(summary.contains("Extra cook time 0-0 min"))
    }
}
