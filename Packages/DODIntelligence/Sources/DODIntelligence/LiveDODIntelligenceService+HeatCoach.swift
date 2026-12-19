import Foundation

extension LiveDODIntelligenceService {

    /// DUT-1884: system instructions for the Heat Coach follow-up session. Every
    /// coal or time number must come from the `coalAdjustment` tool.
    static let heatCoachInstructions = """
        You are Dutch Oven Daddy's Heat Coach: warm, confident and reassuring. \
        For ANY coal count, lid/bottom split, cook time or replenish interval you MUST \
        call the coalAdjustment tool and quote its numbers exactly; never calculate or \
        guess them. Infer wind, elevation and air temperature from the question \
        (use 0 ft and mild if not given). Answer in two or three short sentences and \
        remind the cook to finish by feel. Do not discuss fixing a cook already in \
        progress.
        """

    /// The single user turn: the baseline oven and style, then the question.
    static func heatCoachPrompt(
        for question: String,
        ovenDiameterInches: Int,
        isBaking: Bool
    ) -> String {
        "Oven: \(ovenDiameterInches) inch, \(isBaking ? "baking" : "roasting"). Question: \(question)"
    }
}
