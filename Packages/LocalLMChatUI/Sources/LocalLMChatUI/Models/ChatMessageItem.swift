import Foundation

public enum ChatMessageRole: String, Equatable, Sendable {
    case user
    case assistant

    public var title: String {
        switch self {
        case .user:
            "You"
        case .assistant:
            "Assistant"
        }
    }
}

public struct ChatMessageItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let role: ChatMessageRole
    public var text: String

    public init(id: UUID = UUID(), role: ChatMessageRole, text: String) {
        self.id = id
        self.role = role
        self.text = text
    }
}
