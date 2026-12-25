import DODPersistence
import Foundation
import Testing

@testable import DODFeatureRecipeDetail

/// DUT-3371 — a drawing that fails to save must tell the user.
@MainActor
@Suite("RecipeDetailViewModel annotation save (DUT-3371)")
struct RecipeDetailAnnotationSaveTests {

    private static let warning = "Couldn't save your drawing. Free up space and try again."

    @Test func failedSaveSetsWarning() async {
        let dependencies = FakeRecipeDetailDependencies()
        dependencies.failsAnnotationSave = true
        let viewModel = makeViewModel(dependencies: dependencies)

        await viewModel.saveAnnotation(RecipeAnnotationRecord(drawingData: Data([0x01]), canvasWidth: 600))

        #expect(viewModel.snackbarMessage == Self.warning)
        #expect(dependencies.savedAnnotationIDs == [3371])
    }

    @Test func successfulSaveSetsNoWarning() async {
        let dependencies = FakeRecipeDetailDependencies()
        let viewModel = makeViewModel(dependencies: dependencies)

        await viewModel.saveAnnotation(RecipeAnnotationRecord(drawingData: Data([0x01]), canvasWidth: 600))

        #expect(viewModel.snackbarMessage == nil)
    }

    private func makeViewModel(dependencies: RecipeDetailDependencies) -> RecipeDetailViewModel {
        RecipeDetailViewModel(
            listItem: RecipeDetailTestFixtures.makeListItem(id: 3371),
            canonicalURL: URL(string: "https://www.dutchovendaddy.com/r/3371/") ?? URL(filePath: "/"),
            dependencies: dependencies
        )
    }
}
