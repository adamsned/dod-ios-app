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

#Preview("Streak — small") {
    WidgetCard.StreakSmall(streak: 4)
        .frame(width: 158, height: 158)
}
