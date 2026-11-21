import Cocoa

/// Assembles a vehicle: physics-driven mechanics from Mechanics.swift plus the designed bodywork baked from Design/bikes.js.
extension RideRenderer {
    private func artColor(_ c: ArtColor) -> NSColor {
        guard c.paint else { return NSColor(hex: c.rgb) }
        return c.tone >= 0 ? lighten(body, c.tone) : darken(body, -c.tone)
    }
    private func drawLayers(_ layers: [ArtLayer], z: Int) {
        for l in layers where l.z == z {
            if !l.text.isEmpty { text(l.text, l.tx, l.ty - l.size * 0.62, l.size, artColor(l.stops[0].color), .bold, center: true); continue }
            let path = bakedPath(l.d)
            if l.stops.count == 1 { artColor(l.stops[0].color).withAlphaComponent(l.op).setFill(); path.fill() }
            else if l.stops.count > 1 {
                let key = l.d + "|\(l.op)|" + l.stops.map { "\($0.at):\($0.color.rgb):\($0.color.paint):\($0.color.tone)" }.joined(separator: ",") + "|" + srgbKey(body)
                var g = celGradientCache[key]
                if g == nil {
                    g = NSGradient(colors: l.stops.map { artColor($0.color).withAlphaComponent(l.op) }, atLocations: l.stops.map { CGFloat($0.at) }, colorSpace: .sRGB)
                    if celGradientCache.count > 1500 { celGradientCache.removeAll() }
                    if let g { celGradientCache[key] = g }
                }
                g?.draw(in: path, angle: 90)
            }
            if let s = l.stroke { path.lineWidth = l.sw; path.lineCapStyle = .round; path.lineJoinStyle = .round; artColor(s).withAlphaComponent(l.op).setStroke(); path.stroke() }
        }
    }

    func drawVehicle(kind: BikeKind, rearAxle: NSPoint, frontAxle: NSPoint, frontCompression: Double, rearCompression: Double, rotationRear: Double, rotationFront: Double, pedalPhase: Double, time: Double) {
        let rig = kind.rig, u = rig.drawingUnitsPerMetre, radius = rig.wheelRadius * u
        func pt(_ v: RideVector) -> NSPoint { NSPoint(x: v.x * u, y: -v.y * u) }
        let pivot = pt(rig.swingPivot), fork = pt(rig.frontSuspensionMount), grip = pt(rig.grip), layers = BikeShapes.layers(kind)
        drawWheel(at: rearAxle, r: radius, rotation: rotationRear, kind: kind, front: false)
        drawWheel(at: frontAxle, r: radius, rotation: rotationFront, kind: kind, front: true)
        drawFork(top: fork, axle: frontAxle, far: true, kind: kind)
        if kind != .bmx {
            drawSwingarm(pivot: pivot, axle: rearAxle, kind: kind, far: true)
            // Faired bikes hide the monoshock behind the inner fender and the exhaust, as on the real thing; the Trial
            // hides it behind its airbox side panel and the big silencer.
            if kind != .sport && kind != .hyperbike && kind != .trials { drawShock(top: pt(rig.rearSuspensionMount), bottom: NSPoint(x: rearAxle.x + (pivot.x - rearAxle.x) * 0.48, y: rearAxle.y + (pivot.y - rearAxle.y) * 0.48), kind: kind) }
        }
        // A scooter's swingarm is its engine and CVT case, tucked under the body panels: drawn before them, not over.
        if kind == .scooter { drawSwingarm(pivot: pivot, axle: rearAxle, kind: kind, far: false) }
        drawLayers(layers, z: 0)
        if kind.finalDrive != .none { drawFinalDrive(kind: kind, rear: rearAxle, pivot: pivot, radius: radius, rotation: rotationRear, u: u) }
        if kind != .bmx && kind != .scooter { drawSwingarm(pivot: pivot, axle: rearAxle, kind: kind, far: false) }
        drawLayers(layers, z: 1)
        if kind == .trials { drawTrialFender(axle: frontAxle, radius: radius, forkTop: fork) }
        drawFork(top: fork, axle: frontAxle, far: false, kind: kind)
        if kind == .scooter { drawScooterFender(axle: frontAxle, radius: radius) }
        drawLayers(layers, z: 2)
        drawBrakes(front: frontAxle, rear: rearAxle, radius: radius, kind: kind, forkTop: fork, grip: grip, pivot: pivot)
        drawBars(forkTop: fork, axle: frontAxle, grip: grip, kind: kind)
        drawLayers(layers, z: 3)
        if kind != .scooter { drawPeg(at: pt(rig.footPeg)) }   // scooter feet rest on the floorboard
        if kind == .bmx {
            drawCranks(rig: rig, u: u, rear: rearAxle, phase: pedalPhase)
            // Stunt pegs on both axles, seen end-on: knurled steel tubes, the BMX's signature.
            for axle in [rearAxle, frontAxle] {
                cel(disc(axle, 4.6), NSColor(hex: 0xC7CED1), outline: 0.8, depth: 0.6)
                stroke(NSBezierPath(ovalIn: NSRect(x: axle.x - 3.4, y: axle.y - 3.4, width: 6.8, height: 6.8)), 0.5, NSColor(hex: 0x6C7A82))
                circle(axle.x, axle.y, 1.5, NSColor(hex: 0x20292F))
            }
        }
    }

    /// Trial front mudguard, as on a GasGas TXT or Montesa 4RT: a long, thin white blade bolted to the fork sliders,
    /// close over the tyre and reaching far back behind the fork, so it rises and falls with the wheel (a mudguard fixed
    /// to the body hung in the air through the 24 cm of fork travel). Drawn between the fork legs.
    private func drawTrialFender(axle: NSPoint, radius r: Double, forkTop: NSPoint) {
        func p(_ rr: Double, _ deg: Double) -> NSPoint { let a = deg * .pi / 180; return NSPoint(x: axle.x + cos(a) * rr, y: axle.y - sin(a) * rr) }
        let a0 = 50.0, a1 = 162.0, n = 18, base = r + 3.0
        var outer: [NSPoint] = [], inner: [NSPoint] = []
        for i in 0...n {
            let t = Double(i) / Double(n), a = a0 + (a1 - a0) * t
            let thick = 2.6 * min(1, 0.45 + 1.6 * min(t, 1 - t) + (t < 0.5 ? 0.35 : 0))   // thin tail behind, fuller lip in front
            outer.append(p(base + thick, a)); inner.append(p(base, a))
        }
        // the front lip runs on tangentially past the tyre, like the real part
        let lipDir = (a0 - 90) * .pi / 180
        let lipO = NSPoint(x: outer[0].x + cos(lipDir) * 8, y: outer[0].y - sin(lipDir) * 8)
        let lipI = NSPoint(x: inner[0].x + cos(lipDir) * 7.2, y: inner[0].y - sin(lipDir) * 7.2)
        let pts = [lipO] + outer + inner.reversed() + [lipI]
        cel(smoothPath(pts, corners: [0, n + 1, n + 2, pts.count - 1]), NSColor(hex: 0xF2F2EE), outline: 0.9, depth: 0.7)
        let stripe = NSBezierPath()
        for i in 0...12 { let q = p(base + 1.5, a0 + 8 + (a1 - a0 - 40) * Double(i) / 12); if i == 0 { stripe.move(to: q) } else { stripe.line(to: q) } }
        stroke(stripe, 0.9, NSColor(hex: 0xD6342A))
        // Mount: the fork brace on top of the sliders, under the mudguard.
        let dx = forkTop.x - axle.x, dy = forkTop.y - axle.y, l = max(1, hypot(dx, dy))
        let onLeg = NSPoint(x: axle.x + dx / l * (r * 0.66), y: axle.y + dy / l * (r * 0.66))
        let top = NSPoint(x: axle.x + dx / l * (base + 0.3), y: axle.y + dy / l * (base + 0.3))
        celCapsule(onLeg, top, 1.6, 2.0, NSColor(hex: 0x39454D), outline: 0.7)
    }

    /// Scooter front mudguard as on a Vespa: deep, in the body colour, wrapping the top of the small front wheel and
    /// carried by the front suspension so it moves with the wheel; its back tucks under the leg shield.
    private func drawScooterFender(axle: NSPoint, radius r: Double) {
        func p(_ rr: Double, _ deg: Double) -> NSPoint { let a = deg * .pi / 180; return NSPoint(x: axle.x + cos(a) * rr, y: axle.y - sin(a) * rr) }
        let a0 = 14.0, a1 = 132.0, n = 16
        var pts: [NSPoint] = []
        for i in 0...n { let t = Double(i) / Double(n); pts.append(p(r + 3.2 + 4.2 * sin(min(1, t * 1.6) * .pi / 2) * (1 - 0.35 * t), a0 + (a1 - a0) * t)) }
        for i in 0...n { let t = Double(i) / Double(n); pts.append(p(r + 1.6, a1 - (a1 - a0) * t)) }
        cel(smoothPath(pts, corners: [0, n, n + 1, 2 * n + 1]), body, outline: 0.9, depth: 0.8)
        let rim = NSBezierPath()
        for i in 0...n { let q = p(r + 4.6, a0 + 6 + (a1 - a0 - 8) * Double(i) / Double(n)); if i == 0 { rim.move(to: q) } else { rim.line(to: q) } }
        stroke(rim, 1.0, NSColor(hex: 0xE4E9EA))
    }

    /// Chain (or toothed belt) from the countershaft sprocket just ahead of the swingarm pivot to the rear sprocket.
    /// Drawn before the near swingarm, so the arm covers the middle of both runs as on a real bike; the links and
    /// the sprocket follow the wheel's rotation.
    private func drawFinalDrive(kind: BikeKind, rear: NSPoint, pivot: NSPoint, radius r: Double, rotation: Double, u: Double) {
        let belt = kind.finalDrive == .belt
        let front = NSPoint(x: pivot.x + 0.075 * u, y: pivot.y + 0.01 * u)
        let R1 = r * (belt ? 0.46 : 0.40), R2 = r * (belt ? 0.17 : 0.13)
        let dx = front.x - rear.x, dy = front.y - rear.y, d = max(1, hypot(dx, dy)), th = atan2(dy, dx), al = acos(max(-1, min(1, (R1 - R2) / d)))
        func tp(_ c: NSPoint, _ rr: Double, _ a: Double) -> NSPoint { NSPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr) }
        // Loop: top run, round the front sprocket, bottom run, round the rear one.
        let loop = NSBezierPath()
        loop.move(to: tp(rear, R1, th - al)); loop.line(to: tp(front, R2, th - al))
        loop.appendArc(withCenter: front, radius: R2, startAngle: CGFloat((th - al) * 180 / .pi), endAngle: CGFloat((th + al) * 180 / .pi), clockwise: false)
        loop.line(to: tp(rear, R1, th + al))
        loop.appendArc(withCenter: rear, radius: R1, startAngle: CGFloat((th + al) * 180 / .pi), endAngle: CGFloat((th - al + 2 * .pi) * 180 / .pi), clockwise: false)
        loop.close()
        stroke(loop, belt ? 3.4 : 2.9, inkColor)
        stroke(loop, belt ? 2.2 : 1.8, NSColor(hex: belt ? 0x2E363C : 0x55616A))
        // Links (or belt teeth) as a dash pattern that travels with the wheel.
        let pitch = belt ? 1.6 : 1.5
        let dash: [CGFloat] = [CGFloat(pitch * 0.55), CGFloat(pitch * 0.45)]
        loop.setLineDash(dash, count: 2, phase: CGFloat((-rotation * R1).truncatingRemainder(dividingBy: pitch * 1000)))
        loop.lineWidth = belt ? 0.7 : 0.9; loop.lineCapStyle = .butt
        NSColor(hex: belt ? 0x4A555C : 0xA9B4B9).setStroke(); loop.stroke()
        // Rear sprocket (pulley) with teeth and lightening holes, turning with the wheel.
        let teeth = belt ? 0 : 38
        if teeth > 0 {
            let sp = NSBezierPath()
            for i in 0..<(teeth * 2) {
                let a = Double(i) * .pi / Double(teeth) + rotation, rr = i % 2 == 0 ? R1 + 1.1 : R1 - 0.3
                let p = tp(rear, rr, a); if i == 0 { sp.move(to: p) } else { sp.line(to: p) }
            }
            sp.close(); cel(sp, NSColor(hex: kind == .sport || kind == .hyperbike ? 0xC8A24A : 0xB9C3C7), outline: 0.6, depth: 0.6)
        } else {
            cel(disc(rear, R1 + 0.6), NSColor(hex: 0x8C98A0), outline: 0.7, depth: 0.6)
            cel(annulus(rear, R1 + 0.6, R1 - 1.4), NSColor(hex: 0x39454D), outline: 0, shine: false)
        }
        for i in 0..<5 {
            let a = Double(i) * 2 * .pi / 5 + rotation
            cel(disc(tp(rear, R1 * 0.58, a), R1 * 0.17), NSColor(hex: 0x1F2A31), outline: 0.5, depth: 0.2, shine: false)
        }
        cel(disc(rear, R1 * 0.3), NSColor(hex: 0x9AA6AB), outline: 0.6, depth: 0.4)
        // Countershaft sprocket under its cover.
        let cover = smoothPath([NSPoint(x: front.x - R2 - 2.6, y: front.y - 1), NSPoint(x: front.x - 1, y: front.y - R2 - 3.4), NSPoint(x: front.x + R2 + 4.2, y: front.y - R2 - 1.4), NSPoint(x: front.x + R2 + 3.4, y: front.y + R2 + 2), NSPoint(x: front.x - 1, y: front.y + R2 + 2.6)])
        cel(cover, NSColor(hex: 0x39454D), outline: 0.8, depth: 0.7)
        cel(disc(front, 1.3), NSColor(hex: 0x9AA6AB), outline: 0.5, depth: 0.3)
    }

    /// BMX drivetrain: chainring, chain to the rear cog, cranks and platform pedals that follow the rider's feet.
    private func drawCranks(rig: VehicleRig, u: Double, rear: NSPoint, phase: Double) {
        let crank = NSPoint(x: rig.crank.x * u, y: -rig.crank.y * u)
        let top = NSBezierPath(); top.move(to: NSPoint(x: crank.x, y: crank.y - 8.8)); top.line(to: NSPoint(x: rear.x, y: rear.y - 3.8))
        let bot = NSBezierPath(); bot.move(to: NSPoint(x: crank.x, y: crank.y + 8.8)); bot.line(to: NSPoint(x: rear.x, y: rear.y + 3.8))
        stroke(top, 1.6, inkColor); stroke(top, 0.9, NSColor(hex: 0x8C98A0)); stroke(bot, 1.6, inkColor); stroke(bot, 0.9, NSColor(hex: 0x8C98A0))
        // Rear cog and chainring as toothed sprockets; the chainring has the round cut-outs of a BMX "sprocket".
        func sprocket(_ c: NSPoint, _ r: Double, _ teeth: Int, _ col: NSColor) {
            let sp = NSBezierPath()
            for i in 0..<(teeth * 2) {
                let a = Double(i) * .pi / Double(teeth), rr = i % 2 == 0 ? r + 0.8 : r - 0.2
                let p = NSPoint(x: c.x + cos(a) * rr, y: c.y + sin(a) * rr); if i == 0 { sp.move(to: p) } else { sp.line(to: p) }
            }
            sp.close(); cel(sp, col, outline: 0.6, depth: 0.6)
        }
        sprocket(rear, 3.6, 9, NSColor(hex: 0x8C98A0))
        sprocket(crank, 8.6, 28, NSColor(hex: 0xB9C3C7))
        for i in 0..<4 {
            let a = Double(i) * .pi / 2 + .pi / 4
            cel(disc(NSPoint(x: crank.x + cos(a) * 5.2, y: crank.y + sin(a) * 5.2), 1.9), NSColor(hex: 0x1F2A31), outline: 0.5, depth: 0.2, shine: false)
        }
        let length = RiderRig.pedalRadius * u
        for side in [-1.0, 1.0] {
            let p = NSPoint(x: crank.x + cos(phase) * length * side, y: crank.y - sin(phase) * length * side)
            celCapsule(crank, p, 1.7, 1.5, NSColor(hex: side < 0 ? 0x56646D : 0xC7CED1), outline: 0.7)
            cel(NSBezierPath(roundedRect: NSRect(x: p.x - 5.5, y: p.y - 1.6, width: 11, height: 3.2), xRadius: 1, yRadius: 1), NSColor(hex: 0x39454D), outline: 0.7, depth: 0.5)
        }
        cel(disc(crank, 2.4), NSColor(hex: 0xD6DCDE), outline: 0.6, depth: 0.4)
    }
}
