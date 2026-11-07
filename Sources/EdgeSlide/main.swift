import AppKit

// MARK: - Private MultitouchSupport types (layout from community headers)
struct MTPoint { var x: Float; var y: Float }
struct MTVector { var position: MTPoint; var velocity: MTPoint }
struct MTTouch {
    var frame: Int32
    var timestamp: Double
    var identifier: Int32
    var state: Int32
    var unknown1: Int32
    var unknown2: Int32
    var normalized: MTVector      // position.x / position.y are 0...1
    var size: Float
    var unknown3: Int32
    var angle: Float
    var majorAxis: Float
    var minorAxis: Float
    var unknown4: MTVector
    var unknown5a: Int32
    var unknown5b: Int32
    var unknown6: Float
}

typealias MTDeviceRef = UnsafeMutableRawPointer
typealias MTContactCallback = @convention(c) (
    MTDeviceRef?, UnsafeMutableRawPointer?, Int32, Double, Int32) -> Int32
typealias MTCreateListFn = @convention(c) () -> Unmanaged<CFArray>?
typealias MTRegisterFn = @convention(c) (MTDeviceRef, MTContactCallback) -> Void
typealias MTStartFn = @convention(c) (MTDeviceRef, Int32) -> Void
typealias MTStopFn = @convention(c) (MTDeviceRef) -> Void

let touchCallback: MTContactCallback = { _, rawTouches, count, _, _ in
    guard let rawTouches = rawTouches, count > 0 else { return 0 }
    let touches = rawTouches.assumingMemoryBound(to: MTTouch.self)
    for i in 0..<Int(count) {
        let t = touches[i]
        print(String(format: "finger %d  x=%.3f  y=%.3f",
                     t.identifier, t.normalized.position.x, t.normalized.position.y))
    }
    return 0
}

// MARK: - Loads MultitouchSupport at runtime and listens to all trackpads
final class MultitouchManager {
    private let createList: MTCreateListFn
    private let register: MTRegisterFn
    private let startDevice: MTStartFn
    private let stopDevice: MTStopFn
    private var deviceList: CFArray?
    private var devices: [MTDeviceRef] = []

    init?() {
        let path = "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"
        guard let handle = dlopen(path, RTLD_NOW) else {
            print("Could not load MultitouchSupport")
            return nil
        }
        guard let a = dlsym(handle, "MTDeviceCreateList"),
              let b = dlsym(handle, "MTRegisterContactFrameCallback"),
              let c = dlsym(handle, "MTDeviceStart"),
              let d = dlsym(handle, "MTDeviceStop") else {
            print("Could not find MultitouchSupport symbols")
            return nil
        }
        createList = unsafeBitCast(a, to: MTCreateListFn.self)
        register = unsafeBitCast(b, to: MTRegisterFn.self)
        startDevice = unsafeBitCast(c, to: MTStartFn.self)
        stopDevice = unsafeBitCast(d, to: MTStopFn.self)
    }

    func start() {
        stop()
        guard let list = createList()?.takeRetainedValue() else {
            print("No multitouch devices found")
            return
        }
        deviceList = list   // keep the array alive so device pointers stay valid
        for i in 0..<CFArrayGetCount(list) {
            guard let p = CFArrayGetValueAtIndex(list, i) else { continue }
            let device = UnsafeMutableRawPointer(mutating: p)
            register(device, touchCallback)
            startDevice(device, 0)
            devices.append(device)
        }
        print("Listening on \(devices.count) multitouch device(s)")
    }

    func stop() {
        for device in devices { stopDevice(device) }
        devices.removeAll()
        deviceList = nil
    }
}

// MARK: - App
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var multitouch: MultitouchManager?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "slider.horizontal.3",
                                           accessibilityDescription: "EdgeSlide")
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Quit EdgeSlide",
                                action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
        statusItem.menu = menu

        multitouch = MultitouchManager()
        multitouch?.start()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.multitouch?.start() }
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
