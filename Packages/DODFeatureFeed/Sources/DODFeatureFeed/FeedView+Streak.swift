import DODDesignSystem
import DODSupport
import SwiftUI

/// DUT-972 — the weekly cook streak card above the feed. Shown only once a
/// streak exists, so new cooks don't get a nag on their first open.
extension FeedView {
    @ViewBuilder var streakCard: some View {
        if let streakStatus, streakStatus != StreakNudge.Status.none {
            StreakStatusCard(status: streakStatus)
                .background(
                    DODColor.surfaceElevated,
                    in: RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous)
                )
                .padding(.horizontal, DODSpacing.md)
                .padding(.top, DODSpacing.md)
                .accessibilityIdentifier("dod.feed.streakCard")
        }
    }

    func loadStreak() async {
        streakStatus = StreakNudge.status(await viewModel.cookLogs(), asOf: Date())
    }
}
