// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(  // swiftlint:disable:this prefixed_toplevel_constant
    name: "StallyLibrary",
    defaultLocalization: "en",
    platforms: [
        .iOS("27.2"),
        .macOS("27.2"),
        .visionOS("27.2")
    ],
    products: [
        .library(
            name: "StallyLibrary",
            targets: ["StallyLibrary"]
        )
    ],
    dependencies: [
        .package(
            url: "https://github.com/muhiro12/MHPlatform",
            "1.25.0"..<"2.0.0"
        )
    ],
    targets: [
        .target(
            name: "StallyLibrary",
            dependencies: [
                .product(name: "MHAnnouncements", package: "MHPlatform"),
                .product(name: "MHDeepLinking", package: "MHPlatform"),
                .product(name: "MHFilePackage", package: "MHPlatform"),
                .product(name: "MHPreferences", package: "MHPlatform"),
                .product(name: "MHRemoteConfig", package: "MHPlatform"),
                .product(name: "MHRemoteUpdate", package: "MHPlatform")
            ],
            path: "Sources",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "StallyLibraryTests",
            dependencies: [
                "StallyLibrary",
                .product(name: "MHPreferences", package: "MHPlatform"),
                .product(name: "MHRemoteUpdate", package: "MHPlatform")
            ],
            path: "Tests/Default"
        )
    ]
)
