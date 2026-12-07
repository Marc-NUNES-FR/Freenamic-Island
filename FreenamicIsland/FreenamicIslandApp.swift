import SwiftUI

@main
struct FreenamicIslandApp: App {
    @StateObject private var themeStore = ThemeStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(themeStore)
                .tint(Color(freenamicHex: themeStore.accentHex))
                .onOpenURL { url in
                    DeepLinkRouter.post(url)
                }
        }
    }
}

/// Routage des liens `freenamicisland://` provenant de l'île.
enum DeepLinkRouter {
    static let received = Notification.Name("freenamicisland.linkReceived")

    static func post(_ url: URL) {
        NotificationCenter.default.post(name: received, object: url)
    }
}
