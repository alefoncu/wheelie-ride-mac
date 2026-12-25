import Cocoa

/// Visual language of the in-game overlay: ink plates, condensed numerals, keycaps and thin meters.
/// Everything here draws in the renderer's y-down scene space and honours `textScale` and the translation layer.
extension RideRenderer {
    /// Condensed black tabular figures for numbers (so a ticking counter never jitters); the system font otherwise.
    func hudFont(_ size: Double, _ weight: NSFont.Weight, mono: Bool) -> NSFont {
        mono ? Theme.figure(size * 1.08) : NSFont.systemFont(ofSize: size, weight: weight)
    }
    /// Width of a string as `text` will draw it (scaled and translated).
    func textWidth(_ s: String, _ size: Double, _ weight: NSFont.Weight = .regular, mono: Bool = false) -> Double {
        let font = hudFont(size * textScale, textScale > 1 && weight == .regular ? .medium : weight, mono: mono)
        return Double((RideLanguage.tr(s) as NSString).size(withAttributes: [.font: font]).width)
    }
    /// An ink plate with a darker lower edge, opaque enough to read over any sky.
    func glass(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ r: Double, strong: Bool = false, alpha: Double = 1) {
        guard w > 1, h > 1 else { return }
        let radius = min(12, h / 2, w / 2)
        Theme.plate(NSRect(x: x, y: y, width: w, height: h), radius: radius, alpha: (strong ? 0.97 : 0.88) * alpha, edge: h > 24 ? 3 : 0)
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
