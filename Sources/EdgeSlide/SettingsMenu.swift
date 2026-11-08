import AppKit
import ServiceManagement

final class SettingsMenu: NSObject {
    static let shared = SettingsMenu()

    private struct SliderInfo {
        let title: String
        let format: (Double) -> String
        let label: NSTextField
    }

    private var sliders: [String: SliderInfo] = [:]
    private let defaults = UserDefaults.standard

    func build() -> NSMenu {
        _ = Settings.shared   // make sure defaults are registered

        let menu = NSMenu()
        menu.addItem(toggleItem("Swap Sides (brightness on right)", key: "swapSides"))
        menu.addItem(toggleItem("Haptic Feedback", key: "hapticsEnabled"))
        menu.addItem(toggleItem("Quick Mute (double-tap top corner)", key: "quickMuteEnabled"))
        menu.addItem(.separator())
        menu.addItem(toggleItem("Media Strip (bottom edge)", key: "mediaStripEnabled"))
        menu.addItem(toggleItem("Reverse Swipe", key: "reverseSwipe"))
        menu.addItem(.separator())
        menu.addItem(sliderItem("Edge Width", key: "edgeWidth", min: 0.03, max: 0.15) {
            String(format: "%.0f%%", $0 * 100)
        })
        menu.addItem(sliderItem("Sensitivity", key: "sensitivity", min: 0.5, max: 3.0) {
            String(format: "%.1fx", $0)
        })
        menu.addItem(.separator())
        menu.addItem(loginItem())
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit EdgeSlide",
                                action: #selector(NSApplication.terminate(_:)),
                                keyEquivalent: "q"))
        return menu
    }

    private func loginItem() -> NSMenuItem {
        let item = NSMenuItem(title: "Open at Login", action: #selector(toggleLogin(_:)), keyEquivalent: "")
        item.target = self
        item.state = SMAppService.mainApp.status == .enabled ? .on : .off
        return item
    }

    @objc private func toggleLogin(_ sender: NSMenuItem) {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            print("Open at Login failed (works only when run as EdgeSlide.app): \(error)")
        }
        sender.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func toggleItem(_ title: String, key: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: #selector(toggle(_:)), keyEquivalent: "")
        item.target = self
        item.representedObject = key
        item.state = defaults.bool(forKey: key) ? .on : .off
        return item
    }

    @objc private func toggle(_ sender: NSMenuItem) {
        guard let key = sender.representedObject as? String else { return }
        let newValue = !defaults.bool(forKey: key)
        defaults.set(newValue, forKey: key)
        sender.state = newValue ? .on : .off
    }

    private func sliderItem(_ title: String, key: String, min: Double, max: Double,
                            format: @escaping (Double) -> String) -> NSMenuItem {
        let item = NSMenuItem()
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 240, height: 46))

        let current = defaults.double(forKey: key)
        let label = NSTextField(labelWithString: "\(title): \(format(current))")
        label.font = .systemFont(ofSize: 12)
        label.frame = NSRect(x: 16, y: 26, width: 208, height: 16)

        let slider = NSSlider(value: current, minValue: min, maxValue: max,
                              target: self, action: #selector(sliderChanged(_:)))
        slider.frame = NSRect(x: 16, y: 6, width: 208, height: 20)
        slider.identifier = NSUserInterfaceItemIdentifier(key)
        slider.isContinuous = true

        view.addSubview(label)
        view.addSubview(slider)
        item.view = view
        sliders[key] = SliderInfo(title: title, format: format, label: label)
        return item
    }

    @objc private func sliderChanged(_ sender: NSSlider) {
        guard let key = sender.identifier?.rawValue, let info = sliders[key] else { return }
        defaults.set(sender.doubleValue, forKey: key)
        info.label.stringValue = "\(info.title): \(info.format(sender.doubleValue))"
    }
}
