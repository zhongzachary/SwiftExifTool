// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SwiftExifTool",
    platforms: [.iOS(.v16)],
    products: [.library(name: "SwiftExifTool", targets: ["SwiftExifTool"])],
    targets: [
        .binaryTarget(name: "PerlRuntime", path: "PerlRuntime.xcframework"),
        .target(name: "CExifPerl", dependencies: [.target(name: "PerlRuntime", condition: .when(platforms: [.iOS]))], publicHeadersPath: "include"),
        .target(name: "SwiftExifTool", dependencies: ["CExifPerl"], resources: [.copy("Resources")]),
        .testTarget(name: "SwiftExifToolTests", dependencies: ["SwiftExifTool"], resources: [.copy("FujiFilm.raf")])
    ]
)
