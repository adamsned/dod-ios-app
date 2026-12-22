import DODDesignSystem
import DODDomain
import SwiftUI

/// DUT-117 — the pinned "Recipe of the Day" hero card at the top of the feed.
/// DUT-2894 — "Article of the Day" when the pick is an article.
struct RecipeOfTheDayCard: View {
    let item: RecipeListItem
    var isArticle = false
    let onTap: () -> Void
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    /// DUT-2894 — "Recipe of the Day" / "Article of the Day" (the eyebrow shows
    /// it uppercased; VoiceOver reads it as written).
    nonisolated static func label(isArticle: Bool) -> String {
        isArticle ? "Article of the Day" : "Recipe of the Day"
    }

    nonisolated static let fallbackHook = "Today's pick from the kitchen"
    nonisolated static let maxHookLength = 90

    /// First sentence of the excerpt, trimmed. Falls back to a fixed line when the
    /// excerpt is empty or longer than `maxHookLength`.
    nonisolated static func hook(for item: RecipeListItem) -> String {
        let trimmed = item.excerpt.trimmingCharacters(in: .whitespacesAndNewlines)
        let firstSentence =
            trimmed
            .split(separator: ".", maxSplits: 1, omittingEmptySubsequences: true)
            .first.map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        guard !firstSentence.isEmpty, firstSentence.count <= maxHookLength else {
            return fallbackHook
        }
        return firstSentence
    }

    var body: some View {
        Button(action: onTap) {
            layout
                .clipShape(RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous)
                        .stroke(DODColor.burntOrange, lineWidth: 2)
                )
        }
        .buttonStyle(.dodPressable)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(Self.label(isArticle: isArticle)): \(item.title). \(Self.hook(for: item))")
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("dod.feed.recipe-of-the-day")
    }
}

extension RecipeOfTheDayCard {
    /// DUT-2920 — iPad puts the photo beside the text so it isn't cropped to a strip; iPhone stays stacked.
    @ViewBuilder
    fileprivate var layout: some View {
        if horizontalSizeClass == .regular {
            HStack(spacing: 0) {
                heroImageLayer(height: 300)
                textOverlay
                    .frame(maxWidth: 340, maxHeight: .infinity)
                    .background(DODColor.surfaceElevated)
            }
            .frame(height: 300)
        } else {
            ZStack(alignment: .bottomLeading) {
                heroImageLayer(height: 220)
                textOverlay
            }
        }
    }

    fileprivate func heroImageLayer(height: CGFloat) -> some View {
        ReliableImage(url: item.heroImage) { phase in
            switch phase {
            case .empty:
                LoadingSkeleton(cornerRadius: 0)
            case .success(let image):
                image.resizable().scaledToFill()
            case .failure:
                Image(systemName: "photo")
                    .font(.system(size: 40))
                    .foregroundStyle(DODColor.labelSecondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(DODColor.surface)
            }
        }
        .frame(height: height)
        .frame(maxWidth: .infinity)
        .clipped()
    }
}

extension RecipeOfTheDayCard {
    fileprivate var textOverlay: some View {
        VStack(alignment: .leading, spacing: DODSpacing.xxs) {
            Text(Self.label(isArticle: isArticle).uppercased())
                .dodFont(DODType.caption)
                .foregroundStyle(DODColor.burntOrange)
            Text(item.title)
                .dodFont(DODType.displayMedium)
                .foregroundStyle(DODColor.label)
                .lineLimit(2)
            Text(Self.hook(for: item))
                .dodFont(DODType.body)
                .foregroundStyle(DODColor.labelSecondary)
                .lineLimit(2)
        }
        .padding(DODSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DODColor.surfaceElevated.opacity(0.92))
    }
}
