import SwiftUI

@main
struct LocalLMChatApp: App {
    @State private var model = ChatWindowModel()

    var body: some Scene {
        WindowGroup {
            ChatWindow(model: model)
                .task {
                    model.resumeInterruptedDownloadsOnLaunchIfNeeded()
                    model.warmUpOnLaunchIfNeeded()
                }
        }
        .defaultSize(width: 1100, height: 720)
    }
}
