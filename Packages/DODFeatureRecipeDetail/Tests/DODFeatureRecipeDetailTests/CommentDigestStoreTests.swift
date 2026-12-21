import DODDomain
import DODIntelligence
import Foundation
import Testing

@testable import DODFeatureRecipeDetail

enum CommentDigestFixtures {
    static func comment(
        id: Int,
        body: String,
        age: TimeInterval = 0,
        status: RecipeComment.Status = .approved
    ) -> RecipeComment {
        RecipeComment(
            id: id,
            postID: 1,
            authorName: "Cook \(id)",
            dateGMT: Date(timeIntervalSince1970: 1_700_000_000 - age),
            body: body,
            status: status
        )
    }

    /// `count` approved comments, comment 0 newest.
    static func approved(_ count: Int) -> [RecipeComment] {
        (0..<count).map { comment(id: $0, body: "body \($0)", age: TimeInterval($0)) }
    }
}

private actor BodyRecorder {
    private(set) var calls: [[String]] = []
    func record(_ bodies: [String]) { calls.append(bodies) }
}

private struct RecordingIntelligence: DODIntelligenceService {
    let recorder: BodyRecorder
    var isAvailable: Bool { true }
    var supportsImageInput: Bool { false }

    func suggestSubstitution(
        for ingredient: String,
        in context: RecipeContext?,
        reason: SubstitutionReason?
    ) async -> SubstitutionResult? { nil }
    func summarize(_ text: String) async -> String? { nil }
    func answer(_ question: String, imageData: Data?, recipeContext: String?) async -> String? { nil }

    func summarizeComments(_ comments: [String]) async -> CommentDigest? {
        await recorder.record(comments)
        return .canned
    }
}

@MainActor
struct CommentDigestStoreTests {
    @Test
    func refreshIgnoresHeldCommentsInThreshold() async {
        let recorder = BodyRecorder()
        let store = CommentDigestStore(intelligence: RecordingIntelligence(recorder: recorder))
        let held = (10..<15).map {
            CommentDigestFixtures.comment(id: $0, body: "held \($0)", status: .hold)
        }

        await store.refresh(comments: CommentDigestFixtures.approved(3) + held)

        #expect(await recorder.calls == [["body 0", "body 1", "body 2"]])
    }
    @Test
    func approvedBodiesExcludesHeldSpamTrash() {
        let comments = [
            CommentDigestFixtures.comment(id: 1, body: "old approved", age: 100),
            CommentDigestFixtures.comment(id: 2, body: "held", age: 1, status: .hold),
            CommentDigestFixtures.comment(id: 3, body: "new approved", age: 10),
            CommentDigestFixtures.comment(id: 4, body: "spam", age: 0, status: .spam),
            CommentDigestFixtures.comment(id: 5, body: "trash", age: 0, status: .trash),
        ]

        let bodies = CommentDigestStore.approvedBodies(comments)

        #expect(bodies == ["new approved", "old approved"])
    }
}
