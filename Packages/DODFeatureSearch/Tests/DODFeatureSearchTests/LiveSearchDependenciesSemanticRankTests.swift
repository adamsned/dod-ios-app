import DODDomain
import DODNetworking
import DODPersistence
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("LiveSearchDependencies.semanticRank (DUT-1831)")
struct LiveSearchDependenciesSemanticRankTests {
    private func makeDeps() throws -> LiveSearchDependencies {
        LiveSearchDependencies(
            client: WPRestClient(httpClient: FakeHTTPClient()),
            store: RecipeStore(modelContainer: try RecipeStore.inMemoryContainer()),
            monitor: NetworkMonitor.shared
        )
    }

    @Test func emptyCandidatesRankEmpty() async throws {
        let ranked = try await makeDeps().semanticRank(query: "hearty stew", candidates: [])
        #expect(ranked?.isEmpty == true)
    }

    @Test func emptyQueryRanksEmpty() async throws {
        let pool = [SemanticRankerFixtures.item(1, "Stew")]
        let ranked = try await makeDeps().semanticRank(query: "", candidates: pool)
        #expect(ranked?.isEmpty == true)
    }

    @Test func veryLongQueryWithNoPoolIsEmpty() async throws {
        let query = String(repeating: "stew ", count: 2000)
        let ranked = try await makeDeps().semanticRank(query: query, candidates: [])
        #expect(ranked?.isEmpty == true)
    }
}
