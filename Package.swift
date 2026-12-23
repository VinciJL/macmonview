// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MacMonView",
    platforms: [.macOS("27.0")],
    products: [
        .executable(name: "MacMonView", targets: ["MacMonView"])
    ],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .executableTarget(name: "MacMonView", dependencies: [
            .product(name: "Sparkle", package: "Sparkle")
        ], path: "MacMonView", linkerSettings: [
            .unsafeFlags(["-Xlinker", "-rpath", "-Xlinker", "@executable_path/../Frameworks"])
        ]),
        .testTarget(name: "MacMonViewTests", dependencies: ["MacMonView"], path: "MacMonViewTests")
    ]
)
