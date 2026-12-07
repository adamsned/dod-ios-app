import DODSupport
import SwiftUI

/// DUT-1001 — join the campsite's Fire Circle from Cook Mode: this cook's timers show on nearby phones over Bluetooth and
/// Wi-Fi (no internet), and theirs show here. Leaving Cook Mode leaves the circle (`CookModeViewModel.endCookMode`).
struct FireCircleSheet: View {
    let viewModel: CookModeViewModel
    @AppStorage("dod.fireCircle.cookName") private var cookName = ""
    @Environment(\.dismiss) private var dismiss

    private var trimmedName: String { cookName.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    TextField("Your name", text: $cookName)
                        .accessibilityIdentifier("fireCircleName")
                    Toggle(
                        "Share my timers nearby",
                        isOn: Binding(get: { viewModel.fireCircle?.isOn ?? false }, set: { setJoined($0) })
                    )
                    .disabled(trimmedName.isEmpty)
                    .accessibilityIdentifier("fireCircleJoin")
                } footer: {
                    Text("Phones at the same fire see each other's timers. No internet needed.")
                }
                if let session = viewModel.fireCircle, session.isOn {
                    Section("Around the fire") {
                        FireCircleBoardView(board: session.board)
                    }
                }
            }
            .navigationTitle("Fire Circle")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func setJoined(_ joined: Bool) {
        viewModel.fireCircle?.leave()
        viewModel.fireCircle = nil
        #if canImport(MultipeerConnectivity)
        guard joined else { return }
        let session = FireCircleSession(transport: MultipeerFireCircleTransport(), cookName: trimmedName)
        session.join()
        viewModel.fireCircle = session
        #endif
    }
}
