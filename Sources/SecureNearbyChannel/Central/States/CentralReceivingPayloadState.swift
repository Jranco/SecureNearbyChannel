import Foundation
import CoreBluetooth
import CryptoKit

/// Sends an encrypted request for the peer's payload, decrypts the response,
/// and reports success via the context.
class CentralReceivingPayloadState: CentralBaseState {

    private let peripheral: CBPeripheral
    private let service: CBService
    private let characteristic: CBCharacteristic
    private let symmetricKey: SymmetricKey
    private var receiveBuffer = Data()

    init(
        peripheral: CBPeripheral,
        service: CBService,
        characteristic: CBCharacteristic,
        symmetricKey: SymmetricKey
    ) {
        self.peripheral = peripheral
        self.service = service
        self.characteristic = characteristic
        self.symmetricKey = symmetricKey
    }

    override func start() {
        // Encrypt a request message so the peer can verify we share the same key.
        guard
            let requestData = "request-payload".data(using: .utf8),
            let encrypted = encrypt(requestData),
            let ownPayload = context?.configuration.payloadToShare,
            let encryptedOwnPayload = encrypt(ownPayload)
        else { return }

        // Send our own payload alongside the request so the peer can store it.
        let dto = SecureChannelMessageDTO(messageType: .requestPayload, payload: encrypted)
        sendDTO(dto, toPeripheral: peripheral, forCharacteristic: characteristic)
    }

    override func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil, let data = characteristic.value else { return }

        if let str = String(data: data, encoding: .utf8), str == kEOFMarker {
            processPayload()
        } else {
            receiveBuffer.append(data)
        }
    }

    private func processPayload() {
        guard
            let dto = try? JSONDecoder().decode(SecureChannelMessageDTO.self, from: receiveBuffer),
            let decryptedPayload = decrypt(dto.payload)
        else {
            context?.didFailToEstablishSecureChannel(error: SecureChannelError.unknown)
            return
        }
        context?.didEstablishSecureChannel(symmetricKey: symmetricKey, peerPayload: decryptedPayload)
    }

    // MARK: - Crypto helpers

    private func encrypt(_ data: Data) -> Data? {
        try? AES.GCM.seal(data, using: symmetricKey).combined
    }

    private func decrypt(_ data: Data) -> Data? {
        try? AES.GCM.open(.init(combined: data), using: symmetricKey)
    }
}
