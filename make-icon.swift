import Cocoa

/// Generates the macOS app icon. One bold idea, as the platform's own icons do: a motorcycle in a wheelie, reduced to a
/// white glyph (two rings, a frame, bars) on a warm gradient plate. The plate is a continuous-curvature squircle that
/// follows the macOS icon grid (824 pt inside a 1024 pt canvas). Run: `swiftc -parse-as-library make-icon.swift`.
@main struct MakeIcon {
    /// Superellipse approximating Apple's continuous corners.
    static func squircle(_ rect: NSRect, exponent n: Double = 5) -> NSBezierPath {
        let path = NSBezierPath(), a = rect.width / 2, b = rect.height / 2, steps = 360
        for i in 0...steps {
            let t = Double(i) / Double(steps) * 2 * .pi, c = cos(t), s = sin(t)
            let x = rect.midX + a * (c < 0 ? -1 : 1) * pow(abs(c), 2 / n), y = rect.midY + b * (s < 0 ? -1 : 1) * pow(abs(s), 2 / n)
            if i == 0 { path.move(to: NSPoint(x: x, y: y)) } else { path.line(to: NSPoint(x: x, y: y)) }
        }
        path.close(); return path
    }
    static func hex(_ v: Int, _ alpha: Double = 1) -> NSColor { NSColor(srgbRed: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, alpha: alpha) }

    /// The glyph as separate solid shapes, in a y-down space with the rear axle at the origin and the bike pitched up.
    static func glyph() -> [NSBezierPath] {
        var shapes: [NSBezierPath] = []
        let pitch = 0.52   // radians; the front wheel is in the air
        let wheelbase = 410.0, ringRadius = 102.0, ringWidth = 42.0
        func p(_ x: Double, _ y: Double) -> NSPoint {   // bike-local (x forward, y up) -> rotated, y-down
            let c = cos(pitch), s = sin(pitch); return NSPoint(x: x * c - y * s, y: -(x * s + y * c))
        }
        func ring(_ centre: NSPoint) {
            let ring = NSBezierPath(ovalIn: NSRect(x: centre.x - ringRadius, y: centre.y - ringRadius, width: 2 * ringRadius, height: 2 * ringRadius))
            ring.lineWidth = ringWidth; shapes.append(NSBezierPath(cgPath: ring.cgPath.copy(strokingWithWidth: ringWidth, lineCap: .round, lineJoin: .round, miterLimit: 4)))
        }
        func stroke(_ points: [NSPoint], _ width: Double) {
            let line = NSBezierPath(); line.move(to: points[0]); for q in points.dropFirst() { line.line(to: q) }
            shapes.append(NSBezierPath(cgPath: line.cgPath.copy(strokingWithWidth: width, lineCap: .round, lineJoin: .round, miterLimit: 4)))
        }
        ring(p(0, 0)); ring(p(wheelbase, 0))
        stroke([p(0, 0), p(190, 150)], 34)                    // rear strut up to the seat
        stroke([p(60, 168), p(300, 186)], 74)                 // seat and tank
        stroke([p(110, 60), p(196, 70)], 58)                  // engine
        stroke([p(wheelbase, 0), p(322, 186)], 30)            // fork
        stroke([p(322, 186), p(306, 246), p(256, 258)], 26)   // bars
        return shapes
    }

    static func main() throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let folder = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/AppIcon.iconset"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        let master = NSImage(size: NSSize(width: 1024, height: 1024)); master.lockFocusFlipped(true)
        let plateRect = NSRect(x: 100, y: 100, width: 824, height: 824), plate = squircle(plateRect)
        // Soft drop shadow under the plate.
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.42); shadow.shadowBlurRadius = 26; shadow.shadowOffset = NSSize(width: 0, height: -14)
        shadow.set(); NSColor.black.setFill(); plate.fill()
        NSGraphicsContext.restoreGraphicsState()

        NSGraphicsContext.saveGraphicsState(); plate.addClip()
        // Warm plate: amber at the top to a deep coral-pink at the bottom, with a pool of light behind the glyph.
        NSGradient(colors: [hex(0xFFB340), hex(0xFF7A2F), hex(0xFF3B5C)], atLocations: [0, 0.5, 1], colorSpace: .sRGB)?.draw(in: plateRect, angle: 90)
        NSGradient(colors: [hex(0xFFF0C8, 0.55), hex(0xFFD08A, 0.16), hex(0xFF9A5A, 0)], atLocations: [0, 0.5, 1], colorSpace: .sRGB)?
            .draw(fromCenter: NSPoint(x: 560, y: 470), radius: 0, toCenter: NSPoint(x: 560, y: 470), radius: 520, options: [])
        // Ground: a rounded bar with two speed streaks behind the rear wheel.
        let groundY = 806.0
        hex(0xFFFFFF, 0.92).setFill(); NSBezierPath(roundedRect: NSRect(x: 236, y: groundY, width: 420, height: 30), xRadius: 15, yRadius: 15).fill()
        for (i, (len, w)) in [(150.0, 22.0), (96.0, 22.0)].enumerated() {
            hex(0xFFFFFF, 0.5 - Double(i) * 0.15).setFill()
            NSBezierPath(roundedRect: NSRect(x: 300 - len, y: groundY - 58 - Double(i) * 50, width: len, height: w), xRadius: w / 2, yRadius: w / 2).fill()
        }
        // The glyph: white, with a gentle top-to-bottom tint and a cast shadow.
        let rearAxle = NSPoint(x: 364, y: groundY - 100 - 23 + 8)
        let t = NSAffineTransform(); t.translateX(by: rearAxle.x, yBy: rearAxle.y)
        // Union of the shapes in one white layer, so shadow and tint treat the glyph as a single object.
        let layer = NSImage(size: NSSize(width: 1024, height: 1024)); layer.lockFocusFlipped(true)
        NSColor.white.setFill()
        for shape in glyph() { shape.transform(using: t as AffineTransform); shape.fill() }
        NSGraphicsContext.current?.compositingOperation = .sourceAtop; NSGradient(colors: [hex(0xFFFFFF), hex(0xFFE2CE)], atLocations: [0, 1], colorSpace: .sRGB)?.draw(in: NSRect(x: 0, y: 220, width: 1024, height: 700), angle: 90)
        layer.unlockFocus()
        NSGraphicsContext.saveGraphicsState()
        let cast = NSShadow(); cast.shadowColor = hex(0x8A1030, 0.40); cast.shadowBlurRadius = 30; cast.shadowOffset = NSSize(width: 0, height: -18)
        cast.set(); layer.draw(in: NSRect(x: 0, y: 0, width: 1024, height: 1024), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        NSGraphicsContext.restoreGraphicsState()
        NSGraphicsContext.restoreGraphicsState()

        // Glassy sheen along the top and a fine inner rim, as on system icons.
        NSGraphicsContext.saveGraphicsState(); plate.addClip()
        NSGradient(colors: [NSColor.white.withAlphaComponent(0.20), NSColor.white.withAlphaComponent(0)])?.draw(in: NSRect(x: 100, y: 100, width: 824, height: 330), angle: 90)
        NSGraphicsContext.restoreGraphicsState()
        NSColor.white.withAlphaComponent(0.30).setStroke(); let rim = squircle(plateRect.insetBy(dx: 1.5, dy: 1.5)); rim.lineWidth = 3; rim.stroke()
        master.unlockFocus()

        if CommandLine.arguments.count > 2 { try master.tiffRepresentation.flatMap { NSBitmapImageRep(data: $0)?.representation(using: .png, properties: [:]) }?.write(to: URL(fileURLWithPath: CommandLine.arguments[2])) }
        let names: [Int: [String]] = [16: ["icon_16x16"], 32: ["icon_16x16@2x", "icon_32x32"], 64: ["icon_32x32@2x"], 128: ["icon_128x128"], 256: ["icon_128x128@2x", "icon_256x256"], 512: ["icon_256x256@2x", "icon_512x512"], 1024: ["icon_512x512@2x"]]
        for size in [16, 32, 64, 128, 256, 512, 1024] {
            let image = NSImage(size: NSSize(width: size, height: size)); image.lockFocusFlipped(true)
            master.draw(in: NSRect(x: 0, y: 0, width: size, height: size), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: [.interpolation: NSImageInterpolation.high]); image.unlockFocus()
            let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!, png = rep.representation(using: .png, properties: [:])!
            for name in names[size]! { try png.write(to: URL(fileURLWithPath: folder + "/" + name + ".png")) }
        }
    }
}
