import Foundation

final class Settings {
    static let shared = Settings()
    private let d = UserDefaults.standard

    /// Not persisted: EdgeSlide always starts active.
    var paused = false

    private init() {
        d.register(defaults: [
            "swapSides": false,
            "hapticsEnabled": true,
            "quickMuteEnabled": true,
            "mediaStripEnabled": true,
            "reverseSwipe": false,
            "earlyLock": true,
            "edgeWidth": 0.06,
            "sensitivity": 1.5
        ])
    }

    var swapSides: Bool { d.bool(forKey: "swapSides") }
    var hapticsEnabled: Bool { d.bool(forKey: "hapticsEnabled") }
    var quickMuteEnabled: Bool { d.bool(forKey: "quickMuteEnabled") }
    var mediaStripEnabled: Bool { d.bool(forKey: "mediaStripEnabled") }
    var reverseSwipe: Bool { d.bool(forKey: "reverseSwipe") }
    var earlyLock: Bool { d.bool(forKey: "earlyLock") }
    var edgeWidth: Float { d.float(forKey: "edgeWidth") }
    var sensitivity: Float { d.float(forKey: "sensitivity") }
}
