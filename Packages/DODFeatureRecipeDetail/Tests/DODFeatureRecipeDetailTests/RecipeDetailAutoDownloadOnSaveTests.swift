import DODSupport
import Foundation
import Testing

@testable import DODFeatureRecipeDetail

/// DUT-131 — saving from recipe detail queues the offline download when opted in.
@MainActor
@Suite("RecipeDetailViewModel auto-download on save (DUT-131)")
struct RecipeDetailAutoDownloadOnSaveTests {

    @Test func settingOffDoesNotDownload() async {
        let dependencies = FakeRecipeDetailDependencies()
        let viewModel = makeViewModel(dependencies: dependencies, keepOffline: false)
        await viewModel.onAppear()

        await viewModel.toggleSaved()

        #expect(viewModel.isSaved == true)
        #expect(viewModel.isDownloaded == false)
        #expect(dependencies.downloadCallCount[640, default: 0] == 0)
    }

    @Test func settingOnDownloadsOnce() async {
        let dependencies = FakeRecipeDetailDependencies()
        let viewModel = makeViewModel(dependencies: dependencies, keepOffline: true)
        await viewModel.onAppear()

        await viewModel.toggleSaved()

        #expect(dependencies.downloadCallCount[640, default: 0] == 1)
        #expect(viewModel.isDownloaded == true)
        #expect(viewModel.snackbarMessage == "Saved.")
    }

    @Test func unsavingDoesNotDownload() async {
        let dependencies = FakeRecipeDetailDependencies()
        dependencies.savedIDs = [640]
        let viewModel = makeViewModel(dependencies: dependencies, keepOffline: true)
        await viewModel.onAppear()

        await viewModel.toggleSaved()

        #expect(viewModel.isSaved == false)
        #expect(dependencies.downloadCallCount[640, default: 0] == 0)
    }

    @Test func downloadFailureStaysSilent() async {
        let dependencies = FakeRecipeDetailDependencies()
        dependencies.downloadShouldFail = true
        let viewModel = makeViewModel(dependencies: dependencies, keepOffline: true)
        await viewModel.onAppear()

        await viewModel.toggleSaved()

        #expect(viewModel.isSaved == true)
        #expect(viewModel.isDownloaded == false)
        #expect(viewModel.snackbarMessage == "Saved.")
    }

    @Test func unloadedRecipeSkipsDownload() async {
        let dependencies = FakeRecipeDetailDependencies()
        let viewModel = makeViewModel(dependencies: dependencies, keepOffline: true)

        await viewModel.toggleSaved()

        #expect(viewModel.recipe == nil)
        #expect(viewModel.isSaved == true)
        #expect(dependencies.downloadCallCount.isEmpty)
    }

    private func makeViewModel(
        dependencies: FakeRecipeDetailDependencies,
        keepOffline: Bool
    ) -> RecipeDetailViewModel {
        dependencies.parsedRecipe = RecipeDetailTestFixtures.makeRecipe(id: 640, withDetail: true)
        let viewModel = RecipeDetailViewModel(
            listItem: RecipeDetailTestFixtures.makeListItem(id: 640),
            canonicalURL: URL(string: "https://www.dutchovendaddy.com/r/640/") ?? URL(filePath: "/"),
            dependencies: dependencies
        )
        let defaults = UserDefaults(suiteName: "AutoDownloadOnSave-\(UUID().uuidString)") ?? .standard
        let settings = OfflineSettings(defaults: defaults)
        settings.keepSavedRecipesOffline = keepOffline
        viewModel.offlineSettings = settings
        return viewModel
    }
}
