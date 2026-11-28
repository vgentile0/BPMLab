// swift-tools-version:5.9
// Pacchetto usato solo per i test del core (`swift test`): l'app si apre da BPMLab.xcodeproj.
import PackageDescription

let package = Package(
    name: "BPMCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "BPMCore", targets: ["BPMCore"]),
    ],
    targets: [
        .target(name: "BPMCore", path: "BPMLab/Core"),
        .testTarget(name: "BPMCoreTests", dependencies: ["BPMCore"], path: "Tests/BPMCoreTests"),
    ]
)
