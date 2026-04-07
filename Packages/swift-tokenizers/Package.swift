// swift-tools-version: 6.0

import PackageDescription

let tokenizerCoreSources = [
    "BinaryDistinct.swift",
    "Config.swift",
    "Tokenizer.swift",
    "TokenizerCompatibility.swift",
    "TokenizerRuntimeConfiguration.swift",
]

let tokenizerSwiftBackendSources = [
    "BPETokenizer.swift",
    "BertTokenizer.swift",
    "ByteEncoder.swift",
    "Decoder.swift",
    "Normalizer.swift",
    "PostProcessor.swift",
    "PreTokenizer.swift",
    "String+PreTokenization.swift",
    "TokenLattice.swift",
    "Trie.swift",
    "UnigramTokenizer.swift",
    "YYJSONParser.swift",
    "SwiftTokenizerBackend.swift",
]

let tokenizerDirectorySources =
    tokenizerCoreSources
    + tokenizerSwiftBackendSources
    + ["RustBackedTokenizer.swift"]

func excludedTokenizerSources(keeping sources: [String]) -> [String] {
    tokenizerDirectorySources.filter { !sources.contains($0) }
}

let package = Package(
    name: "swift-tokenizers",
    platforms: [
        .macOS(.v14),
        .iOS(.v17),
    ],
    products: [
        .library(name: "Tokenizers", targets: ["Tokenizers"]),
    ],
    dependencies: [
        .package(url: "https://github.com/huggingface/swift-jinja.git", from: "2.0.0"),
        .package(url: "https://github.com/ibireme/yyjson.git", exact: "0.12.0"),
    ],
    targets: [
        .target(
            name: "TokenizersCore",
            dependencies: [],
            path: "Sources/Tokenizers",
            exclude: excludedTokenizerSources(keeping: tokenizerCoreSources),
            sources: tokenizerCoreSources
        ),
        .target(
            name: "TokenizersSwiftBackend",
            dependencies: [
                "TokenizersCore",
                .product(name: "Jinja", package: "swift-jinja"),
                .product(name: "yyjson", package: "yyjson"),
            ],
            path: "Sources/Tokenizers",
            exclude: excludedTokenizerSources(keeping: tokenizerSwiftBackendSources),
            sources: tokenizerSwiftBackendSources,
            swiftSettings: [
                .define("TOKENIZERS_SWIFT_BACKEND"),
            ]
        ),
        .target(
            name: "Tokenizers",
            dependencies: [
                "TokenizersCore",
                "TokenizersSwiftBackend",
            ],
            path: "Sources/TokenizersFacade",
            swiftSettings: [
                .define("TOKENIZERS_SWIFT_BACKEND"),
            ]
        ),
    ]
)
