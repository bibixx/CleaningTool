import SwiftUI

extension Color {
    /// The blue-green from the middle of the app icon's background, used as the app's accent colour.
    /// Lighter in light mode, where the darker teal looks heavy on a light window.
    static let brand = Color(nsColor: NSColor(name: nil) { appearance in
        appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            ? NSColor(srgbRed: 0.07, green: 0.50, blue: 0.62, alpha: 1)
            : NSColor(srgbRed: 0.09, green: 0.56, blue: 0.67, alpha: 1)
    })
}

struct ContentView: View {
    @Environment(KeyboardLocker.self) private var keyboard
    let screen: ScreenCleaner
    @AppStorage("startLockedOnLaunch") private var startLockedOnLaunch = false
    @State private var permissionMissing = false

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 28)
                .padding(.bottom, 4)

            Form {
                if permissionMissing {
                    Section {
                        permissionRow
                    }
                }

                Section {
                    Toggle("Automatically lock the keyboard when the app opens", isOn: $startLockedOnLaunch)
                        .tint(.brand)
                } header: {
                    Text("Keyboard")
                }

                Section {
                    screenRow(title: "White screen", detail: "Makes smudges and streaks visible", mode: .white)
                    screenRow(title: "Black screen", detail: "Makes dust and specks visible", mode: .black)
                } header: {
                    Text("Screen cleaning")
                }
            }
            .formStyle(.grouped)
            .scrollContentBackground(.hidden)
            .scrollDisabled(true)
            .fixedSize(horizontal: false, vertical: true)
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

    private var header: some View {
        VStack(spacing: 6) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
                // The icon image has transparent margins built in.
                .padding(-6)
            Text("Cleaning Tool")
                .font(.title2.bold())
                .padding(.top, 6)
            Text("Lock the keyboard and blank your screens while you clean them.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            lockButton
                .padding(.top, 14)
        }
    }

    private func screenRow(title: String, detail: String, mode: ScreenCleaner.Mode) -> some View {
        ScreenRow(title: title, detail: detail, swatch: mode == .white ? .white : .black, edge: mode == .white ? .top : .bottom) {
            screen.show(mode)
        }
    }

    private var permissionRow: some View {
        LabeledContent {
            Button("Open Settings") {
                KeyboardLocker.isTrusted(prompt: true)
                NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
            }
        } label: {
            Label {
                Text("Accessibility permission needed")
                Text("Locking the keyboard needs it to intercept key presses.")
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.yellow)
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

/// A form row that is itself the button: a colour swatch, a title with a description,
/// and a full-screen glyph, with a highlight on hover.
private struct ScreenRow: View {
    let title: String
    let detail: String
    let swatch: Color
    /// Which edge of the card this row sits on, so the highlight follows its corners.
    let edge: VerticalEdge?
    let action: () -> Void
    @State private var isHovered = false

    private let cardCornerRadius: CGFloat = 12

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(swatch)
                    .overlay {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(Color.primary.opacity(0.2), lineWidth: 1)
                    }
                    .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "display")
                    .foregroundStyle(.secondary)
                    .padding(.trailing, 6)
            }
            .padding(.vertical, 2)
            // Fills the whole row out to the card's edges, like System Settings. The form
            // insets rows by about 10 points, so the highlight reaches that far past the
            // content, rounding the corners it shares with the card.
            .background {
                UnevenRoundedRectangle(
                    topLeadingRadius: edge == .top ? cardCornerRadius : 0,
                    bottomLeadingRadius: edge == .bottom ? cardCornerRadius : 0,
                    bottomTrailingRadius: edge == .bottom ? cardCornerRadius : 0,
                    topTrailingRadius: edge == .top ? cardCornerRadius : 0,
                    style: .continuous
                )
                .fill(Color.primary.opacity(isHovered ? 0.06 : 0))
                .padding(-10)
            }
            .contentShape(.rect.inset(by: -10))
        }
        .buttonStyle(.plain)
        .onHover { isHovered = $0 }
        .animation(.easeOut(duration: 0.12), value: isHovered)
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
    /// with the title bar sharing that background instead of drawing its own. The
    /// title text is hidden because the header already shows the app name; the window
    /// keeps its title for the Window menu and Mission Control.
    @ViewBuilder
    func translucentWindowBackground() -> some View {
        if #available(macOS 15, *) {
            containerBackground(.thickMaterial, for: .window)
                .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
                .toolbar(removing: .title)
        } else {
            self
        }
    }
}
