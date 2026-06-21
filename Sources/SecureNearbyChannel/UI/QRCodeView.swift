import SwiftUI
import CoreImage.CIFilterBuiltins

/// Renders a QR code encoding the BLE service and characteristic UUIDs that
/// the authenticator needs to connect and initiate the handshake.
///
/// Deep-link format: `snc://?serviceID=<UUID>&characteristicID=<UUID>`
public struct QRCodeView: View {

    private let context = CIContext()
    private let filter = CIFilter.qrCodeGenerator()
    let serviceID: String
    let characteristicID: String

    public init(serviceID: String, characteristicID: String) {
        self.serviceID = serviceID
        self.characteristicID = characteristicID
    }

    private func generateQRCode() -> UIImage {
        let urlString = "snc://?serviceID=\(serviceID)&characteristicID=\(characteristicID)"
        filter.message = Data(urlString.utf8)
        if
            let output = filter.outputImage,
            let cgImage = context.createCGImage(output, from: output.extent)
        {
            return UIImage(cgImage: cgImage)
        }
        return UIImage(systemName: "xmark.circle") ?? UIImage()
    }

    public var body: some View {
        Image(uiImage: generateQRCode())
            .interpolation(.none)
            .resizable()
            .scaledToFit()
    }
}
