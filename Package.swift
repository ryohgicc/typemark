// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "TypeMark",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "TypeMarkCore", targets: ["TypeMarkCore"]),
        .executable(name: "TypeMarkApp", targets: ["TypeMarkApp"]),
        .executable(name: "typemark", targets: ["TypeMarkCLI"])
    ],
    targets: [
        .target(name: "TypeMarkCore"),
        .executableTarget(
            name: "TypeMarkApp",
            dependencies: ["TypeMarkCore"]
        ),
        .executableTarget(
            name: "TypeMarkCLI",
            dependencies: ["TypeMarkCore"]
        ),
        .testTarget(
            name: "TypeMarkCoreTests",
            dependencies: ["TypeMarkCore"]
        )
    ]
)
