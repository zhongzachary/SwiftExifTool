// swift-tools-version: 5.9
// SPDX-License-Identifier: MIT
import PackageDescription

let package = Package(
    name: "SwiftExifTool",
    platforms: [.iOS(.v16), .macOS(.v13)],
    products: [.library(name: "SwiftExifTool", targets: ["SwiftExifTool"])],
    targets: [
        .binaryTarget(name: "PerlRuntime", path: "PerlRuntime.xcframework"),
        .target(name: "CExifPerl", dependencies: [.target(name: "PerlRuntime", condition: .when(platforms: [.iOS, .macOS]))], publicHeadersPath: "include"),
        .target(name: "SwiftExifTool", dependencies: ["CExifPerl"], resources: [
            .copy("Resources/ExifTool"),
            .copy("Resources/Perl"),
            .copy("Resources/App"),
            .copy("Resources/Licenses"),
            .copy("Resources/PrivacyInfo.xcprivacy")
        ]),
        .testTarget(name: "SwiftExifToolTests", dependencies: ["SwiftExifTool"], resources: [.copy("Fixtures")])
    ]
)
