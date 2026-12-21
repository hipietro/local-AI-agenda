// swift-tools-version: 5.9
import PackageDescription

// The same domain code and tests run on macOS without a simulator.
let package = Package(
    name: "Agenda",
    platforms: [.macOS(.v14), .iOS(.v17)],
    targets: [
        .target(name: "Agenda", path: "Agenda/Core"),
        .testTarget(name: "AgendaTests", dependencies: ["Agenda"], path: "AgendaTests")
    ]
)
