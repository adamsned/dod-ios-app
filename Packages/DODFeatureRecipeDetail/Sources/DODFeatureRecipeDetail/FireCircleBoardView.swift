import DODSupport
import Foundation
import SwiftUI

/// DUT-2902 - the Fire Circle board: one row per peer's cook.
struct FireCircleBoardView: View {
    let board: FireCircleBoard

    var body: some View {
        Group {
            if board.cooks.isEmpty {
                Text("No one else is cooking yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                TimelineView(.periodic(from: .now, by: 1)) { context in
                    VStack(spacing: 12) {
                        ForEach(board.sorted(now: context.date)) { cook in
                            FireCircleBoardRow(cook: cook, now: context.date)
                        }
                    }
                }
            }
        }
        .accessibilityIdentifier("fireCircleBoard")
    }

    /// m:ss under an hour, h:mm:ss otherwise.
    nonisolated static func clock(_ seconds: Int) -> String {
        let total = max(0, seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 { return String(format: "%d:%02d:%02d", hours, minutes, secs) }
        return String(format: "%d:%02d", minutes, secs)
    }

    /// Row label: Done, Paused, or the live countdown.
    nonisolated static func status(for cook: FireCircleCook, now: Date) -> String {
        if cook.isCompleted { return "Done" }
        if cook.isPaused { return "Paused" }
        return clock(cook.remaining(now: now))
    }
}

private struct FireCircleBoardRow: View {
    let cook: FireCircleCook
    let now: Date

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(cook.cookName).font(.headline)
                Text(cook.recipeTitle).font(.subheadline)
                Text(cook.stepText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(FireCircleBoardView.status(for: cook, now: now))
                .font(.title2.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}
