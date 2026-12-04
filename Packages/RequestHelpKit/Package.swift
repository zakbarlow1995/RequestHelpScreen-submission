// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "RequestHelpKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(name: "RequestHelpCore", targets: ["RequestHelpCore"]),
        .library(name: "RequestHelpData", targets: ["RequestHelpData"]),
    ],
    targets: [
        .target(name: "RequestHelpCore"),
        .target(name: "RequestHelpData", dependencies: ["RequestHelpCore"]),
        .testTarget(name: "RequestHelpCoreTests", dependencies: ["RequestHelpCore", "RequestHelpData"]),
        .testTarget(name: "RequestHelpDataTests", dependencies: ["RequestHelpCore", "RequestHelpData"]),
    ]
)
