import Foundation

public struct ChatHistoryItem: Identifiable, Equatable, Sendable {
    public let id: UUID
    public let title: String
    public let subtitle: String
    public let isSelected: Bool

    public init(
        id: UUID = UUID(),
        title: String,
        subtitle: String,
        isSelected: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.isSelected = isSelected
    }
}
