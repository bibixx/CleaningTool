import AppKit

/// Covers every display with a solid colour so dust and smudges are easy to spot.
/// A click anywhere or Esc closes it.
final class ScreenCleaner: ObservableObject {
    enum Mode {
        case white, black

        var background: NSColor { self == .white ? .white : .black }
        var hintColor: NSColor { self == .white ? NSColor(white: 0.55, alpha: 1) : NSColor(white: 0.45, alpha: 1) }
    }

    @Published private(set) var activeMode: Mode?

    private var windows: [NSWindow] = []
    private var previousPresentationOptions: NSApplication.PresentationOptions = []

    func show(_ mode: Mode) {
        dismiss()
        activeMode = mode
        previousPresentationOptions = NSApp.presentationOptions
        NSApp.presentationOptions = [.hideDock, .hideMenuBar]

        for screen in NSScreen.screens {
            let window = OverlayWindow(
                contentRect: screen.frame,
                styleMask: .borderless,
                backing: .buffered,
                defer: false
            )
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
            window.backgroundColor = mode.background
            window.isOpaque = true
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.contentView = OverlayView(mode: mode, showHint: screen == NSScreen.main) { [weak self] in
                self?.dismiss()
            }
            window.setFrame(screen.frame, display: true)
            window.makeKeyAndOrderFront(nil)
            windows.append(window)
        }

        NSApp.activate(ignoringOtherApps: true)
        windows.first(where: { $0.screen == NSScreen.main })?.makeKey()
        NSCursor.setHiddenUntilMouseMoves(true)
    }

    func dismiss() {
        guard !windows.isEmpty else { return }
        windows.forEach { $0.orderOut(nil) }
        windows.removeAll()
        NSApp.presentationOptions = previousPresentationOptions
        activeMode = nil
    }
}

private final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private final class OverlayView: NSView {
    private let onDismiss: () -> Void
    private let hint = NSTextField(labelWithString: "Click anywhere or press Esc to exit")

    init(mode: ScreenCleaner.Mode, showHint: Bool, onDismiss: @escaping () -> Void) {
        self.onDismiss = onDismiss
        super.init(frame: .zero)

        guard showHint else { return }
        hint.font = .systemFont(ofSize: 18, weight: .medium)
        hint.textColor = mode.hintColor
        hint.translatesAutoresizingMaskIntoConstraints = false
        addSubview(hint)
        NSLayoutConstraint.activate([
            hint.centerXAnchor.constraint(equalTo: centerXAnchor),
            hint.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])

        // A leftover label would show up as a smudge, so it fades away.
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.8
                self?.hint.animator().alphaValue = 0
            }
        }
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        window?.makeFirstResponder(self)
    }

    override func mouseDown(with event: NSEvent) { onDismiss() }
    override func rightMouseDown(with event: NSEvent) { onDismiss() }

    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { // Esc
            onDismiss()
        }
    }
}
