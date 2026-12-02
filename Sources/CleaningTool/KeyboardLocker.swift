import AppKit
import ApplicationServices
import Observation

/// Swallows every keyboard event system-wide through a CGEvent tap.
/// The tap needs Accessibility permission; the mouse keeps working so the user can unlock.
@Observable
final class KeyboardLocker {
    private(set) var isLocked = false

    @ObservationIgnored private var tap: CFMachPort?
    @ObservationIgnored private var runLoopSource: CFRunLoopSource?

    /// NX_SYSDEFINED carries media, volume and brightness keys.
    private static let systemDefinedEventType: UInt32 = 14
    /// NX_SUBTYPE_AUX_CONTROL_BUTTONS: the system-defined subtype used by media keys.
    /// Other subtypes (e.g. aux mouse buttons) pass through so the mouse stays usable.
    private static let auxControlButtonsSubtype: Int16 = 8

    @discardableResult
    static func isTrusted(prompt: Bool) -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: prompt] as CFDictionary)
    }

    /// Returns false when Accessibility permission is missing or the tap can't be created.
    @discardableResult
    func lock() -> Bool {
        guard !isLocked else { return true }
        guard Self.isTrusted(prompt: true) else { return false }

        let keyboardTypes: [CGEventType] = [.keyDown, .keyUp, .flagsChanged]
        var mask = keyboardTypes.reduce(CGEventMask(0)) { $0 | (1 << $1.rawValue) }
        mask |= 1 << Self.systemDefinedEventType

        let callback: CGEventTapCallBack = { _, type, event, refcon in
            // macOS disables a tap that is slow or interrupted; turn it back on.
            if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
                if let refcon {
                    let locker = Unmanaged<KeyboardLocker>.fromOpaque(refcon).takeUnretainedValue()
                    if let tap = locker.tap { CGEvent.tapEnable(tap: tap, enable: true) }
                }
                return Unmanaged.passUnretained(event)
            }

            if type.rawValue == KeyboardLocker.systemDefinedEventType {
                let subtype = NSEvent(cgEvent: event)?.subtype.rawValue
                return subtype == KeyboardLocker.auxControlButtonsSubtype ? nil : Unmanaged.passUnretained(event)
            }

            return nil
        }

        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: mask,
            callback: callback,
            userInfo: Unmanaged.passUnretained(self).toOpaque()
        ) else {
            return false
        }

        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)

        self.tap = tap
        self.runLoopSource = source
        isLocked = true
        return true
    }

    func unlock() {
        guard isLocked else { return }
        if let tap {
            CGEvent.tapEnable(tap: tap, enable: false)
            CFMachPortInvalidate(tap)
        }
        if let runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), runLoopSource, .commonModes)
        }
        tap = nil
        runLoopSource = nil
        isLocked = false
    }

    deinit {
        unlock()
    }
}
