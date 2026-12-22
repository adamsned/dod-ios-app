import Foundation

#if os(iOS)
import FoundationModels
#endif

// The on-device comment digest turn (DUT-1023). Selection, chunking and grounding live in `CommentDigestPipeline`.
extension LiveDODIntelligenceService {

    public func summarizeComments(_ comments: [String]) async -> CommentDigest? {
        #if os(iOS)
        if #available(iOS 26, *) {
            return await CommentDigestPipeline.run(bodies: comments) { await Self.generateCommentDigest($0) }
        }
        #endif
        return nil
    }

    #if os(iOS)
    @available(iOS 26, *)
    @Generable
    struct GenerableCommentDigest {
        @Guide(description: "One sentence on what readers think, in their own words.")
        var summary: String
        @Guide(description: "Up to 3 short tips readers gave. Empty if none.")
        var tips: [String]
        @Guide(description: "Up to 3 short problems readers ran into. Empty if none.")
        var gotchas: [String]
    }

    /// One digest turn over a chunk of comments. Any error, including a guardrail rejection, is `nil`.
    @available(iOS 26, *)
    static func generateCommentDigest(_ comments: [String]) async -> CommentDigest? {
        guard case .available = SystemLanguageModel.default.availability else { return nil }
        let session = LanguageModelSession(
            instructions: """
                Summarize readers' comments on a recipe. Use only what the comments say, \
                reusing their words. Never add your own advice.
                """
        )
        do {
            let reply = try await session.respond(
                to: comments.joined(separator: "\n---\n"),
                generating: GenerableCommentDigest.self
            )
            let content = reply.content
            return CommentDigest(
                summary: content.summary,
                tips: Array(content.tips.prefix(3)),
                gotchas: Array(content.gotchas.prefix(3))
            )
        } catch {
            return nil
        }
    }
    #endif
}
