// swift-tools-version: 6.3
import PackageDescription

let package = Package(
    name: "KeyboardCleaner",
    platforms: [.macOS("26.0")],
    products: [.executable(name: "KeyboardCleaner", targets: ["KeyboardCleaner"])],
    dependencies: [
        .package(url: "https://github.com/sparkle-project/Sparkle", exact: "2.11.0")
    ],
    targets: [
        .executableTarget(name: "KeyboardCleaner", dependencies: [.product(name: "Sparkle", package: "Sparkle")]),
        .testTarget(name: "KeyboardCleanerTests", dependencies: ["KeyboardCleaner"])
    ]
)
