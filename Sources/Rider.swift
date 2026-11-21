import Cocoa

/// The rider, drawn from the solver's exact anchors (hip, knee, foot, shoulder, elbow, hand, head).
/// Bones are never scaled to reach; only the clothing, boots, gloves and helmet are designed here.
extension RideRenderer {
    private func rp(_ v: RideVector, _ u: Double) -> NSPoint { NSPoint(x: v.x * u, y: -v.y * u) }

    /// A limb with a gentle muscle bulge, drawn as one smooth outline.
    private func limb(_ a: NSPoint, _ b: NSPoint, _ ra: Double, _ rb: Double, bulge: Double = 0, at t: Double = 0.35, _ c: NSColor, outline: Double = 0.9) {
        let dx = b.x - a.x, dy = b.y - a.y, l = max(0.001, hypot(dx, dy)), ux = dx / l, uy = dy / l, nx = -uy, ny = ux
        let m = NSPoint(x: a.x + dx * t, y: a.y + dy * t), rm = ra + (rb - ra) * t + bulge
        let pts = [NSPoint(x: a.x + nx * ra, y: a.y + ny * ra), NSPoint(x: m.x + nx * rm, y: m.y + ny * rm), NSPoint(x: b.x + nx * rb, y: b.y + ny * rb),
                   NSPoint(x: b.x + ux * rb, y: b.y + uy * rb),
                   NSPoint(x: b.x - nx * rb, y: b.y - ny * rb), NSPoint(x: m.x - nx * rm, y: m.y - ny * rm), NSPoint(x: a.x - nx * ra, y: a.y - ny * ra),
                   NSPoint(x: a.x - ux * ra, y: a.y - uy * ra)]
        cel(smoothPath(pts), c, outline: outline)
    }

    /// One continuous outline through several joints (hip-knee-ankle, shoulder-elbow-hand): no joint discs, so limbs read as clothing, not as a jointed doll.
    private func chain(_ pts: [NSPoint], _ radii: [Double], _ c: NSColor, outline: Double = 0.9) {
        let n = pts.count
        func tangent(_ i: Int) -> NSPoint {
            let a = pts[max(0, i - 1)], b = pts[min(n - 1, i + 1)], dx = b.x - a.x, dy = b.y - a.y, l = max(0.001, hypot(dx, dy))
            return NSPoint(x: dx / l, y: dy / l)
        }
        var left: [NSPoint] = [], right: [NSPoint] = []
        for i in 0..<n { let t = tangent(i), nx = -t.y, ny = t.x; left.append(NSPoint(x: pts[i].x + nx * radii[i], y: pts[i].y + ny * radii[i])); right.append(NSPoint(x: pts[i].x - nx * radii[i], y: pts[i].y - ny * radii[i])) }
        let t1 = tangent(n - 1), t0 = tangent(0)
        var outline_: [NSPoint] = left
        outline_.append(NSPoint(x: pts[n - 1].x + t1.x * radii[n - 1], y: pts[n - 1].y + t1.y * radii[n - 1]))
        outline_.append(contentsOf: right.reversed())
        outline_.append(NSPoint(x: pts[0].x - t0.x * radii[0], y: pts[0].y - t0.y * radii[0]))
        cel(smoothPath(outline_), c, outline: outline)
    }
    private func mid(_ a: NSPoint, _ b: NSPoint, _ t: Double, bulge: Double = 0) -> NSPoint {
        let dx = b.x - a.x, dy = b.y - a.y, l = max(0.001, hypot(dx, dy))
        return NSPoint(x: a.x + dx * t - dy / l * bulge, y: a.y + dy * t + dx / l * bulge)
    }

    private func drawBoot(foot: NSPoint, ankle: NSPoint, shinDir: NSPoint, u: Double, style: BikeKind, far: Bool) {
        func P(_ x: Double, _ y: Double) -> NSPoint { NSPoint(x: foot.x + x * u, y: foot.y + y * u) }
        let dim = far ? 0.3 : 0.0
        switch style {
        case .motocross:
            // Tall boot: shin plate with buckles, ribbed toe box.
            let boot = smoothPath([P(-0.075, -0.16), P(-0.07, 0.02), P(-0.06, 0.05), P(0.06, 0.05), P(0.125, 0.03), P(0.12, -0.01), P(0.05, -0.04), P(0.03, -0.09), P(0.035, -0.17)], corners: [0, 3, 8])
            cel(boot, darken(NSColor(hex: 0xE4E6E0), dim), outline: 0.9)
            for k in [-0.085, -0.045] { let l = NSBezierPath(); l.move(to: P(-0.07, k)); l.line(to: P(0.035, k + 0.004)); stroke(l, u * 0.011, darken(NSColor(hex: 0x39454D), dim)) }
            cel(NSBezierPath(rect: NSRect(x: foot.x - 0.075 * u, y: foot.y + 0.033 * u, width: 0.2 * u, height: 0.018 * u)), NSColor(hex: 0x2A333A), outline: 0.5, depth: 0.3)
        case .sport:
            let boot = smoothPath([P(-0.07, -0.13), P(-0.07, 0.02), P(-0.06, 0.048), P(0.06, 0.048), P(0.12, 0.028), P(0.115, -0.012), P(0.05, -0.035), P(0.03, -0.075), P(0.035, -0.135)], corners: [0, 3, 8])
            cel(boot, darken(NSColor(hex: 0x20282F), dim), outline: 0.9)
            let slider = NSBezierPath(roundedRect: NSRect(x: foot.x + 0.04 * u, y: foot.y - 0.025 * u, width: 0.07 * u, height: 0.04 * u), xRadius: 0.012 * u, yRadius: 0.012 * u)
            cel(slider, darken(NSColor(hex: 0xC9CFCF), dim), outline: 0.5, depth: 0.3)
        case .bmx:
            let sh = smoothPath([P(-0.075, -0.09), P(-0.07, 0.02), P(-0.06, 0.045), P(0.06, 0.045), P(0.125, 0.025), P(0.115, -0.015), P(0.05, -0.04), P(0.015, -0.065), P(0.0, -0.1)], corners: [0, 3])
            cel(sh, darken(NSColor(hex: 0x2E353B), dim), outline: 0.9)
            for k in 0..<3 { let l = NSBezierPath(); l.move(to: P(0.025 + Double(k) * 0.025, -0.04 + Double(k) * 0.006)); l.line(to: P(0.04 + Double(k) * 0.025, -0.02 + Double(k) * 0.006)); stroke(l, u * 0.008, NSColor.white.withAlphaComponent(0.8)) }
            cel(NSBezierPath(rect: NSRect(x: foot.x - 0.07 * u, y: foot.y + 0.036 * u, width: 0.2 * u, height: 0.016 * u)), NSColor(hex: 0xE8E4D8), outline: 0.5, depth: 0.3)
        default:
            // Urban sneaker.
            let sh = smoothPath([P(-0.078, -0.1), P(-0.072, 0.02), P(-0.062, 0.045), P(0.06, 0.045), P(0.125, 0.025), P(0.118, -0.012), P(0.055, -0.038), P(0.018, -0.068), P(0.0, -0.105)], corners: [0, 3])
            cel(sh, darken(NSColor(hex: 0x7A5C40), dim), outline: 0.9)
            for k in 0..<3 { let l = NSBezierPath(); l.move(to: P(0.02 + Double(k) * 0.025, -0.05 + Double(k) * 0.005)); l.line(to: P(0.038 + Double(k) * 0.025, -0.028 + Double(k) * 0.005)); stroke(l, u * 0.008, NSColor.white.withAlphaComponent(0.85)) }
            cel(NSBezierPath(rect: NSRect(x: foot.x - 0.068 * u, y: foot.y + 0.034 * u, width: 0.195 * u, height: 0.018 * u)), darken(NSColor(hex: 0xE8E4D8), dim), outline: 0.5, depth: 0.3)
        }
    }

    private func drawLeg(hip: NSPoint, knee: NSPoint, foot: NSPoint, u: Double, style: BikeKind, far: Bool, pants: NSColor) {
        let c = far ? darken(pants, 0.30) : pants
        // The boot is designed standing (shin straight up). When the shin swings far from that (superman, legs
        // stretched behind), boot and ankle turn with it instead of staying upright like a box at the leg's end.
        var dev = atan2(knee.y - foot.y, knee.x - foot.x) + Double.pi / 2
        dev = atan2(sin(dev), cos(dev))
        let s = min(1, max(0, (abs(dev) - 0.55) / 0.5)), turn = dev * s * s * (3 - 2 * s)
        let ca = cos(turn), sa = sin(turn)
        let ankle = NSPoint(x: foot.x + (-0.012 * ca + 0.085 * sa) * u, y: foot.y + (-0.012 * sa - 0.085 * ca) * u)
        let sx = knee.x - ankle.x, sy = knee.y - ankle.y, sl = max(0.001, hypot(sx, sy))
        NSGraphicsContext.current?.saveGraphicsState()
        if turn != 0 {
            let t = NSAffineTransform(); t.translateX(by: foot.x, yBy: foot.y); t.rotate(byRadians: turn); t.translateX(by: -foot.x, yBy: -foot.y); t.concat()
        }
        drawBoot(foot: foot, ankle: ankle, shinDir: NSPoint(x: sx / sl, y: sy / sl), u: u, style: style, far: far)
        NSGraphicsContext.current?.restoreGraphicsState()
        let thighMid = mid(hip, knee, 0.5, bulge: 0.012 * u), shinMid = mid(knee, ankle, 0.35, bulge: 0.012 * u)
        chain([hip, thighMid, knee, shinMid, ankle], [0.088 * u, 0.074 * u, 0.052 * u, 0.046 * u, 0.034 * u], c)
        if !far {
            switch style {
            case .motocross, .sport, .bmx:
                // Knee guard: a cap over the front of the knee, turned along the hip-ankle line so it hugs the leg
                // instead of standing off it as a separate block.
                let chord = NSPoint(x: ankle.x - hip.x, y: ankle.y - hip.y), cl = max(0.001, hypot(chord.x, chord.y))
                let nrm = NSPoint(x: -chord.y / cl, y: chord.x / cl)
                let out = (knee.x - (hip.x + ankle.x) / 2) * nrm.x + (knee.y - (hip.y + ankle.y) / 2) * nrm.y >= 0 ? 1.0 : -1.0
                NSGraphicsContext.current?.saveGraphicsState()
                let kt = NSAffineTransform(); kt.translateX(by: knee.x + nrm.x * out * 0.022 * u, yBy: knee.y + nrm.y * out * 0.022 * u); kt.rotate(byRadians: atan2(chord.y, chord.x)); kt.scale(by: 1); kt.concat()
                let along = 0.1 * u, across = 0.07 * u, flip = out
                let cap = smoothPath([NSPoint(x: -along * 0.5, y: -across * 0.5 * flip), NSPoint(x: along * 0.1, y: -across * 0.62 * flip), NSPoint(x: along * 0.5, y: -across * 0.3 * flip),
                                      NSPoint(x: along * 0.5, y: across * 0.3 * flip), NSPoint(x: along * 0.1, y: across * 0.62 * flip), NSPoint(x: -along * 0.5, y: across * 0.5 * flip)], corners: [0, 5])
                cel(cap, style == .motocross ? NSColor(hex: 0xE4E6E0) : style == .sport ? NSColor(hex: 0x39424A) : NSColor(hex: 0x39424A), outline: 0.8, depth: 0.7)
                let ridge = NSBezierPath(); ridge.move(to: NSPoint(x: -along * 0.35, y: 0)); ridge.line(to: NSPoint(x: along * 0.38, y: 0)); stroke(ridge, u * 0.006, style == .motocross ? NSColor(hex: 0x39454D) : NSColor(hex: 0x1D2429))
                if style == .sport { cel(NSBezierPath(roundedRect: NSRect(x: along * 0.12, y: out > 0 ? across * 0.1 : -across * 0.62, width: along * 0.3, height: across * 0.52), xRadius: 0.01 * u, yRadius: 0.01 * u), NSColor(hex: 0xC9CFCF), outline: 0.5, depth: 0.3) }
                NSGraphicsContext.current?.restoreGraphicsState()
            default:
                // Jeans: fold creases over the knee and an outer seam.
                for k in [-0.026, 0.0, 0.026] { let l = NSBezierPath(); l.move(to: NSPoint(x: knee.x - 0.045 * u, y: knee.y + k * u)); l.line(to: NSPoint(x: knee.x - 0.012 * u, y: knee.y + (k + 0.01) * u)); stroke(l, u * 0.006, NSColor.black.withAlphaComponent(0.25)) }
                let seam = NSBezierPath(); seam.move(to: NSPoint(x: hip.x, y: hip.y - 0.07 * u)); seam.line(to: NSPoint(x: knee.x, y: knee.y - 0.045 * u)); stroke(seam, u * 0.005, lighten(c, 0.3).withAlphaComponent(0.7))
            }
        }
    }

    private enum HelmetShape { case fullFace, motocross, jet, open }

    /// Helmet that fits the vehicle: peak and goggles off-road, an open jet shell on the cruiser and the scooter.
    private func helmetShape(kind: BikeKind, passenger: Bool) -> HelmetShape {
        if passenger { return .jet }
        switch kind {
        case .bmx: return .open
        case .motocross, .trials, .scrambler: return .motocross
        case .cruiser, .scooter: return .jet
        default: return .fullFace
        }
    }

    private func drawHelmetDecals(_ P: (Double, Double) -> NSPoint, u: Double) {
        switch helmetStyle {
        case .stripe:
            let s = NSBezierPath(); s.move(to: P(-0.12, -0.05)); s.curve(to: P(0.1, -0.1), controlPoint1: P(-0.05, -0.14), controlPoint2: P(0.04, -0.13)); stroke(s, u * 0.026, NSColor(hex: 0x2164A7))
        case .flames:
            for k in 0..<3 { let f = smoothPath([P(-0.12, 0.055 - Double(k) * 0.03), P(-0.05, 0.035 - Double(k) * 0.03), P(0.015, 0.045 - Double(k) * 0.032), P(-0.04, 0.062 - Double(k) * 0.03)], corners: [2]); cel(f, NSColor(hex: k == 1 ? 0xFFC23A : 0xFF6B1F), outline: 0.4, depth: 0.2) }
        default: break
        }
    }

    private func drawHelmet(head h: NSPoint, u: Double, style: BikeKind, shape: HelmetShape = .fullFace) {
        func P(_ x: Double, _ y: Double) -> NSPoint { NSPoint(x: h.x + x * u, y: h.y + y * u) }
        let gold = helmetStyle == .gold
        switch shape {
        case .motocross:
            // Off-road: long chin bar, open eye port with goggles on a strap, and a peak over them.
            let shell = smoothPath([P(-0.128, 0.01), P(-0.108, -0.085), P(-0.015, -0.135), P(0.085, -0.108), P(0.128, -0.05), P(0.132, 0.004), P(0.158, 0.04), P(0.166, 0.088), P(0.14, 0.122), P(0.06, 0.13), P(-0.035, 0.115), P(-0.105, 0.07)], corners: [7])
            cel(shell, helmet, outline: 1.0)
            NSGraphicsContext.current?.saveGraphicsState(); shell.addClip()
            drawHelmetDecals(P, u: u)
            let strap = NSBezierPath(); strap.move(to: P(0.05, -0.03)); strap.line(to: P(-0.14, -0.012)); stroke(strap, u * 0.034, NSColor(hex: 0x23292F), cap: .butt)
            NSGraphicsContext.current?.restoreGraphicsState()
            cel(smoothPath([P(0.026, -0.072), P(0.13, -0.07), P(0.146, -0.02), P(0.128, 0.026), P(0.04, 0.024), P(0.018, -0.02)]), NSColor(hex: 0x141B20), outline: 0.8, depth: 0.2, shine: false)
            let frame = NSBezierPath(roundedRect: NSRect(x: h.x + 0.03 * u, y: h.y - 0.064 * u, width: 0.118 * u, height: 0.07 * u), xRadius: 0.024 * u, yRadius: 0.024 * u)
            cel(frame, NSColor(hex: 0x2A3138), outline: 0.9, depth: 0.4)
            let lens = NSBezierPath(roundedRect: NSRect(x: h.x + 0.05 * u, y: h.y - 0.052 * u, width: 0.088 * u, height: 0.046 * u), xRadius: 0.016 * u, yRadius: 0.016 * u)
            cel(lens, gold ? NSColor(hex: 0xE0B341) : NSColor(hex: 0xE27A30), outline: 0.5, depth: 0.5)
            let glint = NSBezierPath(); glint.move(to: P(0.064, -0.04)); glint.line(to: P(0.112, -0.044)); stroke(glint, u * 0.008, NSColor.white.withAlphaComponent(0.7))
            // Chin bar: a dark mouthpiece with vent slots, and the seam where the bar meets the shell.
            cel(smoothPath([P(0.112, 0.05), P(0.152, 0.052), P(0.16, 0.092), P(0.13, 0.108), P(0.108, 0.09)], corners: [0, 1]), darken(helmet, 0.55), outline: 0.7, depth: 0.2, shine: false)
            for k in 0..<3 { let l = NSBezierPath(); l.move(to: P(0.128 + Double(k) * 0.011, 0.062)); l.line(to: P(0.132 + Double(k) * 0.011, 0.094)); stroke(l, u * 0.005, NSColor(hex: 0x0F1417)) }
            let seam = NSBezierPath(); seam.move(to: P(0.02, 0.1)); seam.curve(to: P(0.108, 0.108), controlPoint1: P(0.05, 0.116), controlPoint2: P(0.08, 0.116)); stroke(seam, u * 0.006, darken(helmet, 0.35))
            let peak = smoothPath([P(-0.03, -0.124), P(0.06, -0.126), P(0.15, -0.112), P(0.215, -0.094), P(0.21, -0.074), P(0.13, -0.078), P(0.05, -0.09), P(-0.02, -0.098)], corners: [3, 4])
            cel(peak, style == .motocross ? lighten(helmet, 0.1) : darken(helmet, 0.12), outline: 0.9, depth: 0.6)
            let edge = NSBezierPath(); edge.move(to: P(0.02, -0.1)); edge.line(to: P(0.2, -0.082)); stroke(edge, u * 0.012, NSColor(hex: 0x2164A7).withAlphaComponent(0.85))
            return
        case .jet, .open:
            // Open face: skin under the shell. The jet shell reaches down over the ear with a snap peak and
            // sunglasses; the BMX one is a half shell.
            let face = smoothPath([P(-0.05, -0.07), P(0.04, -0.085), P(0.098, -0.05), P(0.106, -0.008), P(0.12, 0.022), P(0.098, 0.036), P(0.104, 0.066), P(0.075, 0.1), P(0.02, 0.112), P(-0.05, 0.09), P(-0.07, 0.0)], corners: [4])
            cel(face, skin, outline: 0.9)
            if shape == .open {
                let eye = NSBezierPath(ovalIn: NSRect(x: h.x + 0.05 * u, y: h.y - 0.026 * u, width: 0.018 * u, height: 0.022 * u)); NSColor(hex: 0x141B20).setFill(); eye.fill()
                let shell = smoothPath([P(-0.125, 0.015), P(-0.11, -0.07), P(-0.03, -0.13), P(0.06, -0.118), P(0.112, -0.062), P(0.1, -0.052), P(0.02, -0.07), P(-0.07, -0.04), P(-0.1, 0.05)], corners: [4, 5])
                cel(shell, helmet, outline: 1.0)
                return
            }
            let glasses = smoothPath([P(0.036, -0.044), P(0.112, -0.046), P(0.116, -0.02), P(0.094, -0.008), P(0.05, -0.01)])
            cel(glasses, gold ? NSColor(hex: 0xE0B341) : NSColor(hex: 0x1D2B3A), outline: 0.7, depth: 0.4)
            let strap = NSBezierPath(); strap.move(to: P(-0.012, 0.03)); strap.curve(to: P(0.05, 0.106), controlPoint1: P(0.0, 0.08), controlPoint2: P(0.03, 0.1)); stroke(strap, u * 0.01, NSColor(hex: 0x2B2F33))
            let shell = smoothPath([P(-0.132, 0.07), P(-0.134, -0.03), P(-0.09, -0.112), P(0.0, -0.142), P(0.085, -0.122), P(0.124, -0.076), P(0.1, -0.064), P(0.03, -0.066), P(-0.012, -0.032), P(-0.006, 0.05), P(-0.04, 0.094), P(-0.11, 0.098)], corners: [5, 6, 9])
            cel(shell, helmet, outline: 1.0)
            NSGraphicsContext.current?.saveGraphicsState(); shell.addClip(); drawHelmetDecals(P, u: u); NSGraphicsContext.current?.restoreGraphicsState()
            let peak = smoothPath([P(0.05, -0.098), P(0.124, -0.082), P(0.162, -0.07), P(0.158, -0.058), P(0.1, -0.062), P(0.05, -0.07)], corners: [2, 3])
            cel(peak, darken(helmet, 0.35), outline: 0.8, depth: 0.4)
            let snap = NSBezierPath(ovalIn: NSRect(x: h.x - 0.03 * u, y: h.y - 0.002 * u, width: 0.02 * u, height: 0.02 * u)); cel(snap, NSColor(hex: 0xC9CFCF), outline: 0.5, depth: 0.2)
            return
        case .fullFace: break
        }
        let shell = smoothPath([P(-0.128, 0.01), P(-0.108, -0.085), P(-0.015, -0.135), P(0.085, -0.105), P(0.13, -0.03), P(0.133, 0.035), P(0.118, 0.097), P(0.066, 0.128), P(-0.035, 0.115), P(-0.105, 0.07)])
        cel(shell, helmet, outline: 1.0)
        drawHelmetDecals(P, u: u)
        // Visor: a dark glossy port with a bright reflection and a chin vent.
        let visor = smoothPath([P(0.018, -0.062), P(0.108, -0.066), P(0.136, -0.018), P(0.128, 0.042), P(0.07, 0.046), P(0.02, 0.012)], corners: [0])
        cel(visor, helmetStyle == .gold ? NSColor(hex: 0xE0B341) : NSColor(hex: 0x1D2B3A), outline: 0.9, depth: 0.5)
        let glint = NSBezierPath(); glint.move(to: P(0.045, -0.04)); glint.line(to: P(0.105, -0.045)); stroke(glint, u * 0.008, NSColor.white.withAlphaComponent(0.75))
        let chin = NSBezierPath(roundedRect: NSRect(x: h.x + 0.095 * u, y: h.y + 0.07 * u, width: 0.034 * u, height: 0.03 * u), xRadius: 0.008 * u, yRadius: 0.008 * u)
        cel(chin, darken(helmet, 0.4), outline: 0.6, depth: 0.2)
        for k in 0..<3 { let l = NSBezierPath(); l.move(to: P(0.1, 0.076 + Double(k) * 0.009)); l.line(to: P(0.126, 0.076 + Double(k) * 0.009)); stroke(l, u * 0.004, inkColor) }
        // Rear spoiler lip.
        let lip = NSBezierPath(); lip.move(to: P(-0.128, 0.02)); lip.line(to: P(-0.15, 0.03)); stroke(lip, u * 0.012, darken(helmet, 0.25))
    }

    private func drawGlove(hand: NSPoint, forearm: NSPoint, u: Double, style: BikeKind, sleeve: NSColor, far: Bool = false) {
        var leather: NSColor
        switch style { case .sport: leather = NSColor(hex: 0x20282F); case .motocross: leather = NSColor(hex: 0xE4E6E0); case .bmx: leather = NSColor(hex: 0x2A323A); default: leather = NSColor(hex: 0x7A5C40) }
        if far { leather = darken(leather, 0.30) }
        // Cuff, then a fist closed round the grip with a thumb and finger line.
        // The cuff wraps the wrist along the forearm (a raised or stretched arm keeps it attached), overlapping the sleeve end.
        NSGraphicsContext.current?.saveGraphicsState()
        let fa = atan2(hand.y - forearm.y, hand.x - forearm.x), at = NSAffineTransform()
        at.translateX(by: hand.x, yBy: hand.y); at.rotate(byRadians: fa); at.concat()
        let cuff = NSBezierPath(roundedRect: NSRect(x: -0.1 * u, y: -0.04 * u, width: 0.085 * u, height: 0.08 * u), xRadius: 0.016 * u, yRadius: 0.016 * u)
        cel(cuff, darken(leather, 0.1), outline: 0.8, depth: 0.5)
        let strap = NSBezierPath(); strap.move(to: NSPoint(x: -0.05 * u, y: -0.038 * u)); strap.line(to: NSPoint(x: -0.05 * u, y: 0.038 * u)); stroke(strap, u * 0.006, darken(leather, 0.45))
        NSGraphicsContext.current?.restoreGraphicsState()
        let fist = smoothPath([NSPoint(x: hand.x - 0.04 * u, y: hand.y - 0.045 * u), NSPoint(x: hand.x + 0.03 * u, y: hand.y - 0.05 * u), NSPoint(x: hand.x + 0.062 * u, y: hand.y - 0.01 * u), NSPoint(x: hand.x + 0.056 * u, y: hand.y + 0.034 * u), NSPoint(x: hand.x + 0.01 * u, y: hand.y + 0.048 * u), NSPoint(x: hand.x - 0.04 * u, y: hand.y + 0.03 * u)])
        cel(fist, leather, outline: 0.9, depth: 0.7)
        for k in 0..<3 { let l = NSBezierPath(); l.move(to: NSPoint(x: hand.x + 0.015 * u, y: hand.y - 0.03 * u + Double(k) * 0.024 * u)); l.line(to: NSPoint(x: hand.x + 0.056 * u, y: hand.y - 0.026 * u + Double(k) * 0.024 * u)); stroke(l, u * 0.005, darken(leather, 0.45)) }
        if style == .sport && !far { cel(NSBezierPath(roundedRect: NSRect(x: hand.x - 0.01 * u, y: hand.y - 0.05 * u, width: 0.055 * u, height: 0.026 * u), xRadius: 0.01 * u, yRadius: 0.01 * u), NSColor(hex: 0xC9CFCF), outline: 0.5, depth: 0.3) }
    }

    /// Arm: sleeve with a rounded shoulder cap, elbow and a glove closed on the grip.
    private func drawArm(shoulder: NSPoint, elbow: NSPoint, hand: NSPoint, u: Double, style: BikeKind, sleeve: NSColor, far: Bool) {
        let c = far ? darken(sleeve, 0.30) : sleeve
        let upperMid = mid(shoulder, elbow, 0.5, bulge: 0.006 * u), foreMid = mid(elbow, hand, 0.45, bulge: 0.008 * u)
        chain([shoulder, upperMid, elbow, foreMid, hand], [0.06 * u, 0.05 * u, 0.042 * u, 0.037 * u, 0.030 * u], c)
        drawGlove(hand: hand, forearm: elbow, u: u, style: style, sleeve: c, far: far)
    }

    /// `farLeg`: 0 draws the whole rider, 1 only the far-side leg (call before the bike so its bodywork covers it), 2 everything else.
    func drawRider(_ pose: RiderPose, units u: Double, kind: BikeKind, passenger: Bool = false, detached: Bool = false, farLeg: Int = 0) {
        let hip = rp(pose.hip, u), shoulder = rp(pose.shoulder, u), elbow = rp(pose.elbow, u), hand = rp(pose.hand, u)
        let knee = rp(pose.knee, u), foot = rp(pose.foot, u), farKnee = rp(pose.farKnee, u), farFoot = rp(pose.farFoot, u)
        let neck = rp(pose.neck, u), head = rp(pose.head, u)
        // Far-side limbs: the solver puts them almost exactly behind the near ones (a pure side view hides them).
        // Drawn as seen from a camera a little above and behind, shifted back and up, so the far thigh, knee and
        // arm show over the bodywork and behind the torso and the rider no longer reads as one-sided.
        // The roots (hip, shoulder) shift most; hands and feet only a little so they stay on the bar and the peg,
        // and the middle joint is re-solved so every bone keeps its length and bends the same way as the near one.
        func F(_ p: NSPoint, _ back: Double, _ up: Double) -> NSPoint { NSPoint(x: p.x - back * u, y: p.y - up * u) }
        func farJoint(_ root: NSPoint, _ end: NSPoint, nearRoot: NSPoint, nearJoint: NSPoint, nearEnd: NSPoint) -> NSPoint {
            let a = hypot(nearJoint.x - nearRoot.x, nearJoint.y - nearRoot.y), b = hypot(nearEnd.x - nearJoint.x, nearEnd.y - nearJoint.y)
            let dx = end.x - root.x, dy = end.y - root.y, d = min(max(hypot(dx, dy), abs(a - b) + 0.001), a + b - 0.0001)
            let side = (nearEnd.x - nearRoot.x) * (nearJoint.y - nearRoot.y) - (nearEnd.y - nearRoot.y) * (nearJoint.x - nearRoot.x) >= 0 ? 1.0 : -1.0
            let along = (a * a - b * b + d * d) / (2 * d), h = sqrt(max(0, a * a - along * along)), l = max(0.001, hypot(dx, dy))
            let ux = dx / l, uy = dy / l
            return NSPoint(x: root.x + ux * along - uy * h * side, y: root.y + uy * along + ux * h * side)
        }
        // Far hip forward, not back: shifted back it showed behind the seat like a grey cushion.
        let farHip = F(hip, -0.03, 0.05), farFootP = F(farFoot, kind == .bmx ? 0.0 : -0.035, kind == .bmx ? 0.012 : 0.0)   // on pegs the far boot hides behind the near one instead of showing its heel as a loose block
        let farKneeP = farJoint(farHip, farFootP, nearRoot: hip, nearJoint: farKnee, nearEnd: farFoot)
        // The far shoulder sits towards the chest, inside the torso outline: shifted up like the hip, its cap stuck
        // out above the back behind the helmet like a hood.
        let sdx = shoulder.x - hip.x, sdy = shoulder.y - hip.y, sl = max(0.001, hypot(sdx, sdy)), sx = sdx / sl, sy = sdy / sl
        let farShoulder = NSPoint(x: shoulder.x + (-0.01 * sx - 0.05 * sy) * u, y: shoulder.y + (-0.01 * sy + 0.05 * sx) * u)
        let farHand = F(hand, -0.02, 0.06)
        let farElbow = farJoint(farShoulder, farHand, nearRoot: shoulder, nearJoint: elbow, nearEnd: hand)
        let style: BikeKind = passenger ? .commuter : kind.outfitStyle
        let coat = passenger ? NSColor(hex: 0xC76254) : jacket
        let pants: NSColor
        switch style {
        case .motocross: pants = darken(coat, 0.5)
        case .sport: pants = NSColor(hex: 0x242C35)
        case .bmx: pants = NSColor(hex: 0x4A5156)
        default: pants = NSColor(hex: 0x3A5270)
        }
        if farLeg != 2 { drawLeg(hip: farHip, knee: farKneeP, foot: farFootP, u: u, style: style, far: true, pants: pants) }
        if farLeg == 1 { return }
        let sleeve = style == .bmx ? skin : coat
        drawArm(shoulder: farShoulder, elbow: farElbow, hand: farHand, u: u, style: style, sleeve: sleeve, far: true)

        // Torso: back, shoulder, chest and belly in one outline along the hip-shoulder axis.
        let dx = shoulder.x - hip.x, dy = shoulder.y - hip.y, l = max(0.001, hypot(dx, dy)), nx = -dy / l, ny = dx / l
        // Chest and back deeper than the bare skeleton suggests: jackets, armour and a back protector add real volume.
        let girth = style == .bmx ? 1.1 : 1.2
        func T(_ s: Double, _ n: Double) -> NSPoint { NSPoint(x: hip.x + dx * s + nx * n * u * girth, y: hip.y + dy * s + ny * n * u * girth) }
        let hunch = style == .sport || style == .motocross
        let torso = smoothPath([T(-0.04, -0.082), T(0.2, -0.086), T(0.46, -0.098), T(0.72, -0.118 - (hunch ? 0.012 : 0)), T(0.93, -0.104), T(1.03, -0.05), T(1.05, 0.03), T(0.96, 0.092), T(0.78, 0.122), T(0.55, 0.108), T(0.32, 0.096), T(0.08, 0.098), T(-0.05, 0.04)])
        cel(torso, coat, outline: 1.0)
        NSGraphicsContext.current?.saveGraphicsState(); torso.addClip()
        func band(_ s: Double, _ w: Double, _ c: NSColor) { let b = NSBezierPath(); b.move(to: T(s, -0.2)); b.line(to: T(s, 0.2)); stroke(b, w, c, cap: .butt) }
        switch style {
        case .sport:
            // Leather suit: contrast shoulder panel, piping and back hump seam.
            cel(smoothPath([T(0.4, -0.2), T(1.0, -0.2), T(1.08, 0.0), T(0.7, 0.04), T(0.42, -0.02)]), darken(coat, 0.18), outline: 0, shine: false)
            let seam = NSBezierPath(); seam.move(to: T(0.06, 0.07)); seam.line(to: T(0.95, 0.09)); stroke(seam, u * 0.012, lighten(coat, 0.55))
        case .motocross:
            for f in [0.5, 0.64, 0.78] { band(f, u * 0.014, darken(coat, 0.45)) }
            let sl = NSBezierPath(); sl.move(to: T(0.02, 0.0)); sl.line(to: T(1.0, 0.0)); stroke(sl, u * 0.016, lighten(coat, 0.5))
        case .bmx:
            let ring = NSBezierPath(ovalIn: NSRect(x: T(0.6, 0.04).x - 0.04 * u, y: T(0.6, 0.04).y - 0.04 * u, width: 0.08 * u, height: 0.08 * u)); NSColor(hex: 0xEDE6D4, alpha: 0.9).setFill(); ring.fill()
        default:
            switch jacketStyle {
            case .reflective: for f in [0.4, 0.74] { band(f, u * 0.024, NSColor(hex: 0xDDE4E6)) }
            case .racing: let s = NSBezierPath(); s.move(to: T(0.02, 0.03)); s.line(to: T(1.0, 0.03)); stroke(s, u * 0.03, NSColor.white.withAlphaComponent(0.9))
            case .twoTone: cel(smoothPath([T(-0.1, -0.2), T(0.44, -0.2), T(0.4, 0.2), T(-0.1, 0.2)], closed: true, corners: [0, 1, 2, 3]), darken(coat, 0.45), outline: 0, shine: false)
            case .standard: break
            }
            for f in [0.56, 0.7, 0.84] { band(f, u * 0.006, darken(coat, 0.3)) }
            let zip = NSBezierPath(); zip.move(to: T(0.12, 0.095)); zip.line(to: T(0.86, 0.118)); stroke(zip, u * 0.008, NSColor(hex: 0xD3DADE))
            band(0.03, u * 0.028, NSColor(hex: 0x2B2F33))
        }
        NSGraphicsContext.current?.restoreGraphicsState()
        // Collar / neck roll and the neck itself.
        // Neck: bare only under the BMX open-face helmet; otherwise a neck roll in the suit's colour (no skin tube).
        let neckColor = style == .bmx ? darken(skin, 0.08) : darken(coat, 0.32)
        limb(neck, NSPoint(x: head.x - 0.02 * u, y: head.y + 0.06 * u), 0.062 * u, 0.056 * u, neckColor, outline: 0.8)
        if style != .bmx {
            let collar = smoothPath([NSPoint(x: neck.x - 0.07 * u, y: neck.y + 0.012 * u), NSPoint(x: neck.x - 0.01 * u, y: neck.y - 0.04 * u), NSPoint(x: neck.x + 0.06 * u, y: neck.y - 0.01 * u), NSPoint(x: neck.x + 0.03 * u, y: neck.y + 0.045 * u), NSPoint(x: neck.x - 0.05 * u, y: neck.y + 0.05 * u)])
            cel(collar, darken(coat, 0.12), outline: 0.8, depth: 0.6)
        }
        // Full-face shells read small next to the shoulders at game size: drawn 8 % larger about the head centre.
        let shape = helmetShape(kind: kind, passenger: passenger)
        drawHelmet(head: head, u: shape == .open ? u : shape == .jet ? u * 1.04 : u * 1.08, style: style, shape: shape)
        drawLeg(hip: hip, knee: knee, foot: foot, u: u, style: style, far: false, pants: pants)
        drawArm(shoulder: shoulder, elbow: elbow, hand: hand, u: u, style: style, sleeve: sleeve, far: false)
    }
}
