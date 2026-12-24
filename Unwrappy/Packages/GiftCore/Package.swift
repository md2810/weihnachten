// swift-tools-version: 6.0
import PackageDescription

// Reines Swift/Foundation: Personen, Zähler und Ziehung. Läuft ohne Apple-SDK (`swift test`).
let package = Package(
    name: "GiftCore",
    platforms: [.iOS("26.0"), .macOS(.v14)],
    products: [.library(name: "GiftCore", targets: ["GiftCore"])],
    targets: [
        .target(name: "GiftCore"),
        .testTarget(name: "GiftCoreTests", dependencies: ["GiftCore"]),
    ]
)
