import Foundation

#if os(iOS)
import FoundationModels
#endif

extension LiveDODIntelligenceService {

    public func askHeatCoach(_ question: String, ovenDiameterInches: Int, isBaking: Bool) async -> String? {
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        #if os(iOS)
        if #available(iOS 26, *) {
            return await Self.generateHeatCoachAnswer(
                trimmed,
                ovenDiameterInches: ovenDiameterInches,
                isBaking: isBaking
            )
        }
        #endif
        return nil
    }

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

    #if os(iOS)
    /// One tool-calling turn. Any error, including a guardrail rejection, is `nil`.
    @available(iOS 26, *)
    static func generateHeatCoachAnswer(
        _ question: String,
        ovenDiameterInches: Int,
        isBaking: Bool
    ) async -> String? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(tools: [CoalAdjustmentTool()], instructions: heatCoachInstructions)
        let prompt = heatCoachPrompt(for: question, ovenDiameterInches: ovenDiameterInches, isBaking: isBaking)
        do {
            let reply = try await session.respond(to: prompt)
            let text = reply.content.trimmingCharacters(in: .whitespacesAndNewlines)
            return text.isEmpty ? nil : text
        } catch {
            return nil
        }
    }
    #endif
}
