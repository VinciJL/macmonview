// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MacMonView",
    platforms: [.macOS("27.0")],
    products: [
        .executable(name: "MacMonView", targets: ["MacMonView"])
    ],
    targets: [
        .executableTarget(name: "MacMonView", path: "MacMonView"),
        .testTarget(name: "MacMonViewTests", dependencies: ["MacMonView"], path: "MacMonViewTests")
    ]
)
