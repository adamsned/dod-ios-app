import Foundation
import SwiftData

/// Schema V8 — adds two models: the local-only `CachedGatheringRecord` guest
/// ledger (DUT-978 / DUT-2025) and the CloudKit-mirrored `SyncedMealPlanEntry`
/// meal-plan row (DUT-103 / DUT-1562).
///
/// **Two additive entities vs V7, nothing else.** No existing field on any
/// prior model is added, removed, retyped, or made required, so the V7 -> V8
/// transition is a **lightweight** migration: SwiftData creates the two new
/// tables at container open and leaves every existing row untouched. Both
/// tables start empty.
///
/// **Split across the two stores, like V6 and V7.** `CachedGatheringRecord`
/// joins the *local* configuration (`default.store`, `cloudKitDatabase: .none`)
/// next to the cook journal it references. `SyncedMealPlanEntry` joins the
/// *synced* configuration (the named `"SyncedSaved"` store, which mirrors to the
/// CloudKit private DB when the user has opted in) so a meal plan follows the
/// user across devices. It is CloudKit-clean: every attribute defaulted or
/// optional, no unique constraints, no relationships (DOD-CRASH-1).
///
/// V8's model list differs from V7's, so its fingerprint is distinct and it is
/// safe to register in `MigrationPlan` (unlike the phantom V4).
public enum SchemaV8: VersionedSchema {

    public static var versionIdentifier: Schema.Version {
        Schema.Version(8, 0, 0)
    }

    public static var models: [any PersistentModel.Type] {
        SchemaV7.models + [CachedGatheringRecord.self, SyncedMealPlanEntry.self]
    }

    /// The local-only models, now with the gathering ledger.
    public static var localModels: [any PersistentModel.Type] {
        SchemaV7.localModels + [CachedGatheringRecord.self]
    }

    /// The synced models, now with meal-plan entries.
    public static var syncedModels: [any PersistentModel.Type] {
        SchemaV7.syncedModels + [SyncedMealPlanEntry.self]
    }
}
