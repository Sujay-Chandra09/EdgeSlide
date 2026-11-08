import AppKit

func render(size: Int) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                               isPlanar: false, colorSpaceName: .deviceRGB,
                               bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Background
    let bg = NSBezierPath(roundedRect: NSRect(x: s * 0.1, y: s * 0.1, width: s * 0.8, height: s * 0.8),
                          xRadius: s * 0.18, yRadius: s * 0.18)
    NSGradient(colors: [
        NSColor(calibratedRed: 0.10, green: 0.13, blue: 0.30, alpha: 1),
        NSColor(calibratedRed: 0.42, green: 0.26, blue: 0.78, alpha: 1)
    ])!.draw(in: bg, angle: -60)

    // Trackpad
    let pad = NSRect(x: s * 0.22, y: s * 0.28, width: s * 0.56, height: s * 0.44)
    let padPath = NSBezierPath(roundedRect: pad, xRadius: s * 0.06, yRadius: s * 0.06)
    NSColor.white.withAlphaComponent(0.14).setFill()
    padPath.fill()
    NSColor.white.withAlphaComponent(0.55).setStroke()
    padPath.lineWidth = max(1, s * 0.012)
    padPath.stroke()

    // Edge sliders
    let barW = s * 0.032
    let barH = pad.height * 0.72
    let barY = pad.midY - barH / 2
    let bars: [(CGFloat, CGFloat)] = [
        (pad.minX + s * 0.03, 0.70),
        (pad.maxX - s * 0.03 - barW, 0.40)
    ]
    for (x, level) in bars {
        let track = NSBezierPath(roundedRect: NSRect(x: x, y: barY, width: barW, height: barH),
                                 xRadius: barW / 2, yRadius: barW / 2)
        NSColor.white.withAlphaComponent(0.30).setFill()
        track.fill()

        let fillH = barH * level
        let fill = NSBezierPath(roundedRect: NSRect(x: x, y: barY, width: barW, height: fillH),
                                xRadius: barW / 2, yRadius: barW / 2)
        NSColor.white.setFill()
        fill.fill()

        let knobR = barW * 0.85
        let knob = NSBezierPath(ovalIn: NSRect(x: x + barW / 2 - knobR, y: barY + fillH - knobR,
                                               width: knobR * 2, height: knobR * 2))
        NSColor.white.setFill()
        knob.fill()
    }

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "AppIcon.iconset"
let sizes: [(String, Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024)
]
for (name, px) in sizes {
    try! render(size: px).write(to: URL(fileURLWithPath: "\(outDir)/\(name).png"))
}
print("Wrote \(sizes.count) icon sizes to \(outDir)")
