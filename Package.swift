// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Argyle",
    platforms: [
        .iOS(.v15)
    ],
    products: [
        .library(
            name: "Argyle",
            targets: ["Argyle"]
        )
    ],
    targets: [
        .target(
            name: "Argyle",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "ArgyleTests",
            dependencies: ["Argyle"]
        )
    ]
)
