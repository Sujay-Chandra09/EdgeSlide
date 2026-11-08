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
    if Settings.shared.paused {
        edgeController.reset()
        mediaStrip.reset()
        return 0
    }
    guard let rawTouches = rawTouches, count > 0 else {
        edgeController.reset()
        mediaStrip.reset()
        return 0
    }
    let touches = rawTouches.assumingMemoryBound(to: MTTouch.self)
    edgeController.handle(touches, count: Int(count))
    mediaStrip.handle(touches, count: Int(count))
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
            Log.d("Could not load MultitouchSupport")
            return nil
        }
        guard let a = dlsym(handle, "MTDeviceCreateList"),
              let b = dlsym(handle, "MTRegisterContactFrameCallback"),
              let c = dlsym(handle, "MTDeviceStart"),
              let d = dlsym(handle, "MTDeviceStop") else {
            Log.d("Could not find MultitouchSupport symbols")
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
            Log.d("No multitouch devices found")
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
        Log.d("Listening on \(devices.count) multitouch device(s)")
    }

    /// Re-scan when a trackpad is connected or disconnected (e.g. a Magic Trackpad).
    func refreshIfNeeded() {
        guard let list = createList()?.takeRetainedValue() else { return }
        if CFArrayGetCount(list) != devices.count {
            Log.d("Trackpad set changed, re-scanning")
            start()
        }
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
    private var rescanTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = " ES"
        statusItem.button?.imagePosition = .imageLeft
        statusItem.button?.image = NSImage(systemSymbolName: "slider.horizontal.3",
                                           accessibilityDescription: "EdgeSlide")
        statusItem.menu = SettingsMenu.shared.build()

        SettingsMenu.shared.onPauseChanged = { [weak self] paused in
            self?.statusItem.button?.appearsDisabled = paused
        }
        HotKey.onPress = { SettingsMenu.shared.togglePause() }
        HotKey.register()

        multitouch = MultitouchManager()
        multitouch?.start()
        CursorFreeze.start()

        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { self?.multitouch?.start() }
        }

        rescanTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.multitouch?.refreshIfNeeded()
        }

        WelcomeWindow.shared.showIfFirstRun()
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
