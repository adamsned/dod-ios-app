import Foundation
import SwiftData
import Testing

@testable import DODPersistence

@Suite("SyncedMealPlanEntry (DUT-103)")
struct SyncedMealPlanEntryTests {
    @Test func roundTripsInMemory() throws {
        // The app's own (V8) container: a one-model container beside it in the same process can mis-route inserts.
        let container = try RecipeStore.inMemoryContainer()
        let context = ModelContext(container)
        context.insert(
            SyncedMealPlanEntry(recipeID: 42, recipeTitle: "Stew", day: .now, slotRaw: "lunch")
        )
        try context.save()
        let rows = try context.fetch(FetchDescriptor<SyncedMealPlanEntry>())
        #expect(rows.count == 1)
        #expect(rows.first?.recipeID == 42)
        #expect(rows.first?.slotRaw == "lunch")
    }
}
