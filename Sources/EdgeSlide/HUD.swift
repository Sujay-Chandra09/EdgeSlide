import AppKit

enum HUDKind { case volume, brightness }

private final class BarView: NSView {
    private let fill = CALayer()
    var value: CGFloat = 0 { didSet { needsLayout = true } }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.backgroundColor = NSColor.white.withAlphaComponent(0.25).cgColor
        layer?.cornerRadius = frame.height / 2
        fill.backgroundColor = NSColor.white.cgColor
        fill.cornerRadius = frame.height / 2
        layer?.addSublayer(fill)
    }

    required init?(coder: NSCoder) { fatalError("not supported") }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        fill.frame = CGRect(x: 0, y: 0, width: bounds.width * value, height: bounds.height)
        CATransaction.commit()
    }
}

final class HUD {
    static let shared = HUD()

    private var panel: NSPanel?
    private let icon = NSImageView()
    private let bar = BarView(frame: NSRect(x: 0, y: 0, width: 148, height: 6))
    private var hideWork: DispatchWorkItem?

    private func build() -> NSPanel {
        let size = NSSize(width: 220, height: 56)
        let p = NSPanel(contentRect: NSRect(origin: .zero, size: size),
                        styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: false)
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.ignoresMouseEvents = true
        p.hidesOnDeactivate = false
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]

        let effect = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        effect.material = .hudWindow
        effect.blendingMode = .behindWindow
        effect.state = .active
        effect.wantsLayer = true
        effect.layer?.cornerRadius = 16
        effect.layer?.masksToBounds = true

        icon.frame = NSRect(x: 16, y: 14, width: 28, height: 28)
        icon.contentTintColor = .white
        icon.imageScaling = .scaleProportionallyUpOrDown
        bar.frame = NSRect(x: 56, y: 25, width: 148, height: 6)

        effect.addSubview(icon)
        effect.addSubview(bar)
        p.contentView = effect
        return p
    }

    private func symbol(_ kind: HUDKind, _ v: Float) -> String {
        switch kind {
        case .volume:
            if v < 0.01 { return "speaker.slash.fill" }
            if v < 0.34 { return "speaker.wave.1.fill" }
            if v < 0.67 { return "speaker.wave.2.fill" }
            return "speaker.wave.3.fill"
        case .brightness:
            return v < 0.5 ? "sun.min.fill" : "sun.max.fill"
        }
    }

    func show(_ kind: HUDKind, value: Float) {
        DispatchQueue.main.async { [self] in
            let p = panel ?? build()
            panel = p

            icon.image = NSImage(systemSymbolName: symbol(kind, value), accessibilityDescription: nil)
            bar.value = CGFloat(max(0, min(1, value)))

            if let screen = NSScreen.main ?? NSScreen.screens.first {
                let f = screen.visibleFrame
                p.setFrameOrigin(NSPoint(x: f.midX - p.frame.width / 2, y: f.minY + 90))
            }

            hideWork?.cancel()
            p.alphaValue = 1
            p.orderFrontRegardless()

            let work = DispatchWorkItem { [weak self] in
                guard let p = self?.panel else { return }
                NSAnimationContext.runAnimationGroup({ ctx in
                    ctx.duration = 0.25
                    p.animator().alphaValue = 0
                }, completionHandler: {
                    if p.alphaValue == 0 { p.orderOut(nil) }
                })
            }
            hideWork = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
        }
    }
}
