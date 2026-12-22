import DODIntelligence
import DODSupport
import SwiftUI

extension EnvironmentValues {
    /// DUT-1008 — on-device caption for "Share Your Win"; the App injects it. `nil` keeps the stock caption.
    @Entry public var momentCaptioner: (@Sendable (MomentCaptionRequest) async -> String?)?
}

extension CookJournalEntryView {
    /// The drafted caption with the dish and attribution, or `fallback` when the model gave nothing.
    static func shareCaption(drafted: String?, entry: CookLogEntry, fallback: String) -> String {
        guard let drafted, !drafted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return fallback }
        return CookMomentShareTextFormatter.text(caption: drafted, entry: entry) + "\n" + CookWinCardContent.attribution
    }
}
