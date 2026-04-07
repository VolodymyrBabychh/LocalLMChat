// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "MLXLMTokenizersLocal",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "MLXLMTokenizers",
            targets: ["MLXLMTokenizers"]
        ),
    ],
    dependencies: [
        .package(url: "https://github.com/ml-explore/mlx-swift-lm.git", revision: "8c9dd6391139242261bcf27d253c326f9cf2d567"),
        .package(path: "../swift-tokenizers"),
    ],
    targets: [
        .target(
            name: "MLXLMTokenizers",
            dependencies: [
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
                .product(name: "Tokenizers", package: "swift-tokenizers"),
            ]
        ),
    ]
)
