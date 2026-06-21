import Foundation
import CryptoKit

/// **Central / Authenticator entry point.**
///
/// Create this object after the user scans the QR code displayed by
/// `SecureChannelView` on the peer device. Parse the deep link, extract the
/// service and characteristic IDs, then call `start()`.
///
/// ```swift
/// // After scanning "snc://?serviceID=...&characteristicID=..."
/// if let (serviceID, characteristicID) = SecureChannelAuthenticator.parseQRPayload(url) {
///     let authenticator = SecureChannelAuthenticator(
///         serviceID: serviceID,
///         characteristicID: characteristicID,
///         configuration: SecureChannelConfiguration(payloadToShare: myToken),
///         delegate: self
///     )
///     authenticator.start()
/// }
/// ```
public final class SecureChannelAuthenticator {

    private var central: SecureChannelCentral?

    private let serviceID: String
    private let characteristicID: String
    private let configuration: SecureChannelConfiguration
    private weak var delegate: SecureChannelAuthenticatorDelegate?

    public init(
        serviceID: String,
        characteristicID: String,
        configuration: SecureChannelConfiguration,
        delegate: SecureChannelAuthenticatorDelegate?
    ) {
        self.serviceID = serviceID
        self.characteristicID = characteristicID
        self.configuration = configuration
        self.delegate = delegate
    }

    /// Start scanning for the peripheral and initiate the handshake.
    public func start() {
        central = SecureChannelCentral(
            serviceID: serviceID,
            characteristicID: characteristicID,
            configuration: configuration,
            delegate: delegate
        )
    }

    // MARK: - QR deep-link parsing

    /// Parses the `snc://` deep link encoded in the QR code.
    ///
    /// - Returns: `(serviceID, characteristicID)` or `nil` if the URL is invalid.
    public static func parseQRPayload(_ url: URL) -> (serviceID: String, characteristicID: String)? {
        guard
            url.scheme == "snc",
            let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
            let serviceID = components.queryItems?.first(where: { $0.name == "serviceID" })?.value,
            let characteristicID = components.queryItems?.first(where: { $0.name == "characteristicID" })?.value
        else { return nil }
        return (serviceID, characteristicID)
    }
}
