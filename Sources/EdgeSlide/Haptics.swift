import AppKit

enum Haptics {
    static func tick() {
        guard Settings.shared.hapticsEnabled else { return }
        DispatchQueue.main.async {
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        }
    }

    static func strong() {
        guard Settings.shared.hapticsEnabled else { return }
        DispatchQueue.main.async {
            let p = NSHapticFeedbackManager.defaultPerformer
            p.perform(.generic, performanceTime: .now)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
                p.perform(.generic, performanceTime: .now)
            }
        }
    }
}
