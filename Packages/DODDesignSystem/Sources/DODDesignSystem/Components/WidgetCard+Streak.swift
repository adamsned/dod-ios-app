import SwiftUI

// DUT-2113 — home-screen Cook-Streak cards. Like `WidgetCard.TipCard` they paint
// NO inner background: the widget's `containerBackground(for: .widget)` owns it.
extension WidgetCard {

    /// The current cooking streak as a square card: flame, number, caption.
    public struct StreakSmall: View {

        public let streak: Int

        public init(streak: Int) {
            self.streak = streak
        }

        public var body: some View {
            VStack(spacing: DODSpacing.xxs) {
                Image(systemName: "flame.fill")
                    .font(.system(.largeTitle))
                    .foregroundStyle(DODColor.burntOrange)
                Text("\(streak)")
                    .font(.system(.largeTitle, weight: .bold))
                    .foregroundStyle(DODColor.label)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("day streak")
                    .font(.system(.caption))
                    .foregroundStyle(DODColor.label)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(DODSpacing.md)
        }
    }
}

extension WidgetCard {

    /// Shown before the first cook: flame plus an invitation to start.
    public struct StreakEmpty: View {

        public init() {}

        public var body: some View {
            VStack(spacing: DODSpacing.xs) {
                Image(systemName: "flame.fill")
                    .font(.system(.largeTitle))
                    .foregroundStyle(DODColor.burntOrange)
                Text("Start your first cook")
                    .font(.system(.subheadline, weight: .semibold))
                    .foregroundStyle(DODColor.label)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .padding(DODSpacing.md)
        }
    }
}

#Preview("Streak — empty") {
    WidgetCard.StreakEmpty()
        .frame(width: 158, height: 158)
}

#Preview("Streak — small") {
    WidgetCard.StreakSmall(streak: 4)
        .frame(width: 158, height: 158)
}
