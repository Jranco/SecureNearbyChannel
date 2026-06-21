import SwiftUI
import CryptoKit
import SecureNearbyChannel

/// The "scan" side. Reads the peer's QR code, parses the `snc://` deep link,
/// and drives `SecureChannelAuthenticator` through the handshake.
struct CentralDemoView: View {
    @StateObject private var model = CentralDemoModel()

    var body: some View {
        VStack(spacing: 16) {
            switch model.phase {
            case .scanning:
                Text("Point at the other device's QR code")
                    .font(.headline)
                QRScannerView { code in model.handleScanned(code) }
                    .frame(maxWidth: .infinity)
                    .frame(height: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

            case .connecting:
                Spacer()
                ProgressView("Establishing secure channel…")
                Spacer()

            case let .established(keyHex, payload):
                Spacer()
                ResultCard(
                    title: "Channel established",
                    lines: ["Peer payload", payload, "Derived AES-256 key", keyHex],
                    color: .green,
                    systemImage: "checkmark.shield.fill"
                )
                retryButton
                Spacer()

            case let .failed(text):
                Spacer()
                ResultCard(
                    title: "Failed",
                    lines: [text],
                    color: .red,
                    systemImage: "xmark.circle.fill"
                )
                retryButton
                Spacer()
            }
        }
        .padding()
        .navigationTitle("Scan")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var retryButton: some View {
        Button("Scan again") { model.reset() }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
    }
}

/// Bridges QR parsing + the authenticator delegate into observable UI state.
final class CentralDemoModel: ObservableObject, SecureChannelAuthenticatorDelegate {
    enum Phase {
        case scanning
        case connecting
        case established(keyHex: String, payload: String)
        case failed(String)
    }

    @Published var phase: Phase = .scanning

    private var authenticator: SecureChannelAuthenticator?
    private var didStart = false

    func handleScanned(_ code: String) {
        guard !didStart,
              let url = URL(string: code),
              let ids = SecureChannelAuthenticator.parseQRPayload(url)
        else { return }

        didStart = true
        phase = .connecting

        let auth = SecureChannelAuthenticator(
            serviceID: ids.serviceID,
            characteristicID: ids.characteristicID,
            configuration: SecureChannelConfiguration(
                payloadToShare: Data("central-demo-token".utf8)
            ),
            delegate: self
        )
        authenticator = auth
        auth.start()
    }

    func reset() {
        didStart = false
        authenticator = nil
        phase = .scanning
    }

    func secureChannelAuthenticatorDidEstablish(symmetricKey: SymmetricKey, peerPayload: Data) {
        let hex = symmetricKey.hexString
        let payload = String(data: peerPayload, encoding: .utf8) ?? peerPayload.hexString
        DispatchQueue.main.async {
            self.phase = .established(keyHex: hex, payload: payload)
        }
    }

    func secureChannelAuthenticatorDidFail(error: Error) {
        let text = String(describing: error)
        DispatchQueue.main.async {
            self.phase = .failed(text)
        }
    }
}
