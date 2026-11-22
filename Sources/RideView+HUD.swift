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

/// Heads-up display: frosted plates in the corners, the balance meter on top, speed at the bottom.
extension RideView {
    func hud() {
        let W = sceneWidth, H = sceneHeight, cx = W / 2
        art.textScale = access.textScale; defer { art.textScale = 1 }
        let rs = access.textScale, relaxed = difficulty == .relaxed, strong = access.highContrast
        let dim = NSColor.white.withAlphaComponent(0.66), margin = 16.0, pad = 14.0
        func km(_ metres: Double) -> String { let m = Int(metres); return m >= 1000 ? "\(m / 1000).\(String(format: "%03d", m % 1000)) m" : "\(m) m" }

        // MARK: Left plate: distance, progress, section
        let leftW = 212 + (rs - 1) * 90, finish = BikePhysics.finish, level = 1 + Int(max(0, bike.x) / 600)
        var left = HUDStack(top: margin)
        left.put(34 * rs) { y in
            let number = "\(Int(self.bike.distance))"
            self.art.text(number, margin + pad, y, 28, .white, .semibold, mono: true)
            self.art.text("m", margin + pad + self.art.textWidth(number, 28, .semibold, mono: true) + 4, y + 11 * rs, 14, dim, .medium)
        }
        left.put(20 * rs) { y in
            self.art.text(self.bike.endless ? "INFINITO · NIVEL \(level)" : BikePhysics.circuit ? "de \(Int(self.bike.finishDistance)) m" : "de \(km(finish))", margin + pad, y, 12, dim, .medium)
        }
        let barFraction = bike.endless ? bike.x.truncatingRemainder(dividingBy: 600) / 600 : BikePhysics.circuit ? bike.x.truncatingRemainder(dividingBy: 1200) / 1200 : bike.x / finish
        let showTicks = !(BikePhysics.circuit || bike.endless)
        left.put(16) { y in
            self.art.meter(margin + pad, y + 2, leftW - 2 * pad, barFraction, .white, height: 5)
            if showTicks { for marker in 1...3 { self.art.box(margin + pad + (leftW - 2 * pad) * Double(marker) / 4 - 0.75, y + 2, 1.5, 5, NSColor.black.withAlphaComponent(0.45)) } }
        }
        let stage = BikePhysics.difficultyStage(at: bike.x)
        let sectionLine: String
        if BikePhysics.circuit { sectionLine = "CIRCUITO · VUELTA \(min(bike.laps, Int(bike.x / 1200) + 1))/\(bike.laps)" }
        else if bike.endless { sectionLine = "ZONA · \(BikePhysics.zoneTitle(at: bike.x).uppercased())" }
        else { sectionLine = "TRAMO \(stage + 1)/4 · \(BikePhysics.stageTitle(at: bike.x))" }
        left.put(20 * rs) { y in self.art.text(sectionLine, margin + pad, y, 11, .white, .semibold) }
        if let label = weather.label {
            left.put(18 * rs) { y in self.art.text(label.uppercased(), margin + pad, y, 11, self.weather.storm ? NSColor.systemYellow : NSColor(hex: 0xBFD4EA), .bold) }
        }
        if BikePhysics.circuit {
            for (i, time) in lapTimes.enumerated() {
                left.put(16 * rs) { y in self.art.text(String(format: "V%d %d:%04.1f", i + 1, Int(time) / 60, time.truncatingRemainder(dividingBy: 60)), margin + pad, y, 11, dim, .medium, mono: true) }
            }
        }
        if challengeKind != .free && challengeKind != .tutorial && challengeKind != .circuit {
            let progress = challenges.progressText
            left.put(20 * rs) { y in self.art.text(progress, margin + pad, y, 12, .white, .medium) }
        }
        left.render(on: art, x: margin, width: leftW, strong: strong)

        // MARK: Right: clock, then race position, ghost gap and score on one plate
        let rightW = 188 + (rs - 1) * 60, rx = W - margin - rightW
        var rightTop = margin
        if !relaxed {
            let clock = String(format: "%02d:%04.1f", Int(elapsed) / 60, elapsed.truncatingRemainder(dividingBy: 60))
            let cw = art.textWidth(clock, 18, .semibold, mono: true) + 32, ch = 18 * rs + 16
            art.glass(W - margin - cw, margin, cw, ch, ch / 2, strong: strong)
            art.text(clock, W - margin - cw / 2, margin + 8, 18, .white, .semibold, center: true, mono: true)
            rightTop = margin + ch + 8
        }
        var right = HUDStack(top: rightTop)
        let mid = rx + rightW / 2
        if ghostEnabled, let ghost = challenges.ghostFrame(at: elapsed) {
            let delta = challenges.timeDelta(elapsed: elapsed, atDistance: bike.x)
            right.put(20 * rs) { y in
                if let delta {
                    self.art.text(String(format: "Fantasma %@%+.1f s", self.access.noColorOnly ? (delta <= 0 ? "▼ " : "▲ ") : "", delta), mid, y, 12, delta <= 0 ? self.access.good : self.access.warn, .semibold, center: true, mono: true)
                } else { self.art.text(String(format: "Fantasma %+.0f m", ghost.x - self.bike.x), mid, y, 12, dim, .medium, center: true, mono: true) }
            }
        }
        if !rivalRuns.isEmpty {
            let field = rivalRuns.count + 1, first = racePosition == 1
            right.put(22 * rs) { y in self.art.text("POSICIÓN \(self.racePosition)/\(field)" + (self.access.noColorOnly && first ? " ★" : ""), mid, y, 13, first ? self.access.good : .white, .bold, center: true, mono: true) }
            let racing = rivalRuns.filter { !$0.crashed && !$0.finished }
            if let nearest = racing.min(by: { abs($0.bike.x - bike.x) < abs($1.bike.x - bike.x) }) {
                let gap = bike.x - nearest.bike.x
                right.put(18 * rs) { y in self.art.text((self.access.noColorOnly ? (gap >= 0 ? "▲ " : "▼ ") : "") + String(format: gap >= 0 ? "a %.0f m del siguiente" : "a %.0f m del de delante", abs(gap)), mid, y, 11, gap >= 0 ? self.access.good : self.access.warn, .medium, center: true, mono: true) }
            } else if rivalRuns.allSatisfy({ $0.crashed }) {
                right.put(18 * rs) { y in self.art.text("Rivales caídos", mid, y, 11, self.access.good, .medium, center: true) }
            }
        }
        right.put(15 * rs) { y in self.art.text("PUNTOS", mid, y, 10, dim, .semibold, center: true) }
        right.put(34 * rs) { y in self.art.text("\(self.score.total)", mid, y, 28, .white, .semibold, center: true, mono: true) }
        if score.chainActive || score.pending > 0 {
            right.put(18 * rs) { y in self.art.text(String(format: "x%.1f · cadena %d", self.score.multiplier, self.score.chainPoints), mid, y, 11, .systemYellow, .semibold, center: true, mono: true) }
            right.put(12) { y in self.art.meter(rx + pad, y + 2, rightW - 2 * pad, max(0, min(1, self.score.chainTimer / RideScore.chainWindow)), .systemYellow, height: 3) }
        }
        for popup in score.popups {
            let alpha = max(0.2, 1 - popup.age / 2.2)
            right.put(17 * rs) { y in self.art.text("+\(popup.points) \(popup.text)", mid, y, 11, NSColor.white.withAlphaComponent(alpha), .medium, center: true) }
        }
        right.render(on: art, x: rx, width: rightW, strong: strong)

        // MARK: Top centre: the balance meter (wheelie or stoppie)
        let meterW = 200.0
        func balanceMeter(title: String, value: String, fraction: Double, warning: Bool, limitText: Bool, zone: ClosedRange<Double>? = nil, inZone: Bool = false) {
            let h = 66 + (rs - 1) * 30
            art.glass(cx - meterW / 2, margin, meterW, h, 18, strong: strong)
            art.text(title, cx, margin + 9, 11, dim, .medium, center: true)
            art.text(value, cx, margin + 9 + 14 * rs, 25, .white, .semibold, center: true, mono: true)
            let barX = cx - meterW / 2 + pad, barW = meterW - 2 * pad
            // The mastery zone: stay inside it and the trick pays extra.
            if let zone { art.box(barX + barW * zone.lowerBound, margin + h - 17, barW * (zone.upperBound - zone.lowerBound), 10, NSColor.systemGreen.withAlphaComponent(inZone ? 0.85 : 0.45), 3) }
            art.meter(barX, margin + h - 14, barW, fraction, warning ? access.warn : .white, height: 4)
            if limitText && access.noColorOnly { art.text("¡Límite!", cx, margin + h + 6, 10, .white, .bold, center: true) }
        }
        if bike.isWheelie && bike.wheelieDistance > 0.2 {
            balanceMeter(title: "Caballito", value: "\(Int(bike.wheelieDistance)) m", fraction: bike.angle / bike.noseLimit, warning: bike.wheelieBalance > 1.0, limitText: bike.wheelieBalance > 1.0, zone: (0.8 * bike.wheelieTip / bike.noseLimit)...(bike.wheelieTip / bike.noseLimit), inZone: bike.inMasteryZone)
        } else if bike.isStoppie && bike.stoppieDistance > 0.2 {
            balanceMeter(title: "Invertido", value: String(format: "%.1f m", bike.stoppieDistance), fraction: -bike.angle / -bike.tailLimit, warning: bike.stoppieBalance > 0.85, limitText: false, zone: (0.6 * bike.stoppieTip / -bike.tailLimit)...(0.95 * bike.stoppieTip / -bike.tailLimit), inZone: bike.inMasteryZone)
        }

        // MARK: Centre: guidance, in a stack of capsules below the meter
        var cy = margin + 76 + (rs - 1) * 30
        let quarter = finish / 4, toNext = Double(stage + 1) * quarter - bike.x
        if challengeKind == .tutorial {
            let w = max(300, min(560, W - 2 * (max(leftW, rightW) + margin) - 24)), h = tutorial.finished ? 50 + (rs - 1) * 20 : 70 + (rs - 1) * 30
            art.glass(cx - w / 2, cy, w, h, 18, strong: strong)
            art.text(tutorial.finished ? tutorial.title : "Tutorial \(tutorial.stepNumber)/\(RideTutorial.stepCount) · \(tutorial.title)", cx, cy + 10, 14, .systemYellow, .semibold, center: true)
            art.text(tutorial.instruction, cx, cy + 10 + 22 * rs, 12, .white, .medium, center: true)
            if !tutorial.finished { art.meter(cx - w / 2 + 20, cy + h - 16, w - 40, tutorial.progress, .systemYellow, height: 3) }
            cy += h + 8
        }
        if !(BikePhysics.circuit || bike.endless) {
            if stage < 3 && toNext < 65 {
                cy += art.pill("Próximo tramo: \(BikePhysics.stageTitle(at: Double(stage + 1) * quarter)) · \(max(0, Int(toNext))) m", cx: cx, y: cy, strong: strong) + 6
            } else if stage > 0 && bike.x - Double(stage) * quarter < 35 {
                cy += art.pill(stage == 3 ? "Anticipa los cambios de pendiente y dosifica el gas" : "Terreno más irregular · controla los aterrizajes", cx: cx, y: cy, color: NSColor.white.withAlphaComponent(0.9), weight: .medium, strong: strong) + 6
            }
        }
        if obstaclesOn, let next = BikePhysics.window(obstacleList, from: bike.x, to: bike.x + max(10, bike.speed * 0.7) + 2).first(where: { Double($0) > bike.x && !knockedCones.contains($0) }), Double(next) - bike.x < max(10, bike.speed * 0.7) {
            let name = BikePhysics.obstacleKind(at: next) == .cone ? "Cono" : BikePhysics.obstacleKind(at: next) == .barrel ? "Barril" : "Tronco"
            cy += art.pill("\(name) a \(max(1, Int(Double(next) - bike.x))) m", cx: cx, y: cy, color: access.warn, strong: strong) + 6
        }
        if BikePhysics.forksEnabled, let f = BikePhysics.nextFork(after: bike.x) {
            var message: String?
            if bike.x < f.start && f.start - bike.x < 260 {
                message = "BIFURCACIÓN en \(max(1, Int(f.start - bike.x))) m · C cambia de camino · elegido: " + (bike.lanePreference == 1 ? "ALTO (rampas)" : "NORMAL (obstáculos)")
            } else if bike.x >= f.start && bike.x <= f.end {
                message = bike.lane == 1 ? "CAMINO ALTO · rampas · +150 al completarlo" : "CAMINO NORMAL · obstáculos"
            }
            if let message { cy += art.pill(message, cx: cx, y: cy, color: bike.lane == 1 && bike.x >= f.start ? NSColor.systemYellow : .white, strong: strong) + 6 }
        }
        if ghostEnabled, BikePhysics.forksEnabled, let ghost = challenges.ghostFrame(at: elapsed), let ghostLane = ghost.lane, BikePhysics.fork(containing: ghost.x) != nil {
            cy += art.pill("FANTASMA · CAMINO " + (ghostLane == 1 ? "ALTO" : "NORMAL"), cx: cx, y: cy, size: 11, color: NSColor.white.withAlphaComponent(0.85), weight: .medium, strong: strong) + 6
        }
        if splitAge < 4 { cy += art.pill(splitText, cx: cx, y: cy, size: 13, strong: strong) + 6 }
        if tutorialToastAge < 2.5 { cy += art.pill(tutorialToast, cx: cx, y: cy, size: 14, color: access.good, weight: .bold, strong: strong) + 6 }
        for toast in toasts {
            let alpha = max(0, min(1, (4 - toast.age) / 1.2))
            cy += art.pill("★ " + toast.text, cx: cx, y: cy, size: 13, color: .systemYellow, strong: strong, alpha: alpha) + 6
        }

        // MARK: Bottom left: wear
        if bike.tyreWear > 0.08 || bike.suspensionHeat > 0.3 {
            let h = 20 + 2 * 17 * rs, w = 196 + (rs - 1) * 80
            art.glass(margin, H - margin - h, w, h, 16, strong: strong)
            art.text((access.noColorOnly && bike.tyreWear > 0.6 ? "⚠ " : "") + String(format: "Neumáticos %d %%", Int((1 - bike.tyreWear * 0.3) * 100)), margin + pad, H - margin - h + 9, 11, bike.tyreWear > 0.6 ? access.warn : NSColor.white.withAlphaComponent(0.85), .medium, mono: true)
            art.text(String(format: "Amortiguadores %d %%", Int((1 - bike.suspensionHeat * 0.35) * 100)), margin + pad, H - margin - h + 9 + 17 * rs, 11, bike.suspensionHeat > 0.6 ? access.warn : NSColor.white.withAlphaComponent(0.85), .medium, mono: true)
        }
    }

    /// Key hints: always, only on the first rides (the default), or never.
    var showKeyHints: Bool {
        switch access.hintsMode { case 0: return elapsed < 7; case 1: return elapsed < 7 && stats.totals.runs < 3; default: return false }
    }

    func drawControls() {
        let W = sceneWidth, H = sceneHeight, cx = W / 2, rs = access.textScale, strong = access.highContrast
        art.textScale = rs; defer { art.textScale = 1 }
        let dim = NSColor.white.withAlphaComponent(0.66)
        // Speed plate, bottom centre.
        let hasGear = bike.kind != .bmx
        let plateW = 196.0, plateH = 22 + 40 * rs + 16 * rs + (hasGear ? 18 * rs : 0), top = H - 16 - plateH
        art.glass(cx - plateW / 2, top, plateW, plateH, 22, strong: strong)
        art.text("\(Int(bike.speed * 3.6))", cx, top + 10, 38, .white, .semibold, center: true, mono: true)
        art.text("km/h", cx, top + 10 + 42 * rs, 11, dim, .medium, center: true)
        if hasGear {
            let gear = bike.transmission.gear == 0 ? "CVT" : "\(bike.transmission.automatic ? "A" : "M")\(bike.transmission.gear)"
            art.text("\(gear) · \(Int(bike.transmission.rpm)) rpm", cx, top + 10 + 42 * rs + 16 * rs, 11, NSColor.white.withAlphaComponent(0.85), .medium, center: true, mono: true)
        }
        var floor = top - 10
        if max(abs(bike.frontSlip), abs(bike.rearSlip)) > 0.25 && (bike.frontContact || bike.rearContact) {
            let h = art.pill(bike.rearSlip > 0.25 ? "Pérdida de tracción" : "Rueda deslizando", cx: cx, y: floor - (11 * rs + 14), size: 11, color: access.warn, strong: strong)
            floor -= h + 8
        }
        guard showKeyHints else { return }
        let k = keyMap
        let basics: [(String, String)] = k.isCustom
            ? [(k.label(.throttle), "acelerar"), (k.label(.leanBack), "levantar"), (k.label(.leanForward), "peso delante"), (k.label(.brake), "frenos"), (k.label(.jump), "saltar")]
            : [("↑", "acelerar"), ("←", "levantar"), ("→", "peso delante"), ("↓", "frenos"), ("Espacio", "saltar")]
        let extras: [(String, String)] = [("Z", "frenar delante"), ("X", "frenar detrás"), ("Q F", "marchas"), ("E", "invertido"), ("C", "camino"), ("H", "sin manos"), ("G", "giro 360°"), ("V", "superman"), ("T + ←→", "voltereta")]
        var rows: [[(String, String)]] = []
        let maxWidth = W - 64
        for group in [basics, extras] {
            var row: [(String, String)] = [], used = 0.0
            for item in group {
                let w = art.keycap(item.0, item.1, x: 0, y: 0, draw: false) + 18
                if used + w > maxWidth && !row.isEmpty { rows.append(row); row = []; used = 0 }
                row.append(item); used += w
            }
            if !row.isEmpty { rows.append(row) }
        }
        let rowH = 21 + 10 * rs
        for (i, row) in rows.reversed().enumerated() {
            let widths = row.map { art.keycap($0.0, $0.1, x: 0, y: 0, draw: false) }
            let total = widths.reduce(0, +) + Double(row.count - 1) * 18 + 28
            let y = floor - rowH * Double(i + 1) - 4 * Double(i)
            art.glass(cx - total / 2, y, total, rowH, rowH / 2, strong: strong)
            var x = cx - total / 2 + 14
            for (item, w) in zip(row, widths) { art.keycap(item.0, item.1, x: x, y: y + (rowH - 21) / 2); x += w + 18 }
        }
    }
}
