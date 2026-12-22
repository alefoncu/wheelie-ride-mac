import Cocoa
import QuartzCore

/// The scrolling backdrop as Core Animation layers. Photographs, skies, mountains, city strips and the
/// colour veils are built once; each frame only moves a handful of layers, and the GPU does the compositing.
/// Content is in logical scene units (1280 wide, `height` tall), origin bottom-left, unscaled; the host
/// view scales `root` to the window.
final class RideBackdrop {
    let root = CALayer()
    private(set) var route = -1, night = false, height = 0.0, width = 1280.0, backing: CGFloat = 0
    private let art: RideRenderer
    private var photoTiles: [CALayer] = []
    private var photoNormal: CGImage?, photoMirrored: CGImage?
    private struct ScrollingStrip {
        let left: CALayer
        let right: CALayer
        let width: Double
        let factor: Double

        var layers: [CALayer] { [left, right] }
    }

    private var strips: [ScrollingStrip] = []
    private var stripImages: [CGImage] = []
    private var stripImageRoute = -1
    private var stripImageNight = false
    private var stripImageScale: CGFloat = 0
    private static let stripHeight = 620.0
    private var fogLayer: CALayer?
    static let tileWidth = 1880.0
    /// Width after which the photograph repeats. The last `tileWidth - photoPeriod` points are blended into the first ones, so the loop has no seam and no mirror image.
    static let photoPeriod = 1504.0

    init(art: RideRenderer) {
        self.art = art
        root.anchorPoint = .zero; root.position = .zero; root.masksToBounds = true
    }

    // MARK: Geometry helpers (scene units are y-down in the renderer, layers are y-up)
    private func up(_ y: Double, _ h: Double) -> Double { height - y - h }
    private func frame(_ x: Double, _ y: Double, _ w: Double, _ h: Double) -> CGRect { CGRect(x: x, y: up(y, h), width: w, height: h) }
    private func colorLayer(_ rect: CGRect, _ color: NSColor) -> CALayer {
        let l = CALayer(); l.frame = rect; l.backgroundColor = color.cgColor; l.actions = RideBackdrop.noActions; return l
    }
    /// A vertical gradient: `top` at the top of the rect, `bottom` at the bottom.
    private func gradientLayer(_ rect: CGRect, top: NSColor, bottom: NSColor) -> CAGradientLayer {
        let l = CAGradientLayer(); l.frame = rect; l.colors = [top.cgColor, bottom.cgColor]
        l.startPoint = CGPoint(x: 0.5, y: 1); l.endPoint = CGPoint(x: 0.5, y: 0); l.actions = RideBackdrop.noActions; return l
    }
    static let noActions: [String: CAAction] = ["position": NSNull(), "bounds": NSNull(), "contents": NSNull(), "frame": NSNull(), "hidden": NSNull(), "opacity": NSNull(), "transform": NSNull()]

    /// Render a drawing made with the renderer's y-down helpers into a bitmap, at the screen's pixel density.
    private func bake(width: Double, height h: Double, scale: CGFloat, _ draw: () -> Void) -> CGImage? {
        let pw = Int((width * Double(scale)).rounded(.up)), ph = Int((h * Double(scale)).rounded(.up))
        guard pw > 0, ph > 0, pw < 20_000, let space = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.scaleBy(x: scale, y: scale)
        ctx.translateBy(x: 0, y: h); ctx.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: true)
        draw()
        NSGraphicsContext.restoreGraphicsState()
        return ctx.makeImage()
    }
    /// The photograph made to loop: the columns beyond `period` fade into the start, so tile after tile continues the same scenery.
    private func seamlessPhoto(_ source: NSImage, period: Double, height h: Double) -> CGImage? {
        guard let full = scaledPhoto(source, width: Self.tileWidth, height: h, mirror: false), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let scale = Double(max(1, backing)), pw = Int((period * scale).rounded()), ph = full.height, fw = full.width, overlap = fw - pw
        guard overlap > 8, let ctx = CGContext(data: nil, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        // Body: the photograph as it is.
        ctx.saveGState(); ctx.clip(to: CGRect(x: overlap, y: 0, width: pw - overlap, height: ph)); ctx.draw(full, in: CGRect(x: 0, y: 0, width: fw, height: ph)); ctx.restoreGState()
        // Join: the tail (what follows the period) underneath, the head fading in over it.
        ctx.saveGState(); ctx.clip(to: CGRect(x: 0, y: 0, width: overlap, height: ph)); ctx.draw(full, in: CGRect(x: -pw, y: 0, width: fw, height: ph)); ctx.restoreGState()
        let slices = 96
        for i in 0..<slices {
            let t = (Double(i) + 0.5) / Double(slices), a = t * t * (3 - 2 * t)
            let x0 = i * overlap / slices, x1 = (i + 1) * overlap / slices
            ctx.saveGState(); ctx.clip(to: CGRect(x: x0, y: 0, width: max(1, x1 - x0), height: ph)); ctx.setAlpha(CGFloat(a))
            ctx.draw(full, in: CGRect(x: 0, y: 0, width: fw, height: ph)); ctx.restoreGState()
        }
        return ctx.makeImage()
    }
    private func scaledPhoto(_ source: NSImage, width: Double, height h: Double, mirror: Bool) -> CGImage? {
        guard let cg = source.cgImage(forProposedRect: nil, context: nil, hints: nil), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let scale = max(1, backing)
        guard let ctx = CGContext(data: nil, width: Int(width * Double(scale)), height: Int(h * Double(scale)), bitsPerComponent: 8, bytesPerRow: 0,
                                  space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.interpolationQuality = .high
        if mirror { ctx.translateBy(x: CGFloat(width * Double(scale)), y: 0); ctx.scaleBy(x: -1, y: 1) }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width * Double(scale), height: h * Double(scale)))
        return ctx.makeImage()
    }

    // MARK: Building
    /// Rebuild the layer tree when the route, the time of day, the window height or the screen density change.
    func configure(route: Int, night: Bool, width: Double = 1280, height: Double, backing: CGFloat) {
        let h = height.rounded()
        guard route != self.route || night != self.night || h != self.height || width != self.width || backing != self.backing else { return }
        self.route = route; self.night = night; self.height = h; self.width = width; self.backing = backing
        CATransaction.begin(); CATransaction.setDisableActions(true)
        root.sublayers = nil; photoTiles = []; strips = []; fogLayer = nil
        root.bounds = CGRect(x: 0, y: 0, width: width, height: h)
        // Ground colour under the photograph, fading in below its bottom edge. The road normally covers it; it only shows when the camera
        // is high above the road (the raised lane of a fork), where it replaces what used to be a bare orange band over a black void.
        if h > 590 {
            let earth = NSColor(hex: RideBackdrop.earthColor(route))
            root.addSublayer(colorLayer(frame(0, 660, width, max(0, h - 660)), earth))
            root.addSublayer(gradientLayer(frame(0, 560, width, 100), top: earth.withAlphaComponent(0), bottom: earth))
        }
        switch route {
        case 3: buildSnow()
        case 4: buildCity()
        default: buildPhotos()
        }
        buildVeils()
        // Fog thickens the distance: a mist-coloured sheet whose opacity follows the weather.
        let mist = colorLayer(frame(0, 0, width, h), NSColor(hex: night ? 0x59627A : 0xD5DCE0)); mist.opacity = Float(lastFog)
        root.addSublayer(mist); fogLayer = mist
        for layer in root.sublayers ?? [] { layer.contentsScale = backing }
        CATransaction.commit()
        update(camera: lastCamera)
    }
    static func earthColor(_ route: Int) -> Int { route == 0 ? 0x7A725E : route == 3 ? 0xB7C3CB : route == 4 ? 0x3A3F47 : 0x8F694B }

    private func buildPhotos() {
        let source = route == 2 ? art.desert : art.landscape
        let w = Self.photoPeriod + 0.5
        if let source {
            photoNormal = seamlessPhoto(source, period: Self.photoPeriod, height: 590)
            photoMirrored = photoNormal
        } else {
            // Without the bundled photograph (tests, bare binary) fall back to a plain sky and hills.
            photoNormal = bake(width: w, height: 590, scale: max(1, backing)) { art.gradient(NSRect(x: 0, y: 0, width: w, height: 590), NSColor(hex: 0xADD0E4), NSColor(hex: 0xD6DBB8)) }
            photoMirrored = photoNormal
        }
        for _ in 0..<3 {
            let tile = CALayer(); tile.anchorPoint = .zero; tile.bounds = CGRect(x: 0, y: 0, width: w, height: 590)
            tile.contentsGravity = .resize; tile.magnificationFilter = .nearest; tile.actions = Self.noActions
            photoTiles.append(tile); root.addSublayer(tile)
        }
    }

    private func buildSnow() {
        root.addSublayer(gradientLayer(frame(0, 0, width, Self.stripHeight),
            top: NSColor(hex: 0x91ABBE), bottom: NSColor(hex: 0xE8EFF2)))
        root.addSublayer(gradientLayer(frame(0, 126, width, 154),
            top: .clear, bottom: NSColor(hex: 0xEDF3F6, alpha: 0.58)))
        buildStrips(widths: [1920, 2160, 2400, 2160], factors: [0.035, 0.062, 0.12, 0.19]) { index, width in
            art.snowStrip(depth: index, width: width, height: Self.stripHeight)
        }
    }

    private func buildCity() {
        root.addSublayer(gradientLayer(frame(0, 0, width, Self.stripHeight),
            top: NSColor(hex: night ? 0x10172A : 0x47566E), bottom: NSColor(hex: night ? 0x44465D : 0xA6A6A9)))
        root.addSublayer(gradientLayer(frame(0, 150, width, 280),
            top: .clear, bottom: NSColor(hex: night ? 0x8B776E : 0xB3A8A0, alpha: 0.28)))
        let count = 24
        let buildingWidths = [95.0, 110.0, 125.0]
        buildStrips(widths: buildingWidths.map { $0 * Double(count) }, factors: [0.035, 0.07, 0.115]) { index, _ in
            art.cityStrip(layer: index, count: count, width: buildingWidths[index], night: night)
        }
    }

    /// Backdrop art stays in bitmaps while the window changes size. It sits behind the
    /// action, so cap its sampling density even on a Retina display.
    private func buildStrips(widths: [Double], factors: [Double], draw: (Int, Double) -> Void) {
        let scale = max(1, min(1.5, backing))
        if route != stripImageRoute || (route == 4 && night != stripImageNight) || scale != stripImageScale {
            stripImageRoute = route
            stripImageNight = night
            stripImageScale = scale
            stripImages = []
            for (index, span) in widths.enumerated() {
                guard let image = bake(width: span, height: Self.stripHeight, scale: scale, { draw(index, span) }) else {
                    stripImages = []
                    break
                }
                stripImages.append(image)
            }
        }
        for (index, image) in stripImages.enumerated() {
            let span = widths[index]
            func tile() -> CALayer {
                let layer = CALayer()
                layer.anchorPoint = .zero
                layer.bounds = CGRect(x: 0, y: 0, width: span, height: Self.stripHeight)
                layer.contents = image
                layer.actions = Self.noActions
                root.addSublayer(layer)
                return layer
            }
            strips.append(ScrollingStrip(left: tile(), right: tile(), width: span, factor: factors[index]))
        }
    }

    /// Tints, the night sky and the haze: static, so they cost nothing per frame.
    private func buildVeils() {
        if route == 2 {
            root.addSublayer(colorLayer(frame(0, 0, width, 570), NSColor(hex: 0xEEB06A, alpha: 0.23)))
            root.addSublayer(gradientLayer(frame(0, 0, width, 320), top: NSColor(hex: 0x5C4165, alpha: 0.22), bottom: .clear))
        }
        if night {
            root.addSublayer(colorLayer(frame(0, 0, width, 600), NSColor(hex: 0x101F3F, alpha: route == 4 ? 0.30 : route == 3 ? 0.52 : 0.66)))
            // The moon sits clear of the corner plates of the HUD, with a soft halo.
            let moonX = min(980.0, width * 0.62), moonY = 92.0
            let halo = CAGradientLayer(); halo.type = .radial; halo.frame = frame(moonX - 130, moonY - 130, 260, 260); halo.actions = Self.noActions
            halo.colors = [NSColor(hex: 0xFFF0CB, alpha: 0.30).cgColor, NSColor(hex: 0xFFF0CB, alpha: 0.08).cgColor, NSColor(hex: 0xFFF0CB, alpha: 0).cgColor]
            halo.locations = [0, 0.35, 1]; halo.startPoint = CGPoint(x: 0.5, y: 0.5); halo.endPoint = CGPoint(x: 1, y: 1); root.addSublayer(halo)
            let moon = CAShapeLayer(); moon.frame = CGRect(x: 0, y: 0, width: width, height: height); moon.actions = Self.noActions
            moon.path = CGPath(ellipseIn: CGRect(x: moonX - 26, y: up(moonY, 0) - 26, width: 52, height: 52), transform: nil)
            moon.fillColor = NSColor(hex: 0xFFF6DA, alpha: 0.95).cgColor; root.addSublayer(moon)
            let stars = CAShapeLayer(); stars.frame = CGRect(x: 0, y: 0, width: width, height: height); stars.actions = Self.noActions
            let starPath = CGMutablePath()
            let spread = Int(width)
            for i in 0..<38 {
                let sx = Double((i * 137 + 53) % spread) - 1, sy = up(Double((i * 41 + 17) % 220), 0) - 1
                starPath.addEllipse(in: CGRect(x: sx, y: sy, width: 2, height: 2))
            }
            stars.path = starPath; stars.fillColor = NSColor.white.withAlphaComponent(0.58).cgColor; root.addSublayer(stars)
        }
        let hazeColor = switch route {
        case 3: night ? 0x72869C : 0xC5DBE3
        case 4: night ? 0x536077 : 0x9AA8B4
        default: night ? 0x324A47 : 0xC1B58A
        }
        let haze = NSColor(hex: hazeColor, alpha: route == 3 || route == 4 ? 0.16 : 0.25)
        root.addSublayer(gradientLayer(frame(0, 270, width, 290), top: .clear, bottom: haze))
    }

    // MARK: Per-frame update
    private var lastCamera = 0.0, lastFog = 0.0
    func setFog(_ opacity: Double) {
        lastFog = max(0, min(1, opacity.isFinite ? opacity : 0))
        CATransaction.begin(); CATransaction.setDisableActions(true); fogLayer?.opacity = Float(lastFog); CATransaction.commit()
    }
    /// Slide the layers for a camera position in backdrop pixels (metres x 108).
    func update(camera: Double) {
        lastCamera = camera
        guard camera.isFinite, height > 0 else { return }
        CATransaction.begin(); CATransaction.setDisableActions(true)
        switch route {
        case 3, 4:
            let y = up(0, Self.stripHeight)
            for strip in strips {
                var x = -(camera * strip.factor).truncatingRemainder(dividingBy: strip.width)
                if x > 0 { x -= strip.width }
                strip.left.position = CGPoint(x: x, y: y)
                strip.right.position = CGPoint(x: x + strip.width, y: y)
            }
        default:
            let w = Self.photoPeriod, scroll = camera * 0.045, first = Int(floor(scroll / w))
            for k in 0..<3 where k < photoTiles.count {
                let n = first + k
                photoTiles[k].position = CGPoint(x: Double(n) * w - scroll, y: up(-30, 590))
                photoTiles[k].contents = photoNormal   // the photograph loops seamlessly: no mirrored tiles
            }
        }
        CATransaction.commit()
    }

    /// Horizontal extents of the scrolling pieces, for coverage tests.
    var scrollingSpans: [ClosedRange<Double>] {
        let layers = route == 4 ? strips.flatMap(\.layers) : photoTiles
        return layers.map { Double($0.position.x)...Double($0.position.x + $0.bounds.width) }
    }
    var mountainSpans: [ClosedRange<Double>] { stripSpans.flatMap { $0 } }
    var stripSpans: [[ClosedRange<Double>]] {
        strips.map { strip in
            strip.layers.map { Double($0.position.x)...Double($0.position.x + $0.bounds.width) }
        }
    }
}

/// The darkening at the top and bottom of the screen, as two static gradient layers drawn above the world.
final class RideOverlay {
    let root = CALayer()
    private var height = 0.0, width = 1280.0
    private var mist: CALayer?, flash: CALayer?, tint: CALayer?
    init() { root.anchorPoint = .zero; root.position = .zero; root.masksToBounds = true }
    func configure(width: Double = 1280, height: Double) {
        let h = height.rounded(); guard h != self.height || width != self.width else { return }
        self.height = h; self.width = width
        CATransaction.begin(); CATransaction.setDisableActions(true)
        root.sublayers = nil; root.bounds = CGRect(x: 0, y: 0, width: width, height: h)
        func gradient(_ rect: CGRect, _ top: NSColor, _ bottom: NSColor) {
            let l = CAGradientLayer(); l.frame = rect; l.colors = [top.cgColor, bottom.cgColor]
            l.startPoint = CGPoint(x: 0.5, y: 1); l.endPoint = CGPoint(x: 0.5, y: 0); l.actions = RideBackdrop.noActions; root.addSublayer(l)
        }
        gradient(CGRect(x: 0, y: h - 165, width: width, height: 165), NSColor.black.withAlphaComponent(0.32), .clear)
        gradient(CGRect(x: 0, y: 0, width: width, height: 130), .clear, NSColor.black.withAlphaComponent(0.50))
        let mist = CALayer(); mist.frame = CGRect(x: 0, y: 0, width: width, height: h); mist.backgroundColor = NSColor(hex: 0xD5DCE0).cgColor; mist.opacity = 0; mist.actions = RideBackdrop.noActions
        let flash = CALayer(); flash.frame = mist.frame; flash.backgroundColor = NSColor(hex: 0xF4F8FF).cgColor; flash.opacity = 0; flash.actions = RideBackdrop.noActions
        let tint = CALayer(); tint.frame = mist.frame; tint.opacity = 0; tint.actions = RideBackdrop.noActions
        root.addSublayer(tint); root.addSublayer(mist); root.addSublayer(flash); self.mist = mist; self.flash = flash; self.tint = tint
        CATransaction.commit()
    }
    /// A soft colour wash over the scene: dawn, noon and dusk as the route advances.
    func setTint(_ color: NSColor, opacity: Double) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        tint?.backgroundColor = color.cgColor; tint?.opacity = Float(max(0, min(1, opacity.isFinite ? opacity : 0)))
        CATransaction.commit()
    }
    /// Fog over the world (a light veil) and the lightning flash, both as opacities of static layers.
    func setWeather(fog: Double, flash level: Double) {
        CATransaction.begin(); CATransaction.setDisableActions(true)
        mist?.opacity = Float(max(0, min(1, fog.isFinite ? fog : 0))); flash?.opacity = Float(max(0, min(1, level.isFinite ? level : 0)))
        CATransaction.commit()
    }
}
