import SwiftUI

public struct ChatComposerDock: View {
    @Binding private var draft: String

    private let canSend: Bool
    private let onSend: () -> Void

    public init(
        draft: Binding<String>,
        canSend: Bool,
        onSend: @escaping () -> Void
    ) {
        _draft = draft
        self.canSend = canSend
        self.onSend = onSend
    }

    public var body: some View {
        ChatSurfaceCard {
            VStack(spacing: 12) {
                ZStack(alignment: .topLeading) {
                    if draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        Text("Message LocalLMChat")
                            .font(ChatTypography.body)
                            .foregroundStyle(ChatColorPalette.secondaryText)
                            .padding(.top, 14)
                            .padding(.leading, 16)
                    }

                    TextEditor(text: $draft)
                        .font(ChatTypography.body)
                        .foregroundStyle(ChatColorPalette.primaryText)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 70, maxHeight: 140)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                }
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(ChatColorPalette.elevatedSurface)
                )

                HStack {
                    Spacer()
                    Button(action: onSend) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 34, height: 34)
                            .background(
                                Circle()
                                    .fill(canSend ? ChatColorPalette.accent : ChatColorPalette.border)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!canSend)
                }
            }
        }
    }
}
