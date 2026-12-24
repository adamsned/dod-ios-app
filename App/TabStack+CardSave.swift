import DODAnalytics
import DODDomain
import DODFeatureRecipeDetail
import DODPersistence
import DODSupport
import SwiftUI

// The shared card long-press save path + the Recipe → RecipeListItem projection,
// extracted from `TabStack.swift` so that file stays under the SwiftLint
// `file_length` cap.
extension TabStack {

    /// DUT-693 (PR7) — copy for the transient toast shown when a long-press card
    /// save fails to persist (`saveFromCard` returned `false`). Mirrors the
    /// DUT-549 deep-link failure snackbar: plain and non-blaming. No em dashes.
    static let saveFailedMessage = "Couldn't save that recipe. Please try again."

    /// US-34 / AC-34.2 / AC-34.3 — execute the same save side-effect as
    /// the recipe-detail nav-bar bookmark tap (AC-4.7 / AC-5.1), invoked
    /// from a `RecipeCard`'s long-press context menu. Caches the listItem
    /// first so freshly-fetched REST hits (Search/Categories) have a row
    /// to mutate, then toggles `isSaved`, then republishes the
    /// saved-recipes widget snapshot so the home-screen widget timeline
    /// refreshes the same frame the user expects.
    ///
    /// DUT-629 — returns `true` iff the store write succeeded. The card views
    /// flip their optimistic `savedRecipeIDs` membership BEFORE calling `onSave`;
    /// on a `false` return they re-invert it so a failed write doesn't strand the
    /// menu label (and the widget snapshot) showing a save that never persisted.
    ///
    /// DUT-1322 — mirrors the telemetry parity of the detail-screen bookmark
    /// tap (`RecipeDetailViewModel.toggleSaved()`): the card long-press save
    /// path previously performed the same store write with zero analytics,
    /// so every Feed/Search/Saved/Category card save or unsave was invisible
    /// downstream. `recipeSaved`/`recipeUnsaved` are already allowlisted
    /// tracked events (specs/constitution.md), so this reuses them rather
    /// than adding a new case. `sendTelemetry` defaults to the production
    /// singleton so all existing call sites are unaffected; it exists purely
    /// as a test seam so unit tests never mutate the process-wide
    /// `Telemetry.shared` singleton.
    @discardableResult
    static func saveFromCard(
        item: RecipeListItem,
        store: RecipeStore,
        publisher: SavedRecipesWidgetPublisher,
        sendTelemetry: @Sendable (AnalyticsEvent) -> Void = { Telemetry.shared.send($0) }
    ) async -> Bool {
        let nowSaved: Bool
        do {
            try await store.cache(listItem: item)
            nowSaved = try await store.toggleSaved(id: item.id)
        } catch {
            DODLog.persistence.error("save-from-card failed: \(String(describing: error))")
            return false
        }
        sendTelemetry(
            nowSaved ? .recipeSaved(recipeID: item.id) : .recipeUnsaved(recipeID: item.id)
        )
        // T-770 / CL-167 (DUT-76) — `publisher` is built by
        // `AppDependencies.savedWidgetPublisher()` with the hero-image
        // prefetcher, so saving from a card (where the recipe's hero bytes are
        // usually not cached yet) still bridges the photo into the widget.
        await publisher.publish()
        return true
    }

    /// DUT — build the ``RecipeRoute`` a Feed card tap pushes. `cookModeArmed` is
    /// the "we came here to cook" flag the Cooking Tools hub's Cook Mode
    /// "Find a Recipe" sets before routing to the Feed: when armed, the route
    /// carries `autoStartCookMode: true` so the recipe opens ALREADY in Cook Mode
    /// (the same effect as the StartCookMode deep link, honored downstream by
    /// `RecipeDetailView`); a normal Feed tap leaves it `false`. Pure, so the
    /// "hub Cook Mode pick auto-starts, plain pick doesn't" invariant is
    /// unit-testable without a SwiftUI host.
    static func recipeRoute(for item: RecipeListItem, cookModeArmed: Bool) -> RecipeRoute {
        .recipe(item: item, autoStartCookMode: cookModeArmed)
    }

    /// The route for a tap in the FEED: a `.recipeSeries` carrying the feed's
    /// ordered `items` so the detail screen can swipe left/right through them
    /// (magazine-style). Degrades to a plain `.recipe` when there's nothing to
    /// page through — a single-item context (Surprise Me hands `[item]`) or an
    /// item somehow absent from the list. Pure, so the "list → series, single →
    /// recipe" rule is unit-testable without a SwiftUI host.
    static func feedRecipeRoute(
        for item: RecipeListItem,
        in items: [RecipeListItem],
        cookModeArmed: Bool
    ) -> RecipeRoute {
        guard items.count > 1, items.contains(where: { $0.id == item.id }) else {
            return .recipe(item: item, autoStartCookMode: cookModeArmed)
        }
        return .recipeSeries(items: items, startID: item.id, autoStartCookMode: cookModeArmed)
    }

    /// iPad (regular width) shows the Search sheet as a small centered card, so a
    /// recipe picked there (a result, Surprise Me, or a recipe inside a browsed
    /// category) must leave the sheet and open full page in the tab's own stack.
    /// Categories stay in the sheet; compact width (iPhone, narrow iPad
    /// multitasking) keeps everything in the sheet, which is full screen there.
    static func searchRouteOpensFullPage(_ route: RecipeRoute, isRegularWidth: Bool) -> Bool {
        guard isRegularWidth else { return false }
        if case .category = route { return false }
        return true
    }

    /// Every push made from inside the Search sheet goes through here.
    func pushFromSearch(_ route: RecipeRoute) {
        if Self.searchRouteOpensFullPage(route, isRegularWidth: horizontalSizeClass == .regular) {
            showSearch = false
            path.append(route)
        } else {
            searchPath.append(route)
        }
    }

    static func listItem(from recipe: Recipe) -> RecipeListItem {
        RecipeListItem(
            id: recipe.id,
            title: recipe.title,
            excerpt: recipe.excerpt,
            heroImage: recipe.heroImage,
            publishedAt: recipe.publishedAt,
            totalTimeDisplay: nil,
            canonicalURL: recipe.canonicalURL
        )
    }
}
