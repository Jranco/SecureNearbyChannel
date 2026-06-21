import Foundation
import CryptoKit

// MARK: - Client (Peripheral) delegate

/// Callbacks for the peripheral / client side of the secure channel.
public protocol SecureChannelClientDelegate: AnyObject {
    /// Called when the ECDH handshake succeeded and the payload was delivered to
    /// the authenticator. `symmetricKey` is the AES-256 key derived from the
    /// handshake and can be used for subsequent encrypted communication.
    func secureChannelClientDidEstablish(symmetricKey: SymmetricKey)

    /// Called when the session could not be established.
    func secureChannelClientDidFail(error: Error)
}

// MARK: - Authenticator (Central) delegate

/// Callbacks for the central / authenticator side of the secure channel.
public protocol SecureChannelAuthenticatorDelegate: AnyObject {
    /// Called when the ECDH handshake succeeded and the peer's payload has been
    /// decrypted. `symmetricKey` is the AES-256 key derived from the handshake.
    func secureChannelAuthenticatorDidEstablish(symmetricKey: SymmetricKey, peerPayload: Data)

    /// Called when the session could not be established.
    func secureChannelAuthenticatorDidFail(error: Error)
}

// MARK: - Errors

public enum SecureChannelError: Error {
    /// The QR code URL is missing required parameters (serviceID / characteristicID).
    case invalidQRPayload
    /// The ECDH timestamp echo did not match — possible replay / MITM attempt.
    case handshakeMismatch
    /// BLE or crypto operation failed.
    case transportFailure(underlyingError: Error)
    /// Generic fallback.
    case unknown
}
