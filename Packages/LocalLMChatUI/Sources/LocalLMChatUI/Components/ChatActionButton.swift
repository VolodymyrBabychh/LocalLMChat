import SwiftUI

public struct ChatActionButton: View {
    public enum Style {
        case filled
        case subtle
    }

    private let title: String
    private let systemImage: String?
    private let style: Style
    private let isDisabled: Bool
    private let action: () -> Void

    public init(
        _ title: String,
        systemImage: String? = nil,
        style: Style = .filled,
        isDisabled: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.systemImage = systemImage
        self.style = style
        self.isDisabled = isDisabled
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 12, weight: .semibold))
                }
                Text(title)
                    .font(ChatTypography.button)
            }
            .padding(.vertical, 9)
            .padding(.horizontal, 14)
        }
        .buttonStyle(.plain)
        .foregroundStyle(foregroundColor)
        .background(backgroundShape)
        .opacity(isDisabled ? 0.55 : 1)
        .disabled(isDisabled)
    }

    @ViewBuilder
    private var backgroundShape: some View {
        RoundedRectangle(cornerRadius: 999, style: .continuous)
            .fill(backgroundColor)
            .overlay {
                RoundedRectangle(cornerRadius: 999, style: .continuous)
                    .stroke(borderColor, lineWidth: style == .subtle ? 1 : 0)
            }
    }

    private var backgroundColor: Color {
        switch style {
        case .filled:
            ChatColorPalette.accent
        case .subtle:
            ChatColorPalette.surface
        }
    }

    private var foregroundColor: Color {
        switch style {
        case .filled:
            .white
        case .subtle:
            ChatColorPalette.primaryText
        }
    }

    private var borderColor: Color {
        switch style {
        case .filled:
            .clear
        case .subtle:
            ChatColorPalette.border
        }
    }
}
