# SecureNearbyChannel — Demo app

A minimal SwiftUI app that exercises the `SecureNearbyChannel` package end to end.

It references the package by **local path** (`../`), so it always builds against the
source in this repo — no version pinning.

## Running it

1. Open `SecureNearbyChannelDemo.xcodeproj`.
2. Select the `SecureNearbyChannelDemo` scheme and set your signing team
   (target → Signing & Capabilities).
3. Run it on **two physical iOS devices** (iOS 16+). Bluetooth does not work in the
   Simulator, so the channel can only be established between real devices.

## Using it

- On device A, tap **Share**. It advertises over BLE and shows a pairing QR code.
- On device B, tap **Scan** and point the camera at device A's QR code.
- The two devices run the ECDH handshake and exchange their demo payloads. Each side
  then shows the derived AES-256 key (and, on the scanning side, the peer's payload).

## What it demonstrates

| Side | Role | API used |
|------|------|----------|
| Share | Peripheral / client | `SecureChannelView`, `SecureChannelClientDelegate` |
| Scan | Central / authenticator | `SecureChannelAuthenticator`, `SecureChannelAuthenticatorDelegate` |

The app declares `NSBluetoothAlwaysUsageDescription` and `NSCameraUsageDescription`
(via build settings) — both are required for the flow.
