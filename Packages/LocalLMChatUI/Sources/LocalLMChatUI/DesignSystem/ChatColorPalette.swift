import AppKit
import SwiftUI

public enum ChatColorPalette {
    public static let windowBackground = Color.dynamic(
        light: NSColor(red: 0.969, green: 0.969, blue: 0.973, alpha: 1),
        dark: NSColor(red: 0.129, green: 0.129, blue: 0.133, alpha: 1)
    )

    public static let topBarBackground = Color.dynamic(
        light: NSColor(red: 0.969, green: 0.969, blue: 0.973, alpha: 1),
        dark: NSColor(red: 0.129, green: 0.129, blue: 0.133, alpha: 1)
    )

    public static let conversationBackground = Color.dynamic(
        light: NSColor(red: 0.969, green: 0.969, blue: 0.973, alpha: 1),
        dark: NSColor(red: 0.129, green: 0.129, blue: 0.133, alpha: 1)
    )

    public static let surface = Color.dynamic(
        light: NSColor.white,
        dark: NSColor(red: 0.180, green: 0.180, blue: 0.188, alpha: 1)
    )

    public static let elevatedSurface = Color.dynamic(
        light: NSColor(red: 0.992, green: 0.992, blue: 0.996, alpha: 1),
        dark: NSColor(red: 0.161, green: 0.161, blue: 0.169, alpha: 1)
    )

    public static let border = Color.dynamic(
        light: NSColor(red: 0.882, green: 0.886, blue: 0.914, alpha: 1),
        dark: NSColor(red: 0.251, green: 0.251, blue: 0.263, alpha: 1)
    )

    public static let hairline = Color.dynamic(
        light: NSColor(red: 0.894, green: 0.898, blue: 0.925, alpha: 1),
        dark: NSColor(red: 0.231, green: 0.231, blue: 0.243, alpha: 1)
    )

    public static let primaryText = Color.dynamic(
        light: NSColor(red: 0.106, green: 0.114, blue: 0.133, alpha: 1),
        dark: NSColor(red: 0.949, green: 0.949, blue: 0.953, alpha: 1)
    )

    public static let secondaryText = Color.dynamic(
        light: NSColor(red: 0.420, green: 0.443, blue: 0.486, alpha: 1),
        dark: NSColor(red: 0.655, green: 0.671, blue: 0.710, alpha: 1)
    )

    public static let accent = Color.dynamic(
        light: NSColor(red: 0.063, green: 0.639, blue: 0.498, alpha: 1),
        dark: NSColor(red: 0.090, green: 0.710, blue: 0.557, alpha: 1)
    )

    public static let accentPressed = Color.dynamic(
        light: NSColor(red: 0.043, green: 0.576, blue: 0.443, alpha: 1),
        dark: NSColor(red: 0.071, green: 0.639, blue: 0.502, alpha: 1)
    )

    public static let userBubble = Color.dynamic(
        light: NSColor(red: 0.925, green: 0.929, blue: 0.945, alpha: 1),
        dark: NSColor(red: 0.208, green: 0.208, blue: 0.220, alpha: 1)
    )

    public static let assistantBubble = Color.dynamic(
        light: .clear,
        dark: .clear
    )

    public static let userBadge = Color.dynamic(
        light: NSColor(red: 0.345, green: 0.361, blue: 0.420, alpha: 1),
        dark: NSColor(red: 0.792, green: 0.804, blue: 0.843, alpha: 1)
    )

    public static let assistantBadge = Color.dynamic(
        light: NSColor.white,
        dark: NSColor.white
    )

    public static let success = Color.dynamic(
        light: NSColor(red: 0.063, green: 0.639, blue: 0.498, alpha: 1),
        dark: NSColor(red: 0.090, green: 0.710, blue: 0.557, alpha: 1)
    )

    public static let error = Color.dynamic(
        light: NSColor(red: 0.733, green: 0.251, blue: 0.239, alpha: 1),
        dark: NSColor(red: 0.973, green: 0.541, blue: 0.529, alpha: 1)
    )

    public static let statusBackground = Color.dynamic(
        light: NSColor(red: 0.929, green: 0.965, blue: 0.949, alpha: 1),
        dark: NSColor(red: 0.110, green: 0.271, blue: 0.227, alpha: 1)
    )

    public static let errorBackground = Color.dynamic(
        light: NSColor(red: 0.992, green: 0.929, blue: 0.925, alpha: 1),
        dark: NSColor(red: 0.310, green: 0.145, blue: 0.141, alpha: 1)
    )

    public static let drawerSelectedBackground = Color.dynamic(
        light: NSColor(red: 0.910, green: 0.965, blue: 0.941, alpha: 1),
        dark: NSColor(red: 0.105, green: 0.247, blue: 0.208, alpha: 1)
    )

    public static let drawerScrim = Color.dynamic(
        light: NSColor(white: 0, alpha: 0.12),
        dark: NSColor(white: 0, alpha: 0.40)
    )
}

private extension Color {
    static func dynamic(light: NSColor, dark: NSColor) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                switch appearance.bestMatch(from: [.darkAqua, .aqua]) {
                case .darkAqua:
                    dark
                default:
                    light
                }
            }
        )
    }
}
