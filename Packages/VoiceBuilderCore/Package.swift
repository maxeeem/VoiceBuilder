// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "VoiceBuilderCore",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(name: "VoiceBuilderCore", targets: ["VoiceBuilderCore"])
    ],
    targets: [
        .target(name: "VoiceBuilderCore"),
        .testTarget(name: "VoiceBuilderCoreTests", dependencies: ["VoiceBuilderCore"])
    ]
)
