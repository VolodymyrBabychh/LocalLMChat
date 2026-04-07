import Foundation

public struct ChatModelOptionItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let subtitle: String
    public let badgeTitle: String
    public let actionTitle: String
    public let secondaryActionTitle: String?
    public let isSelected: Bool
    public let isActionEnabled: Bool
    public let isSecondaryActionEnabled: Bool
    public let downloadProgress: Double?
    public let downloadProgressLabel: String?
    public let tuningItems: [ChatModelTuningItem]

    public init(
        id: String,
        title: String,
        subtitle: String,
        badgeTitle: String,
        actionTitle: String,
        secondaryActionTitle: String? = nil,
        isSelected: Bool,
        isActionEnabled: Bool,
        isSecondaryActionEnabled: Bool = false,
        downloadProgress: Double? = nil,
        downloadProgressLabel: String? = nil,
        tuningItems: [ChatModelTuningItem] = []
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.badgeTitle = badgeTitle
        self.actionTitle = actionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.isSelected = isSelected
        self.isActionEnabled = isActionEnabled
        self.isSecondaryActionEnabled = isSecondaryActionEnabled
        self.downloadProgress = downloadProgress
        self.downloadProgressLabel = downloadProgressLabel
        self.tuningItems = tuningItems
    }
}
