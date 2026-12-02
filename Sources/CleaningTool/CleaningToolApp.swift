import SwiftUI

@main
struct CleaningToolApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var keyboard = KeyboardLocker()
    @State private var screen = ScreenCleaner()

    var body: some Scene {
        Window("Cleaning Tool", id: "main") {
            ContentView(screen: screen)
                .environment(keyboard)
        }
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
