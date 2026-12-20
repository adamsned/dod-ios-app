import DODDomain
import Foundation

@testable import DODFeatureSearch

/// In-process double for `SearchDependencies` used by the view-model suite.
/// Tests poke `results`, `localIngredientIDs`, `categoryMap` etc. to set up
/// fixtures; the VM then runs against the fake exactly as it would against
/// `LiveSearchDependencies`.
final class FakeSearchDependencies: SearchDependencies, @unchecked Sendable {
    var results: [String: [RecipeListItem]] = [:]
    var online = true
    var searches: [String] = []
    var searchHashes: [String] = []
    var localIngredientIDs: [String: [Int]] = [:]
    var cachedItemsByID: [Int: RecipeListItem] = [:]
    var categoryMap: [Int: [Int]] = [:]
    var totalSecondsMap: [Int: Int] = [:]
    /// CL-106 (T-637): network-side cook-time map keyed by id. Returned
    /// by `fetchTotalSeconds(forRecipeIDs:)` to simulate the hydration
    /// path; tests assert that the cook-time filter narrows correctly
    /// after the values land.
    var networkTotalSecondsMap: [Int: Int] = [:]
    var networkTotalSecondsCalls: [[Int]] = []
    /// CL-106 (T-637): the "Latest Recipes" Try-pill fetch.
    var latestRecipes: [RecipeListItem] = []
    var latestRecipesCalls: [Int] = []
    /// CL-121 (T-643): the category-match path's `?categories=` fetch
    /// per matched category. Tests pre-seed `categoryFetchResults[id]`
    /// with the canned response for each category id the matcher will
    /// surface; the viewmodel reads the union-deduped result. Set
    /// `categoryFetchShouldThrow = true` to simulate the Path B failure
    /// branch (caller should still render Path A results — the graceful
    /// degradation contract CL-121 locks).
    var categoryFetchResults: [Int: [RecipeListItem]] = [:]
    var categoryFetchCalls: [(categoryID: Int, limit: Int)] = []
    var categoryFetchShouldThrow = false
    var recentlyViewedSet: Set<Int> = []
    var categories: [DODDomain.Category] = []
    /// CL-127 (T-649): pre-seed the "did you mean?" engine's source
    /// pool. Defaults to empty so tests that don't exercise the
    /// suggestion path implicitly land at `didYouMean == nil`.
    var cachedTitlesArray: [String] = []

    /// DUT-622 — set to `true` to make the primary REST `search(query:)` throw,
    /// simulating an online request FAILURE (vs a genuine zero-result response).
    /// Drives the retryable `.error` state.
    var searchShouldThrow = false

    func search(query: String) async throws -> [RecipeListItem] {
        searches.append(query)
        if searchShouldThrow {
            throw NSError(domain: "FakeSearchDependencies", code: -622)
        }
        return results[query] ?? []
    }

    /// v2 search paging — later-page fixtures keyed `query -> page -> items`.
    /// Page 1 falls back to the primary `results[query]` fixture so existing
    /// single-page tests need no changes; seed `pagedResults[query][2]` to hand
    /// the view model a second page. `searchMoreCalls` records each `(query,
    /// page)` so a test can assert paging stopped (no further fetch).
    var pagedResults: [String: [Int: [RecipeListItem]]] = [:]
    var searchMoreCalls: [(query: String, page: Int)] = []
    /// Optional gate to hold a `searchMore` fetch IN FLIGHT while a test bumps
    /// the search generation (e.g. types a new query), proving the stale page is
    /// dropped. `nil` (default) = the fetch returns immediately.
    var searchMoreGate: (@Sendable () async -> Void)?

    func searchMore(query: String, page: Int) async throws -> [RecipeListItem] {
        searchMoreCalls.append((query: query, page: page))
        if let searchMoreGate { await searchMoreGate() }
        if let page = pagedResults[query]?[page] { return page }
        return page <= 1 ? (results[query] ?? []) : []
    }

    func searchIngredients(matching query: String) async throws -> [Int] {
        let normalized = query.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        return localIngredientIDs[normalized] ?? []
    }

    /// DUT-11: mirrors the live store query — resolve the matching ingredient
    /// IDs (via the same `localIngredientIDs` fixture the VM's old two-hop
    /// path used) and project to cached list items, deduped and order-
    /// preserving. Tests seed `localIngredientIDs[term]` + `cachedItemsByID`
    /// exactly as before, so existing fixtures keep working unchanged.
    func recipesUsingIngredient(matching query: String) async throws -> [RecipeListItem] {
        let ids = try await searchIngredients(matching: query)
        var seen: Set<Int> = []
        var items: [RecipeListItem] = []
        for id in ids where !seen.contains(id) {
            seen.insert(id)
            if let item = cachedItemsByID[id] {
                items.append(item)
            }
        }
        return items
    }

    func cachedListItems(forIDs ids: [Int]) async throws -> [RecipeListItem] {
        ids.compactMap { cachedItemsByID[$0] }
    }

    func cache(listItems: [RecipeListItem]) async throws {}

    /// DUT-314: count the filter-support fetches so the perf-gate test can
    /// assert they are skipped on a default (no-filter) search.
    var categoryIDsCalls: [[Int]] = []
    var totalSecondsCalls: [[Int]] = []
    var recentlyViewedCallCount = 0

    func categoryIDs(forRecipeIDs ids: [Int]) async throws -> [Int: [Int]] {
        categoryIDsCalls.append(ids)
        var result: [Int: [Int]] = [:]
        for id in ids {
            if let categoryIDs = categoryMap[id] {
                result[id] = categoryIDs
            }
        }
        return result
    }

    /// Concurrency-hunt seam: a test can hold the DUT-314 lazy filter-support
    /// hydration's `totalSeconds(forRecipeIDs:)` cache read IN FLIGHT while a
    /// sibling cook-time hydration Task (`fetchTotalSeconds`, no gate) lands
    /// and merges its own entries into `lastTotalSecondsByRecipe` first —
    /// proving whether the DUT-314 completion's write clobbers that merge.
    /// `nil` (default) = the call returns immediately.
    var totalSecondsGate: (@Sendable () async -> Void)?

    func totalSeconds(forRecipeIDs ids: [Int]) async throws -> [Int: Int] {
        totalSecondsCalls.append(ids)
        if let totalSecondsGate {
            await totalSecondsGate()
        }
        var result: [Int: Int] = [:]
        for id in ids {
            if let seconds = totalSecondsMap[id] {
                result[id] = seconds
            }
        }
        return result
    }

    /// CL-106 (T-637): simulates the cook-time hydration network path.
    /// Tests pre-seed `networkTotalSecondsMap` for ids the cache lacks;
    /// the viewmodel's `kickOffCookTimeHydrationIfNeeded(...)` then
    /// updates `lastTotalSecondsByRecipe` and reapplies the filter.
    func fetchTotalSeconds(forRecipeIDs ids: [Int]) async -> [Int: Int] {
        networkTotalSecondsCalls.append(ids)
        var result: [Int: Int] = [:]
        for id in ids {
            if let seconds = networkTotalSecondsMap[id] {
                result[id] = seconds
            }
        }
        return result
    }

    /// CL-106 (T-637): simulates the "Latest Recipes" pill fetch path.
    /// Tests pre-seed `latestRecipes` with the canned response.
    func fetchLatestRecipes(limit: Int) async throws -> [RecipeListItem] {
        latestRecipesCalls.append(limit)
        return Array(latestRecipes.prefix(limit))
    }

    /// CL-121 (T-643): simulates the category-match path's `?categories=`
    /// fetch. Tests pre-seed `categoryFetchResults[id]` for each category
    /// id that the matcher will surface; the viewmodel reads them in match
    /// order and unions with Path A. Set `categoryFetchShouldThrow = true`
    /// to exercise the graceful-degradation branch (Path B failure must
    /// not block Path A — locked by `SearchViewModelT643Tests`).
    func fetchPosts(categoryID: Int, limit: Int) async throws -> [RecipeListItem] {
        categoryFetchCalls.append((categoryID: categoryID, limit: limit))
        if categoryFetchShouldThrow {
            throw NSError(domain: "FakeSearchDependencies", code: -643)
        }
        return Array((categoryFetchResults[categoryID] ?? []).prefix(limit))
    }

    func recentlyViewedRecipeIDs() async throws -> Set<Int> {
        recentlyViewedCallCount += 1
        return recentlyViewedSet
    }

    /// DUT-568 — an optional gate so a test can hold the "did you mean?"
    /// cached-titles fetch IN FLIGHT while it bumps the search generation,
    /// proving an older `computeDidYouMean` continuation re-checks the
    /// generation and does NOT clobber a newer search's banner. `nil`
    /// (default) = the fetch returns immediately; set to an async closure to
    /// suspend inside `cachedRecipeTitles()` before the fixture is returned.
    var cachedTitlesGate: (@Sendable () async -> Void)?

    /// DUT-574 — count the cached-titles fetches so a perf test can assert the
    /// "did you mean?" rescue path stays off the critical path (only consulted
    /// when the result set settles sparse).
    var cachedTitlesCallCount = 0

    /// CL-127 (T-649): returns the pre-seeded cached-titles fixture.
    func cachedRecipeTitles() async throws -> [String] {
        cachedTitlesCallCount += 1
        if let cachedTitlesGate { await cachedTitlesGate() }
        return cachedTitlesArray
    }

    func allCategories() async throws -> [DODDomain.Category] { categories }

    func sendSearchTelemetry(queryHash: String) async {
        searchHashes.append(queryHash)
    }

    /// H1 — an optional gate so a test can hold the FIRST `isOnline()` call in
    /// flight (simulating a slow connectivity check for an earlier, now-
    /// superseded search) while a second, faster search runs to completion.
    /// `nil` (default) = every call resolves immediately.
    var isOnlineGate: (@Sendable () async -> Void)?
    var isOnlineCallCount = 0

    func isOnline() async -> Bool {
        isOnlineCallCount += 1
        if isOnlineCallCount == 1, let isOnlineGate {
            await isOnlineGate()
        }
        return online
    }

    /// T-765 / CL-162 — the saved-id set the card long-press menu reconciles on
    /// appear/refresh. Tests seed this to prove the save haptic (keyed to
    /// `saveToggleCount`) does NOT fire on reconciliation of a populated set.
    var savedIDs: Set<Int> = []
    func savedRecipeIDs() async throws -> Set<Int> { savedIDs }

    // DUT-1027 — semantic search candidate pool.
    var recentCachedItems: [RecipeListItem] = []
    var recentCachedShouldThrow = false
    var recentCachedLimits: [Int] = []

    func recentCachedListItems(limit: Int) async throws -> [RecipeListItem] {
        recentCachedLimits.append(limit)
        if recentCachedShouldThrow {
            throw NSError(domain: "FakeSearchDependencies", code: -1027)
        }
        return Array(recentCachedItems.prefix(limit))
    }

    // DUT-1027 — `semanticRankResult` is what `semanticRank` returns (nil = unavailable).
    var semanticRankResult: [RecipeListItem]?
    var semanticRankCalls: [String] = []

    func semanticRank(query: String, candidates: [RecipeListItem]) async -> [RecipeListItem]? {
        semanticRankCalls.append(query)
        return semanticRankResult
    }

    // DUT-534 Part 2 — the Shopping List append seam. `shoppingListResult`
    // stubs what the appender returns; `appendedRecipes` records the (minimal,
    // list-item-derived) recipes the view model handed over.
    var shoppingListResult: AddToShoppingListResult = .couldntLoad
    var appendedRecipes: [Recipe] = []
    /// DUT-541 — an optional gate so a test can hold an append IN FLIGHT while it
    /// launches a second concurrent add of the same id, proving the view model's
    /// in-flight guard drops the duplicate. `nil` (default) = append returns
    /// immediately; set to an async closure to suspend inside `addToShoppingList`
    /// after the recipe has been recorded.
    var appendGate: (@Sendable () async -> Void)?
    func addToShoppingList(_ recipe: Recipe) async -> AddToShoppingListResult {
        appendedRecipes.append(recipe)
        if let appendGate { await appendGate() }
        return shoppingListResult
    }

    // v2 Search overhaul (1/3) — the "Surprise Me" full-catalog random fetch.
    // `randomRecipe` stubs the returned pick; `randomShouldThrow` simulates the
    // offline / server-error branch so `surpriseMe` falls back to the in-memory
    // `RandomRecipePicker` sample. `randomRecipeCallCount` lets a re-entrancy
    // test assert an in-flight second tap was dropped.
    var randomRecipe: RecipeListItem?
    var randomShouldThrow = false
    var randomRecipeCallCount = 0
    /// Optional gate so a test can hold a random fetch IN FLIGHT while it
    /// launches a second concurrent `surpriseMe`, proving the `isSurpriseMeLoading`
    /// guard drops the duplicate. `nil` (default) = the fetch returns immediately.
    var randomGate: (@Sendable () async -> Void)?
    func fetchRandomRecipe() async throws -> RecipeListItem {
        randomRecipeCallCount += 1
        if let randomGate { await randomGate() }
        guard !randomShouldThrow, let randomRecipe else {
            throw NSError(domain: "FakeSearchDependencies", code: -1062)
        }
        return randomRecipe
    }
}
