// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "fox_mymac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "fox_mymac", targets: ["fox_mymac"])
    ],
    targets: [
        // Fachlogik ohne SwiftUI, damit sie mit `swift test` geprüft werden kann.
        .target(
            name: "FoxMymacCore",
            path: "Sources/FoxMymacCore"
        ),
        .executableTarget(
            name: "fox_mymac",
            dependencies: ["FoxMymacCore"],
            path: "Sources/fox_mymac"
        ),
        .testTarget(
            name: "FoxMymacCoreTests",
            dependencies: ["FoxMymacCore"],
            path: "Tests/FoxMymacCoreTests"
        ),
        // Vermisst Ansichten der App (Layout-Regressionen), ohne ein Fenster zu öffnen.
        .testTarget(
            name: "FoxMymacViewTests",
            dependencies: ["fox_mymac", "FoxMymacCore"],
            path: "Tests/FoxMymacViewTests"
        )
    ]
)
