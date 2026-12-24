// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Weihnachten",
    platforms: [
        .iOS("26.0"),
        .macOS(.v14),
    ],
    products: [
        // xtool: genau ein Library-Produkt = die App.
        .library(name: "Weihnachten", targets: ["Weihnachten"]),
    ],
    dependencies: [
        .package(path: "Packages/GiftCore"),
    ],
    targets: [
        .target(
            name: "Weihnachten",
            dependencies: [.product(name: "GiftCore", package: "GiftCore")],
            swiftSettings: [.swiftLanguageMode(.v5)],
            // SDK-Version im Binary festhalten, sonst zeigt iOS das alte Design statt Liquid Glass.
            linkerSettings: [
                .unsafeFlags(["-Xlinker", "-platform_version", "-Xlinker", "ios", "-Xlinker", "26.0", "-Xlinker", "27.2"]),
            ]
        ),
    ]
)
