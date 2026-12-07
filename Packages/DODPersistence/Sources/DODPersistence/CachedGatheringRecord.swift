import Foundation
import SwiftData

/// DUT-978 — local-only guest ledger for one gathering (see DODSupport.GatheringRecord).
///
/// **Local-only, never synced.** Like `CachedCookLogEntry`, this row lives only
/// in the local store (`SchemaV8.localModels`, `cloudKitDatabase: .none`): who a
/// user fed is private to the device.
///
/// Primitive fields only; arrays of primitives for names and hit entry ids.
/// Every attribute is optional-or-defaulted per DOD-CRASH-1 (defaults don't
/// change the schema hash; `init` overwrites them).
@Model
public final class CachedGatheringRecord {
    public var id = UUID()
    public var day = Date.distantPast
    public var headcount: Int = 0
    public var guestNames: [String] = []
    /// CachedCookLogEntry.id values marked as the hit.
    public var hitEntryIDs: [UUID] = []

    public init(id: UUID, day: Date, headcount: Int, guestNames: [String] = [], hitEntryIDs: [UUID] = []) {
        self.id = id
        self.day = day
        self.headcount = headcount
        self.guestNames = guestNames
        self.hitEntryIDs = hitEntryIDs
    }
}
