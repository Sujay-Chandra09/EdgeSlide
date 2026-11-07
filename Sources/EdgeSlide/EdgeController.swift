import Foundation

enum EdgeControl { case volume, brightness }

final class EdgeController {
    private var activeID: Int32?
    private var control: EdgeControl?
    private var startY: Float = 0
    private var startValue: Float = 0
    private var lastSent: Float = -1
    private var startTime = Date()
    private var maxMove: Float = 0
    private var lastCornerTap = Date.distantPast
    private var lastHapticStep = 0
    private let touchingState: Int32 = 4

    func reset() {
        CursorFreeze.frozen = false
        if activeID != nil {
            print("slide ended")
            checkCornerTap()
        }
        activeID = nil
        control = nil
        lastSent = -1
    }

    func handle(_ touches: UnsafeMutablePointer<MTTouch>, count: Int) {
        // Continue an active slide
        if let id = activeID {
            for i in 0..<count {
                let t = touches[i]
                if t.identifier == id {
                    if t.state == touchingState {
                        update(y: t.normalized.position.y)
                    } else {
                        reset()
                    }
                    return
                }
            }
            reset()
            return
        }

        // Start a slide only with exactly one finger down
        guard count == 1 else { return }
        let t = touches[0]
        guard t.state == touchingState else { return }
        let x = t.normalized.position.x
        let y = t.normalized.position.y

        let s = Settings.shared
        let rightControl: EdgeControl = s.swapSides ? .brightness : .volume
        let leftControl: EdgeControl = s.swapSides ? .volume : .brightness

        if x > 1 - s.edgeWidth {
            start(rightControl, id: t.identifier, y: y)
        } else if x < s.edgeWidth {
            start(leftControl, id: t.identifier, y: y)
        }
    }

    private func start(_ control: EdgeControl, id: Int32, y: Float) {
        let current: Float?
        switch control {
        case .volume: current = SystemVolume.get()
        case .brightness: current = Brightness.get()
        }
        guard let value = current else { return }

        activeID = id
        CursorFreeze.frozen = true
        self.control = control
        startY = y
        startValue = value
        lastSent = -1
        startTime = Date()
        maxMove = 0
        lastHapticStep = Int(value * 20)
        print("slide started: \(control), start value \(String(format: "%.2f", value))")
    }

    private func checkCornerTap() {
        guard Settings.shared.quickMuteEnabled, control == .volume,
              startY > 0.85, maxMove < 0.03,
              Date().timeIntervalSince(startTime) < 0.3 else { return }
        let now = Date()
        if now.timeIntervalSince(lastCornerTap) < 0.4 {
            lastCornerTap = .distantPast
            SystemVolume.toggleMute()
            Haptics.strong()
            HUD.shared.show(.volume, value: SystemVolume.get() ?? 0)
        } else {
            lastCornerTap = now
        }
    }

    private func update(y: Float) {
        maxMove = max(maxMove, abs(y - startY))
        let value = max(0, min(1, startValue + (y - startY) * Settings.shared.sensitivity))
        guard abs(value - lastSent) > 0.005 else { return }
        lastSent = value

        let step = Int(value * 20)
        if step != lastHapticStep { lastHapticStep = step; Haptics.tick() }

        switch control {
        case .volume?:
            SystemVolume.set(value)
            HUD.shared.show(.volume, value: value)
        case .brightness?:
            Brightness.set(value)
            HUD.shared.show(.brightness, value: value)
        case nil:
            break
        }
    }
}

let edgeController = EdgeController()
