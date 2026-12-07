// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FluidTimeline",
    defaultLocalization: "en",
    platforms: [.iOS(.v17), .macCatalyst(.v17), .macOS(.v14)],
    products: [
        .library(name: "FluidTimeline", targets: ["FluidTimeline"]),
    ],
    targets: [
        // `Core/` is pure Swift and also builds on macOS, so the zoom math can be
        // tested with a plain `swift test`. Everything else is UIKit-only.
        .target(name: "FluidTimeline", resources: [.process("Resources")]),
        .testTarget(name: "FluidTimelineTests", dependencies: ["FluidTimeline"]),
    ]
)
