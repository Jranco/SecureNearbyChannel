import Foundation

// MARK: - Wire messages

struct SecureChannelMessageDTO: Codable {
    var messageType: MessageType
    var payload: Data
}

extension SecureChannelMessageDTO {
    enum MessageType: String, Codable, CaseIterable {
        /// Initiates the ECDH handshake; carries the sender's ephemeral public key.
        case syn
        /// Acknowledges SYN; carries the responder's ephemeral public key.
        case ack
        /// Authenticator requests the peripheral's payload (message is encrypted).
        case requestPayload
        /// Peripheral delivers its encrypted payload.
        case deliverPayload
    }
}

// MARK: - Handshake payloads

struct SecureChannelSynPayload: Codable {
    /// Unix timestamp used as a nonce / replay guard.
    var timestamp: TimeInterval
    /// Raw P-256 public key bytes.
    var publicKey: Data
}

struct SecureChannelAckPayload: Codable {
    /// Must equal SYN timestamp + 1 to confirm liveness.
    var timestamp: TimeInterval
    /// Raw P-256 public key bytes.
    var publicKey: Data
}

// MARK: - BLE framing helper

/// A marker sent after every logical message to signal end-of-frame.
let kEOFMarker = "EOF"
