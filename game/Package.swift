// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "RoomRushKit",
    platforms: [.iOS(.v17), .macOS(.v13)],
    products: [
        .library(name: "RushCore", targets: ["RushCore"]),
        .library(name: "RushSave", targets: ["RushSave"])
    ],
    targets: [
        .target(name: "RushCore"),
        .target(name: "RushSave", dependencies: ["RushCore"]),
        .testTarget(name: "RushCoreTests", dependencies: ["RushCore"]),
        .testTarget(name: "RushSaveTests", dependencies: ["RushSave", "RushCore"],
                    resources: [.copy("Fixtures")])
    ]
)
