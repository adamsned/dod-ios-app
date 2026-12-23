import DODDesignSystem
import DODSupport
import SwiftUI

/// DUT-177 — the profile row that opens "Your Cooking Wrapped" for this year so far.
/// Owns its sheet state so `ProfileEditView` stays under the file-length cap.
struct CookingWrappedLink: View {
    let loadCookLog: @MainActor () async -> [CookLogEntry]
    var loadCategories: (@MainActor ([Int]) async -> [Int: String])?
    @State private var cards: [CookingWrappedCard]?

    var body: some View {
        Button {
            Task {
                let entries = await loadCookLog()
                let wrapped = CookingWrapped.make(
                    entries: entries,
                    period: .yearSoFar(asOf: Date()),
                    categoryByRecipeID: await loadCategories?(entries.map(\.recipeID)) ?? [:]
                )
                cards = CookingWrappedCards.cards(for: wrapped)
            }
        } label: {
            HStack {
                Text("Your Cooking Wrapped")
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.accent)
                Spacer()
                Image(systemName: "chevron.right")
                    .dodFont(DODType.caption)
                    .foregroundStyle(DODColor.labelSecondary)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityIdentifier("profile-cooking-wrapped")
        .sheet(isPresented: Binding(get: { cards != nil }, set: { if !$0 { cards = nil } })) {
            NavigationStack {
                CookingWrappedView(cards: cards ?? [])
                    .navigationTitle("Your Cooking Wrapped")
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { cards = nil }
                        }
                    }
            }
        }
    }
}
