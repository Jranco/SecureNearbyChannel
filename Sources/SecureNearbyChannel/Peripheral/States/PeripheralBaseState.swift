import Foundation
import CoreBluetooth
import OSLog

private let logger = Logger(subsystem: "SecureNearbyChannel", category: "Peripheral")

class PeripheralBaseState: PeripheralStateProtocol {

    weak var context: PeripheralContextProtocol?

    var responseData: Data = Data()
    var responseDataOffset = 0
    var didFinishSendingDataFlag = false

    let peripheralManager: CBPeripheralManager
    let transferCharacteristic: CBMutableCharacteristic?
    let connectedCentral: CBCentral?

    init(
        peripheralManager: CBPeripheralManager,
        transferCharacteristic: CBMutableCharacteristic?,
        connectedCentral: CBCentral?
    ) {
        self.peripheralManager = peripheralManager
        self.transferCharacteristic = transferCharacteristic
        self.connectedCentral = connectedCentral
    }

    func start() {}
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {}
    func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {}
    func didFinishSendingData() {}

    /// Sends `responseData` in MTU-sized chunks followed by an EOF marker.
    func sendDataIfNeeded() {
        guard
            let characteristic = transferCharacteristic,
            let central = connectedCentral
        else { return }

        guard responseDataOffset < responseData.count else {
            guard !didFinishSendingDataFlag else { return }
            let sent = peripheralManager.updateValue(Data(kEOFMarker.utf8), for: characteristic, onSubscribedCentrals: nil)
            if sent {
                logger.debug("Sent EOF")
                didFinishSendingDataFlag = true
                didFinishSendingData()
            } else {
                logger.debug("Failed to send EOF — will retry via peripheralManagerIsReady")
            }
            return
        }

        let mtu = central.maximumUpdateValueLength
        let remaining = responseData.count - responseDataOffset
        let chunkSize = min(mtu, remaining)
        let chunk = responseData.subdata(in: responseDataOffset..<responseDataOffset + chunkSize)

        if peripheralManager.updateValue(chunk, for: characteristic, onSubscribedCentrals: nil) {
            responseDataOffset += chunkSize
            sendDataIfNeeded()
        } else {
            logger.debug("Buffer full — will retry via peripheralManagerIsReady")
        }
    }
}
