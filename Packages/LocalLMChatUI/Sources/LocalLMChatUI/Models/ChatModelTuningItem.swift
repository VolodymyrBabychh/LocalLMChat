import Foundation

public struct ChatModelTuningItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let value: Double
    public let valueText: String
    public let range: ClosedRange<Double>
    public let step: Double

    public init(
        id: String,
        title: String,
        value: Double,
        valueText: String,
        range: ClosedRange<Double>,
        step: Double
    ) {
        self.id = id
        self.title = title
        self.value = value
        self.valueText = valueText
        self.range = range
        self.step = step
    }
}
