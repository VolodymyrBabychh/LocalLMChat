import SwiftUI

public struct ChatModelPickerPanel: View {
    private let items: [ChatModelOptionItem]
    private let onSelectModel: (String) -> Void
    private let onDeleteModel: (String) -> Void
    private let onAdjustModelSetting: (String, String, Double) -> Void

    public init(
        items: [ChatModelOptionItem],
        onSelectModel: @escaping (String) -> Void,
        onDeleteModel: @escaping (String) -> Void,
        onAdjustModelSetting: @escaping (String, String, Double) -> Void
    ) {
        self.items = items
        self.onSelectModel = onSelectModel
        self.onDeleteModel = onDeleteModel
        self.onAdjustModelSetting = onAdjustModelSetting
    }

    public var body: some View {
        ChatSurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Models")
                    .font(ChatTypography.sectionTitle)
                    .foregroundStyle(ChatColorPalette.primaryText)

                VStack(spacing: 10) {
                    ForEach(items) { item in
                        ChatModelPickerRow(
                            item: item,
                            onAdjustModelSetting: onAdjustModelSetting,
                            onDelete: {
                                onDeleteModel(item.id)
                            },
                            action: {
                                onSelectModel(item.id)
                            }
                        )
                    }
                }
            }
        }
        .frame(width: 460)
    }
}

private struct ChatModelPickerRow: View {
    let item: ChatModelOptionItem
    let onAdjustModelSetting: (String, String, Double) -> Void
    let onDelete: () -> Void
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 8) {
                Text(item.title)
                    .font(ChatTypography.button)
                    .foregroundStyle(ChatColorPalette.primaryText)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)

                Spacer(minLength: 0)

                ChatModelStatusBadge(
                    title: item.badgeTitle,
                    isSelected: item.isSelected
                )
            }

            Text(item.subtitle)
                .font(ChatTypography.callout)
                .foregroundStyle(ChatColorPalette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let progressLabel = item.downloadProgressLabel {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(progressLabel)
                            .font(ChatTypography.caption)
                            .foregroundStyle(ChatColorPalette.secondaryText)
                            .lineLimit(1)

                        Spacer(minLength: 0)

                        if let progress = item.downloadProgress {
                            Text(Self.percentText(progress))
                                .font(ChatTypography.caption)
                                .foregroundStyle(ChatColorPalette.primaryText)
                        }
                    }

                    ProgressView(value: item.downloadProgress ?? 0)
                        .progressViewStyle(.linear)
                        .tint(ChatColorPalette.accent)
                }
            }

            if !item.tuningItems.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Qwen Limits")
                        .font(ChatTypography.caption)
                        .foregroundStyle(ChatColorPalette.secondaryText)

                    ForEach(item.tuningItems) { tuningItem in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Text(tuningItem.title)
                                    .font(ChatTypography.caption)
                                    .foregroundStyle(ChatColorPalette.secondaryText)

                                Spacer(minLength: 0)

                                Text(tuningItem.valueText)
                                    .font(ChatTypography.caption)
                                    .foregroundStyle(ChatColorPalette.primaryText)
                            }

                            Slider(
                                value: Binding(
                                    get: { tuningItem.value },
                                    set: { newValue in
                                        onAdjustModelSetting(item.id, tuningItem.id, newValue)
                                    }
                                ),
                                in: tuningItem.range,
                                step: tuningItem.step
                            )
                            .tint(ChatColorPalette.accent)
                        }
                    }
                }
                .padding(.top, 2)
            }

            HStack {
                Spacer(minLength: 0)

                if let secondaryActionTitle = item.secondaryActionTitle {
                    ChatActionButton(
                        secondaryActionTitle,
                        systemImage: "trash",
                        style: .subtle,
                        isDisabled: !item.isSecondaryActionEnabled,
                        action: onDelete
                    )
                }

                ChatActionButton(
                    item.actionTitle,
                    style: item.actionTitle == "Download" ? .filled : .subtle,
                    isDisabled: !item.isActionEnabled,
                    action: action
                )
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(item.isSelected ? ChatColorPalette.drawerSelectedBackground : ChatColorPalette.elevatedSurface)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(
                    item.isSelected ? ChatColorPalette.accent.opacity(0.24) : ChatColorPalette.border,
                    lineWidth: 1
                )
        }
    }

    private static func percentText(_ progress: Double) -> String {
        let percent = Int((progress * 100).rounded())
        return "\(percent)%"
    }
}

private struct ChatModelStatusBadge: View {
    let title: String
    let isSelected: Bool

    var body: some View {
        Text(title)
            .font(ChatTypography.caption)
            .foregroundStyle(isSelected ? ChatColorPalette.success : ChatColorPalette.secondaryText)
            .padding(.vertical, 4)
            .padding(.horizontal, 8)
            .background(
                Capsule(style: .continuous)
                    .fill(isSelected ? ChatColorPalette.statusBackground : ChatColorPalette.elevatedSurface)
            )
            .fixedSize()
    }
}
