#if canImport(UIKit)
import SwiftUI
import XCTest

@testable import DODDesignSystem

/// DUT-3372: at the largest text size the callout must stay a bubble, not cover the feed.
@MainActor
final class TabBarCalloutDynamicTypeTests: XCTestCase {
    func testLargestTextSizeStaysShort() {
        let callout = TabBarCallout(
            message: "New to cast iron? Your First Cookout starts here.",
            systemImage: "frying.pan.fill",
            tailCenterFraction: 0.625,
            accessibilityID: "callout",
            dismissAccessibilityID: "dismiss",
            activateActionName: "Open",
            onActivate: {},
            onDismiss: {}
        )
        let host = UIHostingController(rootView: callout.dynamicTypeSize(.accessibility5))
        let height = host.sizeThatFits(in: CGSize(width: 402, height: CGFloat.greatestFiniteMagnitude)).height
        XCTAssertLessThan(height, 250)
    }
}
#endif
