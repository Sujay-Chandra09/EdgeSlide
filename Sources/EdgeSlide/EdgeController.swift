import Foundation

enum EdgeControl { case volume, brightness }

final class EdgeController {
    // Direction lock thresholds (fractions of trackpad size)
    private let verticalLockDistance: Float = 0.02
    private let verticalDominance: Float = 1.5
    private let horizontalCancelDistance: Float = 0.03

    private var activeID: Int32?
    private var ignoredID: Int32?
    private var control: EdgeControl?
    private var locked = false

    private var originX: Float = 0
    private var originY: Float = 0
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
            if locked { Log.d("slide ended") } else { checkCornerTap() }
        }
        activeID = nil
        control = nil
        locked = false
        lastSent = -1
        ignoredID = nil
    }

    func handle(_ touches: UnsafeMutablePointer<MTTouch>, count: Int) {
        // A touch that started as a horizontal swipe stays ignored until it lifts
        if let ig = ignoredID {
            var stillDown = false
            for i in 0..<count where touches[i].identifier == ig && touches[i].state == touchingState {
                stillDown = true
            }
            if stillDown { return }
            ignoredID = nil
        }

        // Continue the active touch
        if let id = activeID {
            for i in 0..<count {
                let t = touches[i]
                if t.identifier == id {
                    if t.state == touchingState {
                        update(x: t.normalized.position.x, y: t.normalized.position.y)
                    } else {
                        reset()
                    }
                    return
                }
            }
            reset()
            return
        }

        // Begin a pending touch: exactly one finger, inside an edge zone
        guard count == 1 else { return }
        let t = touches[0]
        guard t.state == touchingState else { return }
        let x = t.normalized.position.x
        let y = t.normalized.position.y

        let s = Settings.shared
        let rightControl: EdgeControl = s.swapSides ? .brightness : .volume
        let leftControl: EdgeControl = s.swapSides ? .volume : .brightness

        if x > 1 - s.edgeWidth {
            begin(rightControl, id: t.identifier, x: x, y: y)
        } else if x < s.edgeWidth {
            begin(leftControl, id: t.identifier, x: x, y: y)
        }
    }

    private func begin(_ control: EdgeControl, id: Int32, x: Float, y: Float) {
        activeID = id
        self.control = control
        locked = false
        originX = x
        originY = y
        startTime = Date()
        maxMove = 0
        // Early lock: pin the pointer right away so it doesn't drift before the slide is recognised
        if Settings.shared.earlyLock { CursorFreeze.frozen = true }
    }

    private func cancelPending() {
        CursorFreeze.frozen = false
        ignoredID = activeID
        activeID = nil
        control = nil
        locked = false
    }

    private func checkCornerTap() {
        guard Settings.shared.quickMuteEnabled, control == .volume,
              originY > 0.85, maxMove < 0.03,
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

    private func update(x: Float, y: Float) {
        let dx = abs(x - originX)
        let dy = abs(y - originY)
        maxMove = max(maxMove, dx, dy)

        if !locked {
            if Settings.shared.earlyLock { CursorFreeze.hold() }

            // Horizontal motion first: this isn't our gesture
            if dx > horizontalCancelDistance && dx >= dy {
                cancelPending()
                return
            }
            // Wait until the movement is clearly vertical
            guard dy > verticalLockDistance, dy > dx * verticalDominance else { return }

            let current: Float?
            switch control {
            case .volume?: current = SystemVolume.get()
            case .brightness?: current = Brightness.get()
            case nil: current = nil
            }
            guard let value = current else { cancelPending(); return }

            locked = true
            CursorFreeze.frozen = true
            startY = y
            startValue = value
            lastSent = -1
            lastHapticStep = Int(value * 20)
            Log.d("slide started: \(String(describing: control)), start value \(String(format: "%.2f", value))")
            return
        }

        CursorFreeze.hold()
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
