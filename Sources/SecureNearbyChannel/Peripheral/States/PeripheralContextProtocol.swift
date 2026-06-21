import Foundation
import CryptoKit

protocol PeripheralContextProtocol: AnyObject {
    var configuration: SecureChannelConfiguration { get }
    var currentState: PeripheralStateProtocol { get set }
    func changeState(_ state: PeripheralStateProtocol)
    func didEstablishSecureChannel(symmetricKey: SymmetricKey)
    func didFailToEstablishSecureChannel(error: Error)
}
