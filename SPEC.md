# EdgeSlide spec
- macOS 13+ menu bar app, Swift Package Manager executable (no Xcode project).
- Hide Dock icon in code: NSApp.setActivationPolicy(.accessory).
- Not for the App Store, so private APIs are allowed.
- Load the private MultitouchSupport framework at runtime with dlopen/dlsym
  (path: /System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport).
  No bridging headers.
- Features, in build order:
  1. Menu bar shell (status item, Quit)
  2. Global raw trackpad touch logging
  3. Left/right edge zones -> slider value 0..1
  4. Right edge controls output volume (CoreAudio)
  5. Left edge controls built-in display brightness (DisplayServices, via dlopen)
  6. Cursor freeze while sliding (CGEventTap, Accessibility permission)
  7. Haptics, media strip, on-screen HUD, settings
- Rules: never invent API signatures; if unsure, say so and leave a TODO.
  After every change, run `swift build` and fix errors before continuing.
  One stage per task. Stop after each so I can test.
