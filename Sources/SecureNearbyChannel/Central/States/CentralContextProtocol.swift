import Foundation
import CryptoKit

protocol CentralContextProtocol: AnyObject {
    var configuration: SecureChannelConfiguration { get }
    var currentState: CentralStateProtocol { get set }
    func changeState(_ state: CentralStateProtocol)
    func didEstablishSecureChannel(symmetricKey: SymmetricKey, peerPayload: Data)
    func didFailToEstablishSecureChannel(error: Error)
}
