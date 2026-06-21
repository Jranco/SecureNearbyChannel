import Foundation
import CoreBluetooth
import CryptoKit

/// Sends the ECDH SYN, waits for the ACK, derives the shared symmetric key,
/// then hands off to `CentralReceivingPayloadState`.
class CentralSynState: CentralBaseState {

    private let peripheral: CBPeripheral
    private let service: CBService
    private let characteristic: CBCharacteristic
    private let privateKey: P256.KeyAgreement.PrivateKey
    private let synTimestamp: TimeInterval
    private var receiveBuffer = Data()
    private var peerPublicKey: Data?

    private var symmetricKey: SymmetricKey? {
        guard
            let peerPublicKeyData = peerPublicKey,
            let peerKey = try? P256.KeyAgreement.PublicKey(rawRepresentation: peerPublicKeyData),
            let sharedSecret = try? privateKey.sharedSecretFromKeyAgreement(with: peerKey)
        else { return nil }

        return sharedSecret.hkdfDerivedSymmetricKey(
            using: SHA256.self,
            salt: context?.configuration.hkdfSalt ?? Data("snc-v1".utf8),
            sharedInfo: Data(),
            outputByteCount: 32
        )
    }

    init(peripheral: CBPeripheral, service: CBService, characteristic: CBCharacteristic) {
        self.peripheral = peripheral
        self.service = service
        self.characteristic = characteristic
        self.privateKey = P256.KeyAgreement.PrivateKey()
        self.synTimestamp = Date().timeIntervalSince1970
    }

    override func start() {
        let payload = SecureChannelSynPayload(
            timestamp: synTimestamp,
            publicKey: privateKey.publicKey.rawRepresentation
        )
        guard let encoded = try? JSONEncoder().encode(payload) else { return }
        let dto = SecureChannelMessageDTO(messageType: .syn, payload: encoded)
        sendDTO(dto, toPeripheral: peripheral, forCharacteristic: characteristic)
    }

    override func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error = error {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.transportFailure(underlyingError: error))
        }
    }

    override func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }

        if let str = String(data: data, encoding: .utf8), str == kEOFMarker {
            processAck()
        } else {
            receiveBuffer.append(data)
        }
    }

    private func processAck() {
        guard
            let dto = try? JSONDecoder().decode(SecureChannelMessageDTO.self, from: receiveBuffer),
            let ack = try? JSONDecoder().decode(SecureChannelAckPayload.self, from: dto.payload),
            ack.timestamp == synTimestamp + 1
        else {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.handshakeMismatch)
            return
        }
        peerPublicKey = ack.publicKey
        guard let key = symmetricKey else {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.unknown)
            return
        }
        context?.changeState(CentralReceivingPayloadState(
            peripheral: peripheral,
            service: service,
            characteristic: characteristic,
            symmetricKey: key
        ))
    }
}
