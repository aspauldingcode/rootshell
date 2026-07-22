// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "wasm-demo-swift-p2",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "wasm-demo-swift-p2", targets: ["wasm-demo-swift-p2"])
    ],
    dependencies: [],
    targets: [
        .executableTarget(
            name: "wasm-demo-swift-p2",
            dependencies: [],
            swiftSettings: [
                .enableExperimentalFeature("Embedded"),
            ]
        )
    ]
)
