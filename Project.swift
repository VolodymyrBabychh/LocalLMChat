import ProjectDescription

let project = Project(
    name: "LocalLMChat",
    organizationName: "LocalLMChat",
    packages: [
        .package(path: "Packages/LocalLLMKit"),
        .package(path: "Packages/LocalLLMModelDownloader"),
        .package(path: "Packages/LocalLMChatUI"),
        .package(path: "Packages/MLXLMTokenizersLocal"),
        .package(path: "Packages/swift-tokenizers"),
    ],
    settings: .settings(
        base: [
            "SWIFT_VERSION": "6.0",
        ]
    ),
    targets: [
        .target(
            name: "LocalLMChat",
            destinations: .macOS,
            product: .app,
            bundleId: "com.example.LocalLMChat",
            deploymentTargets: .macOS("14.0"),
            infoPlist: .extendingDefault(
                with: [
                    "LSApplicationCategoryType": .string("public.app-category.developer-tools"),
                ]
            ),
            sources: ["App/Sources/**"],
            dependencies: [
                .package(product: "LocalLLMKit"),
                .package(product: "LocalLLMModelDownloader"),
                .package(product: "LocalLMChatUI"),
            ]
        ),
        .target(
            name: "LocalLMChatTests",
            destinations: .macOS,
            product: .unitTests,
            bundleId: "com.example.LocalLMChatTests",
            deploymentTargets: .macOS("14.0"),
            infoPlist: .default,
            sources: ["Tests/**"],
            dependencies: [
                .package(product: "LocalLLMKit"),
            ]
        ),
    ]
)
