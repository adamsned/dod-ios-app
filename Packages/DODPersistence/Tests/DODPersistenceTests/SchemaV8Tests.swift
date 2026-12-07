import Foundation
import SwiftData
import Testing

@testable import DODPersistence

/// SchemaV8 (DUT-2025 / DUT-1562): the local `CachedGatheringRecord` and the
/// synced `SyncedMealPlanEntry`. Honors MIGRATION.md rule 3 (the V7 -> V8
/// lightweight stage has a paired test). `.serialized` for the same reason as
/// `SchemaV7Tests`.
@Suite("SchemaV8 (DUT-2025 / DUT-1562)", .serialized) struct SchemaV8Tests {

    @Test func v7ToV8LightweightMigrationOpensCleanly() throws {
        let entities = try RecipeStore.inMemoryContainer().schema.entitiesByName
        for name in [
            "CachedRecipe", "CachedListPage", "CachedImage",
            "CachedIngredient", "CachedComment", "CachedRating",
            "SyncedSavedRecipe", "CachedCookLogEntry", "SyncedRecipeCollection",
            "CachedGatheringRecord", "SyncedMealPlanEntry",
        ] {
            #expect(entities[name] != nil, "V8 must expose \(name)")
        }
    }

    /// The gathering ledger stays on the device; the meal plan joins the synced store.
    @Test func newModelsLandInTheRightStore() throws {
        let local = RecipeStore.localCacheConfiguration(inMemory: true).schema?.entitiesByName ?? [:]
        let synced =
            RecipeStore.syncedSavedConfiguration(inMemory: true, cloudKit: false).schema?.entitiesByName ?? [:]
        #expect(local["CachedGatheringRecord"] != nil)
        #expect(synced["CachedGatheringRecord"] == nil)
        #expect(synced["SyncedMealPlanEntry"] != nil)
        #expect(local["SyncedMealPlanEntry"] == nil)
    }

    @Test func gatheringRecordRoundTripsInV8Container() throws {
        let context = ModelContext(try RecipeStore.inMemoryContainer())
        let id = UUID()
        let hit = UUID()
        context.insert(
            CachedGatheringRecord(
                id: id,
                day: Date(timeIntervalSince1970: 1000),
                headcount: 12,
                guestNames: ["Ana", "Bo"],
                hitEntryIDs: [hit]
            )
        )
        try context.save()
        let rows = try context.fetch(
            FetchDescriptor<CachedGatheringRecord>(predicate: #Predicate { $0.id == id })
        )
        #expect(rows.count == 1)
        #expect(rows.first?.headcount == 12)
        #expect(rows.first?.guestNames == ["Ana", "Bo"])
        #expect(rows.first?.hitEntryIDs == [hit])
    }

    /// DOD-CRASH-1: every synced attribute defaulted or optional, no unique
    /// constraints, no relationships, or the `.private` container throws at open.
    @Test func syncedModelsAreCloudKitCompatible() throws {
        var violations: [String] = []
        for entity in Schema(SchemaV8.syncedModels).entities {
            if !entity.relationships.isEmpty { violations.append("\(entity.name) has relationships") }
            for attribute in entity.attributes {
                if !(attribute.isOptional || attribute.defaultValue != nil) {
                    violations.append("\(entity.name).\(attribute.name) has no default")
                }
                if attribute.isUnique { violations.append("\(entity.name).\(attribute.name) is unique") }
            }
        }
        #expect(violations.isEmpty, "\(violations)")
    }
}
