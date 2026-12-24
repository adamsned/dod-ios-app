import SwiftUI
import Testing

@testable import DODFeatureRecipeDetail

/// DUT-3376 — the tool dock's text size is capped so it cannot cover the step text.
struct CookModeToolDockTypeSizeTests {
    @Test func dockCapIsAccessibility1() {
        #expect(CookModeView.toolDockMaxTypeSize == .accessibility1)
        #expect(DynamicTypeSize.accessibility5 > CookModeView.toolDockMaxTypeSize)
    }
}
