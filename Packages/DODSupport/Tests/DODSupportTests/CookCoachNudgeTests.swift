import Testing

@testable import DODSupport

/// DUT-967 / DUT-2946 — the live Cook Mode coach nudge copy.
@Suite("CookCoachNudge copy")
struct CookCoachNudgeTests {

    /// One context per nudge branch (timer done, last step, first step, timer running, default).
    private static let contexts: [CookCoachNudge.Context] = [
        .init(stepIndex: 1, stepCount: 4, timerCompleted: true),
        .init(stepIndex: 3, stepCount: 4),
        .init(stepIndex: 0, stepCount: 4),
        .init(stepIndex: 1, stepCount: 4, timerRunning: true),
        .init(stepIndex: 2, stepCount: 4),
    ]

    @Test func everyBranchHasCopyWithinLimit() throws {
        for context in Self.contexts {
            let nudge = try #require(CookCoachNudge.nudge(for: context))
            #expect(!nudge.isEmpty)
            #expect(nudge.count <= CookCoachNudge.maxLength)
        }
    }

    @Test func branchesAreDistinct() {
        let nudges = Self.contexts.compactMap { CookCoachNudge.nudge(for: $0) }
        #expect(Set(nudges).count == Self.contexts.count)
    }

    /// DUT-2946 — no em/en dashes in user-facing coach copy.
    @Test func nudgeCopyHasNoDashes() {
        for context in Self.contexts {
            let nudge = CookCoachNudge.nudge(for: context) ?? ""
            #expect(!nudge.contains("\u{2014}") && !nudge.contains("\u{2013}"), "dash in: \(nudge)")
        }
    }

    @Test func nilForOutOfRangeContexts() {
        #expect(CookCoachNudge.nudge(for: .init(stepIndex: 0, stepCount: 0)) == nil)
        #expect(CookCoachNudge.nudge(for: .init(stepIndex: 4, stepCount: 4)) == nil)
        #expect(CookCoachNudge.nudge(for: .init(stepIndex: -1, stepCount: 4)) == nil)
    }
}
