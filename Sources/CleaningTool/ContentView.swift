import SwiftUI

extension Color {
    /// The teal from the app icon, used as the app's accent colour.
    static let brand = Color(red: 0.09, green: 0.58, blue: 0.58)
}

struct ContentView: View {
    @Environment(KeyboardLocker.self) private var keyboard
    let screen: ScreenCleaner
    @AppStorage("startLockedOnLaunch") private var startLockedOnLaunch = false
    @State private var permissionMissing = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(spacing: 20) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 128, height: 128)
                    // The icon image has transparent margins built in.
                    .padding(-8)

                VStack(alignment: .leading, spacing: 16) {
                    keyboardSection
                    Divider()
                    screenSection
                }
            }
            .padding(.horizontal, 28)
            .padding(.top, 12)
            .padding(.bottom, 28)

            if permissionMissing {
                permissionBanner
            }
        }
        .frame(width: 480)
        .translucentWindowBackground()
        .onAppear {
            permissionMissing = !KeyboardLocker.isTrusted(prompt: false)
            if startLockedOnLaunch { lockKeyboard() }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            permissionMissing = !KeyboardLocker.isTrusted(prompt: false)
        }
    }

    private var keyboardSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            lockButton

            Label {
                Text("Your keyboard stays locked until you click the button again.")
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.primary)
            }
            .font(.callout)

            HStack {
                Text("Automatically lock the keyboard when the app opens")
                Spacer()
                Toggle("Automatically lock the keyboard when the app opens", isOn: $startLockedOnLaunch)
                    .labelsHidden()
                    .toggleStyle(.switch)
                    .tint(.brand)
            }
        }
    }

    private var lockButton: some View {
        Button(action: toggleKeyboard) {
            HStack(spacing: 8) {
                // Shows the keyboard's state: open while unlocked, so locking plays the click.
                Padlock(isOpen: !keyboard.isLocked)
                    .frame(height: 15)
                // A new identity per state lets the old title blur out while the new one blurs in.
                Text(keyboard.isLocked ? "Unlock Keyboard" : "Lock Keyboard")
                    .id(keyboard.isLocked)
                    .transition(.blurReplace)
            }
            .font(.title3.weight(.semibold))
            .animation(.snappy, value: keyboard.isLocked)
        }
        .buttonStyle(CallToActionButtonStyle(color: keyboard.isLocked ? .red : .brand))
        .animation(.snappy, value: keyboard.isLocked)
    }

    private var screenSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Screen cleaning")
                .font(.headline)
            HStack(spacing: 10) {
                Button { screen.show(.white) } label: {
                    Label("White Screen", systemImage: "sun.max.fill")
                        .frame(maxWidth: .infinity)
                }
                Button { screen.show(.black) } label: {
                    Label("Black Screen", systemImage: "moon.fill")
                        .frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(.primary)
            .controlSize(.large)
            .glassButtonStyle()
            Text("Covers every display. White shows smudges, black shows dust.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var permissionBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.yellow)
            Text("Locking the keyboard needs Accessibility permission.")
                .font(.callout)
            Spacer()
            Button("Open Settings") {
                KeyboardLocker.isTrusted(prompt: true)
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
        }
        .padding(.horizontal, 28)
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

/// A padlock that animates like a real one. Opening raises the shackle and swings it out
/// to the right around its right leg. Locking swings it back, drops it into the body and
/// gives the whole lock a small bump as it clicks shut.
/// Sized by its height; it widens while open to make room for the swung shackle.
struct Padlock: View {
    var isOpen: Bool

    fileprivate struct Pose {
        /// 0 is closed, 1 is fully swung open.
        var swing: Double
        /// How far the shackle is raised, as a fraction of the height.
        var lift: Double
        /// Vertical scale of the whole lock, dipped briefly for the click.
        var squash: Double
    }

    var body: some View {
        KeyframeAnimator(
            initialValue: Pose(swing: isOpen ? 1 : 0, lift: isOpen ? 0.05 : 0, squash: 1),
            trigger: isOpen
        ) { pose in
            PadlockDrawing(pose: pose)
        } keyframes: { _ in
            // The animator starts from the resting pose of the new state, so each track
            // first jumps back to the pose being left.
            // Opening: raise, then swing. Locking: swing while raised, then drop.
            KeyframeTrack(\.lift) {
                MoveKeyframe(isOpen ? 0 : 0.05)
                LinearKeyframe(0.16, duration: 0.15, timingCurve: .easeOut)
                LinearKeyframe(0.16, duration: isOpen ? 0.3 : 0.2)
                SpringKeyframe(isOpen ? 0.05 : 0, duration: 0.3, spring: Spring(duration: 0.3, bounce: isOpen ? 0 : 0.5))
            }
            KeyframeTrack(\.swing) {
                MoveKeyframe(isOpen ? 0 : 1)
                LinearKeyframe(isOpen ? 0 : 1, duration: isOpen ? 0.15 : 0.05)
                LinearKeyframe(isOpen ? 1 : 0, duration: 0.3, timingCurve: .easeInOut)
            }
            KeyframeTrack(\.squash) {
                MoveKeyframe(1)
                LinearKeyframe(1, duration: 0.4)
                LinearKeyframe(isOpen ? 1 : 0.88, duration: 0.06, timingCurve: .easeIn)
                SpringKeyframe(1, duration: 0.3, spring: .bouncy)
            }
        }
    }
}

private struct PadlockDrawing: View {
    let pose: Padlock.Pose

    var body: some View {
        PadlockShape(pose: pose)
            .scaleEffect(x: 1, y: pose.squash, anchor: .bottom)
            .aspectRatio(0.66 + 0.32 * pose.swing, contentMode: .fit)
    }
}

/// The body and shackle merged into one path, so it fills evenly with a translucent
/// colour and the raised shackle can draw above the frame without being clipped.
private struct PadlockShape: Shape {
    let pose: Padlock.Pose

    func path(in rect: CGRect) -> Path {
        let h = rect.height
        let bodyWidth = h * 0.66
        let bodyHeight = h * 0.55
        let shackleWidth = bodyWidth * 0.6
        let shackleHeight = h * 0.5
        let line = h * 0.09

        let bodyRect = CGRect(x: rect.minX, y: rect.maxY - bodyHeight, width: bodyWidth, height: bodyHeight)
        let body = Path(roundedRect: bodyRect, cornerRadius: h * 0.12, style: .continuous)

        let left = rect.minX + (bodyWidth - shackleWidth) / 2
        let legBottom = bodyRect.minY + line - pose.lift * h
        let r = shackleWidth / 2
        var shackle = Path()
        shackle.move(to: CGPoint(x: left, y: legBottom))
        shackle.addLine(to: CGPoint(x: left, y: legBottom - shackleHeight + r))
        shackle.addArc(center: CGPoint(x: left + r, y: legBottom - shackleHeight + r), radius: r, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
        // The right leg is the pivot and stays in the body while the shackle is raised,
        // so it reaches further down than the free left leg.
        shackle.addLine(to: CGPoint(x: left + shackleWidth, y: legBottom + h * 0.2))

        // Swinging around the right leg is a horizontal scale of cos(angle) about that leg:
        // the flat projection of a 3D rotation.
        let pivot = left + shackleWidth
        let swing = CGAffineTransform(translationX: pivot, y: 0)
            .scaledBy(x: cos(pose.swing * .pi), y: 1)
            .translatedBy(x: -pivot, y: 0)
        let stroked = shackle
            .strokedPath(StrokeStyle(lineWidth: line, lineCap: .round))
            .applying(swing)

        return body.union(stroked)
    }
}

/// The filled capsule for the main action. It is drawn in SwiftUI rather than with the
/// system button styles, which render their label through AppKit and so skip SwiftUI
/// transitions and symbol effects inside it.
private struct CallToActionButtonStyle: ButtonStyle {
    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .tintedCapsuleBackground(color)
            .contentShape(.capsule)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.snappy, value: configuration.isPressed)
    }
}

private extension View {
    /// Liquid Glass on macOS 26, the bordered style before it.
    @ViewBuilder
    func glassButtonStyle() -> some View {
        if #available(macOS 26, *) {
            buttonStyle(.glass)
        } else {
            buttonStyle(.bordered)
        }
    }

    /// A tinted Liquid Glass capsule on macOS 26, a solid capsule before it.
    @ViewBuilder
    func tintedCapsuleBackground(_ color: Color) -> some View {
        if #available(macOS 26, *) {
            glassEffect(.regular.tint(color).interactive(), in: .capsule)
        } else {
            background(color, in: .capsule)
        }
    }

    /// Lets the desktop show through the window background on macOS 15 and later,
    /// with the title bar sharing that background instead of drawing its own.
    @ViewBuilder
    func translucentWindowBackground() -> some View {
        if #available(macOS 15, *) {
            containerBackground(.thickMaterial, for: .window)
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        } else {
            self
        }
    }
}
