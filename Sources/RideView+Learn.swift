import Cocoa

/// A control the game teaches in the moment it is useful. The hint leaves as soon as the player does it.
enum RideGesture: String, CaseIterable { case lift, lower, brake, jump, flip }

extension RideView {
    /// A hint not yet acted on is offered in this many rides, then dropped.
    static let gestureRides = 3

    func learned(_ g: RideGesture) -> Bool { prefs.bool(forKey: "learned." + g.rawValue) }
    private func wanted(_ g: RideGesture) -> Bool {
        if access.hintsMode == 0 { return true }
        return !learned(g) && (gesturesShown.contains(g) || prefs.integer(forKey: "hint." + g.rawValue) < Self.gestureRides)
    }

    /// The one hint that applies right now. The lesson has its own card, and «nunca» silences them all.
    var currentGesture: RideGesture? {
        guard mode == .riding, !bike.crashed, challengeKind != .tutorial, access.hintsMode != 2 else { return nil }
        let airborne = !bike.frontContact && !bike.rearContact
        if bike.isWheelie && bike.wheelieBalance > 0.85 && wanted(.lower) { return .lower }
        if airborne && bike.airTime > 0.4 && wanted(.flip) { return .flip }
        if learned(.lift) && !bike.isWheelie {
            let ahead = bike.x + max(12, bike.speed * 1.5)
            let obstacle = obstaclesOn && BikePhysics.window(obstacleList, from: bike.x, to: ahead).contains { Double($0) > bike.x && obstacleApplies(at: $0) }
            if (obstacle || (bike.distance > 300 && bike.distance < 420)) && wanted(.jump) { return .jump }
            if bike.speed > 14 && bike.distance > 150 && wanted(.brake) { return .brake }
        }
        if !bike.isWheelie && bike.rearContact && wanted(.lift) { return .lift }
        return nil
    }

    func updateGestures() {
        func done(_ g: RideGesture) { if !learned(g) { prefs.set(true, forKey: "learned." + g.rawValue) } }
        if bike.wheelieDistance >= 1 { done(.lift) }
        if bike.isWheelie && held(.leanForward) { done(.lower) }
        if held(.brake) && bike.speed > 3 { done(.brake) }
        if held(.jump) { done(.jump) }
        if report.flips > 0 { done(.flip) }
        if let g = currentGesture, !gesturesShown.contains(g) {
            gesturesShown.insert(g)
            prefs.set(prefs.integer(forKey: "hint." + g.rawValue) + 1, forKey: "hint." + g.rawValue)
            let content = gestureContent(g)
            announce(content.keys.joined(separator: " + ") + ". " + content.caption)
        }
    }

    func keyName(_ action: RideAction) -> String { keyMap.codes(action).last.map(RideKeyMap.name(for:)) ?? "—" }

    func gestureContent(_ g: RideGesture) -> (keys: [String], caption: String) {
        switch g {
        case .lift: return ([keyName(.throttle), keyName(.leanBack)], "Mantén las dos")
        case .lower: return ([keyName(.leanForward)], "Para bajar la rueda")
        case .brake: return ([keyName(.brake)], "Para frenar")
        case .jump: return ([keyName(.jump)], "Para saltar")
        case .flip: return ([keyName(.stunt), keyName(.leanBack)], "Voltereta")
        }
    }

    /// Big keys and one short line.
    func drawGesture(_ g: RideGesture, cx: Double, y: Double) {
        let content = gestureContent(g), scale = hudScale
        let widths = content.keys.map { max(52, art.textWidth($0, 24, .bold) + 26) }, plus = 34.0, keyH = 44 * scale
        let keysW = widths.reduce(0, +) + plus * Double(widths.count - 1)
        let w = max(keysW, art.textWidth(content.caption, 17, .bold)) + 48, h = keyH + 22 * scale + 34
        art.glass(cx - w / 2, y, w, h, 20, strong: true)
        var x = cx - keysW / 2
        for (i, key) in content.keys.enumerated() {
            if i > 0 { art.text("+", x + plus / 2, y + 14 + keyH / 2 - 14 * scale, 22, .white, .bold, center: true); x += plus }
            art.box(x, y + 17, widths[i], keyH, NSColor(white: 0, alpha: 0.4), 11)
            art.box(x, y + 14, widths[i], keyH, NSColor(white: 0.96, alpha: 1), 11)
            art.text(key, x + widths[i] / 2, y + 14 + keyH / 2 - 15 * scale, 24, NSColor(white: 0.1, alpha: 1), .bold, center: true)
            x += widths[i]
        }
        art.text(content.caption, cx, y + 24 + keyH, 17, .white, .bold, center: true)
    }

    /// The first launch ever goes straight to the road: the game is learnt by riding it.
    @discardableResult func startFirstRide() -> Bool {
        guard mode == .garage, stats.totals.runs == 0, !prefs.bool(forKey: "firstRideStarted") else { return false }
        prefs.set(true, forKey: "firstRideStarted")
        challengeKind = .free
        start()
        return mode == .riding
    }

    /// The five controls of the game, and the tricks kept apart.
    var basicControls: [(String, String)] {
        [(keyName(.throttle), "Gas"), (keyName(.leanBack), "Levantar"), (keyName(.leanForward), "Bajar"), (keyName(.brake), "Freno"), (keyName(.jump), "Saltar")]
    }
    var trickControls: [(String, String)] {
        var list = [(keyName(.stunt) + " + " + keyName(.leanBack), "Voltereta"), (keyName(.stoppie), "Invertido"), (keyName(.noHands), "Sin manos"),
                    (keyName(.spin), "Giro 360°"), (keyName(.superman), "Superman"), (keyName(.frontBrake), "Freno delantero"), (keyName(.rearBrake), "Freno trasero")]
        if !bike.transmission.automatic && bike.kind != .bmx && bike.transmission.gear != 0 { list.append(("Q F", "Marchas")) }
        if BikePhysics.forksEnabled { list.append(("C", "Camino")) }
        return list
    }
}

/// Keys and what they do, in one or two columns. Used by the pause panel and the help.
final class RideControlsView: NSView {
    private var items: [(String, String)] = []
    private var columns = 1
    static let rowHeight = 28.0, rows = 5
    private var height: NSLayoutConstraint!
    override var isFlipped: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        height = heightAnchor.constraint(equalToConstant: Self.rowHeight * Double(Self.rows)); height.isActive = true
        setAccessibilityElement(true); setAccessibilityRole(.staticText)
    }
    required init?(coder: NSCoder) { nil }

    func show(_ items: [(String, String)], columns: Int) {
        self.items = items; self.columns = max(1, columns)
        height.constant = Self.rowHeight * Double((items.count + self.columns - 1) / self.columns)
        setAccessibilityLabel(items.map { $0.0 + ": " + RideLanguage.tr($0.1) }.joined(separator: ". "))
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let perColumn = (items.count + columns - 1) / columns
        let width = bounds.width / CGFloat(columns)
        let keyFont = NSFont.systemFont(ofSize: 13, weight: .bold), labelFont = NSFont.systemFont(ofSize: 13, weight: .medium)
        let keyAttributes: [NSAttributedString.Key: Any] = [.font: keyFont, .foregroundColor: NSColor(white: 0.1, alpha: 1)]
        let labelAttributes: [NSAttributedString.Key: Any] = [.font: labelFont, .foregroundColor: NSColor.labelColor]
        let keyColumn = items.map { max(30, ($0.0 as NSString).size(withAttributes: keyAttributes).width + 14) }.max() ?? 30
        for (i, item) in items.enumerated() {
            let x = CGFloat(i / max(1, perColumn)) * width, y = CGFloat(i % max(1, perColumn)) * CGFloat(Self.rowHeight)
            let key = RideLanguage.tr(item.0) as NSString, size = key.size(withAttributes: keyAttributes)
            let box = NSRect(x: x, y: y + 3, width: keyColumn, height: 22)
            NSColor(white: 0.93, alpha: 1).setFill(); NSBezierPath(roundedRect: box, xRadius: 6, yRadius: 6).fill()
            key.draw(at: NSPoint(x: box.midX - size.width / 2, y: box.midY - size.height / 2), withAttributes: keyAttributes)
            (RideLanguage.tr(item.1) as NSString).draw(at: NSPoint(x: box.maxX + 8, y: y + 6), withAttributes: labelAttributes)
        }
    }
}
