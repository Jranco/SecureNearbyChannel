import Foundation
import CryptoKit

extension Data {
    /// Lowercase hex representation, for displaying keys/payloads in the demo.
    var hexString: String {
        map { String(format: "%02x", $0) }.joined()
    }
}

extension SymmetricKey {
    /// Lowercase hex of the raw key bytes.
    var hexString: String {
        withUnsafeBytes { Data($0) }.hexString
    }
}
