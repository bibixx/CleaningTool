import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var keyboard: KeyboardLocker
    @EnvironmentObject private var screen: ScreenCleaner
    @AppStorage("startLockedOnLaunch") private var startLockedOnLaunch = false
    @State private var permissionMissing = false

    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 24) {
                AppIconView()
                    .frame(width: 130, height: 130)
                    .padding(.top, 4)

                VStack(alignment: .leading, spacing: 14) {
                    keyboardSection
                    Divider().padding(.vertical, 2)
                    screenSection
                }
            }
            .padding(24)

            if permissionMissing {
                permissionBanner
            }
        }
        .frame(width: 600)
        .onAppear {
            permissionMissing = !KeyboardLocker.isTrusted(prompt: false)
            if startLockedOnLaunch { lockKeyboard() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissionMissing = !KeyboardLocker.isTrusted(prompt: false)
        }
    }

    private var keyboardSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            lockButton

            Text("ATTENTION: This locks your keyboard COMPLETELY until you press the button again. You won't be able to type anything while it's locked.")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Toggle("Start cleaning mode immediately after starting this app", isOn: $startLockedOnLaunch)
                .toggleStyle(.checkbox)
        }
    }

    @ViewBuilder
    private var lockButton: some View {
        let button = Button(action: toggleKeyboard) {
            Text(keyboard.isLocked
                 ? "Keyboard is locked. Click to unlock!"
                 : "Click to start cleaning mode / lock the keyboard!")
                .font(.system(size: 15, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .controlSize(.large)

        if keyboard.isLocked {
            button.buttonStyle(.borderedProminent).tint(.red)
        } else {
            button.buttonStyle(.bordered)
        }
    }

    private var screenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Screen cleaning")
                .font(.system(size: 13, weight: .semibold))
            HStack(spacing: 10) {
                Button { screen.show(.white) } label: {
                    Label("White screen", systemImage: "sun.max.fill")
                        .frame(maxWidth: .infinity)
                }
                Button { screen.show(.black) } label: {
                    Label("Black screen", systemImage: "moon.fill")
                        .frame(maxWidth: .infinity)
                }
            }
            .controlSize(.large)
            Text("Fills every display. White shows smudges, black shows dust. Click anywhere or press Esc to exit.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var permissionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            Text("Locking the keyboard needs Accessibility permission.")
                .font(.system(size: 12))
            Spacer()
            Button("Open Settings") {
                KeyboardLocker.isTrusted(prompt: true)
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 10)
        .background(.quaternary)
    }

    private func toggleKeyboard() {
        if keyboard.isLocked {
            keyboard.unlock()
        } else {
            lockKeyboard()
        }
    }

    private func lockKeyboard() {
        permissionMissing = !keyboard.lock()
    }
}
