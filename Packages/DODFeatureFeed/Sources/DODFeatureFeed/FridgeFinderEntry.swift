import DODDomain
import DODIntelligence
import DODSupport
import SwiftUI

/// DUT-1009 — the Cooking Tools "What Can I Cook Tonight?" entry: availability gate,
/// tool card and the Fridge Finder sheet, self-contained like ``CookingHelperEntry``
/// because the hub view is at its SwiftLint `file_length` cap. Hidden unless the
/// on-device model can read photos. Picking a match opens the recipe by deep link.
public struct FridgeFinderEntry<Card: View>: View {
    @State private var viewModel: FridgeFinderViewModel
    @State private var isPresented = false
    @Environment(\.openURL) private var openURL
    private let card: (_ action: @escaping () -> Void) -> Card

    public init(
        intelligence: (any DODIntelligenceService)?,
        loadRecipes: @escaping @Sendable () async -> [Recipe],
        @ViewBuilder card: @escaping (_ action: @escaping () -> Void) -> Card
    ) {
        _viewModel = State(initialValue: FridgeFinderViewModel(intelligence: intelligence, loadRecipes: loadRecipes))
        self.card = card
    }

    public var body: some View {
        if viewModel.isAvailable && viewModel.supportsImageInput {
            card { isPresented = true }
                .sheet(isPresented: $isPresented) {
                    NavigationStack {
                        FridgeFinderView(viewModel: viewModel) { recipeID in
                            isPresented = false
                            openURL(DeepLinkIntent.openRecipe(id: recipeID).url)
                        }
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Close") { isPresented = false }
                            }
                        }
                    }
                }
        }
    }
}
