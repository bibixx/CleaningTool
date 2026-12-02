import SwiftUI

@main
struct CleaningToolApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var keyboard = KeyboardLocker()
    @StateObject private var screen = ScreenCleaner()

    init() {
        // Used by build.sh to produce the .icns: `CleaningTool --export-icon <dir>.iconset`
        let args = CommandLine.arguments
        if let index = args.firstIndex(of: "--export-icon"), index + 1 < args.count {
            do {
                try MainActor.assumeIsolated {
                    try IconExporter.export(to: URL(fileURLWithPath: args[index + 1]))
                }
                exit(0)
            } catch {
                FileHandle.standardError.write(Data("Icon export failed: \(error)\n".utf8))
                exit(1)
            }
        }
    }

    var body: some Scene {
        Window("Cleaning Tool", id: "main") {
            ContentView()
                .environmentObject(keyboard)
                .environmentObject(screen)
        }
        .windowResizability(.contentSize)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
