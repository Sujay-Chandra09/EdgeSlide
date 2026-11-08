# EdgeSlide

A small macOS menu bar app that turns the edges of your trackpad into sliders.

- **Right edge:** slide up/down to change volume
- **Left edge:** slide up/down to change brightness
- **Double-tap top-right corner:** mute / unmute
- **Bottom edge:** swipe to skip tracks, double-tap to play/pause
- **⌃⌥⌘E:** pause or resume
- Haptic feedback, on-screen HUD, and a settings menu in the menu bar

## Requirements
- macOS 13 or later
- A trackpad (brightness control needs a built-in display)

## Build
```bash
git clone https://github.com/Sujay-Chandra09/EdgeSlide.git
cd EdgeSlide
./build_app.sh
open EdgeSlide.app
```
Requires the Xcode Command Line Tools (`xcode-select --install`).

## Permissions
Allow EdgeSlide in System Settings → Privacy & Security → Input Monitoring
(and Accessibility if prompted), then reopen the app.

## Notes
EdgeSlide uses private macOS frameworks (MultitouchSupport and DisplayServices),
so it can't be distributed on the Mac App Store and may break on future macOS
versions. The app is ad-hoc signed and not notarized, so macOS will ask you to
approve it on first launch (System Settings → Privacy & Security → Open Anyway).
