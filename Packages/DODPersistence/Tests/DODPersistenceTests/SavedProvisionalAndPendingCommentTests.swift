import CloudKit
import Foundation
import SwiftData
import Testing

@testable import DODPersistence

@Suite("Saved pins before backfill, pending comments, account status")
struct SavedProvisionalAndPendingCommentTests {

    @Test("Before backfill the widget shows and counts legacy local pins, newest first, without duplicates")
    func widgetIncludesLegacyPins() async throws {
        let container = try RecipeStore.inMemoryContainer()
        let setup = ModelContext(container)
        for (id, url) in [(1, "https://dutchovendaddy.com/1"), (2, "https://dutchovendaddy.com/2"), (3, "")] {
            let pin = CachedRecipe(
                id: id,
                slug: "s\(id)",
                title: "Pin \(id)",
                excerptText: "",
                canonicalURLString: url,
                publishedAt: Date(timeIntervalSince1970: 1_700_000_000),
                isSaved: true
            )
            pin.lastViewedAt = Date(timeIntervalSince1970: Double(id))
            setup.insert(pin)
        }
        try setup.save()
        let store = RecipeStore(modelContainer: container)

        let rows = try await store.savedRecipesForWidget(limit: 5)
        // A pin without a URL cannot be opened from the widget, but it is still a save.
        #expect(rows.map(\.recipeID) == [2, 1])
        #expect(rows.first?.heroImageCached == false)
        #expect(rows.first?.savedAt == Date(timeIntervalSince1970: 2))
        #expect(try await store.savedRecipesForWidget(limit: 1).map(\.recipeID) == [2])
        #expect(try await store.savedRecipeCount() == 3)
    }

    @Test("A pending comment older than the age limit is dropped; a fresh one stays until retracted")
    func pendingCommentsExpireAndRetract() async throws {
        let container = try RecipeStore.inMemoryContainer()
        let store = RecipeStore(modelContainer: container)
        for id in [1, 2] {
            try await store.upsertPendingComment(
                CachedCommentSnapshot(
                    id: id,
                    postID: 9,
                    authorName: "A",
                    dateGMT: .now,
                    bodyText: "c\(id)",
                    statusRaw: "hold"
                )
            )
        }
        let context = ModelContext(container)
        let old = try #require(try context.fetch(FetchDescriptor<CachedComment>()).first { $0.id == 1 })
        old.cachedAt = Date(timeIntervalSinceNow: -RecipeStore.pendingCommentMaxAge - 60)
        try context.save()

        let store2 = RecipeStore(modelContainer: container)
        #expect(try await store2.cachedComments(forPostID: 9).map(\.id) == [2])
        try await store2.deletePendingComment(id: 2)
        #expect(try await store2.cachedComments(forPostID: 9).isEmpty)
    }

    @Test("Only an available account lets CloudKit open")
    func accountStatusMapping() {
        let pairs: [(CKAccountStatus, CloudKitAvailability.AccountStatus)] = [
            (.available, .available), (.noAccount, .noAccount), (.restricted, .restricted),
            (.couldNotDetermine, .couldNotDetermine), (.temporarilyUnavailable, .couldNotDetermine),
        ]
        for (from, to) in pairs {
            #expect(CloudKitAvailability.accountStatus(from: from) == to)
            #expect(CloudKitAvailability.shouldAttemptCloudKit(given: to) == (from == .available))
        }
    }

    @Test("A cached list page keeps its identity and recipe order")
    func cachedListPageKeepsValues() throws {
        let context = ModelContext(try RecipeStore.inMemoryContainer())
        context.insert(CachedListPage(key: "home", pageNumber: 2, recipeIDs: [5, 3], fetchedAt: .distantPast))
        try context.save()
        let page = try #require(try context.fetch(FetchDescriptor<CachedListPage>()).first)
        #expect(
            page.key == "home" && page.pageNumber == 2 && page.recipeIDs == [5, 3] && page.fetchedAt == .distantPast
        )
    }
}
