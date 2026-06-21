import Foundation
import CoreBluetooth
import CryptoKit
import OSLog

private let logger = Logger(subsystem: "SecureNearbyChannel", category: "PeripheralSharing")

/// Waits for the central's encrypted request, then sends back the peripheral's
/// encrypted payload and signals completion.
class PeripheralSharingPayloadState: PeripheralBaseState {

    private let symmetricKey: SymmetricKey
    private var receiveBuffer = Data()

    init(
        peripheralManager: CBPeripheralManager,
        transferCharacteristic: CBMutableCharacteristic?,
        connectedCentral: CBCentral?,
        symmetricKey: SymmetricKey
    ) {
        self.symmetricKey = symmetricKey
        super.init(
            peripheralManager: peripheralManager,
            transferCharacteristic: transferCharacteristic,
            connectedCentral: connectedCentral
        )
    }

    override var context: PeripheralContextProtocol? {
        didSet {
            // Pre-encrypt the payload as soon as we have a context.
            guard let payload = context?.configuration.payloadToShare,
                  let encrypted = encrypt(payload) else { return }
            let dto = SecureChannelMessageDTO(messageType: .deliverPayload, payload: encrypted)
            responseData = (try? JSONEncoder().encode(dto)) ?? Data()
        }
    }

    override func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for request in requests {
            guard let value = request.value, let str = String(data: value, encoding: .utf8) else { continue }

            if str == kEOFMarker {
                peripheral.respond(to: request, withResult: .success)
                // Verify the request is well-formed, then send our payload.
                if let dto = try? JSONDecoder().decode(SecureChannelMessageDTO.self, from: receiveBuffer),
                   dto.messageType == .requestPayload {
                    sendDataIfNeeded()
                }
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
        context?.didEstablishSecureChannel(symmetricKey: symmetricKey)
    }

    // MARK: - Crypto helpers

    private func encrypt(_ data: Data) -> Data? {
        try? AES.GCM.seal(data, using: symmetricKey).combined
    }
}
