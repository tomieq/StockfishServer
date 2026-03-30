// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "StockfishServer",
    dependencies: [
        .package(url: "https://github.com/tomieq/Logger.git", .upToNextMajor(from: "1.1.0")),
        .package(url: "https://github.com/tomieq/swifter.git", .upToNextMajor(from: "3.1.1"))
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.
        .executableTarget(
            name: "StockfishServer",
            dependencies: [
                .product(name: "Logger", package: "Logger"),
                .product(name: "Swifter", package: "Swifter")
            ],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
        .testTarget(
            name: "StockfishServerTests",
            dependencies: ["StockfishServer"]
        )
    ]
)
