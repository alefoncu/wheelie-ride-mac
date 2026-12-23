import Cocoa

/// A column of rows that is measured first and drawn afterwards, so the frosted plate behind it fits its content.
private struct HUDStack {
    private(set) var y: Double
    let top: Double, pad: Double
    private var rows: [(Double, (Double) -> Void)] = []
    init(top: Double, pad: Double = 14) { self.top = top; self.pad = pad; y = top + pad }
    var isEmpty: Bool { rows.isEmpty }
    mutating func put(_ height: Double, _ draw: @escaping (Double) -> Void) { rows.append((y, draw)); y += height }
    var height: Double { y - top + pad - 2 }
    func render(on art: RideRenderer, x: Double, width: Double, strong: Bool, radius: Double = 18) {
        guard !rows.isEmpty else { return }
        art.glass(x, top, width, height, radius, strong: strong)
        for (rowY, draw) in rows { draw(rowY) }
    }
}

/// Heads-up display. One thing leads: the wheelie, in metres, with its balance arc beside the bike. The rest sits small in the corners.
extension RideView {
    /// Text never drops below 13 real points, however small the window gets.
    var hudScale: Double { max(access.textScale, min(1.6, 1 / max(0.1, viewportScale))) }

    /// What the balance meter shows: from the moment lift is asked for, not only once the wheelie counts.
    var balanceTrick: (stoppie: Bool, fraction: Double, zone: ClosedRange<Double>, warning: Bool)? {
        guard mode == .riding, !bike.crashed else { return nil }
        if bike.isStoppie || (held(.stoppie) && bike.frontContact) {
            let limit = -bike.tailLimit
            return (true, max(0, min(1, -bike.angle / limit)), (0.6 * bike.stoppieTip / limit)...min(1, 0.95 * bike.stoppieTip / limit), bike.stoppieBalance > 0.95)
        }
        if bike.isWheelie || (held(.leanBack) && bike.rearContact) {
            let limit = bike.noseLimit
            return (false, max(0, min(1, bike.angle / limit)), (0.8 * bike.wheelieTip / limit)...min(1, bike.wheelieTip / limit), bike.wheelieBalance > 1.0)
        }
        return nil
    }

    func hud() {
        let W = sceneWidth, cx = W / 2
        art.textScale = hudScale; defer { art.textScale = 1 }
        let rs = hudScale, relaxed = difficulty == .relaxed, strong = access.highContrast
        let dim = NSColor.white.withAlphaComponent(0.66), margin = 16.0, pad = 14.0

        // MARK: Top left: a thin progress bar, and the goal of the challenge if there is one
        let leftW = 200 + (rs - 1) * 120
        var left = HUDStack(top: margin, pad: 12)
        if bike.endless {
            left.put(20 * rs) { y in self.art.text("\(Int(self.bike.distance)) m", margin + pad, y, 15, .white, .semibold, mono: true) }
        } else {
            let fraction = BikePhysics.circuit ? bike.x.truncatingRemainder(dividingBy: 1200) / 1200 : bike.x / BikePhysics.finish
            left.put(10) { y in self.art.meter(margin + pad, y + 2, leftW - 2 * pad, fraction, .white, height: 5) }
        }
        if BikePhysics.circuit {
            left.put(19 * rs) { y in self.art.text("Vuelta \(min(self.bike.laps, Int(self.bike.x / 1200) + 1))/\(self.bike.laps)", margin + pad, y, 13, .white, .semibold) }
        } else if challengeKind != .free && challengeKind != .tutorial && challengeKind != .endless {
            let progress = challenges.progressText
            left.put(19 * rs) { y in self.art.text(progress, margin + pad, y, 13, .white, .medium) }
        }
        left.render(on: art, x: margin, width: leftW, strong: strong)

        // MARK: Top right: the clock only when it is the rival, then position, ghost gap and points
        let rightW = 176 + (rs - 1) * 90, rx = W - margin - rightW
        var rightTop = margin
        if !relaxed && (challengeKind == .timeTrial || challengeKind == .circuit) {
            let clock = String(format: "%02d:%04.1f", Int(elapsed) / 60, elapsed.truncatingRemainder(dividingBy: 60))
            let cw = art.textWidth(clock, 18, .semibold, mono: true) + 32, ch = 18 * rs + 16
            art.glass(W - margin - cw, margin, cw, ch, ch / 2, strong: strong)
            art.text(clock, W - margin - cw / 2, margin + 8, 18, .white, .semibold, center: true, mono: true)
            rightTop = margin + ch + 8
        }
        var right = HUDStack(top: rightTop, pad: 12)
        let mid = rx + rightW / 2
        if !rivalRuns.isEmpty {
            let field = rivalRuns.count + 1, first = racePosition == 1
            right.put(20 * rs) { y in self.art.text("Posición \(self.racePosition)/\(field)" + (self.access.noColorOnly && first ? " ★" : ""), mid, y, 15, first ? self.access.good : .white, .bold, center: true, mono: true) }
        }
        if ghostEnabled, challenges.ghostFrame(at: elapsed) != nil, let delta = challenges.timeDelta(elapsed: elapsed, atDistance: bike.x) {
            right.put(19 * rs) { y in
                self.art.text(String(format: "Fantasma %@%+.1f s", self.access.noColorOnly ? (delta <= 0 ? "▼ " : "▲ ") : "", delta), mid, y, 13, delta <= 0 ? self.access.good : self.access.warn, .semibold, center: true, mono: true)
            }
        }
        if score.total > 0 || score.chainActive || score.pending > 0 {
            right.put(30 * rs) { y in self.art.text("\(self.score.total)", mid, y, 24, .white, .semibold, center: true, mono: true) }
        }
        if score.chainActive || score.pending > 0 {
            right.put(18 * rs) { y in self.art.text(String(format: "x%.1f · %d", self.score.multiplier, self.score.chainPoints), mid, y, 13, .systemYellow, .semibold, center: true, mono: true) }
            right.put(10) { y in self.art.meter(rx + pad, y + 2, rightW - 2 * pad, max(0, min(1, self.score.chainTimer / RideScore.chainWindow)), .systemYellow, height: 3) }
        }
        right.render(on: art, x: rx, width: rightW, strong: strong)

        drawBalanceArc()

        // MARK: Top centre: the wheelie in metres, the largest figure on screen
        var cy = margin
        let showsWheelie = bike.isWheelie && bike.wheelieDistance > 0.2
        let showsStoppie = bike.isStoppie && bike.stoppieDistance > 0.2
        if showsWheelie || showsStoppie {
            let metres = showsWheelie ? bike.wheelieDistance : bike.stoppieDistance, previous = showsWheelie ? best : bestStoppie
            let value = showsWheelie ? "\(Int(metres)) m" : String(format: "%.1f m", metres)
            let beaten = previous >= 1 && metres > previous
            var note = beaten ? "¡Récord!" : previous >= 1 ? "récord " + (showsWheelie ? "\(Int(previous)) m" : String(format: "%.1f m", previous)) : ""
            if showsStoppie { note = note.isEmpty ? "invertido" : "invertido · " + note }
            let w = max(190, art.textWidth(value, 54, .bold, mono: true) + 56), h = 60 * rs + (note.isEmpty ? 14 : 22 * rs + 14)
            art.glass(cx - w / 2, cy, w, h, 22, strong: true)
            art.text(value, cx, cy + 5, 54, .white, .bold, center: true, mono: true)
            if !note.isEmpty { art.text(note, cx, cy + 8 + 58 * rs, 13, beaten ? .systemYellow : dim, .semibold, center: true) }
            cy += h + 8
        }

        // The lesson stays visible while a single short message takes the remaining space.
        let middleWidth = W - 2 * (max(leftW, rightW) + margin + 8)
        let belowSidePlates = max(left.top + left.height, right.top + right.height) + 8
        if challengeKind == .tutorial {
            let title = tutorial.finished ? tutorial.title : "Tutorial \(tutorial.stepNumber)/\(RideTutorial.stepCount) · \(tutorial.title)"
            let instruction = tutorial.instruction
            let w = max(300, max(art.textWidth(title, 15, .semibold), art.textWidth(instruction, 13, .medium)) + 32)
            let h = tutorial.finished ? 20 + 22 * rs : 24 + 44 * rs
            if w > middleWidth { cy = max(cy, belowSidePlates) }
            art.glass(cx - w / 2, cy, w, h, 18, strong: true)
            art.text(title, cx, cy + 9, 15, .systemYellow, .semibold, center: true)
            if !tutorial.finished {
                art.text(instruction, cx, cy + 9 + 22 * rs, 13, .white, .medium, center: true)
                art.meter(cx - w / 2 + 20, cy + h - 10, w - 40, tutorial.progress, .systemYellow, height: 3)
            }
            cy += h + 8
        }
        if let notice = contextualNotice() {
            if art.textWidth(notice.text, 15, .semibold) + 26 > middleWidth { cy = max(cy, belowSidePlates) }
            art.pill(notice.text, cx: cx, y: cy, size: 15, color: notice.color, strong: strong || notice.urgent)
        }
    }

    /// A thick arc behind the bike: it fills as the wheel rises, the green band is where to hold it.
    private func drawBalanceArc() {
        guard let trick = balanceTrick else { return }
        let ppm = art.metresToPixels, camY = cameraY + presentationOffset, half = bike.kind.rig.wheelbase * ppm * 0.5
        let x = art.focusX + (bike.chassisPosition.x - camX) * ppm, y = art.groundY + camY - bike.chassisPosition.y * ppm
        let side = trick.stoppie ? 1.0 : -1.0                 // behind the bike for a wheelie, ahead of it for a stoppie
        let radius = half + (trick.stoppie ? max(165, 1.6 * ppm) : max(78, 0.72 * ppm)), centreX = x
        func angle(_ f: Double) -> Double { -10 + 80 * f }   // degrees above the horizontal
        func point(_ f: Double) -> NSPoint {
            let a = angle(f) * .pi / 180
            return NSPoint(x: centreX + side * cos(a) * radius, y: y - sin(a) * radius)
        }
        func arc(_ from: Double, _ to: Double, _ width: Double, _ color: NSColor) {
            guard to > from else { return }
            let path = NSBezierPath()
            for i in 0...24 { let p = point(from + (to - from) * Double(i) / 24); i == 0 ? path.move(to: p) : path.line(to: p) }
            path.lineWidth = width; path.lineCapStyle = .round; color.setStroke(); path.stroke()
        }
        let inZone = trick.zone.contains(trick.fraction), warning = trick.warning && !inZone
        arc(0, 1, 18, NSColor.black.withAlphaComponent(0.42))
        arc(0, 1, 10, NSColor.white.withAlphaComponent(0.30))
        arc(trick.zone.lowerBound, trick.zone.upperBound, 16, access.good.withAlphaComponent(inZone ? 1 : 0.7))
        arc(0, trick.fraction, 8, warning ? access.warn : .white)
        let knob = point(trick.fraction), r = inZone || warning ? 14.0 : 11.0
        art.circle(knob.x, knob.y, r, warning ? access.warn : .white)
        // Shape as well as colour: a diamond in the zone, an exclamation past it.
        if inZone { art.text("◆", knob.x, knob.y - 9 * hudScale, 13, access.good, .bold, center: true) }
        if warning { art.text("!", knob.x, knob.y - 9 * hudScale, 15, .black, .heavy, center: true) }
    }

    /// How to start again: during a fall, and while R is being held.
    func drawRestartPrompt() {
        let cx = sceneWidth / 2, y = sceneHeight * 0.74
        art.textScale = hudScale; defer { art.textScale = 1 }
        if canRetryCrash { art.pill("↵  Otra vez", cx: cx, y: y, size: 18, strong: true) }
        if mode == .riding, let held = restartHold {
            let h = art.pill("Mantén R para reiniciar", cx: cx, y: y, size: 14, strong: true)
            art.meter(cx - 80, y + h + 6, 160, held / Self.restartHoldTime, .white, height: 5)
        }
    }

    /// One message at a time, a few words each, most urgent first.
    private func contextualNotice() -> (text: String, color: NSColor, urgent: Bool)? {
        let lookahead = max(10, bike.speed * 0.7)
        if obstaclesOn, let next = BikePhysics.window(obstacleList, from: bike.x, to: bike.x + lookahead).first(where: {
            Double($0) > bike.x && !knockedCones.contains($0) && obstacleApplies(at: $0)
        }) {
            let name: String
            switch BikePhysics.obstacleKind(at: next) {
            case .cone: name = "Cono"
            case .barrel: name = "Barril"
            case .log: name = "Tronco"
            }
            return ("⚠ \(name) \(max(1, Int(Double(next) - bike.x))) m", .white, true)
        }
        if max(abs(bike.frontSlip), abs(bike.rearSlip)) > 0.25 && (bike.frontContact || bike.rearContact) { return ("⚠ Patina", .white, true) }
        if BikePhysics.forksEnabled, let fork = BikePhysics.nextFork(after: bike.x), bike.x < fork.start && fork.start - bike.x < 160 {
            return ((bike.lanePreference == 1 ? "C · Camino alto" : "C · Camino normal") + " \(max(1, Int(fork.start - bike.x))) m", .white, true)
        }
        if tutorialToastAge < 2.5 { return (tutorialToast, access.good, true) }
        if splitAge < 3 && !splitText.isEmpty { return (splitText, .white, false) }
        if let toast = toasts.last, toast.age < 3 { return ("★ " + toast.text, .systemYellow, false) }
        return nil
    }

    /// Key hints: always, only on the first rides (the default), or never.
    var showKeyHints: Bool {
        switch access.hintsMode {
        case 0: return true
        case 1: return elapsed < 7 && stats.totals.runs < 3
        default: return false
        }
    }

    func drawControls() {
        let W = sceneWidth, H = sceneHeight, cx = W / 2, rs = hudScale, strong = access.highContrast
        art.textScale = rs; defer { art.textScale = 1 }
        let dim = NSColor.white.withAlphaComponent(0.66)
        // Speed, small, in the bottom left corner; the gear only when the player changes it.
        let hasGear = bike.kind != .bmx
        let manual = hasGear && !bike.transmission.automatic && bike.transmission.gear != 0
        let speed = "\(Int(bike.speed * 3.6))", gear = manual ? "M\(bike.transmission.gear)" : ""
        let speedW = art.textWidth(speed, 28, .semibold, mono: true)
        var plateW = speedW + art.textWidth("km/h", 13, .medium) + 36
        if manual { plateW += art.textWidth(gear, 17, .bold, mono: true) + 14 }
        let plateH = 34 * rs + 12, top = H - 16 - plateH
        art.glass(16, top, plateW, plateH, 18, strong: strong)
        art.text(speed, 30, top + 5, 28, .white, .semibold, mono: true)
        art.text("km/h", 30 + speedW + 6, top + 5 + 13 * rs, 13, dim, .medium)
        if manual { art.text(gear, plateW + 2 - art.textWidth(gear, 17, .bold, mono: true), top + 5 + 9 * rs, 17, .systemYellow, .bold, mono: true) }
        guard showKeyHints else { return }
        let floor = H - 16
        // Keys sit to the right of the speed, so the two never overlap.
        let inset = plateW + 32
        func key(_ action: RideAction) -> String? {
            keyMap.codes(action).last.map(RideKeyMap.name(for:))
        }
        func hints(_ actions: [(RideAction, String)]) -> [(String, String)] {
            actions.compactMap { action, label in key(action).map { ($0, label) } }
        }

        let basics = hints([(.throttle, "acelerar"), (.leanBack, "levantar"), (.leanForward, "peso delante"),
                            (.brake, "frenos"), (.jump, "saltar")])
        var extras = hints([(.frontBrake, "frenar delante"), (.rearBrake, "frenar detrás")])
        if hasGear && !bike.transmission.automatic && bike.transmission.gear != 0 { extras.append(("Q F", "marchas")) }
        extras += hints([(.stoppie, "invertido")])
        if BikePhysics.forksEnabled { extras.append(("C", "camino")) }
        extras += hints([(.noHands, "sin manos"), (.spin, "giro 360°"), (.superman, "superman")])
        let directions = [.leanBack, .leanForward].compactMap(key)
        if let stunt = key(.stunt), !directions.isEmpty {
            extras.append((stunt + " + " + directions.joined(separator: "/"), "voltereta"))
        }
        var rows: [[(String, String)]] = []
        let maxWidth = W - 2 * inset
        for group in [basics, extras] {
            var row: [(String, String)] = [], used = 0.0
            for item in group {
                let w = art.keycap(item.0, item.1, x: 0, y: 0, draw: false) + 18
                if used + w > maxWidth && !row.isEmpty { rows.append(row); row = []; used = 0 }
                row.append(item); used += w
            }
            if !row.isEmpty { rows.append(row) }
        }
        let rowH = 21 * max(1, rs) + 10
        for (i, row) in rows.reversed().enumerated() {
            let widths = row.map { art.keycap($0.0, $0.1, x: 0, y: 0, draw: false) }
            let total = widths.reduce(0, +) + Double(row.count - 1) * 18 + 28
            let y = floor - rowH * Double(i + 1) - 4 * Double(i)
            art.glass(cx - total / 2, y, total, rowH, rowH / 2, strong: strong)
            var x = cx - total / 2 + 14
            for (item, w) in zip(row, widths) { art.keycap(item.0, item.1, x: x, y: y + (rowH - 21 * max(1, rs)) / 2); x += w + 18 }
        }
    }
}
