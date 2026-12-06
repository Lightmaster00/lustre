// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Lustre",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "Lustre",
            path: "Sources/Lustre",
            linkerSettings: [
                .linkedFramework("Carbon"),
                .linkedFramework("ScreenCaptureKit"),
                .linkedFramework("ServiceManagement"),
            ]
        ),
        .testTarget(
            name: "LustreTests",
            dependencies: ["Lustre"],
            path: "Tests/LustreTests"
        ),
    ]
)
