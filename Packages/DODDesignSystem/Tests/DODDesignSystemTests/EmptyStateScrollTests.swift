import SwiftUI
import Testing

@testable import DODDesignSystem

@Suite
struct EmptyStateScrollTests {
    @MainActor
    private func render(message: String, withAction: Bool) -> CGImage? {
        let action: EmptyState.Action? = withAction ? .init(title: "Retry") {} : nil
        let view = EmptyState(
            systemImage: "wifi.slash",
            title: "You need internet",
            message: message,
            action: action
        )
        .environment(\.dynamicTypeSize, .accessibility5)
        .frame(width: 320, height: 200)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 1
        return renderer.cgImage
    }

    @Test @MainActor func longMessageShortFrameRenders() {
        let message = String(repeating: "Connect to load recipes the first time. ", count: 8)
        let image = render(message: message, withAction: true)
        #expect(image != nil)
        #expect(image?.height == 200)
    }

    @Test @MainActor func emptyMessageWithoutActionRenders() {
        let image = render(message: "", withAction: false)
        #expect(image != nil)
        #expect(image?.width == 320)
    }

    @Test @MainActor func actionHandlerStillFires() {
        var fired = false
        let action = EmptyState.Action(title: "Retry") { fired = true }
        action.handler()
        #expect(fired == true)
    }
}
