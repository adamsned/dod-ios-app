import DODDomain
import DODSupport
import Foundation

// MARK: - Cook With Kids (DUT-995), retired in DUT-2946

extension CookModeViewModel {
    /// DUT-2946 - Cook With Kids was removed (its toggle is gone from the Cook
    /// Mode top bar), so this is always off. Kept only as a read-only shim so the
    /// step body's now-inert kid badge still compiles; delete it together with
    /// that badge in `CookModeView+StepBody.swift`.
    public var isKidModeEnabled: Bool { false }

    /// True when the given step has no knife/heat language. Only read by the
    /// inert kid badge (see ``isKidModeEnabled``).
    public func isKidSafe(_ step: RecipeInstruction) -> Bool {
        KidSafeStepClassifier.isKidSafe(step.text)
    }
}
