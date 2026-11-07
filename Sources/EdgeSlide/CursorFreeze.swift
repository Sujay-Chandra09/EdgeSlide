import AppKit
import CoreGraphics

enum CursorFreeze {
    private static let lock = NSLock()
    private static var _frozen = false

    /// Set from the multitouch thread; the actual CoreGraphics call runs on the main thread.
    static var frozen: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _frozen }
        set {
            lock.lock()
            let changed = (_frozen != newValue)
            _frozen = newValue
            lock.unlock()
            guard changed else { return }
            DispatchQueue.main.async {
                CGAssociateMouseAndMouseCursorPosition(newValue ? 0 : 1)
            }
        }
    }

    static func start() {
        // Safety: always give the cursor back when the app quits.
        NotificationCenter.default.addObserver(
            forName: NSApplication.willTerminateNotification, object: nil, queue: .main
        ) { _ in CGAssociateMouseAndMouseCursorPosition(1) }
        print("Cursor freeze ready (no Accessibility permission needed)")
    }
}
