import DODDesignSystem
import SwiftUI

/// DUT-3155 — type a line ("charcoal", "foil") straight onto the list, from the empty state too.
struct ShoppingListAddItemField: View {
    let onAdd: (String) -> Void
    @State private var text = ""

    private var isBlank: Bool { text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        HStack(spacing: DODSpacing.sm) {
            TextField("Add Item", text: $text)
                .textFieldStyle(.roundedBorder)
                .submitLabel(.done)
                .onSubmit(submit)
                .accessibilityIdentifier("shopping-list-add-item-field")
            Button("Add", action: submit)
                .disabled(isBlank)
                .accessibilityLabel("Add item to shopping list")
                .accessibilityIdentifier("shopping-list-add-item")
        }
        .padding(DODSpacing.md)
        .background(DODColor.surface)
    }

    private func submit() {
        guard !isBlank else { return }
        onAdd(text)
        text = ""
    }
}

extension View {
    /// Pins the add-item field under the list and the empty state alike.
    func shoppingAddItemBar(_ viewModel: ShoppingListViewModel, animation: Animation?) -> some View {
        safeAreaInset(edge: .bottom, spacing: 0) {
            ShoppingListAddItemField { text in
                withAnimation(animation) { viewModel.addItem(text: text) }
            }
        }
    }
}
