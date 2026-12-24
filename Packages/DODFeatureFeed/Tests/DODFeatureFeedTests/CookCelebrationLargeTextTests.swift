#if canImport(UIKit)
import SwiftUI
import Testing

@testable import DODFeatureFeed

@MainActor
@Suite("CookCelebration large text (DUT-3374)") struct CookCelebrationLargeTextTests {
    private func renderedHeight(_ celebration: CookCelebration) -> CGFloat {
        let view = CookCelebrationView(celebration: celebration, onDismiss: {})
            .environment(\.dynamicTypeSize, .accessibility5)
            .frame(width: 320, height: 400)
        return ImageRenderer(content: view).uiImage?.size.height ?? 0
    }

    @Test func rendersInAShortFrameAtAccessibility5() {
        #expect(renderedHeight(.firstCookEver) == 400)
        #expect(renderedHeight(.ownedIt(title: String(repeating: "Skillet ", count: 40))) == 400)
        #expect(renderedHeight(.ownedIt(title: "")) == 400)
    }
}
#endif
