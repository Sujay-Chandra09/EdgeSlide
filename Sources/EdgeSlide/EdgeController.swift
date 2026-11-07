import Foundation

enum EdgeSide { case left, right }

final class EdgeController {
    // Tunables
    var edgeWidth: Float = 0.06      // fraction of trackpad width on each side
    var sensitivity: Float = 1.5     // 1.0 = full trackpad height sweeps 0...1

    private var activeID: Int32?
    private var side: EdgeSide?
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
        side = nil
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
            reset()   // our finger disappeared
            return
        }

        // Start a slide only with exactly one finger touching (avoids palm/accidental starts)
        guard count == 1 else { return }
        let t = touches[0]
        guard t.state == touchingState else { return }
        let x = t.normalized.position.x
        let y = t.normalized.position.y

        if x > 1 - edgeWidth {
            guard let current = SystemVolume.get() else { return }
            begin(id: t.identifier, side: .right, y: y, value: current)
        } else if x < edgeWidth {
            guard let current = Brightness.get() else { return }
            begin(id: t.identifier, side: .left, y: y, value: current)
        }
    }

    private func checkCornerTap() {
        guard side == .right, startY > 0.85, maxMove < 0.03,
              Date().timeIntervalSince(startTime) < 0.3 else { return }
        let now = Date()
        if now.timeIntervalSince(lastCornerTap) < 0.4 {
            lastCornerTap = .distantPast
            SystemVolume.toggleMute()
            Haptics.strong()
        } else {
            lastCornerTap = now
        }
    }

    private func begin(id: Int32, side: EdgeSide, y: Float, value: Float) {
        activeID = id
        CursorFreeze.frozen = true
        self.side = side
        startY = y
        startValue = value
        lastSent = -1
        startTime = Date()
        maxMove = 0
        lastHapticStep = Int(value * 20)
        print("slide started on \(side) edge, start value \(String(format: "%.2f", value))")
    }

    private func update(y: Float) {
        maxMove = max(maxMove, abs(y - startY))
        let value = max(0, min(1, startValue + (y - startY) * sensitivity))
        guard abs(value - lastSent) > 0.005 else { return }
        lastSent = value
        let step = Int(value * 20)
        if step != lastHapticStep { lastHapticStep = step; Haptics.tick() }
        switch side {
        case .right?:
            SystemVolume.set(value)
            print(String(format: "volume %.2f", value))
        case .left?:
            Brightness.set(value)
            print(String(format: "brightness %.2f", value))
        case nil:
            break
        }
    }
}

let edgeController = EdgeController()
