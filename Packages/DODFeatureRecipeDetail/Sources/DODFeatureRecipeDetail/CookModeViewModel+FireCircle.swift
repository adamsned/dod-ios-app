import DODCookActivity

/// DUT-1001 — Cook Mode's side of the Fire Circle: every timer start and tick goes to the joined session
/// (even with Live Activities off), and leaving Cook Mode leaves the circle, which stops advertising nearby.
extension CookModeViewModel {

    /// Publishes `state` under the running timer's `attributes`; nil before any timer started.
    func mirrorToFireCircle(_ attributes: CookActivityAttributes?, _ state: CookActivityAttributes.ContentState) {
        guard let attributes else { return }
        fireCircleAttributes = attributes
        fireCircle?.publish(attributes: attributes, state: state)
    }

    func leaveFireCircle() {
        fireCircle?.leave()
        fireCircle = nil
    }
}
