// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "PasteManager",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PasteManagerCore", targets: ["PasteManagerCore"]),
        .executable(name: "PasteManager", targets: ["PasteManager"])
    ],
    targets: [
        .target(
            name: "PasteManagerCore",
            linkerSettings: [.linkedLibrary("sqlite3")]
        ),
        .executableTarget(
            name: "PasteManager",
            dependencies: ["PasteManagerCore"]
        ),
        .testTarget(
            name: "PasteManagerCoreTests",
            dependencies: ["PasteManagerCore"]
        )
    ]
)
