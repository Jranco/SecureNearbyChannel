import Foundation
import CryptoKit

/// Configuration for a secure nearby-channel session.
public struct SecureChannelConfiguration {

    /// The raw payload this device will share with the peer once the secure
    /// channel is established (e.g. a public key, a token, a certificate).
    public var payloadToShare: Data

    /// Salt fed into the HKDF key-derivation step after the ECDH handshake.
    /// Both sides must use the same salt; defaults to `"snc-v1"`.
    public var hkdfSalt: Data

    public init(
        payloadToShare: Data,
        hkdfSalt: Data = Data("snc-v1".utf8)
    ) {
        self.payloadToShare = payloadToShare
        self.hkdfSalt = hkdfSalt
    }
}
