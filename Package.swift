// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "TankBridge", platforms: [.macOS(.v12)], targets: [
    .target(name: "AudioRing", publicHeadersPath: "include"),
    .executableTarget(name: "TankBridge", dependencies: ["AudioRing"])
])
