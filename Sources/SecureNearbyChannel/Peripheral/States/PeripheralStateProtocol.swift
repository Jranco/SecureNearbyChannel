import Foundation
import CoreBluetooth

protocol PeripheralStateProtocol {
    var context: PeripheralContextProtocol? { get set }
    func start()
    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest])
    func peripheralManagerIsReady(toUpdateSubscribers peripheral: CBPeripheralManager)
    func didFinishSendingData()
}
