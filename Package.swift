// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "whisper",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "whisper",
            targets: ["whisper"]
        ),
    ],
    targets: [
        .binaryTarget(
            name: "whisper",
            path: "build-apple/whisper.xcframework"
        ),
    ]
)
