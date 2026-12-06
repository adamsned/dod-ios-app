import DODDomain
import DODNetworking
import DODPersistence
import DODSupport
import Foundation

public protocol SavedDependencies: Sendable {
    func savedRecipes() async throws -> [Recipe]

    /// DUT-513 — the saved set paired with each recipe's `savedAt`. ``SavedViewModel``
    /// uses the timestamp in ``SavedViewModel/refresh()`` to distinguish a
    /// genuine re-save (savedAt NEWER than the optimistic-unsave marker → drop
    /// the suppression at once so the re-saved card reappears immediately,
    /// regardless of which surface — Feed/Search/Category/detail — re-saved it)
    /// from a not-yet-committed unsave write (savedAt predates the marker →
    /// stay suppressed, preserving DUT-370/482). Default bridges from
    /// ``savedRecipes()`` with `.distantPast` so fake conformers that don't
    /// model save time keep compiling and simply never see a "re-save"; the live
    /// wiring routes to ``RecipeStore/savedRecipesWithSavedAt()``.
    func savedRecipesWithSavedAt() async throws -> [(recipe: Recipe, savedAt: Date)]
    /// T-774 / DUT-80 — the id set of recipes explicitly downloaded for offline
    /// use (`CachedRecipe.downloadedAt != nil`), so the Saved tab can render a
    /// "Downloaded" badge on the saved cards that are also downloaded. Default
    /// `[]` (no badges) so existing fake conformers keep compiling; the live
    /// wiring routes to ``RecipeStore/downloadedRecipeIDs()``.
    func downloadedRecipeIDs() async throws -> Set<Int>
    /// DUT-1339 — the id set of saved recipes that read as a dessert, so the
    /// Saved tab's "Desserts" filter chip can narrow to them. Computed locally
    /// from each cached recipe's own category signals (see
    /// ``RecipeStore/dessertRecipeIDs()``); default `[]` so fake conformers keep
    /// compiling and simply offer no desserts. The live wiring routes to the store.
    func dessertRecipeIDs() async throws -> Set<Int>
    /// T-775 / DUT-81 — clear a recipe's explicit-download pin (un-download)
    /// so its "Downloaded" badge clears. Default no-op; the live wiring routes
    /// to ``RecipeStore/removeDownload(id:)``. The recipe stays saved.
    func removeDownload(id: Int) async throws
    /// DUT-131 — (ready, total) saved recipes available offline. Default `(0, 0)`.
    func offlineSyncStatus() async throws -> OfflineSyncStatus
    /// DUT-131 — download every saved recipe not yet downloaded; returns how many. Default `0`.
    func downloadAllSaved() async throws -> Int
    /// DUT-131 — the "Keep saved recipes available offline" preference. Default `false`.
    func keepSavedOffline() async -> Bool
    // DUT-421 — the former `preDownloadImages(forRecipeID:urls:)` (AC-5.2's
    // declared pre-download path) is deleted: it had ZERO production call
    // sites, so the offline-hero guarantee it claimed to own was actually
    // delivered by the widget-publisher prefetch + `cacheImage`'s DUT-292
    // auto-pin (which pins any cached hero whose URL matches a saved recipe's
    // `heroImageURLString`). That pair IS the AC-5.2 mechanism of record —
    // documented here so nobody re-adds a parallel dead path.
    /// Emit a signal every time the on-disk store changes underneath us
    /// because CloudKit imported remote changes from another device (DUT-6,
    /// the UI-refresh half). The Saved tab reads through a one-shot
    /// `@ModelActor` fetch (``savedRecipes()``), so without an external nudge
    /// a remote import silently updates the store while the displayed list
    /// keeps its stale snapshot until the next appear/relaunch. The view
    /// model subscribes to this stream while the tab is visible and
    /// re-runs ``savedRecipes()`` (debounced) on each signal.
    ///
    /// Mirrors ``FeedDependencies/connectivityChanges()`` — an `AsyncStream`
    /// seam the live App-target wiring feeds (from `NotificationCenter`'s
    /// CloudKit mirror events) and unit tests drive with a synthetic
    /// continuation. The default implementation returns an immediately
    /// finished stream so existing fake conformers keep compiling and a
    /// build with no CloudKit container simply never refreshes out-of-band.
    func remoteChanges() -> AsyncStream<Void>

    /// DUT-84 — is the device online right now? The Saved-tab "Remove Download"
    /// action gates on this: offline, removing a download strands the recipe
    /// (no network to re-fetch it), so the view confirms first; online it
    /// removes immediately. Default `true` so fake conformers that don't model
    /// connectivity read as "online" (no warning); the live wiring reads
    /// ``NetworkMonitor``.
    func isOnline() async -> Bool

    /// DUT-365: republish the saved-recipes home-screen widget snapshot. The view
    /// model calls this after a refresh (incl. the debounced CloudKit remote-import
    /// refresh) so a recipe saved/unsaved on ANOTHER device updates the widget —
    /// nothing else republishes on the import path. Default no-op so fake conformers
    /// (previews/tests) don't need to model the widget.
    func publishSavedWidget() async

    /// DUT-487 — return `recipe` guaranteed to carry its `ingredients`, fetching
    /// the recipe's detail when needed. `RecipeStore.savedRecipes()` returns
    /// `[Recipe]` whose `ingredients` stay EMPTY until the detail has been fetched
    /// (see `RecipeStore+SyncedSaved.swift` — "ingredients/instructions stay
    /// empty… route to detail"), so building the Shopping List straight from the
    /// saved list produced ZERO rows. The Shopping List picker calls this on each
    /// selected recipe before building, so a never-opened saved recipe still
    /// contributes its ingredients.
    ///
    /// Defensive: never throws. A recipe that can't be hydrated (offline, no URL,
    /// parse failure) is returned unchanged and simply contributes no rows — the
    /// same behavior as before this fix. Default is identity so fake conformers
    /// (previews/tests) keep compiling; the live wiring fetches + parses + caches.
    func recipeWithIngredients(_ recipe: Recipe) async -> Recipe

    // MARK: - Recipe collections (DUT-105)
    //
    // The Saved tab's collections shelf + "Add to Collection" sheet route
    // through these. All carry default implementations (see the extension
    // below) so fake conformers that don't model collections keep compiling;
    // the live wiring routes to `RecipeStore`'s collection CRUD.

    /// Every collection, shelf-ordered. Default `[]`.
    func collections() async throws -> [RecipeCollection]
    /// Create a collection with `name`, returning the created value.
    func createCollection(name: String) async throws -> RecipeCollection
    /// Rename a collection.
    func renameCollection(id: UUID, name: String) async throws
    /// Delete a collection (the recipes stay saved).
    func deleteCollection(id: UUID) async throws
    /// The collection ids a recipe currently belongs to (seeds the sheet's checkmarks).
    func collectionIDs(forRecipe recipeID: Int) async throws -> Set<UUID>
    /// Set exactly which collections a recipe belongs to.
    func setCollections(forRecipe recipeID: Int, to ids: Set<UUID>) async throws
    /// The saved recipes in a collection, in add order.
    func recipes(inCollection id: UUID) async throws -> [Recipe]
    /// Reorder the shelf (nice-to-have).
    func reorderCollections(orderedIDs: [UUID]) async throws
}

extension SavedDependencies {
    public func remoteChanges() -> AsyncStream<Void> {
        AsyncStream { $0.finish() }
    }

    /// Default (DUT-513): bridge from ``savedRecipes()`` stamping every recipe
    /// `.distantPast`, so a fake that doesn't model save time compiles and its
    /// recipes are never read as a fresh re-save. The live wiring overrides this
    /// with the real synced `savedAt`.
    public func savedRecipesWithSavedAt() async throws -> [(recipe: Recipe, savedAt: Date)] {
        try await savedRecipes().map { ($0, .distantPast) }
    }

    /// Default no-op (see ``publishSavedWidget()``); live wiring republishes the
    /// widget snapshot, fakes inherit the no-op. DUT-365.
    public func publishSavedWidget() async {}

    /// Default: no downloaded recipes, so no "Downloaded" badges. The live
    /// wiring overrides this; fake conformers that don't care about download
    /// state inherit the empty set. T-774 / DUT-80.
    public func downloadedRecipeIDs() async throws -> Set<Int> { [] }

    /// Default: no desserts, so the "Desserts" chip narrows to nothing for a
    /// fake that doesn't model category data. The live wiring overrides this.
    /// DUT-1339.
    public func dessertRecipeIDs() async throws -> Set<Int> { [] }

    /// Default no-op so fakes that don't model download state keep compiling
    /// (T-775 / DUT-81). Live routes to ``RecipeStore/removeDownload(id:)``.
    public func removeDownload(id: Int) async throws {}

    /// Default "online" (see ``isOnline()``) so fake conformers opt in only
    /// when a test exercises the offline warning. T-778 / DUT-84.
    public func isOnline() async -> Bool { true }

    /// DUT-131 defaults so fakes keep compiling: nothing saved or downloaded, preference off.
    public func offlineSyncStatus() async throws -> OfflineSyncStatus { .init(ready: 0, total: 0) }
    public func downloadAllSaved() async throws -> Int { 0 }
    public func keepSavedOffline() async -> Bool { false }

    /// Default: identity — return the recipe unchanged so fake conformers
    /// (previews/tests) don't need to model the fetch+parse path (DUT-487).
    /// The live wiring (``LiveSavedDependencies``) overrides this to hydrate.
    public func recipeWithIngredients(_ recipe: Recipe) async -> Recipe { recipe }
}

/// DUT-131 — how many saved recipes are fully available offline, for the global
/// "12 of 14 saved recipes ready offline" indicator.
public struct OfflineSyncStatus: Sendable, Equatable {
    public let ready: Int
    public let total: Int

    public init(ready: Int, total: Int) {
        self.ready = ready
        self.total = total
    }

    /// True when nothing is pending (an empty saved set counts as complete).
    public var isComplete: Bool { ready >= total }
    public var label: String { "\(ready) of \(total) saved recipes ready offline" }
}

public struct LiveSavedDependencies: SavedDependencies {

    /// Sendable hook the app supplies to bridge from this package (which has
    /// no CloudKit / CoreData dependency) over to the CloudKit mirror's
    /// remote-change notifications. The App composition root builds the
    /// stream from `NotificationCenter` — observing
    /// `NSPersistentStoreRemoteChange` and/or
    /// `NSPersistentCloudKitContainer.eventChangedNotification` — and yields
    /// `()` whenever a remote import lands. `nil` (the default) means no live
    /// container is wired, so ``remoteChanges()`` falls back to the protocol
    /// default's finished stream and the Saved tab keeps its appear-only
    /// refresh. DUT-6.
    public typealias RemoteChangeStreamFactory = @Sendable () -> AsyncStream<Void>

    let store: RecipeStore
    let imageLoader: ImageLoader
    /// DUT-487 — fetches a recipe page's HTML so ``recipeWithIngredients(_:)``
    /// can hydrate a saved recipe whose `ingredients` are empty (never opened,
    /// so its detail was never parsed). Optional so call sites that don't build
    /// shopping lists can omit it; `nil` skips the network fetch (cache-only).
    private let pageFetcher: RecipePageFetcher?
    private let remoteChangeStream: RemoteChangeStreamFactory?
    /// DUT-84 — process-wide reachability for the offline remove-download
    /// guard. Defaults to ``NetworkMonitor/shared`` (the instance the App
    /// composition root starts), so existing call sites compile unchanged.
    private let monitor: NetworkMonitor
    /// DUT-365 — Sendable hook the app supplies to republish the saved-recipes
    /// widget snapshot. Built in the App target (the only place the widget
    /// publisher is linked); `nil` means no widget republish (previews/tests).
    public typealias WidgetPublishHook = @Sendable () async -> Void
    private let publishWidget: WidgetPublishHook?

    public init(
        store: RecipeStore,
        imageLoader: ImageLoader,
        pageFetcher: RecipePageFetcher? = nil,
        remoteChangeStream: RemoteChangeStreamFactory? = nil,
        monitor: NetworkMonitor = .shared,
        publishWidget: WidgetPublishHook? = nil
    ) {
        self.store = store
        self.imageLoader = imageLoader
        self.pageFetcher = pageFetcher
        self.remoteChangeStream = remoteChangeStream
        self.monitor = monitor
        self.publishWidget = publishWidget
    }

    public func publishSavedWidget() async {
        await publishWidget?()
    }

    public func savedRecipes() async throws -> [Recipe] {
        try await store.savedRecipes()
    }

    public func savedRecipesWithSavedAt() async throws -> [(recipe: Recipe, savedAt: Date)] {
        try await store.savedRecipesWithSavedAt()
    }

    public func downloadedRecipeIDs() async throws -> Set<Int> {
        try await store.downloadedRecipeIDs()
    }

    public func dessertRecipeIDs() async throws -> Set<Int> {
        try await store.dessertRecipeIDs()
    }

    public func removeDownload(id: Int) async throws {
        _ = try await store.removeDownload(id: id)
    }

    public func isOnline() async -> Bool {
        await monitor.isOnline
    }

    /// DUT-131 — "ready" = saved AND explicitly downloaded.
    public func offlineSyncStatus() async throws -> OfflineSyncStatus {
        let saved = try await store.savedRecipeIDs()
        let pending = try await store.savedRecipeIDsPendingDownload()
        return OfflineSyncStatus(ready: saved.count - pending.count, total: saved.count)
    }

    /// DUT-131 — "Download all now": pin each pending saved recipe and cache its hero, the same
    /// way `LiveRecipeDetailDependencies.downloadForOffline` does. Offline it does nothing.
    public func downloadAllSaved() async throws -> Int {
        guard await monitor.isOnline else { return 0 }
        let pending = try await store.savedRecipeIDsPendingDownload()
        var done = 0
        for id in pending {
            guard let recipe = try await store.recipe(id: id) else { continue }
            try await store.markDownloaded(id: id)
            await cacheHeroImages(for: recipe)
            done += 1
        }
        return done
    }

    public func keepSavedOffline() async -> Bool {
        OfflineSettings().keepSavedRecipesOffline
    }

    /// Best-effort hero cache pinned to the recipe; failures are logged, the download pin
    /// already landed. Also caches the SMALL URL the saved widget reads (DUT-418).
    private func cacheHeroImages(for recipe: Recipe) async {
        guard let url = recipe.heroImageLargeURL ?? recipe.heroImage else { return }
        do {
            let bytes = try await imageLoader.data(for: url)
            try await store.cacheImage(url: url, bytes: bytes, pinnedToSavedRecipeID: recipe.id)
            if let small = recipe.heroImage, small != url {
                let smallBytes = (try? await imageLoader.data(for: small)) ?? bytes
                try? await store.cacheImage(url: small, bytes: smallBytes, pinnedToSavedRecipeID: recipe.id)
            }
        } catch {
            DODLog.network.error("download-all hero image failed: \(String(describing: error))")
        }
    }

    /// DUT-487 — hydrate a saved recipe's ingredients so the Shopping List can
    /// build rows from it. Mirrors the fetch+parse path
    /// `LiveRecipeDetailDependencies.parseJSONLD` / the widget classifier
    /// (`AppDependencies+WidgetClassifier`) use — same `JSONLDRecipeParser.parse`.
    ///
    /// 1. Already has ingredients → return unchanged (no work).
    /// 2. Store cache (`recipe(id:)`) has ingredients → return the cached copy
    ///    (cheap; hydrated by a prior detail open / merge).
    /// 3. Fetch the page HTML + JSON-LD-parse into a `Recipe` WITH ingredients,
    ///    persist it via `mergeDetail` (so future opens are hydrated), return it.
    /// 4. ANY failure (no fetcher, fetch throws, parse throws) → the ORIGINAL
    ///    recipe unchanged. Defensive — never throws; an un-hydratable recipe
    ///    just contributes no rows, the same as before this fix.
    public func recipeWithIngredients(_ recipe: Recipe) async -> Recipe {
        guard recipe.ingredients.isEmpty else { return recipe }

        // Cheap first: the store cache is hydrated if a detail open merged before.
        if let cached = try? await store.recipe(id: recipe.id), !cached.ingredients.isEmpty {
            return cached
        }

        // Fall back to a fetch + parse. Build a `RecipeListItem` from the recipe
        // to merge the parsed detail onto (the parser stitches list fields —
        // id/title/image — onto the JSON-LD-only detail data, per AC-4.11).
        guard let pageFetcher,
            let html = try? await pageFetcher.html(for: recipe.canonicalURL)
        else {
            return recipe
        }
        let listItem = RecipeListItem(
            id: recipe.id,
            title: recipe.title,
            excerpt: recipe.excerpt,
            heroImage: recipe.heroImage,
            publishedAt: recipe.publishedAt,
            canonicalURL: recipe.canonicalURL,
            categoryIDs: recipe.categoryIDs
        )
        guard
            let hydrated = try? JSONLDRecipeParser.parse(
                html: html,
                merging: listItem,
                canonicalURL: recipe.canonicalURL
            )
        else {
            return recipe
        }
        // Persist so future opens are hydrated (best-effort — a merge failure
        // just means we re-fetch next time; the rows still build from `hydrated`).
        try? await store.mergeDetail(hydrated)
        return hydrated
    }

    // DUT-421 — `preDownloadImages` deleted; see the protocol-site note.

    public func remoteChanges() -> AsyncStream<Void> {
        guard let remoteChangeStream else {
            return AsyncStream { $0.finish() }
        }
        return remoteChangeStream()
    }
}
