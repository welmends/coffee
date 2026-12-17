// Draws the app icon (a cute coffee cup) and writes every size the AppIcon set needs.
// Usage: swift scripts/make-icon.swift Coffee/Assets.xcassets/AppIcon.appiconset
import AppKit

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha)
}

// Everything is drawn on a 1024x1024 canvas (origin bottom-left).
func drawIcon() {
    let cream = color(0xFFF8EE)
    let ink = color(0x4A2C1D)

    // Background: rounded square with a warm gradient.
    let bg = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 185, yRadius: 185)
    NSGradient(starting: color(0xFAD39A), ending: color(0xE58F5B))!.draw(in: bg, angle: -90)

    // Steam.
    color(0xFFFFFF, 0.85).setStroke()
    for x in [432.0, 512.0, 592.0] {
        let steam = NSBezierPath()
        steam.lineWidth = 26
        steam.lineCapStyle = .round
        steam.move(to: NSPoint(x: x, y: 710))
        steam.curve(to: NSPoint(x: x, y: 850),
                    controlPoint1: NSPoint(x: x - 45, y: 760),
                    controlPoint2: NSPoint(x: x + 45, y: 800))
        steam.stroke()
    }

    // Saucer with a soft shadow.
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = color(0x7A3E1C, 0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -14)
    shadow.shadowBlurRadius = 24
    shadow.set()
    cream.setFill()
    NSBezierPath(ovalIn: NSRect(x: 250, y: 250, width: 524, height: 96)).fill()
    NSGraphicsContext.restoreGraphicsState()

    // Handle (drawn before the cup so the cup covers its left half).
    cream.setStroke()
    let handle = NSBezierPath(ovalIn: NSRect(x: 650, y: 400, width: 150, height: 170))
    handle.lineWidth = 36
    handle.stroke()

    // Cup body.
    let cup = NSBezierPath()
    cup.move(to: NSPoint(x: 312, y: 640))
    cup.line(to: NSPoint(x: 312, y: 410))
    cup.curve(to: NSPoint(x: 432, y: 300), controlPoint1: NSPoint(x: 312, y: 345), controlPoint2: NSPoint(x: 372, y: 300))
    cup.line(to: NSPoint(x: 592, y: 300))
    cup.curve(to: NSPoint(x: 712, y: 410), controlPoint1: NSPoint(x: 652, y: 300), controlPoint2: NSPoint(x: 712, y: 345))
    cup.line(to: NSPoint(x: 712, y: 640))
    cup.close()
    cream.setFill()
    cup.fill()

    // Rim and coffee.
    NSBezierPath(ovalIn: NSRect(x: 312, y: 604, width: 400, height: 72)).fill()
    color(0x7A4A2E).setFill()
    NSBezierPath(ovalIn: NSRect(x: 334, y: 616, width: 356, height: 48)).fill()

    // Cute face: eyes, smile, blush.
    ink.setFill()
    NSBezierPath(ovalIn: NSRect(x: 418, y: 462, width: 40, height: 48)).fill()
    NSBezierPath(ovalIn: NSRect(x: 566, y: 462, width: 40, height: 48)).fill()

    ink.setStroke()
    let smile = NSBezierPath()
    smile.lineWidth = 14
    smile.lineCapStyle = .round
    smile.appendArc(withCenter: NSPoint(x: 512, y: 450), radius: 38, startAngle: 200, endAngle: 340)
    smile.stroke()

    color(0xF4A3A3, 0.8).setFill()
    NSBezierPath(ovalIn: NSRect(x: 372, y: 412, width: 52, height: 30)).fill()
    NSBezierPath(ovalIn: NSRect(x: 600, y: 412, width: 52, height: 30)).fill()
}

func png(size: Int) -> Data {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let scale = CGFloat(size) / 1024
    let t = NSAffineTransform()
    t.scale(by: scale)
    t.concat()
    drawIcon()
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

let outDir = URL(fileURLWithPath: CommandLine.arguments[1])
try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)

var images: [[String: String]] = []
for base in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(base)x\(base)\(factor == 2 ? "@2x" : "").png"
        try png(size: base * factor).write(to: outDir.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(base)x\(base)", "scale": "\(factor)x", "filename": name])
    }
}
let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
try json.write(to: outDir.appendingPathComponent("Contents.json"))
print("Icon written to \(outDir.path)")
