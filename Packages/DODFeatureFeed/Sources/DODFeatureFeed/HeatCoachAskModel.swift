import DODIntelligence
import Foundation

/// DUT-3193: the view model behind the Heat Coach "ask a what-if" card. It sends the
/// cook's question to the on-device model, whose `coalAdjustment` tool reads the
/// grounded numbers from `DutchOvenHeatCoach.groundedFacts` (DUT-1007).
@MainActor
@Observable
public final class HeatCoachAskModel {

    private let intelligence: (any DODIntelligenceService)?

    /// The draft question bound to the text field.
    public var question: String = ""

    /// The last grounded answer, or nil when none yet or the last ask failed.
    public internal(set) var answer: String?

    /// True when the last ask returned nothing usable.
    public internal(set) var didFail = false

    /// True while an answer is in flight.
    public internal(set) var isResponding = false

    public init(intelligence: (any DODIntelligenceService)?) {
        self.intelligence = intelligence
    }

    /// True only when an on-device model is usable; the card is hidden otherwise.
    public var isAvailable: Bool {
        intelligence?.isAvailable ?? false
    }

    /// Ask the current question for the given oven. No-op when unavailable, busy or blank.
    public func ask(ovenDiameterInches: Int, isBaking: Bool) async {
        guard let intelligence, intelligence.isAvailable, !isResponding else { return }
        let trimmed = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        isResponding = true
        answer = nil
        didFail = false
        let result = await intelligence.askHeatCoach(
            trimmed,
            ovenDiameterInches: ovenDiameterInches,
            isBaking: isBaking
        )
        isResponding = false
        if let result, !result.isEmpty {
            answer = result
        } else {
            didFail = true
        }
    }
}
