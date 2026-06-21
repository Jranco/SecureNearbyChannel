import Foundation
import CoreBluetooth

class CentralBaseState: CentralStateProtocol {
    weak var context: CentralContextProtocol?
    func start() {}
    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {}
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {}
}
