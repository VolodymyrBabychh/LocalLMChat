import AppKit
@testable import LocalLMChatUI
import SnapshotTesting
import SwiftUI
import XCTest

final class ChatWorkspaceSnapshotTests: XCTestCase {
    override func setUpWithError() throws {
        try super.setUpWithError()

        guard ProcessInfo.processInfo.environment["LOCAL_LLM_RUN_SNAPSHOTS"] == "1" else {
            throw XCTSkip("Snapshot tests are opt-in. Run `make snapshot-test` to validate UI baselines.")
        }
    }

    override func invokeTest() {
        withSnapshotTesting(record: snapshotRecordMode) {
            super.invokeTest()
        }
    }

    @MainActor
    func testEmptyWorkspace() {
        let size = CGSize(width: 1100, height: 720)
        let view = makeHostingView(size: size) {
            ChatWorkspaceView(
                historyItems: [
                    .init(title: "New chat", subtitle: "No messages yet", isSelected: true),
                ],
                modelOptions: [
                    .init(
                        id: "llama32_1b",
                        title: "Llama 3.2 1B Instruct",
                        subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
                        badgeTitle: "Loaded",
                        actionTitle: "Unload",
                        secondaryActionTitle: "Delete",
                        isSelected: true,
                        isActionEnabled: true,
                        isSecondaryActionEnabled: true
                    ),
                    .init(
                        id: "qwen3CoderNext",
                        title: "Qwen3-Coder-Next",
                        subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
                        badgeTitle: "Not downloaded",
                        actionTitle: "Download",
                        isSelected: false,
                        isActionEnabled: true
                    ),
                ],
                messages: [],
                draft: .constant(""),
                selectedModelTitle: "Llama 3.2 1B Instruct",
                status: "Model loaded. You can start chatting.",
                errorMessage: nil,
                isBusy: false,
                canSend: false,
                isHistoryPresented: false,
                isModelPickerPresented: false,
                onToggleHistory: {},
                onToggleModelPicker: {},
                onSelectHistory: { _ in },
                onSelectModel: { _ in },
                onDeleteModel: { _ in },
                onAdjustModelSetting: { _, _, _ in },
                onNewChat: {},
                onCancel: {},
                onSend: {}
            )
        }

        assertSnapshot(of: view, as: .image(size: size))
    }

    @MainActor
    func testEmptyWorkspaceWithoutDownloadedModel() {
        let size = CGSize(width: 1100, height: 720)
        let view = makeHostingView(size: size) {
            ChatWorkspaceView(
                historyItems: [
                    .init(title: "New chat", subtitle: "Llama 3.2 1B Instruct - No messages yet", isSelected: true),
                ],
                modelOptions: [
                    .init(
                        id: "llama32_1b",
                        title: "Llama 3.2 1B Instruct",
                        subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
                        badgeTitle: "Not downloaded",
                        actionTitle: "Download",
                        isSelected: true,
                        isActionEnabled: true
                    ),
                    .init(
                        id: "qwen3CoderNext",
                        title: "Qwen3-Coder-Next",
                        subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
                        badgeTitle: "Not downloaded",
                        actionTitle: "Download",
                        isSelected: false,
                        isActionEnabled: true
                    ),
                ],
                messages: [],
                draft: .constant(""),
                selectedModelTitle: "Llama 3.2 1B Instruct",
                isSelectedModelReady: false,
                status: "No downloaded model found. Download one from Models or run make download-model.",
                errorMessage: nil,
                isBusy: false,
                canSend: false,
                isHistoryPresented: false,
                isModelPickerPresented: false,
                onToggleHistory: {},
                onToggleModelPicker: {},
                onSelectHistory: { _ in },
                onSelectModel: { _ in },
                onDeleteModel: { _ in },
                onAdjustModelSetting: { _, _, _ in },
                onNewChat: {},
                onCancel: {},
                onSend: {}
            )
        }

        assertSnapshot(of: view, as: .image(size: size))
    }

    @MainActor
    func testConversationWorkspace() {
        let size = CGSize(width: 1100, height: 720)
        let view = makeHostingView(size: size) {
            ChatWorkspaceView(
                historyItems: [
                    .init(title: "Rewrite the release note", subtitle: "Llama 3.2 1B Instruct - Please rewrite this paragraph in a calmer tone.", isSelected: true),
                    .init(title: "Team update", subtitle: "Llama 3.2 1B Instruct - Summarize these meeting notes into 3 bullets."),
                ],
                modelOptions: [
                    .init(
                        id: "llama32_1b",
                        title: "Llama 3.2 1B Instruct",
                        subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
                        badgeTitle: "Loaded",
                        actionTitle: "Unload",
                        secondaryActionTitle: "Delete",
                        isSelected: true,
                        isActionEnabled: true,
                        isSecondaryActionEnabled: true
                    ),
                    .init(
                        id: "qwen3CoderNext",
                        title: "Qwen3-Coder-Next",
                        subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
                        badgeTitle: "Not downloaded",
                        actionTitle: "Download",
                        isSelected: false,
                        isActionEnabled: true
                    ),
                ],
                messages: [
                    .init(role: .assistant, text: "I can help summarize, rewrite, brainstorm ideas, and answer questions using the local model running on your Mac."),
                    .init(role: .user, text: "Rewrite this status update so it sounds clearer and more concise."),
                    .init(role: .assistant, text: "Sure. Share the update and I will tighten the wording while keeping the original meaning intact.")
                ],
                draft: .constant("Please rewrite this paragraph in a calmer tone."),
                selectedModelTitle: "Llama 3.2 1B Instruct",
                status: "Response complete.",
                errorMessage: nil,
                isBusy: false,
                canSend: true,
                isHistoryPresented: false,
                isModelPickerPresented: false,
                onToggleHistory: {},
                onToggleModelPicker: {},
                onSelectHistory: { _ in },
                onSelectModel: { _ in },
                onDeleteModel: { _ in },
                onAdjustModelSetting: { _, _, _ in },
                onNewChat: {},
                onCancel: {},
                onSend: {}
            )
        }

        assertSnapshot(of: view, as: .image(size: size))
    }

    @MainActor
    func testHistoryDrawerWorkspace() {
        let size = CGSize(width: 1100, height: 720)
        let view = makeHostingView(size: size) {
            ChatWorkspaceView(
                historyItems: [
                    .init(title: "Rewrite the release note", subtitle: "Llama 3.2 1B Instruct - Please rewrite this paragraph in a calmer tone.", isSelected: true),
                    .init(title: "Onboarding checklist", subtitle: "Qwen3-Coder-Next - Give me a shorter version of this onboarding doc."),
                    .init(title: "Trip planning", subtitle: "Llama 3.2 1B Instruct - Find a 3-day plan for Prague with coffee spots."),
                ],
                modelOptions: [
                    .init(
                        id: "llama32_1b",
                        title: "Llama 3.2 1B Instruct",
                        subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
                        badgeTitle: "Loaded",
                        actionTitle: "Unload",
                        secondaryActionTitle: "Delete",
                        isSelected: true,
                        isActionEnabled: true,
                        isSecondaryActionEnabled: true
                    ),
                    .init(
                        id: "qwen3CoderNext",
                        title: "Qwen3-Coder-Next",
                        subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
                        badgeTitle: "Not downloaded",
                        actionTitle: "Download",
                        isSelected: false,
                        isActionEnabled: true
                    ),
                ],
                messages: [
                    .init(role: .assistant, text: "Sure. Share the text and I will tighten it up while keeping the original meaning.")
                ],
                draft: .constant(""),
                selectedModelTitle: "Llama 3.2 1B Instruct",
                status: "Model loaded. You can start chatting.",
                errorMessage: nil,
                isBusy: false,
                canSend: false,
                isHistoryPresented: true,
                isModelPickerPresented: false,
                onToggleHistory: {},
                onToggleModelPicker: {},
                onSelectHistory: { _ in },
                onSelectModel: { _ in },
                onDeleteModel: { _ in },
                onAdjustModelSetting: { _, _, _ in },
                onNewChat: {},
                onCancel: {},
                onSend: {}
            )
        }

        assertSnapshot(of: view, as: .image(size: size))
    }

    @MainActor
    func testModelPickerWorkspace() {
        let size = CGSize(width: 1100, height: 720)
        let view = makeHostingView(size: size) {
            ChatWorkspaceView(
                historyItems: [
                    .init(title: "New chat", subtitle: "Llama 3.2 1B Instruct - No messages yet", isSelected: true),
                ],
                modelOptions: [
                    .init(
                        id: "llama32_1b",
                        title: "Llama 3.2 1B Instruct",
                        subtitle: "Default MLX starter model. Download it from the app or with make download-model.",
                        badgeTitle: "Installed",
                        actionTitle: "Use",
                        secondaryActionTitle: "Delete",
                        isSelected: false,
                        isActionEnabled: true,
                        isSecondaryActionEnabled: true
                    ),
                    .init(
                        id: "qwen3CoderNext",
                        title: "Qwen3-Coder-Next",
                        subtitle: "MLX 4-bit coder model. Download size is about 44.8 GB.",
                        badgeTitle: "12%",
                        actionTitle: "Downloading",
                        isSelected: false,
                        isActionEnabled: false,
                        downloadProgress: 0.12,
                        downloadProgressLabel: "5.3 GB of 44.8 GB",
                        tuningItems: [
                            .init(
                                id: "temperature",
                                title: "Creativity",
                                value: 0.15,
                                valueText: "0.15",
                                range: 0...0.8,
                                step: 0.05
                            ),
                            .init(
                                id: "maxTokens",
                                title: "Response limit",
                                value: 96,
                                valueText: "96 tokens",
                                range: 64...512,
                                step: 32
                            ),
                            .init(
                                id: "maxKVSize",
                                title: "Memory window",
                                value: 1024,
                                valueText: "1024 tokens",
                                range: 512...4096,
                                step: 256
                            ),
                        ]
                    ),
                ],
                messages: [],
                draft: .constant(""),
                selectedModelTitle: "Llama 3.2 1B Instruct",
                status: "Downloading Qwen3-Coder-Next (12%).",
                errorMessage: nil,
                isBusy: false,
                canSend: false,
                isHistoryPresented: false,
                isModelPickerPresented: true,
                onToggleHistory: {},
                onToggleModelPicker: {},
                onSelectHistory: { _ in },
                onSelectModel: { _ in },
                onDeleteModel: { _ in },
                onAdjustModelSetting: { _, _, _ in },
                onNewChat: {},
                onCancel: {},
                onSend: {}
            )
        }

        assertSnapshot(of: view, as: .image(size: size))
    }
}

private let snapshotRecordMode =
    SnapshotTestingConfiguration.Record(
        rawValue: ProcessInfo.processInfo.environment["SNAPSHOT_RECORD"] ?? ""
    ) ?? .missing

@MainActor
private func makeHostingView<Content: View>(
    size: CGSize,
    @ViewBuilder rootView: () -> Content
) -> NSView {
    let hostingView = NSHostingView(
        rootView: rootView()
            .environment(\.colorScheme, .light)
            .frame(width: size.width, height: size.height)
    )

    hostingView.frame = CGRect(origin: .zero, size: size)
    hostingView.appearance = NSAppearance(named: .aqua)
    hostingView.layoutSubtreeIfNeeded()
    return hostingView
}
