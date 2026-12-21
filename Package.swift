// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SeamLab",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [
        .library(name: "SeamCore", targets: ["SeamCore"]),
        .library(name: "SeamUI", targets: ["SeamUI"])
    ],
    targets: [
        .target(name: "SeamCore"),
        .target(name: "SeamSamples", dependencies: ["SeamCore"], path: "Samples",
                resources: [.copy("Fixtures")]),
        .target(name: "SeamUI", dependencies: ["SeamCore", "SeamSamples"]),
        .testTarget(name: "SeamCoreTests", dependencies: ["SeamCore", "SeamSamples"]),
        .testTarget(name: "SeamUITests", dependencies: ["SeamUI", "SeamCore"])
    ]
)
