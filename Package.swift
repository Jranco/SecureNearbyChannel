// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SecureNearbyChannel",
    platforms: [.iOS(.v15)],
    products: [
        .library(
            name: "SecureNearbyChannel",
            targets: ["SecureNearbyChannel"]
        ),
    ],
    targets: [
        .target(
            name: "SecureNearbyChannel",
            dependencies: [],
            path: "Sources/SecureNearbyChannel"
        ),
    ]
)
