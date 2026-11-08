import AppKit

final class WelcomeWindow: NSObject, NSWindowDelegate {
    static let shared = WelcomeWindow()
    private var window: NSWindow?

    func showIfFirstRun() {
        if !UserDefaults.standard.bool(forKey: "hasSeenWelcome") { show() }
    }

    func show() {
        NSApp.activate(ignoringOtherApps: true)
        if let w = window {
            w.makeKeyAndOrderFront(nil)
            return
        }

        let title = NSTextField(labelWithString: "Welcome to EdgeSlide")
        title.font = .boldSystemFont(ofSize: 20)

        let text = """
        Use the edges of your trackpad as sliders.

        •  Right edge: slide up or down to change volume
        •  Left edge: slide up or down to change brightness
        •  Double-tap the top-right corner: mute / unmute
        •  Bottom edge: swipe left or right to skip tracks,
            double-tap to play / pause
        •  ⌃⌥⌘E: pause or resume EdgeSlide

        Everything can be adjusted from the menu bar icon.

        If the gestures don't respond, allow EdgeSlide in System Settings under Privacy & Security (Input Monitoring and Accessibility), then reopen the app.
        """
        let body = NSTextField(wrappingLabelWithString: text)
        body.preferredMaxLayoutWidth = 380

        let inputBtn = NSButton(title: "Input Monitoring…", target: self, action: #selector(openInputMonitoring))
        let accBtn = NSButton(title: "Accessibility…", target: self, action: #selector(openAccessibility))
        let doneBtn = NSButton(title: "Got it", target: self, action: #selector(done))
        doneBtn.keyEquivalent = "\r"
        let buttons = NSStackView(views: [inputBtn, accBtn, doneBtn])
        buttons.orientation = .horizontal
        buttons.spacing = 10

        let stack = NSStackView(views: [title, body, buttons])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 16
        stack.edgeInsets = NSEdgeInsets(top: 24, left: 24, bottom: 24, right: 24)

        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 428, height: 400),
                         styleMask: [.titled, .closable], backing: .buffered, defer: false)
        w.title = "EdgeSlide"
        w.isReleasedWhenClosed = false
        w.delegate = self
        w.contentView = stack
        w.setContentSize(stack.fittingSize)
        w.center()
        w.makeKeyAndOrderFront(nil)
        window = w
    }

    @objc private func openInputMonitoring() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_ListenEvent")
    }

    @objc private func openAccessibility() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    private func open(_ url: String) {
        if let u = URL(string: url) { NSWorkspace.shared.open(u) }
    }

    @objc private func done() { window?.close() }

    func windowWillClose(_ notification: Notification) {
        UserDefaults.standard.set(true, forKey: "hasSeenWelcome")
    }
}
