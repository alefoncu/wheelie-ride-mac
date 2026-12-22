import Cocoa

/// Visual language of the in-game overlay: frosted plates, SF Rounded numerals, keycaps and thin meters.
/// Everything here draws in the renderer's y-down scene space and honours `textScale` and the translation layer.
extension RideRenderer {
    /// SF Rounded with tabular figures for numbers (so a ticking counter never jitters); the system font otherwise.
    func hudFont(_ size: Double, _ weight: NSFont.Weight, mono: Bool) -> NSFont {
        let base = NSFont.systemFont(ofSize: size, weight: weight)
        guard mono, let rounded = base.fontDescriptor.withDesign(.rounded) else { return base }
        let tabular = rounded.addingAttributes([.featureSettings: [[NSFontDescriptor.FeatureKey.typeIdentifier: 6, NSFontDescriptor.FeatureKey.selectorIdentifier: 0]]])
        return NSFont(descriptor: tabular, size: size) ?? base
    }
    /// Width of a string as `text` will draw it (scaled and translated).
    func textWidth(_ s: String, _ size: Double, _ weight: NSFont.Weight = .regular, mono: Bool = false) -> Double {
        let font = hudFont(size * textScale, textScale > 1 && weight == .regular ? .medium : weight, mono: mono)
        return Double((RideLanguage.tr(s) as NSString).size(withAttributes: [.font: font]).width)
    }
    /// A frosted plate: dark translucent body, a soft sheen along the top edge and a hairline rim.
    func glass(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, strong: Bool = false, alpha: Double = 1) {
        guard w > 1, h > 1 else { return }
        let rect = NSRect(x: x, y: y, width: w, height: h), radius = min(r, h / 2, w / 2)
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        NSColor.black.withAlphaComponent((strong ? 0.62 : 0.30) * alpha).setFill(); path.fill()
        NSGraphicsContext.saveGraphicsState(); path.addClip()
        gradient(NSRect(x: x, y: y, width: w, height: min(h, 22)), NSColor.white.withAlphaComponent(0.13 * alpha), NSColor.white.withAlphaComponent(0))
        NSGraphicsContext.restoreGraphicsState()
        let rim = NSBezierPath(roundedRect: rect.insetBy(dx: 0.25, dy: 0.25), xRadius: radius, yRadius: radius)
        NSColor.white.withAlphaComponent((strong ? 0.28 : 0.16) * alpha).setStroke(); rim.lineWidth = 0.5; rim.stroke()
    }
    /// A short message on its own capsule, centred on `cx`. Returns the height used.
    @discardableResult
    func pill(_ s: String, cx: Double, y: Double, size: Double = 12, color: NSColor = .white, weight: NSFont.Weight = .semibold, strong: Bool = false, alpha: Double = 1, mono: Bool = false) -> Double {
        let h = size * textScale + 14, w = textWidth(s, size, weight, mono: mono) + 26
        glass(cx - w / 2, y, w, h, h / 2, strong: strong, alpha: alpha)
        text(s, cx, y + 7, size, color.withAlphaComponent(alpha), weight, center: true, mono: mono)
        return h
    }
    /// A thin rounded meter: track plus fill.
    func meter(_ x: Double, _ y: Double, _ w: Double, _ fraction: Double, _ fill: NSColor, height: Double = 4) {
        box(x, y, w, height, NSColor.white.withAlphaComponent(0.22), height / 2)
        let f = max(0, min(1, fraction))
        if f > 0 { box(x, y, max(height, w * f), height, fill, height / 2) }
    }
    /// A keyboard key in front of its label. Returns the total width drawn.
    @discardableResult
    func keycap(_ key: String, _ label: String, x: Double, y: Double, draw: Bool = true) -> Double {
        let kw = max(22, textWidth(key, 13, .semibold) + 14), kh = 21.0 * max(1, textScale)
        let lw = textWidth(label, 13, .medium)
        if draw {
            box(x, y + 1.5, kw, kh, NSColor(white: 0, alpha: 0.38), 6)
            box(x, y, kw, kh, NSColor(white: 0.93, alpha: 0.96), 6)
            text(key, x + kw / 2, y + 2.5, 13, NSColor(white: 0.12, alpha: 1), .semibold, center: true)
            text(label, x + kw + 7, y + 2.5, 13, NSColor.white.withAlphaComponent(0.9), .medium)
        }
        return kw + 7 + lw
    }
}
