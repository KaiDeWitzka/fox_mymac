// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "fox_mymac",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "fox_mymac", targets: ["fox_mymac"])
    ],
    targets: [
        .executableTarget(
            name: "fox_mymac",
            path: "Sources/fox_mymac"
        )
    ]
)
