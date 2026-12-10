// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "BingPaper",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "BingPaper", targets: ["BingPaper"]),
    ],
    targets: [
        // Everything that can be tested without touching the desktop:
        // Bing API, image storage, history and the app's state.
        .target(name: "BingPaperCore"),
        // Thin SwiftUI shell: menu bar UI, settings window, wallpaper and login item glue.
        .executableTarget(name: "BingPaper", dependencies: ["BingPaperCore"]),
        .testTarget(name: "BingPaperCoreTests", dependencies: ["BingPaperCore"]),
    ],
    swiftLanguageModes: [.v5]
)
