import AppKit
import CoreGraphics

enum CursorFreeze {
    private static let lock = NSLock()
    private static var _frozen = false
    private static var anchor = CGPoint.zero

    static var frozen: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _frozen }
        set {
            lock.lock()
            let changed = (_frozen != newValue)
            _frozen = newValue
            if changed && newValue {
                anchor = CGEvent(source: nil)?.location ?? .zero
            }
            lock.unlock()
            guard changed else { return }
            DispatchQueue.main.async {
                CGAssociateMouseAndMouseCursorPosition(newValue ? 0 : 1)
            }
        }
    }

    /// Call on every touch frame during a slide: snaps the pointer back to where it started.
    static func hold() {
        lock.lock()
        let on = _frozen
        let p = anchor
        lock.unlock()
        guard on else { return }
        CGWarpMouseCursorPosition(p)
    }

    static func start() {
        // Don't pause mouse events after each warp
        CGEventSource(stateID: .combinedSessionState)?.localEventsSuppressionInterval = 0
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in CGAssociateMouseAndMouseCursorPosition(1) }
        print("Cursor freeze ready")
    }
}
