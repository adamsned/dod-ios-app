import DODSupport
import Foundation
import Testing

@testable import DODFeatureRecipeDetail

extension CookModeViewModelTests {
    // DUT-3391 — the Cook Streak widget reads this log.
    @Test func finishingCookModeRecordsOneCook() throws {
        let defaults = try #require(UserDefaults(suiteName: "cook-mode-\(UUID().uuidString)"))
        let store = WidgetSnapshotStore(defaults: defaults)
        let viewModel = Self.makeViewModel(stepCount: 1)
        viewModel.cookLog = store
        viewModel.goNext()
        viewModel.goBack()
        viewModel.goNext()
        #expect(store.readCookDates().count == 1)
    }
}
