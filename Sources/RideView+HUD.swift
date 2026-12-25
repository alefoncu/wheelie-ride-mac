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
        let margin = 16.0, pad = 14.0
        // Below the window's buttons, which float over the top left corner.
        let topSafe = 40.0

        // MARK: Top edge: the route as a line. Top left: the goal of the challenge if there is one.
        if !bike.endless && challengeKind != .tutorial {
            let fraction = max(0, min(1, BikePhysics.circuit ? bike.x.truncatingRemainder(dividingBy: 1200) / 1200 : bike.x / BikePhysics.finish))
            art.box(0, 0, W, 6, Theme.ink.withAlphaComponent(0.75), 0)
            art.box(0, 0, W * fraction, 6, Theme.amber, 0)
        }
        let leftW = 200 + (rs - 1) * 120
        var left = HUDStack(top: topSafe, pad: 12)
        if bike.endless {
            left.put(24 * rs) { y in self.art.text("\(Int(self.bike.distance)) m", margin + pad, y, 20, Theme.cream, .heavy, mono: true) }
        }
        if BikePhysics.circuit {
            left.put(19 * rs) { y in self.art.text("Vuelta \(min(self.bike.laps, Int(self.bike.x / 1200) + 1))/\(self.bike.laps)", margin + pad, y, 14, Theme.cream, .bold) }
        } else if challengeKind != .free && challengeKind != .tutorial && challengeKind != .endless {
            let progress = challenges.progressText
            left.put(19 * rs) { y in self.art.text(progress, margin + pad, y, 13, Theme.cream, .semibold) }
        }
        left.render(on: art, x: margin, width: leftW, strong: strong)

        // MARK: Top right: the clock only when it is the rival, then position, ghost gap and points
        let rightW = 160 + (rs - 1) * 90, rx = W - margin - rightW
        var rightTop = margin
        if !relaxed && (challengeKind == .timeTrial || challengeKind == .circuit) {
            let clock = String(format: "%02d:%04.1f", Int(elapsed) / 60, elapsed.truncatingRemainder(dividingBy: 60))
            let cw = art.textWidth(clock, 20, .semibold, mono: true) + 32, ch = 22 * rs + 16
            art.glass(W - margin - cw, margin, cw, ch, 12, strong: strong)
            art.text(clock, W - margin - cw / 2, margin + 8, 20, Theme.cream, .semibold, center: true, mono: true)
            rightTop = margin + ch + 8
        }
        var right = HUDStack(top: rightTop, pad: 10)
        let mid = rx + rightW / 2
        if !rivalRuns.isEmpty {
            let field = rivalRuns.count + 1, first = racePosition == 1
            right.put(22 * rs) { y in self.art.text("Posición \(self.racePosition)/\(field)" + (self.access.noColorOnly && first ? " ★" : ""), mid, y, 16, first ? self.access.good : Theme.cream, .bold, center: true, mono: true) }
        }
        if challenges.ghostFrame(at: elapsed) != nil, let delta = challenges.timeDelta(elapsed: elapsed, atDistance: bike.x) {
            right.put(19 * rs) { y in
                self.art.text(String(format: "Fantasma %@%+.1f s", self.access.noColorOnly ? (delta <= 0 ? "▼ " : "▲ ") : "", delta), mid, y, 13, delta <= 0 ? self.access.good : self.access.warn, .semibold, center: true, mono: true)
            }
        }
        if score.total > 0 || score.chainActive || score.pending > 0 {
            right.put(36 * rs) { y in self.art.text("\(self.score.total)", mid, y, 30, Theme.cream, .heavy, center: true, mono: true) }
            right.put(16 * rs) { y in self.art.text("puntos", mid, y, 13, Theme.smoke, .semibold, center: true) }
        }
        if score.chainActive || score.pending > 0 {
            let factor = String(format: "%.1f", score.multiplier).replacingOccurrences(of: ".", with: ",")
            let chain = score.multiplier > 1 ? "×\(factor) · \(score.chainPoints)" : "+\(score.chainPoints)"
            right.put(20 * rs) { y in self.art.text(chain, mid, y, 16, Theme.amber, .bold, center: true, mono: true) }
            right.put(10) { y in self.art.meter(rx + pad, y + 2, rightW - 2 * pad, max(0, min(1, self.score.chainTimer / RideScore.chainWindow)), Theme.amber, height: 4) }
        }
        right.render(on: art, x: rx, width: rightW, strong: strong)

        // MARK: Top centre: the wheelie in metres, the largest figure on screen, with a ruler to the record
        var cy = margin
        let showsWheelie = bike.isWheelie && bike.wheelieDistance > 0.2
        let showsStoppie = bike.isStoppie && bike.stoppieDistance > 0.2
        if showsWheelie || showsStoppie {
            let metres = showsWheelie ? bike.wheelieDistance : bike.stoppieDistance, previous = showsWheelie ? best : bestStoppie
            let value = showsWheelie ? "\(Int(metres)) m" : String(format: "%.1f m", metres)
            let beaten = previous >= 1 && metres > previous
            var note = beaten ? "★ ¡Récord!" : previous >= 1 ? "récord " + (showsWheelie ? "\(Int(previous)) m" : String(format: "%.1f m", previous)) : ""
            if showsStoppie { note = note.isEmpty ? "invertido" : "invertido · " + note }
            // A hard shadow instead of a plate: the figure stands on the sky like a painted sign.
            art.text(value, cx + 1, cy + 4, 88, Theme.ink.withAlphaComponent(0.85), .heavy, center: true, mono: true)
            art.text(value, cx, cy, 88, beaten ? Theme.amber : Theme.cream, .heavy, center: true, mono: true)
            cy += 96 * rs
            if previous >= 1 {
                art.box(cx - 112, cy, 224, 12, Theme.ink.withAlphaComponent(0.85), 6)
                art.box(cx - 109, cy + 3, max(6, 218 * min(1, metres / previous)), 6, Theme.amber, 3)
                cy += 18
            }
            if previous < 1 { cy += 8 }
            if !note.isEmpty { cy += art.pill(note, cx: cx, y: cy, size: 13, color: beaten ? Theme.amber : Theme.cream, strong: true) + 6 }
        }

        // The lesson stays visible while a single short message takes the remaining space.
        let middleWidth = W - 2 * (max(leftW, rightW) + margin + 8)
        let belowSidePlates = max(left.top + left.height, right.top + right.height) + 8
        if challengeKind == .tutorial {
            let title = tutorial.finished ? tutorial.title : "Tutorial \(tutorial.stepNumber)/\(RideTutorial.stepCount) · \(tutorial.title)"
            let instruction = tutorial.instruction(throttle: keyName(.throttle), back: keyName(.leanBack), forward: keyName(.leanForward))
            let w = max(320, max(art.textWidth(title, 17, .bold), art.textWidth(instruction, 17, .bold)) + 48)
            let h = tutorial.finished ? 24 + 24 * rs : 34 + 52 * rs
            if w > middleWidth { cy = max(cy, belowSidePlates) }
            art.glass(cx - w / 2, cy, w, h, 18, strong: true)
            art.text(title, cx, cy + 12, 17, Theme.amber, .bold, center: true)
            if !tutorial.finished {
                art.text(instruction, cx, cy + 12 + 26 * rs, 17, Theme.cream, .bold, center: true)
                art.meter(cx - w / 2 + 20, cy + h - 14, w - 40, tutorial.progress, Theme.amber, height: 6)
            }
            cy += h + 8
        }
        // A hazard comes first, then the control being taught, then anything else.
        let notice = contextualNotice(), gesture = currentGesture
        if let gesture, notice?.urgent != true {
            if 320 > middleWidth { cy = max(cy, belowSidePlates) }
            drawGesture(gesture, cx: cx, y: cy)
        } else if let notice {
            if art.textWidth(notice.text, 15, .semibold) + 26 > middleWidth { cy = max(cy, belowSidePlates) }
            art.pill(notice.text, cx: cx, y: cy, size: 15, color: notice.color, strong: strong || notice.urgent)
        }
    }

    /// A thick arc drawn behind the bike: it fills as the wheel rises, the green band is where to hold it, the needle is you.
    func drawBalanceArc() {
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
        arc(0, 1, 28, Theme.ink.withAlphaComponent(0.9))
        arc(0, 1, 18, Theme.raised)
        arc(trick.zone.lowerBound, trick.zone.upperBound, 18, access.good.withAlphaComponent(inZone ? 1 : 0.78))
        arc(0, trick.fraction, 6, warning ? access.warn : Theme.cream)
        // The needle: a triangle pointing in at the arc from outside, so it never hides the zone.
        let a = angle(trick.fraction) * .pi / 180, ux = side * cos(a), uy = -sin(a)
        func at(_ r: Double, _ across: Double) -> NSPoint { NSPoint(x: centreX + ux * r - uy * across, y: y + uy * r + ux * across) }
        let size = inZone || warning ? 15.0 : 12.0
        let needle = NSBezierPath()
        needle.move(to: at(radius + 4, 0)); needle.line(to: at(radius + 16 + size, size)); needle.line(to: at(radius + 16 + size, -size)); needle.close()
        needle.lineJoinStyle = .round
        Theme.ink.setStroke(); needle.lineWidth = 6; needle.stroke()
        (warning ? access.warn : Theme.cream).setFill(); needle.fill()
        // Shape as well as colour when asked for: a diamond in the zone, an exclamation past it.
        if access.noColorOnly && (inZone || warning) {
            let mark = at(radius + 30 + size, 0)
            art.text(inZone ? "◆" : "!", mark.x, mark.y - 10, 16, inZone ? access.good : access.warn, .heavy, center: true)
        }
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

    func drawControls() {
        let H = sceneHeight, rs = hudScale, strong = access.highContrast
        art.textScale = rs; defer { art.textScale = 1 }
        // Speed in the bottom left corner; the gear only when the player changes it.
        let hasGear = bike.kind != .bmx
        let manual = hasGear && !bike.transmission.automatic && bike.transmission.gear != 0
        let speed = "\(Int(bike.speed * 3.6))", gear = manual ? "M\(bike.transmission.gear)" : ""
        let speedW = art.textWidth(speed, 40, .heavy, mono: true)
        var plateW = speedW + art.textWidth("km/h", 13, .semibold) + 38
        if manual { plateW += art.textWidth(gear, 22, .bold, mono: true) + 14 }
        let plateH = 48 * rs + 8, top = H - 16 - plateH
        art.glass(16, top, plateW, plateH, 12, strong: strong)
        art.text(speed, 30, top + 3, 40, Theme.cream, .heavy, mono: true)
        art.text("km/h", 30 + speedW + 6, top + 3 + 24 * rs, 13, Theme.smoke, .semibold)
        if manual { art.text(gear, plateW + 2 - art.textWidth(gear, 22, .bold, mono: true), top + 3 + 17 * rs, 22, Theme.amber, .bold, mono: true) }
    }
}
