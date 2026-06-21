import SwiftUI

/// **Peripheral / Client entry point.**
///
/// Embed this view in your UI on the device that wants to be paired.
/// It advertises a BLE service, shows a QR code encoding the service IDs,
/// performs the ECDH handshake when a central connects, and delivers the
/// configured payload securely.
///
/// ```swift
/// SecureChannelView(
///     configuration: SecureChannelConfiguration(payloadToShare: myPublicKeyData),
///     delegate: self
/// )
/// ```
public struct SecureChannelView: View {

    @StateObject private var viewModel: SecureChannelViewModel

    /// - Parameters:
    ///   - configuration: What payload to share and crypto parameters.
    ///   - delegate: Receives success/failure callbacks.
    public init(
        configuration: SecureChannelConfiguration,
        delegate: SecureChannelClientDelegate?
    ) {
        _viewModel = StateObject(wrappedValue: SecureChannelViewModel(
            configuration: configuration,
            delegate: delegate
        ))
    }

    public var body: some View {
        content
            .onAppear { viewModel.start() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.viewState {
        case .loading:
            ProgressView("Initialising Bluetooth…")

        case .ready(let serviceID, let characteristicID):
            VStack(spacing: 16) {
                Text("Scan with the other device")
                    .font(.headline)
                QRCodeView(serviceID: serviceID, characteristicID: characteristicID)
                    .frame(width: 220, height: 220)
            }
            .padding()

        case .established:
            VStack(spacing: 12) {
                Image(systemName: "checkmark.shield.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.green)
                Text("Secure channel established")
                    .font(.headline)
            }

        case .failed:
            VStack(spacing: 12) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 56))
                    .foregroundColor(.red)
                Text("Connection failed. Please try again.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
            }
            .padding()
        }
    }
}
