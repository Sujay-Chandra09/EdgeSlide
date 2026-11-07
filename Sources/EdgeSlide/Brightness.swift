import CoreGraphics
import Foundation

enum Brightness {
    private typealias GetFn = @convention(c) (UInt32, UnsafeMutablePointer<Float>) -> Int32
    private typealias SetFn = @convention(c) (UInt32, Float) -> Int32

    private static let handle: UnsafeMutableRawPointer? = dlopen(
        "/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)

    private static let getFn: GetFn? = {
        guard let h = handle, let s = dlsym(h, "DisplayServicesGetBrightness") else { return nil }
        return unsafeBitCast(s, to: GetFn.self)
    }()

    private static let setFn: SetFn? = {
        guard let h = handle, let s = dlsym(h, "DisplayServicesSetBrightness") else { return nil }
        return unsafeBitCast(s, to: SetFn.self)
    }()

    /// Built-in display if there is one, otherwise the main display.
    private static func targetDisplay() -> CGDirectDisplayID {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        if CGGetActiveDisplayList(16, &ids, &count) == .success {
            for i in 0..<Int(count) where CGDisplayIsBuiltin(ids[i]) != 0 {
                return ids[i]
            }
        }
        return CGMainDisplayID()
    }

    static func get() -> Float? {
        guard let fn = getFn else { print("DisplayServices not available"); return nil }
        var value: Float = 0
        return fn(targetDisplay(), &value) == 0 ? value : nil
    }

    static func set(_ value: Float) {
        guard let fn = setFn else { return }
        let status = fn(targetDisplay(), max(0, min(1, value)))
        if status != 0 { print("Set brightness failed: \(status)") }
    }
}
