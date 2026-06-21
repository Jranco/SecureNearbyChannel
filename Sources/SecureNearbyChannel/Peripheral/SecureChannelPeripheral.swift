import Foundation
import CoreBluetooth
import CryptoKit

/// BLE Peripheral that advertises a GATT service, performs the ECDH handshake,
/// and delivers the local payload to the authenticator over an encrypted channel.
/// Conforms to `PeripheralContextProtocol` to drive the internal state machine.
final class SecureChannelPeripheral: NSObject, PeripheralContextProtocol {

    // MARK: - State observable by the ViewModel

    enum State {
        case loading
        case ready(serviceID: String, characteristicID: String)
        case failed(error: Error)
        case established(symmetricKey: SymmetricKey)
    }

    @Published private(set) var state: State = .loading

    // MARK: - PeripheralContextProtocol

    let configuration: SecureChannelConfiguration
    var currentState: PeripheralStateProtocol

    // MARK: - Private

    private let serviceUUID = CBUUID(nsuuid: UUID())
    private let characteristicUUID = CBUUID(nsuuid: UUID())
    private var peripheralManager: CBPeripheralManager!
    private var transferCharacteristic: CBMutableCharacteristic?
    private weak var delegate: SecureChannelClientDelegate?

    // MARK: - Init

    init(configuration: SecureChannelConfiguration, delegate: SecureChannelClientDelegate?) {
        self.configuration = configuration
        self.delegate = delegate
        self.currentState = PeripheralSynPendingState(peripheralManager: .init(), transferCharacteristic: nil, connectedCentral: nil)
        super.init()
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil,
                                                options: [CBPeripheralManagerOptionShowPowerAlertKey: true])
        currentState = PeripheralSynPendingState(peripheralManager: peripheralManager, transferCharacteristic: nil, connectedCentral: nil)
    }

    // MARK: - PeripheralContextProtocol

    func changeState(_ state: PeripheralStateProtocol) {
        currentState = state
        currentState.context = self
        state.start()
    }

    func didEstablishSecureChannel(symmetricKey: SymmetricKey) {
        state = .established(symmetricKey: symmetricKey)
        delegate?.secureChannelClientDidEstablish(symmetricKey: symmetricKey)
    }

    func didFailToEstablishSecureChannel(error: Error) {
        state = .failed(error: error)
        delegate?.secureChannelClientDidFail(error: error)
    }

    // MARK: - Private helpers

    private func setupGATT() {
        let characteristic = CBMutableCharacteristic(
            type: characteristicUUID,
            properties: [.notify, .write, .read],
            value: nil,
            permissions: [.readable, .writeable]
        )
        let service = CBMutableService(type: serviceUUID, primary: true)
        service.characteristics = [characteristic]
        peripheralManager.add(service)
        transferCharacteristic = characteristic
    }

    private func startAdvertising() {
        peripheralManager.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [serviceUUID]])
    }
}

// MARK: - CBPeripheralManagerDelegate

extension SecureChannelPeripheral: CBPeripheralManagerDelegate {

    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        switch peripheral.state {
        case .poweredOn:
            setupGATT()
            startAdvertising()
            state = .ready(
                serviceID: serviceUUID.uuidString,
                characteristicID: characteristicUUID.uuidString
            )
        case .poweredOff:
            state = .failed(error: SecureChannelError.unknown)
        default:
            break
        }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic) {
        changeState(PeripheralAckState(
            peripheralManager: peripheralManager,
            transferCharacteristic: transferCharacteristic,
            connectedCentral: central
        ))
    }

    func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager) {
        currentState.peripheralManagerIsReady(toUpdateSubscribers: peripheral)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        currentState.peripheralManager(peripheral, didReceiveWrite: requests)
    }
}
