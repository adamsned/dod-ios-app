import SwiftUI

/// DUT-3194 — the "Clear Checked" toolbar item + its confirmation dialog, split
/// out of `ShoppingListView.swift` to keep that file under SwiftLint's
/// `file_length` cap. Owns its own confirm state and reads `hasCheckedItems`, so
/// a check toggle only re-runs this modifier's body, not the list's.
struct ShoppingListClearCheckedModifier: ViewModifier {
    let viewModel: ShoppingListViewModel
    let animation: Animation?
    @State private var isConfirming = false

    func body(content: Content) -> some View {
        content
            .toolbar {
                if viewModel.hasCheckedItems {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isConfirming = true
                        } label: {
                            Label("Clear Checked", systemImage: "checkmark.circle")
                        }
                        .accessibilityIdentifier("shopping-list-clear-checked")
                    }
                }
            }
            .confirmationDialog(
                "Clear Checked Items?",
                isPresented: $isConfirming,
                titleVisibility: .visible
            ) {
                Button("Clear Checked", role: .destructive) {
                    withAnimation(animation) {
                        viewModel.clearChecked()
                    }
                }
                .accessibilityIdentifier("shopping-list-clear-checked-confirm")
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes the items you've checked off. The rest stay on your list.")
            }
    }
}

extension View {
    /// DUT-3194 — adds the "Clear Checked" toolbar item + confirmation dialog.
    func shoppingClearChecked(_ viewModel: ShoppingListViewModel, animation: Animation?) -> some View {
        modifier(ShoppingListClearCheckedModifier(viewModel: viewModel, animation: animation))
    }
}
