import Foundation

final class MediaStrip {
    var zoneHeight: Float = 0.08     // bottom 8% of the trackpad
    var edgeInset: Float = 0.06      // leave the side edges to volume/brightness
    var swipeDistance: Float = 0.2   // fraction of trackpad width
    var reverseSwipe = false

    private var activeID: Int32?
    private var startX: Float = 0
    private var startY: Float = 0
    private var startTime = Date()
    private var maxMove: Float = 0
    private var fired = false
    private var lastTap = Date.distantPast
    private let touchingState: Int32 = 4

    func reset() {
        guard activeID != nil else { return }
        let wasTap = !fired && maxMove < 0.03 && Date().timeIntervalSince(startTime) < 0.3
        activeID = nil
        if wasTap { registerTap() }
    }

    private func registerTap() {
        let now = Date()
        if now.timeIntervalSince(lastTap) < 0.4 {
            lastTap = .distantPast
            Log.d("media: play/pause")
            MediaKeys.send(.playPause)
        } else {
            lastTap = now
        }
    }

    func handle(_ touches: UnsafeMutablePointer<MTTouch>, count: Int) {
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

        guard Settings.shared.mediaStripEnabled else { return }
        guard count == 1 else { return }
        let t = touches[0]
        guard t.state == touchingState else { return }
        let x = t.normalized.position.x
        let y = t.normalized.position.y
        guard y < zoneHeight, x > edgeInset, x < 1 - edgeInset else { return }

        activeID = t.identifier
        startX = x
        startY = y
        startTime = Date()
        maxMove = 0
        fired = false
    }

    private func update(x: Float, y: Float) {
        let dx = x - startX
        maxMove = max(maxMove, abs(dx), abs(y - startY))
        guard !fired, abs(dx) > swipeDistance else { return }
        fired = true
        let forward = (dx > 0) != Settings.shared.reverseSwipe
        Log.d("media: \(forward ? "next" : "previous")")
        MediaKeys.send(forward ? .next : .previous)
        Haptics.tick()
    }
}

let mediaStrip = MediaStrip()
