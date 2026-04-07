// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "LocalLLMKit",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "LocalLLMKit",
            targets: ["LocalLLMKit"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift-lm", revision: "8c9dd6391139242261bcf27d253c326f9cf2d567"),
        .package(path: "../MLXLMTokenizersLocal"),
    ],
    targets: [
        .target(
            name: "LocalLLMKit",
            dependencies: [
                .product(name: "MLXLLM", package: "mlx-swift-lm"),
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
                .product(name: "MLXLMTokenizers", package: "MLXLMTokenizersLocal"),
            ]
        ),
        .testTarget(
            name: "LocalLLMKitTests",
            dependencies: ["LocalLLMKit"]
        ),
    ]
)
