import DODDomain
import SwiftUI

/// DUT-105 — the Saved tab's three collection sheets (create, rename, and
/// add-to-collection), bundled into one `ViewModifier` so `SavedView.body`
/// stays small and under the SwiftLint length caps. Each is driven by a binding
/// `SavedView` owns; all edits route to the shared ``SavedViewModel``.
struct CollectionSheets: ViewModifier {

    let viewModel: SavedViewModel
    @Binding var recipeForCollection: Recipe?
    @Binding var showingNewCollection: Bool
    @Binding var renamingCollection: RecipeCollection?
    @Binding var pendingCollectionDelete: RecipeCollection?

    func body(content: Content) -> some View {
        content
            .sheet(item: $recipeForCollection) { recipe in
                AddToCollectionSheet(
                    recipeTitle: recipe.title,
                    collections: viewModel.collections,
                    initialSelection: viewModel.membership(forRecipe: recipe.id),
                    onCreate: { name in await viewModel.addCollection(name: name) },
                    onCommit: { ids in
                        Task { await viewModel.setCollections(forRecipe: recipe.id, to: ids) }
                    }
                )
                // DUT-3257 — inline create fails while this sheet covers the tab.
                .modifier(CollectionErrorAlert(viewModel: viewModel, isActive: true))
            }
            .sheet(isPresented: $showingNewCollection) {
                CollectionNameSheet(
                    title: "New Collection",
                    saveButtonTitle: "Create",
                    onSave: { name in
                        Task { await viewModel.createCollection(name: name) }
                    }
                )
            }
            .sheet(item: $renamingCollection) { collection in
                CollectionNameSheet(
                    title: "Rename Collection",
                    saveButtonTitle: "Save",
                    initialName: collection.name,
                    onSave: { name in
                        Task { await viewModel.renameCollection(id: collection.id, name: name) }
                    }
                )
            }
            // DUT-3257 — deleting is destructive and has no undo, so ask first.
            .confirmationDialog(
                "Delete \"\(pendingCollectionDelete?.name ?? "")\"?",
                isPresented: Binding(
                    get: { pendingCollectionDelete != nil },
                    set: { if !$0 { pendingCollectionDelete = nil } }
                ),
                titleVisibility: .visible,
                presenting: pendingCollectionDelete
            ) { collection in
                Button("Delete", role: .destructive) {
                    Task { await viewModel.deleteCollection(id: collection.id) }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("Your saved recipes stay saved.")
            }
            .modifier(CollectionErrorAlert(viewModel: viewModel, isActive: recipeForCollection == nil))
    }
}

/// DUT-3257 — surfaces a failed collection create/rename/delete. `isActive`
/// picks which of the tab or the covering sheet presents it.
private struct CollectionErrorAlert: ViewModifier {

    let viewModel: SavedViewModel
    let isActive: Bool

    func body(content: Content) -> some View {
        content.alert(
            viewModel.collectionErrorMessage ?? "",
            isPresented: Binding(
                get: { isActive && viewModel.collectionErrorMessage != nil },
                set: { if !$0 { viewModel.collectionErrorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
    }
}
