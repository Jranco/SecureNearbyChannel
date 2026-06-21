import Foundation
import CoreBluetooth
import CryptoKit

/// BLE Central that scans for a specific peripheral, performs the ECDH handshake,
/// and exchanges an encrypted payload.  Conforms to `CentralContextProtocol` to
/// drive the internal state machine.
final class SecureChannelCentral: NSObject, CentralContextProtocol {

    // MARK: - Internal

    let configuration: SecureChannelConfiguration
    var currentState: CentralStateProtocol = CentralDiscoveringState()

    private let serviceID: String
    private let characteristicID: String
    private weak var delegate: SecureChannelAuthenticatorDelegate?

    private var centralManager: CBCentralManager?
    private var discoveredPeripheral: CBPeripheral?

    // MARK: - Init

    init(
        serviceID: String,
        characteristicID: String,
        configuration: SecureChannelConfiguration,
        delegate: SecureChannelAuthenticatorDelegate?
    ) {
        self.serviceID = serviceID
        self.characteristicID = characteristicID
        self.configuration = configuration
        self.delegate = delegate
        super.init()
        centralManager = CBCentralManager(
            delegate: self,
            queue: nil,
            options: [CBCentralManagerOptionShowPowerAlertKey: true]
        )
    }

    // MARK: - CentralContextProtocol

    func changeState(_ state: CentralStateProtocol) {
        currentState = state
        currentState.context = self
        state.start()
    }

    func didEstablishSecureChannel(symmetricKey: SymmetricKey, peerPayload: Data) {
        delegate?.secureChannelAuthenticatorDidEstablish(symmetricKey: symmetricKey, peerPayload: peerPayload)
    }

    func didFailToEstablishSecureChannel(error: Error) {
        delegate?.secureChannelAuthenticatorDidFail(error: error)
    }

    // MARK: - Private

    private func startScanning() {
        centralManager?.scanForPeripherals(
            withServices: [CBUUID(string: serviceID)],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: true]
        )
    }
}

// MARK: - CBCentralManagerDelegate

extension SecureChannelCentral: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn { startScanning() }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard
            let uuids = advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID],
            uuids.contains(where: { $0.uuidString == serviceID }),
            discoveredPeripheral !== peripheral
        else { return }
        discoveredPeripheral = peripheral
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        central.stopScan()
        peripheral.delegate = self
        peripheral.discoverServices([CBUUID(string: serviceID)])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        didFailToEstablishSecureChannel(error: error ?? SecureChannelError.unknown)
    }
}

// MARK: - CBPeripheralDelegate

extension SecureChannelCentral: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard
            let service = peripheral.services?.first(where: { $0.uuid.uuidString == serviceID })
        else { return }
        peripheral.discoverCharacteristics([CBUUID(string: characteristicID)], for: service)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard
            let characteristic = service.characteristics?.first(where: { $0.uuid.uuidString == characteristicID })
        else { return }
        peripheral.setNotifyValue(true, for: characteristic)
        changeState(CentralSynState(peripheral: peripheral, service: service, characteristic: characteristic))
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        currentState.peripheral(peripheral, didWriteValueFor: characteristic, error: error)
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        currentState.peripheral(peripheral, didUpdateValueFor: characteristic, error: error)
    }
}
