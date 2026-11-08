import Carbon
import AppKit

enum HotKey {
    private static var ref: EventHotKeyRef?
    static var onPress: (() -> Void)?

    /// Registers ⌃⌥⌘E (no extra permission needed for this kind of hotkey).
    static func register() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            DispatchQueue.main.async { HotKey.onPress?() }
            return noErr
        }, 1, &spec, nil, nil)

        let id = EventHotKeyID(signature: OSType(0x45534C44), id: 1)
        RegisterEventHotKey(UInt32(kVK_ANSI_E),
                            UInt32(controlKey | optionKey | cmdKey),
                            id, GetApplicationEventTarget(), 0, &ref)
    }
}
