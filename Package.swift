// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "vapor-multipart-kit",
    platforms: [
        .macOS(.v27),
        .macCatalyst(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(name: "MultipartKit", targets: ["MultipartKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/byte", branch: "main"),
        .package(url: "https://github.com/rule-codes/buffer", branch: "main", traits: ["Linear", "Sharing"]),
        .package(url: "https://github.com/rule-codes/dictionary", branch: "main"),
        .package(url: "https://github.com/rule-codes/hash-table", branch: "main"),
        .package(url: "https://github.com/rule-codes/ietf-rfc-2046", branch: "main", traits: ["Coder"]),
        .package(url: "https://github.com/rule-forks/apple-swift-http-types", branch: "main"),
    ],
    targets: [
        .target(
            name: "MultipartKit",
            dependencies: [
                .product(name: "Buffer Linear", package: "buffer"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Dictionary", package: "dictionary"),
                .product(name: "Dictionary Ordered", package: "dictionary"),
                .product(name: "Hash Table Indexed", package: "hash-table"),
                .product(name: "HTTPTypes", package: "apple-swift-http-types"),
                .product(name: "IETF RFC 2046", package: "ietf-rfc-2046"),
            ],
            swiftSettings: swiftSettings
        ),
        .testTarget(
            name: "MultipartKitTests",
            dependencies: [
                .target(name: "MultipartKit")
            ],
            swiftSettings: swiftSettings
        ),
    ]
)

var swiftSettings: [SwiftSetting] {
    [
        .enableExperimentalFeature("SuppressedAssociatedTypesWithDefaults"),
        .enableExperimentalFeature("LifetimeDependence"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("LifetimeDependence"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("InferIsolatedConformances"),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("InternalImportsByDefault"),
    ]
}

for target in package.targets where ![.system, .binary, .plugin, .macro, .test].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
