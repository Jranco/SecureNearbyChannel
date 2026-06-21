import Foundation
import CoreBluetooth

protocol CentralStateProtocol {
    var context: CentralContextProtocol? { get set }
    func start()
    /// Send a framed DTO to the remote peripheral.
    func sendDTO(_ dto: SecureChannelMessageDTO, toPeripheral peripheral: CBPeripheral, forCharacteristic characteristic: CBCharacteristic)
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?)
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?)
}

extension CentralStateProtocol {
    /// Default chunked-write implementation respecting the negotiated MTU.
    func sendDTO(_ dto: SecureChannelMessageDTO, toPeripheral peripheral: CBPeripheral, forCharacteristic characteristic: CBCharacteristic) {
        let data = (try? JSONEncoder().encode(dto)) ?? Data()
        let mtu = peripheral.maximumWriteValueLength(for: .withResponse)
        var offset = 0
        while offset < data.count {
            let chunkSize = min(mtu, data.count - offset)
            peripheral.writeValue(data.subdata(in: offset..<offset + chunkSize), for: characteristic, type: .withResponse)
            offset += chunkSize
        }
        peripheral.writeValue(Data(kEOFMarker.utf8), for: characteristic, type: .withResponse)
    }
}
