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
        let showsWheelie = bike.isWheelie && bike.wheelieDistance > 0.2
        let showsStoppie = bike.isStoppie && bike.stoppieDistance > 0.2
        let meterHeight = 66 + (rs - 1) * 30
        func balanceMeter(title: String, value: String, fraction: Double, warning: Bool, zone: ClosedRange<Double>) {
            let inZone = bike.inMasteryZone
            let status = inZone ? " · ◆ Maestría" : warning ? " · ⚠ ¡Límite!" : ""
            art.glass(cx - meterW / 2, margin, meterW, meterHeight, 18, strong: true)
            art.text(title + status, cx, margin + 9, 11, status.isEmpty ? dim : .white, .semibold, center: true)
            art.text(value, cx, margin + 9 + 14 * rs, 25, .white, .semibold, center: true, mono: true)
            let barX = cx - meterW / 2 + pad, barW = meterW - 2 * pad, barY = margin + meterHeight - 14
            let zoneStart = barX + barW * zone.lowerBound, zoneEnd = barX + barW * zone.upperBound
            art.box(zoneStart, barY - 3, zoneEnd - zoneStart, 10, access.good.withAlphaComponent(inZone ? 0.95 : 0.55), 3)
            art.meter(barX, barY, barW, fraction, warning && !inZone ? access.warn : .white, height: 4)
            for x in [zoneStart, zoneEnd] {
                art.box(x - 0.75, barY - 3, 1.5, 10, .white, 0.75)
            }
        }
        if showsWheelie {
            balanceMeter(title: "Caballito", value: "\(Int(bike.wheelieDistance)) m", fraction: bike.angle / bike.noseLimit,
                         warning: bike.wheelieBalance > 1.0, zone: (0.8 * bike.wheelieTip / bike.noseLimit)...(bike.wheelieTip / bike.noseLimit))
        } else if showsStoppie {
            balanceMeter(title: "Invertido", value: String(format: "%.1f m", bike.stoppieDistance), fraction: -bike.angle / -bike.tailLimit,
                         warning: bike.stoppieBalance > 0.95, zone: (0.6 * bike.stoppieTip / -bike.tailLimit)...(0.95 * bike.stoppieTip / -bike.tailLimit))
        }

        // The lesson stays visible while a single contextual message takes the remaining space.
        var cy = showsWheelie || showsStoppie ? margin + meterHeight + 8 : margin
        let middleWidth = W - 2 * (max(leftW, rightW) + margin + 8)
        let belowSidePlates = max(left.top + left.height, right.top + right.height) + 8
        if challengeKind == .tutorial {
            let title = tutorial.finished ? tutorial.title : "Tutorial \(tutorial.stepNumber)/\(RideTutorial.stepCount) · \(tutorial.title)"
            let instruction = tutorial.instruction
            let w = max(300, max(art.textWidth(title, 14, .semibold), art.textWidth(instruction, 12, .medium)) + 32)
            let h = tutorial.finished ? 50 + (rs - 1) * 20 : 70 + (rs - 1) * 30
            if w > middleWidth { cy = max(cy, belowSidePlates) }
            art.glass(cx - w / 2, cy, w, h, 18, strong: true)
            art.text(title, cx, cy + 10, 14, .systemYellow, .semibold, center: true)
            art.text(instruction, cx, cy + 10 + 22 * rs, 12, .white, .medium, center: true)
            if !tutorial.finished { art.meter(cx - w / 2 + 20, cy + h - 16, w - 40, tutorial.progress, .systemYellow, height: 3) }
            cy += h + 8
        }
        if let notice = contextualNotice(stage: stage, finish: finish) {
            if art.textWidth(notice.text, 13, .semibold) + 26 > middleWidth { cy = max(cy, belowSidePlates) }
            art.pill(notice.text, cx: cx, y: cy, size: 13, color: notice.color, strong: strong || notice.urgent)
        }

        // MARK: Bottom left: wear
        if bike.tyreWear > 0.08 || bike.suspensionHeat > 0.3 {
            let h = 20 + 2 * 17 * rs, w = 196 + (rs - 1) * 80
            art.glass(margin, H - margin - h, w, h, 16, strong: strong)
            art.text((access.noColorOnly && bike.tyreWear > 0.6 ? "⚠ " : "") + String(format: "Neumáticos %d %%", Int((1 - bike.tyreWear * 0.3) * 100)), margin + pad, H - margin - h + 9, 11, bike.tyreWear > 0.6 ? access.warn : NSColor.white.withAlphaComponent(0.85), .medium, mono: true)
            art.text(String(format: "Amortiguadores %d %%", Int((1 - bike.suspensionHeat * 0.35) * 100)), margin + pad, H - margin - h + 9 + 17 * rs, 11, bike.suspensionHeat > 0.6 ? access.warn : NSColor.white.withAlphaComponent(0.85), .medium, mono: true)
        }
    }

    /// How to start again: during a fall, and while R is being held.
    func drawRestartPrompt() {
        let cx = sceneWidth / 2, y = sceneHeight * 0.74
        art.textScale = access.textScale; defer { art.textScale = 1 }
        if canRetryCrash { art.pill("↵  Otra vez", cx: cx, y: y, size: 18, strong: true) }
        if mode == .riding, let held = restartHold {
            let h = art.pill("Mantén R para reiniciar", cx: cx, y: y, size: 14, strong: true)
            art.meter(cx - 80, y + h + 6, 160, held / Self.restartHoldTime, .white, height: 5)
        }
    }

    private func contextualNotice(stage: Int, finish: Double) -> (text: String, color: NSColor, urgent: Bool)? {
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
            return ("⚠ \(name) a \(max(1, Int(Double(next) - bike.x))) m", .white, true)
        }
        if max(abs(bike.frontSlip), abs(bike.rearSlip)) > 0.25 && (bike.frontContact || bike.rearContact) {
            let text = bike.rearSlip > 0.25 ? "Pérdida de tracción" : "Rueda deslizando"
            return ("⚠ " + text, .white, true)
        }

        let fork = BikePhysics.forksEnabled ? BikePhysics.nextFork(after: bike.x) : nil
        if let fork, bike.x < fork.start && fork.start - bike.x < 260 {
            let road = bike.lanePreference == 1 ? "ALTO (rampas)" : "NORMAL (obstáculos)"
            return ("BIFURCACIÓN en \(max(1, Int(fork.start - bike.x))) m · C cambia de camino · elegido: " + road, .white, true)
        }
        if tutorialToastAge < 2.5 { return (tutorialToast, access.good, true) }
        if splitAge < 4 { return (splitText, .white, false) }
        if let toast = toasts.last { return ("★ " + toast.text, .systemYellow, false) }

        if !(BikePhysics.circuit || bike.endless) {
            let quarter = finish / 4, toNext = Double(stage + 1) * quarter - bike.x
            if stage < 3 && toNext < 65 {
                let next = BikePhysics.stageTitle(at: Double(stage + 1) * quarter)
                return ("Próximo tramo: \(next) · \(max(0, Int(toNext))) m", .white, false)
            }
            if stage > 0 && bike.x - Double(stage) * quarter < 35 {
                let text = stage == 3 ? "Anticipa los cambios de pendiente y dosifica el gas" : "Terreno más irregular · controla los aterrizajes"
                return (text, .white, false)
            }
        }
        if let fork, bike.x >= fork.start && bike.x <= fork.end {
            let text = bike.lane == 1 ? "CAMINO ALTO · rampas · +150 al completarlo" : "CAMINO NORMAL · obstáculos"
            return (text, .white, false)
        }
        if ghostEnabled, let ghost = challenges.ghostFrame(at: elapsed), let lane = ghost.lane, BikePhysics.fork(containing: ghost.x) != nil {
            return ("FANTASMA · CAMINO " + (lane == 1 ? "ALTO" : "NORMAL"), .white, false)
        }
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
        guard showKeyHints else { return }
        let floor = top - 10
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
