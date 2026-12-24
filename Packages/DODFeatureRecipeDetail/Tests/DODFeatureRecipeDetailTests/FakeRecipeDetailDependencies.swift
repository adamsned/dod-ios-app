import DODAnalytics
import DODDomain
import DODFeatureProfile
import DODNetworking
import DODPersistence
import Foundation

@testable import DODFeatureRecipeDetail

/// In-memory ``RecipeDetailDependencies`` for the recipe-detail unit tests.
/// Extracted from the original `RecipeDetailViewModelTests.swift` so that
/// (a) the test file stays under the 400-line lint ceiling, and (b) the
/// new regression suites (`RecipeDetailRatingsRenderingTests`,
/// `RecipeDetailRatingsViewSnapshotTests`, etc.) can share the same fake
/// without duplicating its surface.
///
/// The fake is `@unchecked Sendable` because the tests drive it
/// single-threaded from `@MainActor` and the inner mutable state never
/// crosses an actor boundary on its own. Concurrent test usage would
/// require real locking — out of scope for this regression bundle.
final class FakeRecipeDetailDependencies: RecipeDetailDependencies, @unchecked Sendable {
    var cachedRecipes: [Int: Recipe] = [:]
    var failsCollectionWrites = false
    var parsedRecipe: Recipe?
    var related: [RecipeListItem] = []
    var fetchShouldFail = false
    var savedIDs: Set<Int> = []
    var online = true
    var markedFailedIDs: [Int] = []
    var telemetryEvents: [AnalyticsEvent] = []
    var fetchCount = 0
    /// T-732 / CL-129: lets blurb-extraction tests drive
    /// ``ArticleBodyExtractor/extractRecipeBlurb(html:)`` through the
    /// real production path. Default is the legacy `"<html></html>"`
    /// shape that pre-T-732 tests relied on (empty extract → empty
    /// `blurbBlocks` → backward-compatible).
    var htmlToReturn: String = "<html></html>"
    /// US-35 spy state: recipe IDs the test has flagged as downloaded
    /// (mirrors `CachedRecipe.downloadedAt != nil`). Production routes
    /// through `RecipeStore.markDownloaded(id:)`.
    var downloadedIDs: Set<Int> = []
    /// Per-recipe download-call counter so AC-35.4's "no second image
    /// fetch on re-tap" idempotency contract can be locked.
    var downloadCallCount: [Int: Int] = [:]
    /// Throws before flipping state — covers the failure branch (no `ImageLoader` rig-up needed).
    var downloadShouldFail = false
    var toggleSavedShouldFail = false

    /// DUT-985 — canned journal total returned by `loadTotalCookCount()`.
    /// Defaults to `1` (matches the protocol default) so existing tests never
    /// see the first-cook pep talk.
    var totalCookCount = 1

    func loadTotalCookCount() async -> Int { totalCookCount }

    /// DUT-986 — canned rank-ladder cook count returned by `loadRankLadderCookCount()`.
    var rankLadderCount = 0

    func loadRankLadderCookCount() async -> Int { rankLadderCount }

    // MARK: - Article-classification test surface (US-37 / CL-63 / T-640)

    /// Canned article body returned by `extractArticleBody(html:)`. Empty by
    /// default — tests that exercise the article-classification branch set
    /// this to a non-empty string to drive the view model into `.article`
    /// state; tests that want the terminal `.unavailable` fallback leave
    /// it empty (the legacy behavior).
    var articleBodyToExtract: String = ""

    /// DUT-544: canned recipe-SUBJECT signal returned by
    /// `hasRecipeJSONLD(html:)`. Decoupled from `htmlToReturn` because the
    /// fake's HTML is synthetic — tests set this to model a genuine recipe
    /// page (`true`, a `@type: Recipe` node present) vs. a round-up ARTICLE
    /// that merely embeds a WPRM card (`false`, Article/ItemList JSON-LD).
    /// Defaults to `true` so a successfully-parsed `parsedRecipe` (which in
    /// production implies a Recipe node existed) keeps the recipe path.
    var hasRecipeJSONLDResult = true

    /// DUT-577 — spies recording whether the pure classify/parse scanners ran OFF
    /// the main thread (via `Task.detached`). `false` = ran on main (regression).
    var parseJSONLDRanOffMainThread: Bool?
    var hasRecipeJSONLDRanOffMainThread: Bool?

    // MARK: - Comments + ratings test surface

    /// Pre-loaded rating summary returned from the network. Defaults to a
    /// zero-rating so tests that don't care about the summary keep
    /// passing the way they did before Wave-2.
    var fetchedRatingSummary: RecipeRating?
    /// Pre-loaded cached rating used by `cachedRatingSummary`. Distinct
    /// from `fetchedRatingSummary` so tests can model "cache hit, network
    /// stale" and "cache miss" independently.
    var cachedRatingByRecipe: [Int: RecipeRating] = [:]
    var cachedCommentsByPost: [Int: [RecipeComment]] = [:]
    var fetchedComments: [RecipeComment] = []
    var fetchedCommentsTotalPages: Int = 1
    var fetchedCommentsTotalCount: Int = 0
    var commentsFetchShouldFail = false
    var postedRatingResult: RecipeRating?
    var postRatingShouldFail = false
    var postedCommentResult: RecipeComment?
    var postCommentShouldFail = false
    /// US-44 / CL-139 / DUT-36 Phase d — spy capture of the (name, email)
    /// pair the comment-submit path handed to ``postComment(...)``. Lets
    /// the L1 tests assert the WP REST payload's `author_name` +
    /// `author_email` are sourced from the profile, not from a retired
    /// on-form field.
    var lastPostCommentNameEmail: (name: String, email: String)?
    /// US-44 / CL-139 — same spy for ``postRating(...)`` so the rating-
    /// only path is covered too.
    var lastPostRatingNameEmail: (name: String, email: String)?
    /// When non-nil, `postComment` throws this specific error (takes
    /// precedence over `postCommentShouldFail`). Lets DUT-7 tests inject a
    /// typed `WPClientError` (e.g. `.httpStatusWithBody`) to assert the
    /// view-model surfaces the right category-specific snackbar.
    var postCommentError: Error?
    var guestIdentity: (name: String, email: String)?
    var saveGuestIdentityShouldFail = false

    /// US-44 / CL-138 / DUT-36 Phase c — canned profile returned by
    /// ``loadUserProfile()``. `nil` (the default) keeps the
    /// pre-Phase-c tests honest — the Ratings & Reviews gate fires
    /// because no profile is set up. Tests that exercise the
    /// "ungated" branch set this to a populated ``UserProfile``.
    var profileToLoad: UserProfile?
    /// Spy counter so the view-model tests can prove
    /// ``RecipeDetailViewModel/refreshProfile()`` actually routed
    /// through the dependency surface (initial load + sheet dismiss).
    var loadUserProfileCallCount = 0

    // Spy state for tests that care about call order / persistence.
    var cachedRatingWrites: [RecipeRating] = []
    var cachedCommentWrites: [(comments: [RecipeComment], postID: Int)] = []
    var savedGuestIdentities: [(name: String, email: String)] = []

    // Spy counters (rendering regression suite): prove `loadRatingsAndComments()`
    // routed through the dependency surface, even on a cached-recipe fetch skip.
    var fetchRatingSummaryCallCount = 0
    var cachedCommentsCallCount = 0
    var fetchCommentsCallCount = 0

    /// When non-nil, `fetchRatingSummary` awaits this continuation before
    /// returning. Lets a test prove that a hung ratings fetch never
    /// stalls the recipe-detail load state itself.
    var fetchRatingSummaryGate: (@Sendable () async -> Void)?
    var fetchHTMLGate: (@Sendable () async -> Void)?  // DUT-1326 — mirrors the gate above.

    func cachedRecipe(id: Int) async throws -> Recipe? { cachedRecipes[id] }

    func fetchHTML(for url: URL) async throws -> String {
        fetchCount += 1
        if let gate = fetchHTMLGate { await gate() }
        if fetchShouldFail { throw URLError(.notConnectedToInternet) }
        return htmlToReturn
    }

    func parseJSONLD(html: String, merging: RecipeListItem, canonicalURL: URL) throws -> Recipe {
        // DUT-577 — record the executor the scan ran on (off-main iff offloaded).
        parseJSONLDRanOffMainThread = !Thread.isMainThread
        if fetchShouldFail { throw URLError(.cannotParseResponse) }
        guard let parsed = parsedRecipe else { throw URLError(.badServerResponse) }
        return parsed
    }

    /// US-37 / CL-63 / T-640: return the canned `articleBodyToExtract`
    /// regardless of `html`. The view model only inspects the return value's
    /// emptiness to decide between `.article` and `.unavailable`.
    func extractArticleBody(html: String) -> String {
        articleBodyToExtract
    }

    /// DUT-544: return the canned recipe-subject signal, independent of `html`.
    func hasRecipeJSONLD(html: String) -> Bool {
        // DUT-577 — record the executor the scan ran on (off-main iff offloaded).
        hasRecipeJSONLDRanOffMainThread = !Thread.isMainThread
        return hasRecipeJSONLDResult
    }

    func relatedRecipes(forCategoryID: Int) async throws -> [RecipeListItem] { related }

    func mergeDetail(_ recipe: Recipe) async throws {
        cachedRecipes[recipe.id] = recipe
    }

    func markJSONLDFailed(id: Int) async throws { markedFailedIDs.append(id) }

    func isSaved(id: Int) async throws -> Bool { savedIDs.contains(id) }

    func toggleSaved(id: Int) async throws -> Bool {
        if toggleSavedShouldFail { throw URLError(.cannotWriteToFile) }
        if savedIDs.contains(id) {
            savedIDs.remove(id)
            return false
        } else {
            savedIDs.insert(id)
            return true
        }
    }

    func isOnline() async -> Bool { online }
    func sendTelemetry(_ event: AnalyticsEvent) async { telemetryEvents.append(event) }

    func isDownloaded(id: Int) async throws -> Bool {
        downloadedIDs.contains(id)
    }

    func downloadForOffline(recipe: Recipe) async throws -> DownloadOutcome {
        if downloadShouldFail { throw URLError(.notConnectedToInternet) }
        downloadCallCount[recipe.id, default: 0] += 1
        // T-761 / CL-158 (DUT-67) — downloading also SAVES (idempotent on
        // the save side). Mirrors `LiveRecipeDetailDependencies`.
        savedIDs.insert(recipe.id)
        // Only a real prior download counts as already-downloaded now; a
        // merely-*saved* recipe downloads fresh (save/download decoupled).
        if downloadedIDs.contains(recipe.id) {
            return .alreadyDownloaded
        }
        downloadedIDs.insert(recipe.id)
        return .firstTime
    }

    func removeDownload(id: Int) async throws {
        downloadedIDs.remove(id)
    }

    func fetchRatingSummary(recipeID: Int) async -> RecipeRating {
        fetchRatingSummaryCallCount += 1
        if let gate = fetchRatingSummaryGate {
            await gate()
        }
        return fetchedRatingSummary
            ?? RecipeRating(recipeID: recipeID, average: 0, count: 0, userRating: nil)
    }

    func cachedRatingSummary(recipeID: Int) async -> RecipeRating? {
        cachedRatingByRecipe[recipeID]
    }

    func cacheRatingSummary(_ summary: RecipeRating) async {
        cachedRatingWrites.append(summary)
        cachedRatingByRecipe[summary.recipeID] = summary
    }

    func postRating(
        recipeID: Int,
        stars: Int,
        name: String,
        email: String
    ) async throws -> RecipeRating {
        lastPostRatingNameEmail = (name, email)
        if postRatingShouldFail { throw URLError(.badServerResponse) }
        let result =
            postedRatingResult
            ?? RecipeRating(recipeID: recipeID, average: Double(stars), count: 1, userRating: stars)
        // Mirror production: telemetry only fires on success.
        await sendTelemetry(.recipeRated(recipeID: recipeID, stars: stars))
        return result
    }

    func fetchComments(
        postID: Int,
        page: Int
    ) async throws -> WPCommentsClient.CommentsPage {
        fetchCommentsCallCount += 1
        if commentsFetchShouldFail { throw URLError(.notConnectedToInternet) }
        return WPCommentsClient.CommentsPage(
            comments: fetchedComments,
            totalPages: fetchedCommentsTotalPages,
            totalCount: fetchedCommentsTotalCount
        )
    }

    func cachedComments(postID: Int) async -> [RecipeComment] {
        cachedCommentsCallCount += 1
        return cachedCommentsByPost[postID] ?? []
    }

    func cacheComments(_ comments: [RecipeComment], postID: Int) async {
        cachedCommentWrites.append((comments, postID))
        cachedCommentsByPost[postID] = comments
    }

    /// DUT-387 — records held-comment writes routed to the pending bucket.
    var cachedPendingCommentWrites: [(comment: RecipeComment, postID: Int)] = []

    func cachePendingComment(_ comment: RecipeComment, postID: Int) async {
        cachedPendingCommentWrites.append((comment, postID))
    }

    func postComment(
        postID: Int,
        body: String,
        name: String,
        email: String,
        rating: Int?
    ) async throws -> RecipeComment {
        lastPostCommentNameEmail = (name, email)
        if let postCommentError { throw postCommentError }
        if postCommentShouldFail { throw URLError(.badServerResponse) }
        let result =
            postedCommentResult
            ?? RecipeComment(
                id: Int.random(in: 1_000_000...9_999_999),
                postID: postID,
                authorName: name,
                avatarURL: nil,
                dateGMT: .now,
                body: body,
                ratingValue: rating,
                status: .approved
            )
        await sendTelemetry(
            .recipeCommentSubmitted(
                recipeID: postID,
                awaitingApproval: result.status != .approved
            )
        )
        return result
    }

    func loadGuestIdentity() async -> (name: String, email: String)? {
        guestIdentity
    }

    func saveGuestIdentity(name: String, email: String) async throws {
        if saveGuestIdentityShouldFail {
            throw URLError(.cannotWriteToFile)
        }
        savedGuestIdentities.append((name, email))
        guestIdentity = (name, email)
    }

    func loadUserProfile() async -> UserProfile? {
        loadUserProfileCallCount += 1
        return profileToLoad
    }

    // MARK: - Add to Shopping List (DUT-534)

    /// Canned result for ``addToShoppingList(_:)``. Defaults to `.couldntLoad`
    /// (matches the protocol default) so tests that don't exercise the append
    /// keep passing; the DUT-534 test sets a `.added` result.
    var addToShoppingListResult: AddToShoppingListResult = .couldntLoad
    /// Recipes the fake was asked to append, so a test can assert the exact
    /// (already-loaded) recipe was routed through the seam.
    private(set) var addToShoppingListRecipes: [Recipe] = []

    func addToShoppingList(_ recipe: Recipe) async -> AddToShoppingListResult {
        addToShoppingListRecipes.append(recipe)
        return addToShoppingListResult
    }

    // MARK: - Handwritten annotations (DUT-3371)

    /// When true, ``saveRecipeAnnotation(_:recipeID:)`` reports a failed write.
    var failsAnnotationSave = false
    /// Recipe ids the fake was asked to save an annotation for.
    private(set) var savedAnnotationIDs: [Int] = []

    func saveRecipeAnnotation(_ record: RecipeAnnotationRecord, recipeID: Int) async -> Bool {
        savedAnnotationIDs.append(recipeID)
        return !failsAnnotationSave
    }

    // MARK: - Recipe collections (DUT-1340)

    /// In-memory collection store, seeded by the collection tests.
    var collectionsStore: [RecipeCollection] = []
    /// Per-recipe membership: recipe id → the collection ids it belongs to.
    var membershipByRecipe: [Int: Set<UUID>] = [:]

    func collections() async throws -> [RecipeCollection] { collectionsStore }

    func createCollection(name: String) async throws -> RecipeCollection {
        if failsCollectionWrites { throw URLError(.unknown) }
        let created = RecipeCollection(
            id: UUID(),
            name: name,
            sortOrder: collectionsStore.count,
            createdAt: .now,
            recipeIDs: []
        )
        collectionsStore.append(created)
        return created
    }

    func collectionIDs(forRecipe recipeID: Int) async throws -> Set<UUID> {
        membershipByRecipe[recipeID] ?? []
    }

    func setCollections(forRecipe recipeID: Int, to collectionIDs: Set<UUID>) async throws {
        if failsCollectionWrites { throw URLError(.unknown) }
        membershipByRecipe[recipeID] = collectionIDs
    }
}
