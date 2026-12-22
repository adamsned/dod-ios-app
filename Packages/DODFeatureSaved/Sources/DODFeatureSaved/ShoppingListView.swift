import DODDesignSystem
import DODDomain
import DODSupport
import SwiftUI

/// The aisle-grouped shopping-list surface (US-39).
///
/// Spec trace: AC-39.1 (empty state — `EmptyState` with the `cart` glyph),
/// AC-39.4 (aisle grouping + store-walk order + per-aisle glyph headers),
/// AC-39.5 (per-row check toggle + strikethrough), AC-39.11 (VoiceOver row
/// labels). CL-82 (this UI slice: per-recipe rows, ephemeral check +
/// already-have state, mock-data-driven; the Saved-tab entry button, the
/// recipe-picker, the `UIActivityViewController` share, the clear-all toolbar,
/// SwiftData persistence, and analytics are all T-680c).
///
/// **Grouping (CL-80 / CL-82):** rows group by the six-case
/// ``IngredientAisleClassifier/Aisle`` shipped by T-680a, in `allCases`
/// declaration order; empty aisles render no section. The section header is
/// inline here — the standalone `AisleSectionHeader` DesignSystem primitive
/// lands with T-680c.
public struct ShoppingListView: View {

    @State private var viewModel: ShoppingListViewModel

    /// DUT-487 / T-906 — the recipe picker is now owned here (was
    /// ``SavedView``'s builder-sheet-first path). Presented from the empty
    /// state's "Build List" button and the populated "Add recipes" `+`; on
    /// confirm the picked recipes append via ``ShoppingListViewModel/add(recipes:)``
    /// so the same view fills / grows in place instead of pushing a new screen.
    @State private var isPickingRecipes = false

    /// The saved recipes the picker chooses from. Empty when the list opens
    /// standalone (e.g. the `dod://shopping-list` deep link); ``SavedView``
    /// keeps this fed so the Saved-tab entry can pick straight away.
    private let recipes: [Recipe]

    /// DUT-487 — hydrate a picked recipe's `ingredients` before building rows.
    /// A saved recipe returned by `RecipeStore.savedRecipes()` often has EMPTY
    /// `ingredients` until its detail has been fetched, so building straight
    /// from the picker produced ZERO rows (the list stayed empty). ``SavedView``
    /// passes `viewModel.recipeWithIngredients`, which fetches + parses + caches
    /// the detail on demand. Defaults to identity so previews / tests / the
    /// deep-link-without-deps path still compile (they just skip hydration).
    private let hydrate: @Sendable (Recipe) async -> Recipe

    /// DUT-487 — true while the confirm handler hydrates the picked recipes (a
    /// network fetch per never-opened recipe), so a subtle progress overlay
    /// covers the list and interaction is disabled until the rows are built.
    @State private var isBuilding = false

    /// DUT-488 — gates the "Clear list" confirmation dialog. With the list now
    /// persisted, a saved list needs a way to be emptied; clearing is
    /// destructive (drops every row + all checked / already-have state) so it
    /// confirms first.
    @State private var isConfirmingClear = false

    /// DUT-693 — a transient "couldn't load ingredients" snackbar. `hydrate` is
    /// non-throwing and returns recipes with EMPTY `ingredients` when a detail
    /// fetch fails (offline, or a never-opened recipe), so ``build(from:)`` can
    /// silently append zero rows and drop the cook back on the empty state.
    /// Surfacing this toast tells them why nothing appeared and what to do.
    @State private var buildFailureMessage: String?

    /// DUT — gate the new empty↔list crossfade so it's skipped under Reduce
    /// Motion (the mutation still applies instantly, just without the animation).
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        viewModel: ShoppingListViewModel,
        recipes: [Recipe] = [],
        hydrate: @escaping @Sendable (Recipe) async -> Recipe = { $0 }
    ) {
        _viewModel = State(initialValue: viewModel)
        self.recipes = recipes
        self.hydrate = hydrate
    }

    public var body: some View {
        content
            // DUT-3155 — pinned under the list and the empty state alike.
            .safeAreaInset(edge: .bottom, spacing: 0) {
                ShoppingListAddItemField { text in
                    withAnimation(reduceMotion ? nil : .default) { viewModel.addItem(text: text) }
                }
            }
            .background(DODColor.surface)
            .navigationTitle("Shopping List")
            .toolbar { shareToolbar }
            .toolbar { addToolbar }
            .toolbar { clearToolbar }
            .sheet(isPresented: $isPickingRecipes) {
                ShoppingListBuilderSheet(recipes: recipes) { selected in
                    build(from: selected)
                }
            }
            // v2 on-device AI — substitution sheet (in `+SubstitutionSheet.swift`
            // to keep this body's type-check + file length in check).
            .shoppingSubstitutionSheet(isPresented: substitutionSheetBinding, viewModel: viewModel)
            // DUT-488 — confirm before wiping a persisted list. Destructive
            // role tints the button red; the list clears + persists empty on
            // confirm (survives close/reopen).
            .confirmationDialog(
                "Clear This Shopping List?",
                isPresented: $isConfirmingClear,
                titleVisibility: .visible
            ) {
                Button("Clear List", role: .destructive) {
                    // DUT — crossfade the list→EmptyState swap instead of a hard
                    // cut (skipped under Reduce Motion).
                    withAnimation(reduceMotion ? nil : .default) {
                        viewModel.clearAll()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This removes every item. You can build a new list from your saved recipes.")
            }
            // DUT-534 — re-read the persisted list on every appear so an
            // EXTERNAL append (an "Add to Shopping List" from Recipe Detail or a
            // Feed/Search card, which writes straight to `ShoppingListStore`)
            // surfaces here, and the in-memory state matches the store BEFORE any
            // in-list mutation persists — otherwise the next toggle/clear would
            // persist a stale snapshot and clobber the external append.
            .onAppear { viewModel.reloadFromStore() }
            // DUT-487 — while hydrating the picked recipes, dim + disable the
            // list and float a spinner so the user sees the list is building
            // (a never-opened recipe needs a detail fetch to get its ingredients).
            .disabled(isBuilding)
            .overlay {
                if isBuilding {
                    buildingOverlay
                }
            }
            // DUT-693 — the offline / never-opened "couldn't load ingredients"
            // toast. Reuses the shared `Snackbar`; a `.task` auto-dismisses it
            // (mirrors Feed / Recipe Detail's snackbar hosts).
            .overlay(alignment: .bottom) {
                if let message = buildFailureMessage {
                    Snackbar(message: message)
                        .id(message)
                        .padding(.bottom, DODSpacing.md)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .task {
                            try? await Task.sleep(nanoseconds: 4_000_000_000)
                            buildFailureMessage = nil
                        }
                }
            }
            // DUT-698 — drive the toast's transition (present + auto-dismiss);
            // without this the `.move`/`.opacity` transition has no animation in
            // scope and the toast pops in/out. Mirrors `DeepLinkErrorSnackbar`.
            .animation(.easeInOut, value: buildFailureMessage)
            // DUT — a single body-level "something left the list" haptic. The
            // swipe "I already have this" removes the row from the model, so its
            // OWN view is gone before any feedback could fire — the count-keyed
            // trigger here is what catches it. Closure form fires `.impact` only
            // when the still-need count DROPS (swipe removal, the last item
            // leaving, or Clear List), never on an append. Reads `visibleItems`
            // (not `checkedIDs`), so it adds no dependency the body didn't already
            // have — a toggle still doesn't re-run this body.
            .sensoryFeedback(trigger: viewModel.visibleItems.count) { old, new in
                new < old ? .impact : nil
            }
    }

    /// v2 on-device AI — sheet presented whenever substitution state != `.idle`.
    private var substitutionSheetBinding: Binding<Bool> {
        Binding(
            get: { viewModel.substitution != .idle },
            set: { if !$0 { viewModel.dismissSubstitution() } }
        )
    }

    /// DUT-487 — subtle progress overlay shown while ``build(from:)`` hydrates
    /// the picked recipes. Matches the app's scrim style (a translucent
    /// `DODColor.surface` veil + a centered `ProgressView`).
    private var buildingOverlay: some View {
        ZStack {
            DODColor.surface.opacity(0.6)
            ProgressView()
                .controlSize(.large)
                .tint(DODColor.accent)
        }
        .ignoresSafeArea()
        .accessibilityIdentifier("shopping-list-building")
        .accessibilityLabel("Building shopping list")
    }

    /// DUT-487 — hydrate every picked recipe's ingredients (concurrently), then
    /// append their rows. A saved recipe often arrives with empty `ingredients`
    /// (detail never fetched), so hydrating first is what makes the list
    /// actually populate. `isBuilding` gates the overlay for the fetch window.
    ///
    /// DUT — order fix: this used to collect the concurrent hydrations with a
    /// bare `for await recipe in group { out.append(recipe) }`, which yields
    /// tasks in COMPLETION order, not submission order. A cached/fast recipe
    /// racing ahead of a slow network fetch silently reordered the rows added
    /// to the list, breaking ``ShoppingListBuilderSheet/onBuild``'s documented
    /// contract ("Called with the user's selected recipes (in `recipes`
    /// order)"). ``hydrateInOrder(_:hydrate:)`` keeps the hydration concurrent
    /// but re-seats each result at its original index, so the built list's row
    /// order is deterministic and matches what the cook picked, regardless of
    /// which fetch happens to land first.
    private func build(from selected: [Recipe]) {
        isBuilding = true
        Task {
            let hydrated = await Self.hydrateInOrder(selected, hydrate: hydrate)
            // DUT — crossfade EmptyState→list when the first build populates
            // the list, mirroring the clear/last-item removal transitions
            // (skipped under Reduce Motion).
            withAnimation(reduceMotion ? nil : .default) {
                viewModel.add(recipes: hydrated)
            }
            // DUT-693 — `hydrate` never throws; a failed detail fetch (offline /
            // never-opened) comes back with empty `ingredients`, so `add` appends
            // zero rows and the list would silently stay empty. When EVERY picked
            // recipe hydrated to no ingredients, tell the cook why + how to fix it
            // rather than dumping them back on the empty state with no explanation.
            if !hydrated.isEmpty, hydrated.allSatisfy({ $0.ingredients.isEmpty }) {
                buildFailureMessage =
                    "Couldn't load ingredients. Open these recipes once while online, then try again."
            }
            isBuilding = false
        }
    }

    // `hydrateInOrder(_:hydrate:)` lives in `ShoppingListView+HydrateInOrder.swift`
    // (`file_length` cap).

    /// DUT-487 / T-906 — the populated-state "Add recipes" `+`. Opens the same
    /// picker as the empty state; confirming appends the new recipes' rows
    /// (AC-39.3). Hidden while empty (the empty state carries its own primary
    /// "Build List" button).
    @ToolbarContentBuilder
    private var addToolbar: some ToolbarContent {
        if !viewModel.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isPickingRecipes = true
                } label: {
                    Label("Add Recipes", systemImage: "plus")
                }
                .accessibilityIdentifier("shopping-list-add")
            }
        }
    }

    /// DUT-488 — the "Clear list" affordance. With the list persisted, this is
    /// how a saved list gets emptied. A destructive toolbar button that opens
    /// the ``confirmationDialog`` above, then calls
    /// ``ShoppingListViewModel/clearAll()``. Shown only on the populated list
    /// (mirrors the Share / "Add recipes" hide-while-empty posture).
    @ToolbarContentBuilder
    private var clearToolbar: some ToolbarContent {
        if !viewModel.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                Button(role: .destructive) {
                    isConfirmingClear = true
                } label: {
                    Label("Clear List", systemImage: "trash")
                }
                .accessibilityIdentifier("shopping-list-clear")
                .accessibilityLabel("Clear shopping list")
            }
        }
    }

    /// AC-39.7 / CL-85 decision 3 — "Share via iMessage". A SwiftUI `ShareLink`
    /// wrapping the plain-text payload from ``ShoppingListFormatter`` (no
    /// `MessageUI` dependency, per AC-39.7 + CL-72 — the system share sheet
    /// routes to iMessage / AirDrop / Mail / Notes / Copy). Hidden in the empty
    /// state (nothing to share, mirroring AC-39.1's hide-share posture). The
    /// shared text is the still-need subset — checked + already-have rows are
    /// excluded (CL-85's recorded deviation from CL-72's full-list snapshot).
    @ToolbarContentBuilder
    private var shareToolbar: some ToolbarContent {
        if !viewModel.isEmpty {
            ToolbarItem(placement: .primaryAction) {
                // DUT-693 — the ShareLink payload lives in a child view that
                // owns it. Building `ShoppingListFormatter.shareText(viewModel)`
                // reads checked state, so inlining it here rebuilt the payload on
                // every toggle even with the share sheet closed. In its own view
                // the read is isolated to that view's body: the button re-renders
                // on a toggle, the parent body no longer does.
                ShareShoppingListButton(viewModel: viewModel)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isEmpty {
            // DUT-487 / T-906 — empty-first: the list opens empty and offers a
            // primary "Build List" button that presents the recipe picker, so
            // building a list is the obvious next step from right here.
            EmptyState(
                systemImage: "cart",
                title: "Your Shopping List Is Empty",
                message: "Build a list from your saved recipes and we'll sort everything by store aisle.",
                action: .init(title: "Build List") {
                    isPickingRecipes = true
                }
            )
            .accessibilityIdentifier("shopping-list-build")
        } else {
            list
                .scrollContentBackground(.hidden)
                .background(DODColor.surface)
        }
    }

    /// The sectioned list. `.insetGrouped` is iOS-only; the macOS `swift test`
    /// slice falls back to the default grouped style.
    private var list: some View {
        let list = List {
            ForEach(viewModel.sections) { section in
                Section {
                    ForEach(section.items) { item in
                        // DUT-693 — the row is its own `View` (`ShoppingListRow`)
                        // that takes a plain `checked` Bool + closures. The
                        // `isChecked` read happens inside this `ForEach` content
                        // scope (not the enclosing `body`), so a check toggle
                        // no longer invalidates `ShoppingListView.body` — the
                        // aisle `sections` regroup + `visibleItems` refilter +
                        // both toolbars stop recomputing on every toggle.
                        ShoppingListRow(
                            item: item,
                            checked: viewModel.isChecked(item),
                            onToggle: { viewModel.toggleChecked(item) },
                            // DUT — crossfade when the LAST still-need row leaves
                            // and the list falls back to EmptyState, instead of a
                            // hard cut (skipped under Reduce Motion). A mid-list
                            // removal just animates the row out as before.
                            onMarkAlreadyHave: {
                                withAnimation(reduceMotion ? nil : .default) {
                                    viewModel.markAlreadyHave(item)
                                }
                            },
                            // v2 on-device AI — offer "Substitute" only when a
                            // usable model is present (no dead affordance). Opens
                            // the reason picker; generation runs from the sheet.
                            showSubstitute: viewModel.isSubstitutionAvailable,
                            onSubstitute: { viewModel.beginSubstitution(for: item) }
                        )
                    }
                } header: {
                    AisleHeader(aisle: section.aisle)
                }
            }
        }
        #if os(iOS)
        return list.listStyle(.insetGrouped)
        #else
        return list
        #endif
    }

    /// DUT-231 — VoiceOver label for the leading check-off toggle (and its
    /// mirrored custom action). Reflects the row's CURRENT checked state and
    /// names the toggle's real behavior (check-off / strikethrough), leaving
    /// "already have" exclusively to the trailing swipe (`markAlreadyHave`).
    /// `internal` so it is unit-tested directly for both states.
    static func checkOffLabel(checked: Bool) -> String {
        checked ? "Uncheck" : "Check off"
    }
}

// MARK: - Share button (DUT-693 — isolates the ShareLink payload read)

/// AC-39.7 / CL-85 decision 3 — "Share via iMessage". A SwiftUI `ShareLink`
/// wrapping the plain-text payload from ``ShoppingListFormatter`` (no `MessageUI`
/// dependency, per AC-39.7 / CL-72 — the system share sheet routes to iMessage /
/// AirDrop / Mail / Notes / Copy). The shared text is the still-need subset —
/// checked + already-have rows are excluded (CL-85's recorded deviation from
/// CL-72's full-list snapshot).
///
/// DUT-693 — this lives in its own view so the `shareText(viewModel)` build (it
/// reads checked state) is scoped to THIS body, not ``ShoppingListView``'s. The
/// old inline placement rebuilt the payload on every check toggle even with the
/// share sheet closed.
private struct ShareShoppingListButton: View {
    let viewModel: ShoppingListViewModel

    var body: some View {
        ShareLink(item: ShoppingListFormatter.shareText(viewModel)) {
            Label("Share via iMessage", systemImage: "square.and.arrow.up")
        }
        .accessibilityIdentifier("shopping-list-share")
        .accessibilityLabel("Share shopping list")
    }
}

#Preview("Shopping list — mock data") {
    NavigationStack {
        ShoppingListView(viewModel: .mock)
    }
}

#Preview("Shopping list — empty") {
    NavigationStack {
        // `store: nil` so the preview shows the empty state regardless of any
        // list persisted on the dev machine's App Group (DUT-488).
        ShoppingListView(viewModel: ShoppingListViewModel(store: nil))
    }
}
