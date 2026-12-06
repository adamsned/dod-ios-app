import DODDomain
import DODSupport
import Foundation

/// The app's shared on-device intelligence seam.
///
/// **Why a protocol.** The production conformance
/// (``LiveDODIntelligenceService``) is backed by Apple's FoundationModels
/// framework, which is iOS-26-only and unavailable on incapable hardware, in
/// the simulator, and on the macOS `swift test` slice. Feature code (the
/// Shopping List, and later summaries etc.) depends only on this protocol and
/// the plain ``IngredientSubstitution`` value type, so no feature package —
/// and none of the per-PR test gates — ever imports FoundationModels. Tests and
/// snapshots inject ``FakeIntelligenceService`` for a deterministic result.
///
/// **Graceful degradation is the contract.** ``isAvailable`` is the single gate
/// callers check before offering an AI affordance; when it is `false` the
/// affordance must be hidden entirely (no dead button). ``suggestSubstitution``
/// never throws to the UI — it returns `nil` on unavailability, model error, or
/// a safety-guardrail rejection, and the caller shows a graceful "no
/// substitute found" instead.
///
/// The protocol is intentionally small but shaped to grow: later on-device
/// features (recipe summarization, etc.) add sibling methods here without
/// disturbing the substitution seam.
public protocol DODIntelligenceService: Sendable {

    /// `true` only when an on-device language model is actually usable right
    /// now: the OS is new enough (iOS 26+) AND the system model reports
    /// `.available` (Apple Intelligence enabled, eligible device, model
    /// downloaded). `false` everywhere else — iOS 17-25, incapable hardware,
    /// the simulator, and the macOS test host. Callers gate every AI affordance
    /// on this so unsupported devices see no dead controls.
    var isAvailable: Bool { get }

    /// `true` only when the on-device model can additionally take an IMAGE as
    /// input (iOS 27+ with a capable, available model). Callers gate the
    /// photo-attach affordance on this so devices that can run text but not
    /// vision never show a dead camera button. Implies ``isAvailable``.
    var supportsImageInput: Bool { get }

    /// Suggest what to do about an ingredient the cook wants to change, weighing
    /// its role in the actual dish (``RecipeContext``) and why they want to swap
    /// it (``SubstitutionReason``). `context: nil` asks in isolation;
    /// `reason: nil` asks for a general pantry swap.
    ///
    /// Returns a ``SubstitutionResult`` whose verdict may be one or more
    /// concrete options, "leave it out", or "not a good fit" (the ingredient is
    /// essential). Returns `nil` — never throws — when the service is
    /// unavailable, the input is empty, the model errors, or a safety guardrail
    /// rejects the request, so the UI degrades gracefully in every failure mode.
    func suggestSubstitution(
        for ingredient: String,
        in context: RecipeContext?,
        reason: SubstitutionReason?
    ) async -> SubstitutionResult?

    /// Summarize already-cached recipe or article body text into a few short
    /// sentences (US-54 / T-932). `text` is the on-device body; nothing is sent
    /// off-device. Returns `nil` — never throws — when unavailable, the input is
    /// empty, the model errors, or a guardrail rejects it, so the "Summarize"
    /// affordance degrades gracefully.
    func summarize(_ text: String) async -> String?

    /// Answer an on-device cooking / kitchen question for the "Ask Dutch Oven
    /// Daddy" helper (US-54 / T-934). `imageData` is an optional JPEG/PNG the
    /// cook attached (passed as `Data` so it stays `Sendable` across the actor
    /// hop); the model looks at it when ``supportsImageInput`` is `true` and
    /// otherwise answers from the text alone. Returns `nil` — never throws — on
    /// unavailability / empty input (no text AND no image) / model error /
    /// guardrail rejection, so the helper degrades gracefully.
    ///
    /// DUT-1385 — `recipeContext` is the plain-text recipe the cook is making
    /// (title, ingredients, steps, current step) for Cook Mode's "Ask About This
    /// Recipe" chat. When present the model answers about THAT recipe only and
    /// treats the text as its source of truth; `nil` is the general helper.
    func answer(_ question: String, imageData: Data?, recipeContext: String?) async -> String?

    /// DUT-1007 — Heat Coach follow-up ("what if it's windy and I'm at 6000ft?").
    /// The model CALLS the pure `DutchOvenHeatCoach` functions as tools, so the coal
    /// numbers are grounded, then wraps them in a short reassuring sentence.
    /// `ovenDiameterInches` and `isBaking` give the baseline. Returns `nil` — never
    /// throws — when unavailable, the question is empty, the model errors, or a
    /// guardrail rejects it.
    func askHeatCoach(_ question: String, ovenDiameterInches: Int, isBaking: Bool) async -> String?

    /// DUT-1028 — answer a question about the loaded recipe by letting the model call
    /// tools over `toolbox` (no prompt-stuffing). Returns nil on unavailability/error.
    func askRecipe(_ question: String, toolbox: AskRecipeToolbox) async -> String?

    /// DUT-1008 — draft a short, celebratory caption for a personal cook-log
    /// moment from its photo + note, entirely on-device. Returns `nil` (never
    /// throws) when unavailable, when `request.hasMoment` is false, on model
    /// error, or on a guardrail rejection. The photo is only used when
    /// ``supportsImageInput`` is `true`; otherwise the note alone is used.
    func captionMoment(_ request: MomentCaptionRequest) async -> String?

    /// DUT-1003 — judge VISUAL doneness of a dish from a photo, given the current recipe step text.
    /// `photo` is JPEG/PNG `Data` (stays on device). Returns `nil` — never throws — when unavailable,
    /// `supportsImageInput` is false, the photo or step is empty, the model errors, or a guardrail rejects it.
    /// Never makes temperature or food-safety claims.
    func checkDoneness(photo: Data, stepText: String) async -> DonenessCheckResult?

    /// DUT-1004: OCR + structure a photographed recipe card (JPEG/PNG bytes)
    /// into a local-only ``FamilyRecipe``. On-device only. Returns `nil` —
    /// never throws — when unavailable, the bytes are not a decodable image,
    /// no text is recognised, or the text has no ingredient / step lines.
    func scanRecipeCard(imageData: Data) async -> FamilyRecipe?

    /// DUT-1021 — rephrase one cook-mode step for a beginner. `step` is the step text, `nextStep` the
    /// adjacent step for continuity (may be nil). Returns `nil` — never throws — when unavailable, `step`
    /// is empty, the model errors, a guardrail rejects it, or the result invents a temperature/time not in
    /// `step` (see ``StepExplanation/isGrounded(in:)``).
    func explainStep(_ step: String, nextStep: String?) async -> StepExplanation?

    /// DUT-1026 — last-resort recipe extraction. `body` is the sanitized post text
    /// (from `ArticleBodyExtractor.extract`). Returns `nil` — never throws — when
    /// unavailable, the body is empty, the model errors, a guardrail rejects it, or
    /// nothing was found. Chunks internally when the body exceeds the context window.
    func extractRecipe(fromBody body: String) async -> ExtractedRecipe?

    /// DUT-1006: classify an ingredient line the static keyword map could not place
    /// into one of the six store aisles, strictly on-device. Returns `nil` — never
    /// throws — when unavailable, the input is empty, the model errors, or a
    /// guardrail rejects it; callers then keep `.other`.
    func classifyAisle(_ ingredient: String) async -> IngredientAisleClassifier.Aisle?

    /// DUT-1023 — distill approved comment bodies into a tips/gotchas digest.
    /// `comments` are plain-text bodies, already filtered to `.approved`.
    /// Returns `nil` — never throws — on unavailability, empty input, model error
    /// or guardrail rejection.
    func summarizeComments(_ comments: [String]) async -> CommentDigest?

    /// DUT-1009 — identify the food items visible in a fridge/pantry photo.
    /// `imageData` is JPEG/PNG bytes (`Data` stays Sendable across the actor
    /// hop). Returns ingredient names (lowercase, singular-ish, e.g. "eggs",
    /// "cheddar"). Returns `[]` — never throws — when unavailable, the image is
    /// undecodable, the model errors, or a guardrail rejects it.
    func identifyIngredients(imageData: Data) async -> [String]

    /// DUT-1020 — parse one ingredient line into `(quantity, unit, item, prep)`
    /// with on-device guided generation. Returns `nil` — never throws — when
    /// unavailable, the line is blank, the model errors, or a guardrail rejects
    /// it; callers then keep the heuristic `IngredientLineParser` result.
    func parseIngredient(_ line: String) async -> IngredientParse?

    /// DUT-1032 — turn the onboarding intake exchanges into a typed ``CookIntakeProfile``.
    /// Declared here (not only in the extension) so calls through `any DODIntelligenceService`
    /// dispatch to the conformer's implementation instead of the `nil` default (DUT-2949).
    func extractIntakeProfile(from answers: [IntakeAnswer]) async -> CookIntakeProfile?
}

extension DODIntelligenceService {

    public func askHeatCoach(_ question: String, ovenDiameterInches: Int, isBaking: Bool) async -> String? {
        nil
    }

    /// DUT-1005 — the tier this service runs on. Defaults to on-device, the
    /// cost-free architecture default. A conformer that routes to Private Cloud
    /// Compute must override this explicitly, never implicitly.
    public var tier: IntelligenceTier { .default }

    /// DUT-1028 — conformers that cannot run the tool-calling session answer nil.
    public func askRecipe(_ question: String, toolbox: AskRecipeToolbox) async -> String? { nil }

    /// Convenience for a context- and reason-free substitution, so previews and
    /// call sites that don't model either stay terse.
    public func suggestSubstitution(for ingredient: String) async -> SubstitutionResult? {
        await suggestSubstitution(for: ingredient, in: nil, reason: nil)
    }

    /// Convenience for the general (not recipe-scoped) helper.
    public func answer(_ question: String, imageData: Data?) async -> String? {
        await answer(question, imageData: imageData, recipeContext: nil)
    }

    /// Convenience for a text-only question, so existing call sites and previews
    /// that don't attach an image stay terse.
    public func answer(_ question: String) async -> String? {
        await answer(question, imageData: nil, recipeContext: nil)
    }

    /// DUT-1003 — default implementation for older conformers to keep compiling.
    public func checkDoneness(photo: Data, stepText: String) async -> DonenessCheckResult? { nil }

    /// Default for conformers that predate DUT-1004: scanning is unsupported.
    public func scanRecipeCard(imageData: Data) async -> FamilyRecipe? { nil }

    /// DUT-1021 — default implementation for older conformers to keep compiling.
    public func explainStep(_ step: String, nextStep: String?) async -> StepExplanation? { nil }

    /// DUT-1026 — default implementation for older conformers to keep compiling.
    public func extractRecipe(fromBody body: String) async -> ExtractedRecipe? { nil }

    /// Default: no on-device classifier (previews, tests, older OS) → `nil`.
    public func classifyAisle(_ ingredient: String) async -> IngredientAisleClassifier.Aisle? {
        nil
    }

    /// Default so older conformers (test doubles) need not implement it.
    public func summarizeComments(_ comments: [String]) async -> CommentDigest? { nil }

    /// DUT-1009 — default implementation for older conformers to keep compiling.
    public func identifyIngredients(imageData: Data) async -> [String] { [] }

    /// Default for conformers that don't implement Hero Moment captions.
    public func captionMoment(_ request: MomentCaptionRequest) async -> String? { nil }

    /// DUT-1032 — turn the (2–4) onboarding intake exchanges into a typed
    /// ``CookIntakeProfile`` via constrained generation. Returns `nil` — never
    /// throws — when unavailable, `answers` is empty, the model errors, or a
    /// guardrail rejects it, so onboarding simply skips the personalization.
    public func extractIntakeProfile(from answers: [IntakeAnswer]) async -> CookIntakeProfile? { nil }

    /// DUT-1020 — default so existing conformers/mocks keep compiling.
    public func parseIngredient(_ line: String) async -> IngredientParse? { nil }
}
