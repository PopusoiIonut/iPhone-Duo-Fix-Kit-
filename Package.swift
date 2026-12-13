// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DuoKit",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "DuoKit",
            targets: ["DuoKit"]
        )
    ],
    targets: [
        .target(
            name: "DuoKit",
            path: "Sources/DuoKit"
        ),
        .testTarget(
            name: "DuoKitTests",
            dependencies: ["DuoKit"],
            path: "Tests/DuoKitTests"
        )
    ]
)
