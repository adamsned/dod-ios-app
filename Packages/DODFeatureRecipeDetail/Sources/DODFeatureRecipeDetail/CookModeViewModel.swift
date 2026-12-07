import DODAnalytics
import DODCookActivity
import DODDomain
import DODSupport
import Foundation
import Observation

#if canImport(UIKit)
import UIKit
#endif

/// Drives Cook Mode (US-7) step navigation and the screen-stay-awake toggle.
/// Kept separate from ``CookModeView`` so the navigation rules, the
/// "finished" terminal state, and the symmetric `isIdleTimerDisabled`
/// behaviour can be unit-tested without booting SwiftUI.
///
/// Telemetry note: this VM does **not** fire `cookModeStarted` itself —
/// the CTA tap site in ``RecipeDetailView`` owns that send so the event
/// matches AC-7.7 "first time Cook Mode is entered for a given recipe
/// during a session" without depending on VM re-instantiation order.
///
/// Spec trace:
/// - AC-7.3 — sets the idle timer on entry, restores prior value on exit.
/// - AC-7.4 — `goNext` clamps at the last step, `goBack` clamps at zero,
///   `isFinished` flips true only after the user advances past the last step.
/// - AC-7.5 — ingredient check state is seeded in and surfaced back out so
///   it round-trips with recipe detail.
/// - AC-7.6 — `endCookMode` restores the idle timer regardless of where the
///   user is in the flow.
@Observable
@MainActor
public final class CookModeViewModel {

    public let recipe: Recipe
    public private(set) var currentStepIndex: Int = 0
    public private(set) var isFinished: Bool = false
    public var checkedIngredientIDs: Set<UUID>

    /// Whether Voice Mode (US-40) is reading steps aloud. **Off** every time
    /// Cook Mode is entered and **not** persisted across sessions — a deliberate
    /// v1 choice (CL-79 / AC-40.1) so the app never starts talking unexpectedly.
    /// `internal(set)` so the Voice Mode methods in `CookModeViewModel+Voice.swift`
    /// can flip it; the public read-only contract is unchanged.
    public internal(set) var isVoiceModeEnabled: Bool = false

    /// DUT-583 — current transport state for the center play/pause button.
    public internal(set) var playbackState: VoicePlaybackState = .idle

    /// DUT-1393 — step changed while paused; next resume re-reads the new step from the top.
    var pausedUtteranceIsStale = false

    /// DUT-583 — the current voice speed as a multiplier of the natural 1×
    /// rate, always one of ``VoiceReader/speedMultipliers``. Session-only; not
    /// persisted (resets to 1× each Cook Mode entry, like Voice Mode itself).
    public internal(set) var voiceSpeedMultiplier: Double = 1.0

    /// DUT-1029 — true while push-to-talk is capturing a spoken question.
    /// Driven by `beginListening()` / `endListening()` in `CookModeViewModel+Ask.swift`.
    public internal(set) var isListening: Bool = false

    /// DUT-1029 — latest partial transcript while listening (for on-screen captions).
    public internal(set) var liveTranscript: String = ""

    /// DUT-1029 — the on-device speech-to-text seam. Defaults to the unavailable
    /// fallback so tests/macOS never touch the mic; the app injects the real one.
    /// `var` (not an init param) so no existing `CookModeViewModel(...)` call site changes.
    public var transcriber: any SpeechTranscribing = UnavailableSpeechTranscriber()

    /// DUT-1029 — the in-flight listen task, cancelled by `endListening()` / `endCookMode`.
    var listenTask: Task<Void, Never>?

    /// DUT-986 — true only on the user's first-ever cook; set by the host, default false.
    public var isFirstCookEver: Bool = false

    private let idleTimer: any IdleTimerController
    private let liveActivity: any CookLiveActivityController
    /// DUT-604 — schedules the "step timer done" local notification so a
    /// backgrounded step timer still alerts (the in-app buzzer only fires on the
    /// foreground tick). `internal` so the `+Timers` extension drives it.
    let stepTimerNotifier: any CookStepTimerNotifying
    /// `internal` so `CookModeViewModel+Voice.swift` can drive the reader.
    let voiceReader: VoiceReader
    /// DUT-1012 - system Now Playing surface; nil in tests and previews.
    let nowPlayingPublisher: (any NowPlayingPublishing)?
    /// DUT-328 — device language captured at init, for the natural-voice check; read by `+Voice`.
    let voiceLanguageCode: String?
    /// DUT-1003 — on-device "Is It Done?" photo check; driven by `CookModeViewModel+Doneness.swift`.
    public let donenessCoach: DonenessCoach
    /// DUT-135 — live meat-probe state (reading, target, banner); see `CookModeViewModel+Probe.swift`.
    public let probe = ProbeSession()
    private var priorIdleTimerDisabled: Bool = false
    private var didBegin: Bool = false

    /// DUT-293/294 — per-step countdown state owned HERE (not the `CookTimer`
    /// view's `@State`), keyed by step index. This is what lets a running timer
    /// keep counting while you browse other steps, stops one step from showing
    /// another step's countdown, and lets the VM reconcile the Live Activity so
    /// navigating away never strands a ghost card. Mutated by the methods in
    /// `CookModeViewModel+Timers.swift` (hence `internal(set)`).
    public internal(set) var stepTimers: [Int: CookStepTimer] = [:]
    /// Bumped each time a step timer reaches zero so the view can fire the
    /// completion haptic (a changing value, not a Bool).
    public internal(set) var timerCompletionTick: Int = 0
    public var autoAdvanceEnabled = false  // DUT-173: pref pushed in by the view; off by default
    public internal(set) var pendingAutoAdvanceFromStep: Int?  // DUT-173: step advanced FROM while Undo shows
    /// Which step's timer is currently driving the Live Activity card (`nil` =
    /// none). Lets `reconcileLiveActivity` know when to (re)start vs update.
    var liveActivityStepKey: Int?
    /// DUT-354: true once the finished-timer "buzzer" card has been pushed, so
    /// the per-tick reconcile doesn't re-push the frozen 0:00 state every second
    /// while it lingers. Cleared when a running timer takes the card over or the
    /// activity ends.
    var liveActivityShowingCompleted = false
    /// DUT-558: latched when a Live Activity start fails as unavailable, so the ~1s tick stops retrying.
    /// Rechecked on scene-activate via `revalidateLiveActivityAvailability()`.
    var liveActivityUnavailable = false
    /// DUT-1001 — the campsite's Fire Circle when this cook has joined it (from the tool dock's sheet). Every timer start and
    /// tick is mirrored onto it, whether or not Live Activities are available.
    public var fireCircle: FireCircleSession?
    /// The running timer's attributes, kept for the Fire Circle ticks (`updateTimerLiveActivity` gets only the state).
    var fireCircleAttributes: CookActivityAttributes?

    public init(
        recipe: Recipe,
        initialCheckedIngredients: Set<UUID>,
        idleTimer: any IdleTimerController = SystemIdleTimerController(),
        liveActivity: any CookLiveActivityController = SystemCookLiveActivityController(),
        stepTimerNotifier: any CookStepTimerNotifying = SystemCookStepTimerNotifier(),
        voiceReader: VoiceReader = VoiceReader(),
        nowPlayingPublisher: (any NowPlayingPublishing)? = nil,
        donenessCoach: DonenessCoach = DonenessCoach(intelligence: nil),
        locale: Locale = .current
    ) {
        self.recipe = recipe
        self.checkedIngredientIDs = initialCheckedIngredients
        self.idleTimer = idleTimer
        self.liveActivity = liveActivity
        self.stepTimerNotifier = stepTimerNotifier
        self.voiceReader = voiceReader
        self.nowPlayingPublisher = nowPlayingPublisher
        self.donenessCoach = donenessCoach
        self.voiceLanguageCode = locale.language.languageCode?.identifier
        // DUT-583 — a step finishing on its own drops the transport to idle;
        // guard on `.speaking` so a stale callback can't stomp `.paused`.
        voiceReader.onDidFinishSpeaking = { [weak self] in
            guard let self, self.playbackState == .speaking else { return }
            self.playbackState = .idle
        }
        // DUT-595 — an audio interruption ended WITHOUT `.shouldResume`; iOS
        // cancelled the utterance. Drop the transport to idle so the glyph shows
        // "play", a tap does a fresh `speakCurrentStep()`, and VoiceOver stops
        // reporting "playing." Guard on `.speaking` so a stale callback can't
        // stomp a `.paused`/idle state the user just set.
        voiceReader.onDidPauseForInterruption = { [weak self] in
            guard let self, self.playbackState == .speaking else { return }
            self.playbackState = .idle
        }
    }

    /// Total number of steps, derived from the recipe. Zero if the recipe
    /// has no instructions parsed (Cook Mode shouldn't even be presented in
    /// that case — guarded by the entry CTA).
    public var stepCount: Int {
        recipe.instructions.count
    }

    /// The instruction currently being shown to the user.
    public var currentStep: RecipeInstruction? {
        guard currentStepIndex >= 0, currentStepIndex < recipe.instructions.count else {
            return nil
        }
        return recipe.instructions[currentStepIndex]
    }

    /// True when we're on the last step (so the bottom-bar CTA reads
    /// "Done cooking" instead of "Next").
    public var isOnLastStep: Bool {
        currentStepIndex == max(0, recipe.instructions.count - 1)
    }

    /// True after `beginCookMode` and before `endCookMode` — exposed for tests.
    public var isIdleTimerDisabled: Bool {
        idleTimer.isDisabled
    }

    // MARK: - Lifecycle

    /// Called on view appear: captures the prior idle-timer value and sets
    /// it to `true`. Safe to call repeatedly — only the first call has effect.
    public func beginCookMode() {
        guard !didBegin else { return }
        didBegin = true
        priorIdleTimerDisabled = idleTimer.isDisabled
        idleTimer.isDisabled = true
        // Register as the live target for the Voice Mode Siri intents (US-40 /
        // AC-40.5, CL-83). The bus holds us weakly and only ever drives the
        // foreground session; `endCookMode()` clears the registration.
        VoiceCommandBus.shared.handler = self
    }

    /// Called on view disappear: restores the previous idle-timer value
    /// and ends any in-flight Live Activity (AC-11.3). Symmetric with
    /// `beginCookMode` (AC-7.3, AC-7.6).
    public func endCookMode() {
        cancelListening()  // before the guard: a pending listen is cancelled even if Cook Mode never began
        guard didBegin else { return }
        idleTimer.isDisabled = priorIdleTimerDisabled
        didBegin = false
        // Exiting Cook Mode must clear the Lock Screen card — leaving a
        // ghost activity behind would be the Live Activity equivalent of
        // the "battery still draining" idle-timer bug.
        liveActivity.end()
        // DUT-1001 — leaving Cook Mode leaves the Fire Circle too (stops advertising to nearby phones).
        fireCircle?.leave()
        fireCircle = nil
        // DUT-604 — the session's over: cancel every pending step-timer alert so
        // a scheduled banner never fires for a timer whose session the cook has
        // left. Fire-and-forget; captured before `stepTimers` is cleared (the
        // notifier keys on recipe id, not the timer set, so ordering is moot).
        let recipeID = recipe.id
        Task { await stepTimerNotifier.cancelAllStepDone(recipeID: recipeID) }
        // DUT-293/294 — the session's over: drop all step timers + forget which
        // one drove the card, so a re-entry starts clean.
        stepTimers.removeAll()
        liveActivityStepKey = nil
        liveActivityShowingCompleted = false  // DUT-354
        liveActivityUnavailable = false  // DUT-558: a re-entry starts clean
        pendingAutoAdvanceFromStep = nil  // DUT-173: no banner survives the session
        // AC-7.6 / AC-40.1 — stop any in-flight utterance and release the
        // ducked audio session so the user's music returns to full volume
        // the moment they leave Cook Mode. Bug fix: drop the DUT-390 session
        // hold BEFORE stop() (mirroring `setVoiceMode(false)`'s ordering) —
        // without this, exiting while Voice Mode was on left `holdsSessionOpen`
        // latched true on the (session-scoped) VoiceReader. `stop()` still
        // released the session immediately here, but a later ONE-SHOT replay
        // in the next Cook Mode session (`replayCurrentStep()`, which works
        // regardless of the toggle) would re-activate it and then never
        // release it on completion — its `onQueueDidEmpty` drain guards on
        // `holdsSessionOpen`, which was still (wrongly) true — leaving other
        // apps' audio ducked for the rest of that new session.
        voiceReader.setSessionHold(false)
        voiceReader.stop()
        isVoiceModeEnabled = false
        // DUT-583 — a re-entry starts clean: idle transport + natural pace.
        playbackState = .idle
        nowPlayingPublisher?.deactivate()
        voiceSpeedMultiplier = 1.0
        // Unregister from the Voice Mode command bus so a Siri command fired
        // after Cook Mode closes is a no-op rather than driving a stale session
        // (US-40 / AC-40.5, CL-83). Guard against clobbering a newer session
        // that may already have registered.
        if VoiceCommandBus.shared.handler === self {
            VoiceCommandBus.shared.handler = nil
        }
    }

    /// DUT-529 — belt-and-suspenders idle-timer net for when the app backgrounds
    /// while Cook Mode is still on screen. Restores the *prior* idle-timer value
    /// (undoing `beginCookMode`'s `= true`) WITHOUT tearing down the session:
    /// the Live Activity, step timers, and voice state are all left intact so the
    /// Lock Screen card (US-11) keeps running while backgrounded and the session
    /// resumes cleanly on return. Idempotent — no-op unless a session is live and
    /// the timer is currently held, so it never double-restores against
    /// `endCookMode`.
    public func suspendIdleTimerForBackground() {
        guard didBegin, idleTimer.isDisabled != priorIdleTimerDisabled else { return }
        idleTimer.isDisabled = priorIdleTimerDisabled
    }

    /// DUT-529 — re-arm the idle timer on return to the foreground if the session
    /// is still live (paired with ``suspendIdleTimerForBackground()``). No-op when
    /// no session is running or the timer is already held. Deliberately does NOT
    /// touch `priorIdleTimerDisabled` — that stays captured from the original
    /// `beginCookMode` so the eventual `endCookMode` restores the true prior value.
    public func resumeIdleTimerIfActive() {
        guard didBegin, !idleTimer.isDisabled else { return }
        idleTimer.isDisabled = true
    }

    // MARK: - Voice Mode (US-40 / DUT-325)
    // Lives in `CookModeViewModel+Voice.swift` (type_body_length); `goNext`/`goBack` call its `speakCurrentStep()`.

    // MARK: - Live Activity (US-11)

    /// True while a Live Activity card is on the Lock Screen / Dynamic
    /// Island for the current Cook Mode session. Plumbed through to the
    /// inline ``CookTimer`` so its tick can mirror progress to the system
    /// surface.
    public var hasLiveActivity: Bool {
        liveActivity.isActive
    }

    /// DUT-558: whether ActivityKit will accept a `start` right now. Bridges the
    /// controller's `areActivitiesEnabled` (private `liveActivity` is not visible
    /// to the `+Timers` extension) so `reconcileLiveActivity` can tell a permanent
    /// "activities unavailable" apart from a transient start failure.
    var areLiveActivitiesEnabled: Bool {
        liveActivity.areActivitiesEnabled
    }

    /// DUT-558: clear the "activities unavailable" latch so the next timer tick
    /// re-attempts the Live Activity start. Call on scene-activate — the user may
    /// have just toggled Live Activities back on in Settings. A no-op when the
    /// latch was never set.
    public func revalidateLiveActivityAvailability() {
        liveActivityUnavailable = false
    }

    /// Begin a Live Activity for the supplied countdown. Called by
    /// ``CookTimer`` the moment the user taps Start. Idempotent — a new
    /// start replaces any in-flight activity so the displayed step text
    /// always matches the one driving the countdown.
    public func startTimerLiveActivity(stepText: String, totalSeconds: Int) {
        guard totalSeconds > 0 else { return }
        let attributes = CookActivityAttributes(
            recipeTitle: recipe.title,
            recipeID: recipe.id,
            totalSeconds: totalSeconds
        )
        let initial = CookActivityAttributes.ContentState(
            remainingSeconds: totalSeconds,
            stepText: stepText,
            isPaused: false,
            // DUT-218: the live deadline so the Lock Screen countdown self-ticks
            // (via `Text(timerInterval:)`) even while the app is backgrounded.
            endDate: Date(timeIntervalSinceNow: TimeInterval(totalSeconds)),
            coachNudge: currentCoachNudge
        )
        liveActivity.start(attributes: attributes, initialState: initial)
        fireCircleAttributes = attributes
        fireCircle?.publish(attributes: attributes, state: initial)
    }

    /// Push a new per-second state to the in-flight activity (AC-11.2).
    ///
    /// DUT-490 / DUT-491: `isCompleted` marks the DUT-354 buzzer linger — a done
    /// (00:00) timer, not a paused one. It renders "Done" (not "Paused") and the
    /// controller stamps a far-future stale date so the single completed push
    /// outlives the linger instead of dimming after ~15s.
    public func updateTimerLiveActivity(
        remainingSeconds: Int,
        stepText: String,
        isPaused: Bool,
        isCompleted: Bool = false
    ) {
        let state = CookActivityAttributes.ContentState(
            remainingSeconds: max(remainingSeconds, 0),
            stepText: stepText,
            isPaused: isPaused,
            // DUT-218: running → a live deadline (self-ticking countdown);
            // paused / completed → nil so the views show the frozen snapshot.
            endDate: isPaused
                ? nil : Date(timeIntervalSinceNow: TimeInterval(max(remainingSeconds, 0))),
            isCompleted: isCompleted,
            coachNudge: currentCoachNudge
        )
        if let attributes = fireCircleAttributes { fireCircle?.publish(attributes: attributes, state: state) }
        guard liveActivity.isActive else { return }
        liveActivity.update(state: state)
    }

    /// End the in-flight activity — called on timer completion, on the
    /// user tapping Reset, and as part of ``endCookMode`` (AC-11.3).
    public func endTimerLiveActivity() {
        liveActivity.end()
    }

    // MARK: - Navigation

    public func goNext() {
        if currentStepIndex < recipe.instructions.count - 1 {
            currentStepIndex += 1
        } else {
            isFinished = true
        }
        // AC-40.3 — re-read on any step change while Voice Mode is on; silent while paused (DUT-1393).
        voiceFollowStepChange()
    }

    public func goBack() {
        if isFinished {
            isFinished = false
        } else if currentStepIndex > 0 {
            currentStepIndex -= 1
        }
        voiceFollowStepChange()
    }

    /// DUT-1392 — jump to a step (tool dock "timer running on Step N" row); leaves Done.
    public func goToStep(_ index: Int) {
        guard recipe.instructions.indices.contains(index) else { return }
        isFinished = false
        currentStepIndex = index
        voiceFollowStepChange()
    }

    // MARK: - Ingredient state

    public func toggleIngredient(_ id: UUID) {
        if !checkedIngredientIDs.insert(id).inserted { checkedIngredientIDs.remove(id) }
    }
}

/// Voice command surface (US-40 / AC-40.5, CL-83): the hands-free control methods.
extension CookModeViewModel: VoiceCommandHandler {}
