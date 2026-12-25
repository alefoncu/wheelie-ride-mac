import Cocoa

/// «Cartel de carretera»: opaque ink, cream and a single amber, with expanded titles and condensed figures.
/// Every screen of the game takes its colours, type and controls from here (see docs/ESTILO.md).
enum Theme {
    static let ink = NSColor(hex: 0x14171F), panel = NSColor(hex: 0x1E232E), raised = NSColor(hex: 0x2B3242), well = NSColor(hex: 0x0E1118)
    static let line = NSColor(hex: 0x465068)
    static let cream = NSColor(hex: 0xF4EBD9), creamEdge = NSColor(hex: 0xB9AF9A), smoke = NSColor(hex: 0xB4BAC7)
    static let amber = NSColor(hex: 0xFFB423), amberEdge = NSColor(hex: 0xB8720A)
    static let danger = NSColor(hex: 0xFF5A45), good = NSColor(hex: 0x2FD18C)

    static func font(_ size: Double, _ weight: NSFont.Weight, _ width: NSFont.Width) -> NSFont {
        NSFont.systemFont(ofSize: size, weight: weight, width: width)
    }
    /// Titles: expanded and black, always short.
    static func display(_ size: Double) -> NSFont { font(size, .black, .expanded) }
    /// Figures: condensed, black and tabular, so a ticking counter never jitters.
    static func figure(_ size: Double) -> NSFont {
        let base = font(size, .black, .condensed)
        let tabular = base.fontDescriptor.addingAttributes([.featureSettings: [[NSFontDescriptor.FeatureKey.typeIdentifier: 6, NSFontDescriptor.FeatureKey.selectorIdentifier: 0]]])
        return NSFont(descriptor: tabular, size: size) ?? base
    }
    static func text(_ size: Double, _ weight: NSFont.Weight = .semibold) -> NSFont { NSFont.systemFont(ofSize: size, weight: weight) }

    /// A plate: rounded ink with a darker lower edge, like a road sign.
    static func plate(_ rect: NSRect, radius: Double = 12, fill: NSColor = Theme.ink, alpha: Double = 0.94, edge: Double = 4) {
        let path = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)
        fill.withAlphaComponent(alpha).setFill(); path.fill()
        guard edge > 0 else { return }
        NSGraphicsContext.saveGraphicsState(); path.addClip()
        NSColor.black.withAlphaComponent(0.4).setFill()
        let flipped = NSGraphicsContext.current?.isFlipped ?? false
        NSRect(x: rect.minX, y: flipped ? rect.maxY - edge : rect.minY, width: rect.width, height: edge).fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    /// A label for a screen (translated through the usual AppKit hooks).
    static func label(_ s: String, _ font: NSFont, _ colour: NSColor = Theme.cream, wraps: Bool = false) -> NSTextField {
        let f = wraps ? NSTextField(wrappingLabelWithString: s) : NSTextField(labelWithString: s)
        f.font = font; f.textColor = colour; f.isSelectable = false
        if !wraps { f.lineBreakMode = .byTruncatingTail }
        return f
    }
    static func heading(_ s: String) -> NSTextField {
        let f = label(s, font(12.5, .heavy, .expanded), smoke)
        f.stringValue = RideLanguage.tr(s).uppercased()
        return f
    }
    /// Draws `s` in `rect`, vertically centred. The string is translated here.
    static func draw(_ s: String, in rect: NSRect, font: NSFont, colour: NSColor, align: NSTextAlignment = .center) {
        let p = NSMutableParagraphStyle(); p.alignment = align; p.lineBreakMode = .byTruncatingTail
        let t = RideLanguage.tr(s) as NSString
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: colour, .paragraphStyle: p]
        let h = ceil(t.size(withAttributes: attributes).height)
        t.draw(in: NSRect(x: rect.minX, y: rect.midY - h / 2, width: rect.width, height: h), withAttributes: attributes)
    }
    static func width(_ s: String, _ font: NSFont) -> Double { Double((RideLanguage.tr(s) as NSString).size(withAttributes: [.font: font]).width) }

    static func stack(_ views: [NSView], _ spacing: Double = 8, horizontal: Bool = false, align: NSLayoutConstraint.Attribute? = nil) -> NSStackView {
        let s = NSStackView(views: views)
        s.orientation = horizontal ? .horizontal : .vertical
        s.spacing = spacing
        s.alignment = align ?? (horizontal ? .centerY : .leading)
        return s
    }
}

/// The game's button. Amber is the one thing to do; the rest are quiet. It sinks when pressed and shows a focus ring.
final class RideButton: NSButton {
    enum Kind { case primary, secondary, quiet, tab, row }
    var kind: Kind { didSet { needsDisplay = true; invalidateIntrinsicContentSize() } }
    /// The chosen tab, or the highlighted row of a menu.
    var chosen = false { didSet { needsDisplay = true; setAccessibilityValue(chosen ? "seleccionado" : "") } }
    /// Segments share a narrow plate: normal width and little air, so no word is cut.
    var compact = false
    var fontSize: Double { didSet { needsDisplay = true; invalidateIntrinsicContentSize() } }
    var symbol: String? { didSet { needsDisplay = true; invalidateIntrinsicContentSize() } }
    var handler: (() -> Void)?
    private var hovering = false

    init(_ title: String, kind: Kind = .secondary, size: Double = 14, symbol: String? = nil, handler: (() -> Void)? = nil) {
        self.kind = kind; fontSize = size; self.symbol = symbol; self.handler = handler
        super.init(frame: .zero)
        self.title = title; isBordered = false
        target = self; action = #selector(fire)
        setContentHuggingPriority(.defaultLow, for: .horizontal)
    }
    required init?(coder: NSCoder) { nil }
    @objc private func fire() { handler?() }

    override var intrinsicContentSize: NSSize {
        let text = title.isEmpty ? 0 : Theme.width(title, titleFont)
        let icon = symbol == nil ? 0.0 : fontSize + (title.isEmpty ? 0 : 8)
        return NSSize(width: ceil(text + icon + (title.isEmpty ? 18 : compact ? 12 : 30)), height: max(32, ceil(fontSize * 2.3)))
    }
    private var titleFont: NSFont { kind == .primary ? Theme.display(fontSize) : Theme.font(fontSize, .bold, !compact && (kind == .tab || kind == .row) ? .expanded : .standard) }

    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { isEnabled }
    override var canBecomeKeyView: Bool { isEnabled && !isHiddenOrHasHiddenAncestor }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return super.becomeFirstResponder() }
    // Return presses the focused button; the default button only answers when no other one has the focus.
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.keyCode == 36, let focused = window?.firstResponder as? NSButton, focused !== self { return false }
        return super.performKeyEquivalent(with: event)
    }
    override func keyDown(with event: NSEvent) {
        if [36, 76, 49].contains(event.keyCode) { performClick(nil) } else { super.keyDown(with: event) }
    }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return super.resignFirstResponder() }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInKeyWindow], owner: self))
    }
    override func mouseEntered(with event: NSEvent) { hovering = true; needsDisplay = true }
    override func mouseExited(with event: NSEvent) { hovering = false; needsDisplay = true }

    override func draw(_ dirtyRect: NSRect) {
        let pressed = isHighlighted
        let lip = kind == .primary ? 5.0 : (kind == .quiet || kind == .tab ? 0.0 : 3.0)
        var face = bounds.insetBy(dx: 2, dy: 2)
        if lip > 0 { face.size.height -= lip; if pressed { face.origin.y += lip - 1 } }
        let radius = min(12.0, face.height / 2)
        let path = NSBezierPath(roundedRect: face, xRadius: radius, yRadius: radius)
        var fill: NSColor = .clear, under: NSColor = .clear, ink = Theme.cream
        switch kind {
        case .primary: fill = isEnabled ? Theme.amber : Theme.raised; under = isEnabled ? Theme.amberEdge : Theme.well; ink = isEnabled ? Theme.ink : Theme.smoke
        case .secondary: fill = Theme.raised; under = Theme.well
        case .row: fill = chosen ? Theme.amber : Theme.raised; under = chosen ? Theme.amberEdge : Theme.well; ink = chosen ? Theme.ink : Theme.cream
        case .tab: fill = chosen ? Theme.cream : .clear; ink = chosen ? Theme.ink : Theme.cream
        case .quiet: fill = .clear; ink = Theme.cream
        }
        if lip > 0 && !pressed {
            under.setFill()
            NSBezierPath(roundedRect: face.offsetBy(dx: 0, dy: lip), xRadius: radius, yRadius: radius).fill()
        }
        fill.setFill(); path.fill()
        if (hovering && isEnabled && !chosen) || pressed { NSColor.white.withAlphaComponent(kind == .primary ? 0.18 : 0.09).setFill(); path.fill() }
        if kind == .quiet { Theme.line.setStroke(); path.lineWidth = 1.5; path.stroke() }
        if window?.firstResponder === self {
            let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: radius + 1, yRadius: radius + 1)
            (chosen || kind == .primary ? Theme.cream : Theme.amber).setStroke(); ring.lineWidth = 2.5; ring.stroke()
        }
        if !isEnabled && kind != .primary { ink = Theme.smoke }
        var textRect = face
        if let symbol, let image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: fontSize, weight: .bold).applying(.init(paletteColors: [ink]))) {
            let text = title.isEmpty ? 0 : Theme.width(title, titleFont) + 8
            let x = face.midX - (image.size.width + text) / 2
            image.draw(in: NSRect(x: x, y: face.midY - image.size.height / 2, width: image.size.width, height: image.size.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            textRect = NSRect(x: x + image.size.width + 8, y: face.minY, width: text, height: face.height)
            if !title.isEmpty { Theme.draw(title, in: textRect, font: titleFont, colour: ink, align: .left) }
            return
        }
        Theme.draw(title, in: textRect.insetBy(dx: kind == .row ? 16 : 4, dy: 0), font: titleFont, colour: ink, align: kind == .row ? .left : .center)
    }
}

/// Two to four choices side by side. Left and right arrows move between them.
final class RideSegments: NSView {
    private var buttons: [RideButton] = []
    var onChange: ((Int) -> Void)?
    private(set) var selected = 0
    var isEnabled = true { didSet { buttons.forEach { $0.isEnabled = isEnabled } } }

    init(_ titles: [String], size: Double = 13, label: String) {
        super.init(frame: .zero)
        buttons = titles.enumerated().map { i, t in
            let b = RideButton(t, kind: .tab, size: size) { [weak self] in self?.choose(i) }
            b.compact = true
            b.setAccessibilityLabel("\(RideLanguage.tr(label)): \(RideLanguage.tr(t))")
            return b
        }
        let s = Theme.stack(buttons, 2, horizontal: true)
        s.distribution = .fillProportionally
        s.translatesAutoresizingMaskIntoConstraints = false; addSubview(s)
        NSLayoutConstraint.activate([
            s.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 3), s.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -3),
            s.topAnchor.constraint(equalTo: topAnchor, constant: 3), s.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
            heightAnchor.constraint(equalToConstant: 40)
        ])
        select(0)
    }
    required init?(coder: NSCoder) { nil }
    func select(_ i: Int) { selected = i; for (n, b) in buttons.enumerated() { b.chosen = n == i } }
    private func choose(_ i: Int) { guard isEnabled else { return }; select(i); onChange?(i) }
    override func keyDown(with event: NSEvent) {
        let step = event.keyCode == 123 ? -1 : event.keyCode == 124 ? 1 : 0
        guard step != 0 else { super.keyDown(with: event); return }
        let next = max(0, min(buttons.count - 1, selected + step))
        window?.makeFirstResponder(buttons[next]); if next != selected { choose(next) }
    }
    override func draw(_ dirtyRect: NSRect) { Theme.well.setFill(); NSBezierPath(roundedRect: bounds, xRadius: 10, yRadius: 10).fill() }
}

/// One value at a time with arrows, the way a game menu picks a course. Taller when it carries a picture.
final class RideCycler: NSControl {
    var items: [String] = [] { didSet { needsDisplay = true } }
    var index = 0 { didSet { needsDisplay = true; setAccessibilityValue(current) } }
    var caption = "" { didSet { needsDisplay = true } }
    /// A second line at the right of a picture card: length, stars or a price.
    var note = "" { didSet { needsDisplay = true } }
    var picture: NSImage? { didSet { needsDisplay = true; invalidateIntrinsicContentSize() } }
    var onChange: ((Int) -> Void)?
    var current: String { items.indices.contains(index) ? RideLanguage.tr(items[index]) : "" }
    private let tall: Bool

    init(_ items: [String], label: String, picture tall: Bool = false) {
        self.tall = tall
        super.init(frame: .zero)
        self.items = items; caption = label
        setAccessibilityElement(true); setAccessibilityRole(.incrementor); setAccessibilityLabel(label)
        setAccessibilityValue(current)
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: tall ? 104 : 40) }
    override var acceptsFirstResponder: Bool { isEnabled }
    override var canBecomeKeyView: Bool { isEnabled && !isHiddenOrHasHiddenAncestor }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    override var isEnabled: Bool { didSet { needsDisplay = true } }

    func step(_ d: Int) {
        guard isEnabled, !items.isEmpty else { return }
        index = (index + d + items.count) % items.count
        onChange?(index)
    }
    override func mouseDown(with event: NSEvent) { step(convert(event.locationInWindow, from: nil).x < bounds.width * 0.3 ? -1 : 1) }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: step(-1)
        case 124, 49: step(1)
        default: super.keyDown(with: event)
        }
    }
    override func accessibilityPerformIncrement() -> Bool { step(1); return true }
    override func accessibilityPerformDecrement() -> Bool { step(-1); return true }

    override func draw(_ dirtyRect: NSRect) {
        let box = bounds.insetBy(dx: 1.5, dy: 1.5)
        let path = NSBezierPath(roundedRect: box, xRadius: 10, yRadius: 10)
        Theme.well.setFill(); path.fill()
        let ink = isEnabled ? Theme.cream : Theme.smoke
        if let picture {
            NSGraphicsContext.saveGraphicsState(); path.addClip()
            let ratio = max(box.width / max(1, picture.size.width), box.height / max(1, picture.size.height))
            let size = NSSize(width: picture.size.width * ratio, height: picture.size.height * ratio)
            picture.draw(in: NSRect(x: box.midX - size.width / 2, y: box.midY - size.height / 2, width: size.width, height: size.height), from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
            NSGradient(colors: [NSColor.black.withAlphaComponent(0), Theme.well.withAlphaComponent(0.94)], atLocations: [0, 1], colorSpace: .deviceRGB)?.draw(in: NSRect(x: box.minX, y: box.midY - 8, width: box.width, height: box.height / 2 + 8), angle: 90)
            NSGraphicsContext.restoreGraphicsState()
            let line = NSRect(x: box.minX + 12, y: box.maxY - 30, width: box.width - 24, height: 24)
            let noteW = note.isEmpty ? 0 : Theme.width(note, Theme.text(13, .bold)) + 6
            Theme.draw(current.uppercased(), in: NSRect(x: line.minX, y: line.minY, width: line.width - noteW, height: line.height), font: Theme.display(16), colour: ink, align: .left)
            Theme.draw(note, in: line, font: Theme.text(13, .bold), colour: ink, align: .right)
            for (x, glyph) in [(box.minX + 8, "‹"), (box.maxX - 40, "›")] {
                let dot = NSRect(x: x, y: box.minY + 24, width: 32, height: 32)
                Theme.ink.withAlphaComponent(0.88).setFill(); NSBezierPath(ovalIn: dot).fill()
                Theme.draw(glyph, in: dot.offsetBy(dx: 0, dy: -2), font: Theme.text(22, .bold), colour: ink)
            }
        } else {
            Theme.draw("‹", in: NSRect(x: box.minX, y: box.minY - 1, width: 30, height: box.height), font: Theme.text(20, .bold), colour: isEnabled ? Theme.amber : Theme.line)
            Theme.draw("›", in: NSRect(x: box.maxX - 30, y: box.minY - 1, width: 30, height: box.height), font: Theme.text(20, .bold), colour: isEnabled ? Theme.amber : Theme.line)
            Theme.draw(current, in: NSRect(x: box.minX + 30, y: box.minY, width: box.width - 60, height: box.height), font: Theme.text(14, .bold), colour: ink)
        }
        if window?.firstResponder === self { Theme.amber.setStroke(); path.lineWidth = 2.5; path.stroke() }
    }
}

/// A colour picked from a short row of paints; the chosen one wears a cream ring.
final class RideSwatches: NSControl {
    private let paints: [NSColor]
    var colour = NSColor.white { didSet { needsDisplay = true; announce() } }
    var onPick: ((NSColor) -> Void)?
    private var colours: [NSColor] {
        paints.contains { close($0, colour) } ? paints : [colour] + paints.dropLast()
    }
    init(_ paints: [NSColor], label: String) {
        self.paints = paints
        super.init(frame: .zero)
        setAccessibilityElement(true); setAccessibilityRole(.incrementor); setAccessibilityLabel(label)
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 36) }
    override var acceptsFirstResponder: Bool { isEnabled }
    override var canBecomeKeyView: Bool { isEnabled && !isHiddenOrHasHiddenAncestor }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    private func close(_ a: NSColor, _ b: NSColor) -> Bool {
        guard let a = a.usingColorSpace(.sRGB), let b = b.usingColorSpace(.sRGB) else { return false }
        return abs(a.redComponent - b.redComponent) + abs(a.greenComponent - b.greenComponent) + abs(a.blueComponent - b.blueComponent) < 0.03
    }
    private var chosenIndex: Int { colours.firstIndex { close($0, colour) } ?? 0 }
    private func announce() { setAccessibilityValue("\(Self.name(colour)), \(chosenIndex + 1) / \(paints.count)") }
    private static func name(_ c: NSColor) -> String {
        guard let c = c.usingColorSpace(.sRGB) else { return "" }
        let h = c.hueComponent * 360, s = c.saturationComponent, b = c.brightnessComponent
        let name: String
        if b < 0.25 { name = "Negro" } else if s < 0.12 { name = b > 0.85 ? "Blanco" : "Gris" } else if s < 0.25 && b > 0.85 { name = "Crema" }
        else if h < 15 || h >= 345 { name = b < 0.6 ? "Granate" : "Rojo" } else if h < 45 { name = b < 0.75 || s < 0.6 ? "Marrón" : "Naranja" }
        else if h < 70 { name = "Amarillo" } else if h < 170 { name = "Verde" } else if h < 255 { name = "Azul" } else if h < 300 { name = "Morado" } else { name = "Rosa" }
        return RideLanguage.tr(name)
    }
    override func accessibilityPerformIncrement() -> Bool { pick(min(paints.count - 1, chosenIndex + 1)); return true }
    override func accessibilityPerformDecrement() -> Bool { pick(max(0, chosenIndex - 1)); return true }
    private var step: Double { bounds.width / Double(max(1, paints.count)) }
    private func pick(_ i: Int) {
        let all = colours; guard isEnabled, all.indices.contains(i) else { return }
        colour = all[i]; onPick?(colour)
    }
    override func mouseDown(with event: NSEvent) { pick(Int(convert(event.locationInWindow, from: nil).x / max(1, step))) }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: pick(max(0, chosenIndex - 1))
        case 124: pick(min(paints.count - 1, chosenIndex + 1))
        case 49: pick((chosenIndex + 1) % paints.count)      // Space stays here instead of starting a ride
        default: super.keyDown(with: event)
        }
    }
    override func draw(_ dirtyRect: NSRect) {
        for (i, c) in colours.enumerated() {
            let side = min(28, step - 4)
            let rect = NSRect(x: Double(i) * step + (step - side) / 2, y: (bounds.height - side) / 2, width: side, height: side)
            c.setFill(); NSBezierPath(ovalIn: rect).fill()
            Theme.well.setStroke(); let rim = NSBezierPath(ovalIn: rect); rim.lineWidth = 1; rim.stroke()
            if close(c, colour) {
                let ring = NSBezierPath(ovalIn: rect.insetBy(dx: -3, dy: -3)); Theme.cream.setStroke(); ring.lineWidth = 2.5; ring.stroke()
            }
        }
        if window?.firstResponder === self { Theme.amber.setStroke(); let r = NSBezierPath(roundedRect: bounds.insetBy(dx: 0.5, dy: 0.5), xRadius: 8, yRadius: 8); r.lineWidth = 2; r.stroke() }
    }
}

/// A container that paints a plate behind its subviews.
class RidePlate: NSView {
    var fill = Theme.ink, fillAlpha = 0.94, radius = 16.0, edge = 4.0
    override var isFlipped: Bool { true }
    override func draw(_ dirtyRect: NSRect) { Theme.plate(bounds, radius: radius, fill: fill, alpha: fillAlpha, edge: edge) }
    override func mouseDown(with event: NSEvent) {}
}

/// A thick meter with an optional mark (the record) on it.
final class RideMeter: NSView {
    var fraction = 0.0 { didSet { needsDisplay = true; setAccessibilityValue("\(Int(fraction * 100)) %") } }
    var colour = Theme.amber { didSet { needsDisplay = true } }
    var mark: Double? { didSet { needsDisplay = true } }
    init(height: Double = 10) {
        super.init(frame: .zero)
        heightAnchor.constraint(equalToConstant: height + (height > 8 ? 6 : 0)).isActive = true
        setAccessibilityElement(true); setAccessibilityRole(.progressIndicator)
    }
    required init?(coder: NSCoder) { nil }
    override func draw(_ dirtyRect: NSRect) {
        let h = bounds.height > 12 ? bounds.height - 6 : bounds.height
        let track = NSRect(x: 0, y: (bounds.height - h) / 2, width: bounds.width, height: h)
        Theme.raised.setFill(); NSBezierPath(roundedRect: track, xRadius: h / 2, yRadius: h / 2).fill()
        let f = max(0, min(1, fraction))
        if f > 0 { colour.setFill(); NSBezierPath(roundedRect: NSRect(x: 0, y: track.minY, width: max(h, track.width * f), height: h), xRadius: h / 2, yRadius: h / 2).fill() }
        if let mark { Theme.cream.setFill(); NSRect(x: max(0, min(bounds.width - 4, bounds.width * mark - 2)), y: 0, width: 4, height: bounds.height).fill() }
    }
}

/// Coins, as a little medallion and a figure.
final class RideCoins: NSView {
    var value = 0 { didSet { needsDisplay = true; invalidateIntrinsicContentSize(); setAccessibilityLabel("\(value) monedas") } }
    init() { super.init(frame: .zero); setAccessibilityElement(true); setAccessibilityRole(.staticText) }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override var intrinsicContentSize: NSSize { NSSize(width: Theme.width("\(value)", Theme.figure(22)) + 54, height: 40) }
    static func medallion(at p: NSPoint, radius r: Double = 7) {
        Theme.amberEdge.setFill(); NSBezierPath(ovalIn: NSRect(x: p.x - r, y: p.y - r, width: 2 * r, height: 2 * r)).fill()
        Theme.amber.setFill(); NSBezierPath(ovalIn: NSRect(x: p.x - r + 2.5, y: p.y - r + 2.5, width: 2 * r - 5, height: 2 * r - 5)).fill()
    }
    override func draw(_ dirtyRect: NSRect) {
        Theme.plate(bounds, radius: bounds.height / 2)
        Self.medallion(at: NSPoint(x: 22, y: bounds.midY - 1), radius: 8)
        Theme.draw("\(value)", in: NSRect(x: 36, y: -1, width: bounds.width - 48, height: bounds.height), font: Theme.figure(22), colour: Theme.cream)
    }
}

/// A scroll view that says when the list goes on: a fade and «Más abajo» over its bottom edge until the end is in view.
final class HintScrollView: NSScrollView {
    private let hint = MoreBelowView()
    private var focusWatch: NSKeyValueObservation?
    var fade: NSColor = Theme.ink { didSet { hint.fade = fade } }
    convenience init(fade: NSColor) { self.init(frame: .zero); self.fade = fade; hint.fade = fade }
    override func tile() { super.tile(); update() }
    /// Tabbing into a control further down brings it into view, clear of the «Más abajo» strip.
    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        focusWatch = window?.observe(\.firstResponder) { [weak self] window, _ in
            guard let self, let view = window.firstResponder as? NSView, view.enclosingScrollView === self else { return }
            view.scrollToVisible(view.bounds.insetBy(dx: 0, dy: -50))
        }
    }
    override func reflectScrolledClipView(_ clipView: NSClipView) { super.reflectScrolledClipView(clipView); update() }
    var saysMoreBelow: Bool { !hint.isHidden }
    private func update() {
        if hint.superview == nil { addSubview(hint, positioned: .above, relativeTo: nil) }
        hint.frame = NSRect(x: 0, y: max(0, bounds.height - 46), width: bounds.width, height: min(46, bounds.height))
        let left = (documentView?.frame.height ?? 0) - contentView.bounds.maxY
        hint.isHidden = left <= 6
    }
}

private final class MoreBelowView: NSView {
    var fade = Theme.ink { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(colors: [fade.withAlphaComponent(0), fade])?.draw(in: NSRect(x: 0, y: 0, width: bounds.width, height: bounds.height - 12), angle: 90)
        fade.setFill(); NSRect(x: 0, y: bounds.height - 12, width: bounds.width, height: 12).fill()
        let text = RideLanguage.tr("Más abajo") + "  ▾", font = Theme.text(13, .bold)
        let width = Theme.width(text, font) + 24
        let pill = NSRect(x: (bounds.width - width) / 2, y: bounds.height - 25, width: width, height: 22)
        Theme.raised.setFill(); NSBezierPath(roundedRect: pill, xRadius: 11, yRadius: 11).fill()
        Theme.draw(text, in: pill, font: font, colour: Theme.cream)
    }
}
