// swift-tools-version: 6.0
import Foundation
import PackageDescription

private let localFixturesPath = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .appendingPathComponent("Tests/CorosLabCoreTests/Fixtures").path

private let testResources: [Resource] = FileManager.default.fileExists(atPath: localFixturesPath)
    ? [.copy("Fixtures")]
    : []

let package = Package(
    name: "CorosLabCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "CorosLabCore",
            targets: ["CorosLabCore"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "7.0.0"),
    ],
    targets: [
        .target(
            name: "CorosLabCore",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny"),
            ]
        ),
        .testTarget(
            name: "CorosLabCoreTests",
            dependencies: ["CorosLabCore"],
            resources: testResources
        ),
    ]
)
