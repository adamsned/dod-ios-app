import Foundation

/// DUT-157 — glue between engagement signals, the policy, and the system review request.
@MainActor
public final class ReviewPromptCoordinator {
    public enum Signal: Sendable { case eligible, shown }
    private let store: ReviewPromptStore
    private let requestReview: @MainActor () -> Void
    private let report: @MainActor (Signal) -> Void
    private let now: () -> Date
    private let cookLog: WidgetSnapshotStore?
    private let onCookRecorded: @MainActor () -> Void

    public init(
        store: ReviewPromptStore = ReviewPromptStore(),
        requestReview: @escaping @MainActor () -> Void,
        report: @escaping @MainActor (Signal) -> Void = { _ in },
        now: @escaping () -> Date = Date.init,
        cookLog: WidgetSnapshotStore? = WidgetSnapshotStore(),
        onCookRecorded: @escaping @MainActor () -> Void = {}
    ) {
        self.store = store
        self.requestReview = requestReview
        self.report = report
        self.now = now
        self.cookLog = cookLog
        self.onCookRecorded = onCookRecorded
    }

    public func recordSession() { store.recordSession() }
    public func recordRecipeView() { store.recordRecipeView() }

    /// Call at a moment of delight (e.g. a cook finished, user back on the detail screen after completion).
    public func recordCompletedCookAndMaybePrompt(isCooking: Bool, hadRecentError: Bool) {
        store.recordCompletedCook()
        cookLog?.recordCook(at: now())
        onCookRecorded()
        maybePrompt(isCooking: isCooking, hadRecentError: hadRecentError)
    }

    public func maybePrompt(isCooking: Bool, hadRecentError: Bool) {
        let snap = store.snapshot(isCooking: isCooking, hadRecentError: hadRecentError)
        guard ReviewPromptPolicy.isEligible(snap, now: now()) else { return }
        report(.eligible)
        store.lastPromptDate = now()
        requestReview()
        report(.shown)
    }

    /// User explicitly declined; suppress all future automatic prompts.
    public func markDeclined() { store.declined = true }
}
