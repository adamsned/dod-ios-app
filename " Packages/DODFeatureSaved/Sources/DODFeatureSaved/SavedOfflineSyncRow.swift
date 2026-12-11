import DODSupport
import SwiftUI

struct SavedOfflineSyncRow: View {
    let status: OfflineSyncStatus
    let isDownloadingAll: Bool
    let onDownloadAll: () -> Void
    @AppStorage(OfflineSettings.keepSavedOfflineKey) private var keepOffline = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Keep saved recipes available offline", isOn: $keepOffline)
            HStack {
                Text(status.label)
                    .accessibilityIdentifier("saved.offlineSync.status")
                Spacer()
                if !status.isComplete {
                    Button(isDownloadingAll ? "Downloading…" : "Download all now", action: onDownloadAll)
                        .disabled(isDownloadingAll)
                        .accessibilityIdentifier("saved.offlineSync.downloadAll")
                }
            }
            .font(.footnote)
        }
        .padding(.horizontal)
    }
}

extension SavedOfflineSyncRow {
    static func showsDownloadAll(_ status: OfflineSyncStatus) -> Bool {
        !status.isComplete
    }
}