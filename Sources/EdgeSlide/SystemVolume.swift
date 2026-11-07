import CoreAudio

enum SystemVolume {
    // 'vmvc' = kAudioHardwareServiceDeviceProperty_VirtualMainVolume
    private static let virtualMainVolume: AudioObjectPropertySelector = 0x766D7663

    private static func outputDevice() -> AudioDeviceID? {
        var id = AudioDeviceID(0)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal,
            mElement: 0)
        let status = AudioObjectGetPropertyData(
            AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
        return (status == noErr && id != 0) ? id : nil
    }

    private static func volumeAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(
            mSelector: virtualMainVolume,
            mScope: kAudioDevicePropertyScopeOutput,
            mElement: 0)
    }

    static func get() -> Float? {
        guard let dev = outputDevice() else { return nil }
        var addr = volumeAddress()
        guard AudioObjectHasProperty(dev, &addr) else { return nil }
        var value = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        let status = AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &value)
        return status == noErr ? value : nil
    }

    static func set(_ value: Float) {
        guard let dev = outputDevice() else { return }
        var addr = volumeAddress()
        guard AudioObjectHasProperty(dev, &addr) else {
            print("Output device doesn't support volume control")
            return
        }
        var v = Float32(max(0, min(1, value)))
        let status = AudioObjectSetPropertyData(
            dev, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &v)
        if status != noErr { print("Set volume failed: \(status)") }
    }
}

extension SystemVolume {
    private static var savedVolume: Float = 0.5

    /// Mutes by setting volume to 0 and remembers the previous level.
    static func toggleMute() {
        guard let v = get() else { return }
        if v > 0.001 {
            savedVolume = v
            set(0)
            print("muted")
        } else {
            set(savedVolume)
            print("unmuted")
        }
    }
}
