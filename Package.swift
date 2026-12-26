// swift-tools-version:5.10
// Sert aux tests. L'application et l'extension sont assemblées par scripts/build.sh.
import PackageDescription

let package = Package(
    name: "ApercuMarkdown",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "Core", path: "Core"),
        .testTarget(name: "RenderTests", dependencies: ["Core"], path: "Tests", exclude: ["Fixtures"]),
    ]
)
