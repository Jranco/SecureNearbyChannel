import SwiftUI

/// Entry screen: pick which side of the secure channel this device plays.
struct RootView: View {
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                header

                Spacer()

                NavigationLink {
                    PeripheralDemoView()
                } label: {
                    roleLabel(
                        title: "Share",
                        subtitle: "Show a QR code and wait (peripheral)",
                        systemImage: "qrcode"
                    )
                }

                NavigationLink {
                    CentralDemoView()
                } label: {
                    roleLabel(
                        title: "Scan",
                        subtitle: "Scan the other device's QR (central)",
                        systemImage: "qrcode.viewfinder"
                    )
                }

                Spacer()

                Text("Bluetooth needs two real devices — the simulator can't run it.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding()
            .navigationTitle("Demo")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Image(systemName: "lock.shield")
                .font(.system(size: 52))
                .foregroundStyle(.tint)
            Text("SecureNearbyChannel")
                .font(.title2).bold()
            Text("Establish an encrypted BLE channel between two nearby devices.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 32)
    }

    private func roleLabel(title: String, subtitle: String, systemImage: String) -> some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: 26))
                .frame(width: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right").foregroundStyle(.tertiary)
        }
        .padding()
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14))
        .foregroundStyle(.primary)
    }
}
