import DODSupport
import Foundation

#if os(iOS)
import FoundationModels
#endif

/// Platform-neutral core of the coal-adjustment tool. Always compiled so it is
/// unit-testable on macOS; `CoalAdjustmentTool` below is its FoundationModels wrapper.
enum HeatCoachToolCore {
    /// Maps the model's free-text ambient argument to a condition; unknown text is mild.
    static func ambientCondition(from text: String) -> AmbientCondition {
        switch text.lowercased() {
        case "hot": return .hot
        case "cold": return .cold
        default: return .mild
        }
    }

    static func adjustment(
        ovenDiameterInches: Int,
        isBaking: Bool,
        ambient: String,
        windy: Bool,
        elevationFeet: Int,
        publishedAt: Date = Date()
    ) -> String {
        DutchOvenHeatCoach.groundedFacts(
            ovenDiameterInches: ovenDiameterInches,
            style: isBaking ? .baking : .even,
            ambient: ambientCondition(from: ambient),
            windy: windy,
            elevationFeet: elevationFeet
        ).summary
    }
}

#if os(iOS)
/// FoundationModels tool so the on-device model calls the trusted coach math
/// instead of guessing coal or time numbers.
@available(iOS 26, *)
struct CoalAdjustmentTool: Tool {
    let name = "coalAdjustment"
    let description =
        "Returns the trusted coal count, lid/bottom split, extra cook time and replenish cadence "
        + "for an oven size and cooking conditions. Always call this for any coal or time number."

    @Generable
    struct Arguments {
        @Guide(description: "Oven diameter in inches, e.g. 12")
        var ovenDiameterInches: Int
        @Guide(description: "True for baking (bread, cobbler), false for roasting or stewing")
        var isBaking: Bool
        @Guide(description: "Air temperature: one of hot, mild, cold")
        var ambient: String
        @Guide(description: "True if it is windy")
        var windy: Bool
        @Guide(description: "Elevation above sea level in feet; 0 if unknown")
        var elevationFeet: Int
    }

    func call(arguments: Arguments) async throws -> String {
        HeatCoachToolCore.adjustment(
            ovenDiameterInches: arguments.ovenDiameterInches,
            isBaking: arguments.isBaking,
            ambient: arguments.ambient,
            windy: arguments.windy,
            elevationFeet: arguments.elevationFeet
        )
    }
}
#endif
