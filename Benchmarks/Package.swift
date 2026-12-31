// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Benchmarks",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        .package(name: "multipart-kit", path: "../"),
        .package(url: "https://github.com/ordo-one/benchmark.git", from: "1.35.0"),
        .package(url: "https://github.com/rule-forks/swift-http-types", branch: "main"),
    ],
    targets: [
        .executableTarget(
            name: "Writer",
            dependencies: [
                .product(name: "MultipartKit", package: "multipart-kit"),
                .product(name: "Benchmark", package: "benchmark"),
                .target(name: "Utilities"),
            ],
            path: "Writer",
            plugins: [
                .plugin(name: "BenchmarkPlugin", package: "benchmark")
            ]
        ),
        .executableTarget(
            name: "ParserBenchmarks",
            dependencies: [
                .product(name: "MultipartKit", package: "multipart-kit"),
                .product(name: "Benchmark", package: "benchmark"),
                .target(name: "Utilities"),
            ],
            path: "Parser",
            plugins: [
                .plugin(name: "BenchmarkPlugin", package: "benchmark")
            ]
        ),
        .executableTarget(
            name: "FormData",
            dependencies: [
                .product(name: "MultipartKit", package: "multipart-kit"),
                .product(name: "Benchmark", package: "benchmark"),
                .product(name: "HTTPTypes", package: "swift-http-types"),
            ],
            path: "FormData",
            plugins: [
                .plugin(name: "BenchmarkPlugin", package: "benchmark")
            ]
        ),
        .target(
            name: "Utilities",
            dependencies: [
                .product(name: "MultipartKit", package: "multipart-kit")
            ],
            path: "Utilities"
        ),
    ]
)
