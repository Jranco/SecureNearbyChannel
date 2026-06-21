import SwiftUI
import CryptoKit
import SecureNearbyChannel

/// The "share" side. Embeds the package's `SecureChannelView`, which advertises
/// over BLE and renders the pairing QR code, and reports the derived key.
struct PeripheralDemoView: View {
    @StateObject private var model = PeripheralDemoModel()

    var body: some View {
        VStack(spacing: 20) {
            SecureChannelView(
                configuration: SecureChannelConfiguration(
                    payloadToShare: Data("peripheral-demo-token".utf8)
                ),
                delegate: model
            )

            if let key = model.establishedKeyHex {
                ResultCard(
                    title: "Channel established",
                    lines: ["Derived AES-256 key", key],
                    color: .green,
                    systemImage: "checkmark.shield.fill"
                )
            } else if let error = model.errorText {
                ResultCard(
                    title: "Failed",
                    lines: [error],
                    color: .red,
                    systemImage: "xmark.circle.fill"
                )
            }
        }
        .padding()
        .navigationTitle("Share")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Bridges the package's client delegate callbacks into observable UI state.
final class PeripheralDemoModel: ObservableObject, SecureChannelClientDelegate {
    @Published var establishedKeyHex: String?
    @Published var errorText: String?

    func secureChannelClientDidEstablish(symmetricKey: SymmetricKey) {
        let hex = symmetricKey.hexString
        DispatchQueue.main.async {
            self.establishedKeyHex = hex
            self.errorText = nil
        }
    }

    func secureChannelClientDidFail(error: Error) {
        let text = String(describing: error)
        DispatchQueue.main.async {
            self.errorText = text
        }
    }
}
