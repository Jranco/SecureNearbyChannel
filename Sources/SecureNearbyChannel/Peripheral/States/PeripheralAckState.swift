import Foundation
import CoreBluetooth
import CryptoKit
import OSLog

private let logger = Logger(subsystem: "SecureNearbyChannel", category: "PeripheralAck")

/// Receives the SYN, responds with ACK (including the peripheral's ephemeral
/// public key), then derives the shared symmetric key and transitions to
/// `PeripheralSharingPayloadState`.
class PeripheralAckState: PeripheralBaseState {

    private var receiveBuffer = Data()
    private let privateKey: P256.KeyAgreement.PrivateKey
    private var peerPublicKey: Data?

    private var symmetricKey: SymmetricKey? {
        guard
            let peerData = peerPublicKey,
            let peerKey = try? P256.KeyAgreement.PublicKey(rawRepresentation: peerData),
            let sharedSecret = try? privateKey.sharedSecretFromKeyAgreement(with: peerKey)
        else { return nil }

        return sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: context?.configuration.hkdfSalt ?? Data("snc-v1".utf8),
            sharedInfo: Data(),
            outputByteCount: 32
        )
    }

    override init(
        peripheralManager: CBPeripheralManager,
        transferCharacteristic: CBMutableCharacteristic?,
        connectedCentral: CBCentral?
    ) {
        self.privateKey = P256.KeyAgreement.PrivateKey()
        super.init(
            peripheralManager: peripheralManager,
            transferCharacteristic: transferCharacteristic,
            connectedCentral: connectedCentral
        )
    }

    override func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for request in requests {
            guard let value = request.value, let str = String(data: value, encoding: .utf8) else { continue }

            if str == kEOFMarker {
                peripheral.respond(to: request, withResult: .success)
                processReceivedSyn()
            } else {
                receiveBuffer.append(value)
                peripheral.respond(to: request, withResult: .success)
            }
        }
    }

    override func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {
        sendDataIfNeeded()
    }

    override func didFinishSendingData() {
        guard let key = symmetricKey else {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.unknown)
            return
        }
        context?.changeState(PeripheralSharingPayloadState(
            peripheralManager: peripheralManager,
            transferCharacteristic: transferCharacteristic,
            connectedCentral: connectedCentral,
            symmetricKey: key
        ))
    }

    private func processReceivedSyn() {
        guard
            let dto = try? JSONDecoder().decode(SecureChannelMessageDTO.self, from: receiveBuffer),
            let syn = try? JSONDecoder().decode(SecureChannelSynPayload.self, from: dto.payload)
        else {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.handshakeMismatch)
            return
        }

        peerPublicKey = syn.publicKey

        let ack = SecureChannelAckPayload(
            timestamp: syn.timestamp + 1,
            publicKey: privateKey.publicKey.rawRepresentation
        )
        guard let ackData = try? JSONEncoder().encode(ack) else { return }
        let ackDTO = SecureChannelMessageDTO(messageType: .ack, payload: ackData)
        guard let encoded = try? JSONEncoder().encode(ackDTO) else { return }

        responseData = encoded
        sendDataIfNeeded()
    }
}
