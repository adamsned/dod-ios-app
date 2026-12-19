import DODDomain
import Foundation

/// DUT-3101 — the instant, on-device search path.
///
/// When the search catalog is on device, a keystroke is answered locally in a
/// few milliseconds (no `.searching` spinner, works offline) instead of a
/// WordPress `?search=` round trip that took 3 to 10 s. The result feeds the
/// same `finishTextSearch` tail the server path uses, so filters, "did you
/// mean", the "Recipes Using <term>" tier and the empty / error states all
/// behave exactly as before. Without a catalog (first launch before the
/// download lands, or offline with nothing cached) `performSearch` falls
/// through to the server path unchanged.
extension SearchViewModel {

    /// Kick off the catalog load / background refresh. Returns immediately.
    public func warmSearchCatalog() async {
        await dependencies.warmSearchCatalog()
    }

    /// Answer `trimmed` from the catalog. Returns `false` when there is no
    /// catalog yet, so the caller runs the server search instead.
    func performCatalogSearch(trimmed: String, generation: Int) async -> Bool {
        guard let result = await dependencies.catalogSearch(query: trimmed) else { return false }
        // H1: a newer keystroke superseded this one while the catalog searched.
        guard generation == searchGeneration else { return true }
        // Keep the detail screen's cache warm with what's on screen, off the
        // typing path (the server path cached its results the same way).
        let shown = result.titleMatches + result.usingMatches
        if !shown.isEmpty {
            let dependencies = dependencies
            Task { try? await dependencies.cache(listItems: shown) }
        }
        await finishTextSearch(
            merged: result.titleMatches,
            usingSources: .init(contentMatches: result.usingMatches, localItems: []),
            trimmed: trimmed,
            // The catalog is local, so an empty result is "no matches", never
            // the offline or error state.
            network: .init(online: true, restFailed: false),
            generation: generation
        )
        return true
    }
}
