import DODDesignSystem
import DODSupport
import SwiftUI

/// DUT-323 — a celebratory moment surfaced after a logged cook. Graduating the
/// whole First Cookout path is the bigger beat (it's the first-win → identity
/// payoff), so it takes priority over a plain rank-up.
public enum CookCelebration: Equatable, Identifiable, Sendable {
    /// A logged cook bumped the cook up a rank on the ladder.
    case rankUp(CookRank)
    /// A logged cook completed the whole First Cookout path (every rung cooked).
    case graduatedFirstCookout
    /// The user's very first logged cook, off ANY recipe (DUT-983). The identity
    /// moment: distinct from a routine rank-up.
    case firstCookEver
    /// DUT-974 — a recipe was cooked its 3rd time: it's the user's own.
    case ownedIt(title: String)
    /// DUT-964: a logged cook cleared a ladder rung (or unlocked the campfire).
    case rungMilestone(RungMilestone)

    public var id: String {
        switch self {
        case .rankUp(let rank): return "rank-\(rank.threshold)"
        case .graduatedFirstCookout: return "graduated"
        case .firstCookEver: return "first-cook-ever"
        case .ownedIt(let title): return "owned-\(title)"
        case .rungMilestone(.campfireUnlocked): return "rung-campfire-unlocked"
        case .rungMilestone(.graduated): return "rung-graduated"
        case .rungMilestone(.rungCleared(let cleared, _)): return "rung-\(cleared.recipeID)"
        }
    }
}

/// The celebration sheet, presented when `FeedViewModel.celebration` is set —
/// the moment that makes the transformation *felt* instead of a silent journal
/// increment. T-912 / DUT-551 (CL-306) — `public` so the app-level Cooking Tools
/// hub, which now presents "Your First Cookout" (the flow that logs the cook
/// and earns the celebration), can render it too.
public struct CookCelebrationView: View {

    let celebration: CookCelebration
    let onDismiss: () -> Void

    /// DUT — bump on appear to fire a one-shot success haptic (mirrors the
    /// `Snackbar` appear-trigger pattern). Graduating the First Cookout path is
    /// the app's emotional peak, so the moment should be *felt*, not just seen.
    @State private var appearTick = 0
    /// DUT-971 — swaps the sheet to the "wipe, oil, done" pan-care coach.
    @State private var showsPanCare = false

    public init(celebration: CookCelebration, onDismiss: @escaping () -> Void) {
        self.celebration = celebration
        self.onDismiss = onDismiss
    }

    public var body: some View {
        if showsPanCare {
            PanCareCoachView(
                onLogCare: {
                    PanCareStore().logCare(at: Date())
                    onDismiss()
                },
                onSkip: onDismiss
            )
        } else {
            celebrationBody
        }
    }

    private var celebrationBody: some View {
        // Scrolls at large text; at default sizes the min height keeps the Spacers centering it.
        GeometryReader { proxy in
            ScrollView {
                celebrationContent.frame(minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .background(DODColor.surface.ignoresSafeArea())
        .sensoryFeedback(.success, trigger: appearTick)
        .onAppear { appearTick &+= 1 }
    }

    private var celebrationContent: some View {
        VStack(spacing: DODSpacing.md) {
            Spacer()
            // The celebratory message — combined into a single VO element so it
            // reads eyebrow + title + subtitle in one swipe. The dismiss CTA is
            // kept OUTSIDE this group so `.combine` can't swallow its action.
            VStack(spacing: DODSpacing.md) {
                Text(emoji)
                    .font(.system(size: 88))
                    .accessibilityHidden(true)
                Text(eyebrow)
                    .dodFont(DODType.caption)
                    .foregroundStyle(DODColor.burntOrange)
                    .textCase(.uppercase)
                    .tracking(2)
                Text(title)
                    .dodFont(DODType.displayMedium)
                    .foregroundStyle(DODColor.label)
                    .multilineTextAlignment(.center)
                Text(subtitle)
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.labelSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, DODSpacing.md)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Button(buttonTitle) { onDismiss() }
                .dodProminentButton()
                .tint(DODColor.burntOrange)
                .accessibilityIdentifier("dod.celebration.dismiss")
            Button("Quick pan care") { showsPanCare = true }
                .accessibilityIdentifier("dod.celebration.panCare")
        }
        .padding(DODSpacing.xl)
        .frame(maxWidth: .infinity)
    }

    private var emoji: String {
        switch celebration {
        case .rankUp(let rank): return rank.emoji
        case .graduatedFirstCookout: return "🎓"
        case .firstCookEver: return "🔥"
        case .ownedIt: return "🏆"
        case .rungMilestone: return "🪜"
        }
    }

    private var eyebrow: String {
        switch celebration {
        case .rankUp: return "Rank up"
        case .graduatedFirstCookout: return "Path complete"
        case .firstCookEver: return "First cook ever"
        case .ownedIt: return "You own it"
        case .rungMilestone: return "Level up"
        }
    }

    private var title: String {
        switch celebration {
        case .rankUp(let rank): return "You're a \(rank.title)"
        case .graduatedFirstCookout: return "You're a Dutch Oven Cook"
        case .firstCookEver: return "You're one of us now"
        case .ownedIt(let name): return "\(name) is yours now"
        case .rungMilestone(let milestone):
            switch milestone {
            case .rungCleared(let cleared, _): return "\(cleared.dishTitle) cleared"
            case .campfireUnlocked: return "The campfire is unlocked"
            case .graduated: return "You finished the path"
            }
        }
    }

    private var subtitle: String {
        switch celebration {
        case .rankUp(let rank):
            // The top rung gets its own line — derived from `ranks.last`, not the
            // name, so a retune of `CookProgression.ranks` keeps working.
            let isTopRung = rank.threshold == CookProgression.ranks.last?.threshold
            return isTopRung
                ? "You climbed the whole path. You made it to the top. 👑"
                : "Every cook makes you better. Keep the fire going."
        case .graduatedFirstCookout:
            return "You cooked every dish on the path, from your first cookout to the "
                + "campfire. That's not beginner stuff anymore."
        case .firstCookEver:
            return "You just fed someone in cast iron. You're one of us now."
        case .ownedIt:
            return "Three cooks in. You can pull this off relaxed on a busy Tuesday, no recipe open."
        case .rungMilestone(let milestone):
            switch milestone {
            case .rungCleared(_, let next): return "Next rung: \(next.dishTitle). \(next.forgivingNote)"
            case .campfireUnlocked: return "You've got a win at home. Now take it outdoors when you're ready."
            case .graduated: return "Every rung cooked, from home to the campfire."
            }
        }
    }

    private var buttonTitle: String {
        switch celebration {
        case .rankUp: return "Keep Cooking"
        case .graduatedFirstCookout: return "What's Next"
        case .firstCookEver: return "Keep Cooking"
        case .ownedIt: return "Keep Cooking"
        case .rungMilestone: return "Keep Climbing"
        }
    }
}
