// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "EyeTodoMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "EyeTodoMacCore",
            targets: ["EyeTodoMacApp"]
        ),
        .executable(
            name: "EyeTodoMac",
            targets: ["EyeTodoMac"]
        )
    ],
    targets: [
        .target(
            name: "EyeTodoMacApp",
            path: "Sources/EyeTodoMacApp"
        ),
        .executableTarget(
            name: "EyeTodoMac",
            dependencies: ["EyeTodoMacApp"],
            path: "Sources/EyeTodoMac"
        ),
        .testTarget(
            name: "EyeTodoMacAppTests",
            dependencies: ["EyeTodoMacApp"]
        )
    ]
)
