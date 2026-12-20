#if canImport(UIKit) && canImport(WidgetKit)
import SnapshotTesting
import SwiftUI
import UIKit
import WidgetKit
import XCTest

@testable import DODDesignSystem

/// L4 baselines for the home-screen Cook-Streak cards (DUT-2113). The surface
/// background simulates the widget's `containerBackground(for: .widget)`.
final class StreakWidgetSnapshotTests: XCTestCase {

    override func setUp() {
        super.setUp()
        isRecording = false
    }

    private static let smallSize = CGSize(width: 158, height: 158)
    private static let mediumSize = CGSize(width: 338, height: 158)

    func test_streakMedium() {
        let view = WidgetCard.StreakMedium(
            streak: 4,
            weekDots: [true, false, true, true, false, false, false],
            cooksThisWeek: 3
        )
        .frame(width: Self.mediumSize.width, height: Self.mediumSize.height)
        .background(DODColor.surfaceElevated)
        assertSnapshot(
            of: view,
            as: .image(
                precision: 0.98,
                perceptualPrecision: 0.97,
                layout: .fixed(width: Self.mediumSize.width, height: Self.mediumSize.height)
            ),
            record: .missing
        )
    }

    func test_streakEmpty() {
        let view = WidgetCard.StreakEmpty()
            .frame(width: Self.smallSize.width, height: Self.smallSize.height)
            .background(DODColor.surfaceElevated)
        assertSnapshot(
            of: view,
            as: .image(
                precision: 0.98,
                perceptualPrecision: 0.97,
                layout: .fixed(width: Self.smallSize.width, height: Self.smallSize.height)
            ),
            record: .missing
        )
    }

    func test_streakSmall() {
        let view = WidgetCard.StreakSmall(streak: 4)
            .frame(width: Self.smallSize.width, height: Self.smallSize.height)
            .background(DODColor.surfaceElevated)
        assertSnapshot(
            of: view,
            as: .image(
                precision: 0.98,
                perceptualPrecision: 0.97,
                layout: .fixed(width: Self.smallSize.width, height: Self.smallSize.height)
            ),
            record: .missing
        )
    }
}
#endif
