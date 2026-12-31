// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BlockPlanner",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "BlockPlanner", targets: ["BlockPlanner"])],
    targets: [
        .executableTarget(
            name: "BlockPlanner",
            path: "Sources/BlockPlanner",
            resources: [.process("Resources")]
        )
    ]
)
