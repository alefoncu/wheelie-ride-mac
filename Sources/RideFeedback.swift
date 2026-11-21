import Cocoa
import GameController
import CoreHaptics

/// Player options for accessibility, assists and feedback. System accessibility settings always win over the app's own.
struct RideAccess: Equatable {
    var reduceMotionApp = false, highContrastApp = false, noColorOnlyApp = false
    var textScale = 1.0
    var autoBalance = false
    var haptics = true, gamepad = true
    /// 0 = always, 1 = first rides only, 2 = never
    var hintsMode = 1
    /// Game speed scale (1, 0.8 or 0.6): the simulation runs on scaled time, so records stay comparable.
    var gameSpeed = 1.0
    /// Brief slow motion when a wheelie reaches the tipping point; off with Reduce Motion.
    var slowMotion = true
    /// After several short crashes in a row, balance assist switches on by itself until a good run.
    var dynamicAssist = true
    /// One-button style: throttle and balance are automatic; the player jumps, tricks and brakes.
    var simpleMode = false
    /// 0 = standard, 1 = colour-blind safe (blue / orange instead of green / orange).
    var palette = 0
    /// A tone that rises and falls with the wheelie angle, for riding without looking.
    var balanceTone = false
    /// Short commentator lines during and after a run.
    var commentary = true

    var reduceMotion: Bool { reduceMotionApp || NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }
    var highContrast: Bool { highContrastApp || NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast }
    var noColorOnly: Bool { noColorOnlyApp || NSWorkspace.shared.accessibilityDisplayShouldDifferentiateWithoutColor }

    static let textScales = [1.0, 1.15, 1.3]
    static let gameSpeeds = [1.0, 0.8, 0.6]
    /// Positive-state colour: green normally, blue for the colour-blind palette.
    var good: NSColor { palette == 1 ? NSColor(srgbRed: 0.25, green: 0.62, blue: 1, alpha: 1) : .systemGreen }
    /// Warning colour: orange in both palettes (it stays distinct from the blue).
    var warn: NSColor { palette == 1 ? NSColor(srgbRed: 1, green: 0.62, blue: 0.1, alpha: 1) : .systemOrange }

    static func load(_ p: UserDefaults) -> RideAccess {
        var a = RideAccess()
        a.reduceMotionApp = p.bool(forKey: "acc.reduceMotion"); a.highContrastApp = p.bool(forKey: "acc.contrast"); a.noColorOnlyApp = p.bool(forKey: "acc.noColor")
        let s = p.double(forKey: "acc.textScale"); a.textScale = textScales.contains(s) ? s : 1
        a.autoBalance = p.bool(forKey: "acc.autoBalance")
        a.haptics = p.object(forKey: "acc.haptics") == nil ? true : p.bool(forKey: "acc.haptics")
        a.gamepad = p.object(forKey: "acc.gamepad") == nil ? true : p.bool(forKey: "acc.gamepad")
        a.hintsMode = p.object(forKey: "acc.hints") == nil ? 1 : max(0, min(2, p.integer(forKey: "acc.hints")))
        let g = p.double(forKey: "acc.gameSpeed"); a.gameSpeed = gameSpeeds.contains(g) ? g : 1
        a.slowMotion = p.object(forKey: "acc.slowMotion") == nil ? true : p.bool(forKey: "acc.slowMotion")
        a.dynamicAssist = p.object(forKey: "acc.dynamicAssist") == nil ? true : p.bool(forKey: "acc.dynamicAssist")
        a.simpleMode = p.bool(forKey: "acc.simple")
        a.palette = max(0, min(1, p.integer(forKey: "acc.palette")))
        a.balanceTone = p.bool(forKey: "acc.balanceTone")
        a.commentary = p.object(forKey: "acc.commentary") == nil ? true : p.bool(forKey: "acc.commentary")
        return a
    }
    func save(_ p: UserDefaults) {
        p.set(reduceMotionApp, forKey: "acc.reduceMotion"); p.set(highContrastApp, forKey: "acc.contrast"); p.set(noColorOnlyApp, forKey: "acc.noColor")
        p.set(textScale, forKey: "acc.textScale"); p.set(autoBalance, forKey: "acc.autoBalance")
        p.set(haptics, forKey: "acc.haptics"); p.set(gamepad, forKey: "acc.gamepad"); p.set(hintsMode, forKey: "acc.hints")
        p.set(gameSpeed, forKey: "acc.gameSpeed"); p.set(slowMotion, forKey: "acc.slowMotion"); p.set(dynamicAssist, forKey: "acc.dynamicAssist")
        p.set(simpleMode, forKey: "acc.simple"); p.set(palette, forKey: "acc.palette"); p.set(balanceTone, forKey: "acc.balanceTone"); p.set(commentary, forKey: "acc.commentary")
    }
}

/// Moments worth feeling: the trackpad gives a tap, a controller rumbles.
enum RideFeel {
    case landing(Double), crash, finish, balance, coin, shift, obstacle, secret, obstacleFront, obstacleRear
}

/// Trackpad haptics plus controller input and rumble. Everything degrades silently on Macs without them.
final class RideFeedback {
    var enabled = true
    var onPad: ((Set<RideAction>) -> Void)?
    var onCommand: ((RideCommand) -> Void)?
    private var lastEvent = [String: Double]()
    /// Haptic engines per controller: the whole pad, and its left (rear wheel) and right (front wheel) handles when it has them.
    private enum Side { case both, rear, front }
    private var engines = [ObjectIdentifier: [Side: CHHapticEngine]]()
    private(set) var controllerName: String?
    private var padEnabled = true
    private var lastShift = (up: false, down: false)

    init() {
        NotificationCenter.default.addObserver(self, selector: #selector(connected(_:)), name: .GCControllerDidConnect, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(disconnected(_:)), name: .GCControllerDidDisconnect, object: nil)
        GCController.controllers().forEach(attach)
    }
    var padConnected: Bool { controllerName != nil }
    func setPadEnabled(_ on: Bool) { padEnabled = on; if !on { onPad?([]) } }

    @objc private func connected(_ n: Notification) { if let c = n.object as? GCController { attach(c) } }
    @objc private func disconnected(_ n: Notification) {
        if let c = n.object as? GCController { engines[ObjectIdentifier(c)] = nil }
        controllerName = GCController.controllers().first?.vendorName
        onPad?([])
    }
    private func attach(_ controller: GCController) {
        controllerName = controller.vendorName ?? "Mando"
        guard let pad = controller.extendedGamepad else { return }
        pad.valueChangedHandler = { [weak self] pad, _ in self?.read(pad) }
        var set = [Side: CHHapticEngine]()
        for (side, locality) in [(Side.both, GCHapticsLocality.default), (.rear, .leftHandle), (.front, .rightHandle)] {
            if let engine = controller.haptics?.createEngine(withLocality: locality) {
                try? engine.start(); engine.resetHandler = { try? engine.start() }
                set[side] = engine
            }
        }
        if !set.isEmpty { engines[ObjectIdentifier(controller)] = set }
    }
    private func read(_ pad: GCExtendedGamepad) {
        guard padEnabled else { return }
        var s = RidePadState()
        s.leftX = Double(pad.leftThumbstick.xAxis.value); s.leftY = Double(pad.leftThumbstick.yAxis.value)
        s.leftTrigger = Double(pad.leftTrigger.value); s.rightTrigger = Double(pad.rightTrigger.value)
        s.a = pad.buttonA.isPressed; s.b = pad.buttonB.isPressed; s.x = pad.buttonX.isPressed; s.y = pad.buttonY.isPressed
        s.leftShoulder = pad.leftShoulder.isPressed; s.rightShoulder = pad.rightShoulder.isPressed
        s.dpadUp = pad.dpad.up.isPressed; s.dpadDown = pad.dpad.down.isPressed; s.dpadLeft = pad.dpad.left.isPressed; s.dpadRight = pad.dpad.right.isPressed
        let up = pad.rightThumbstickButton?.isPressed ?? false, down = pad.leftThumbstickButton?.isPressed ?? false
        if up && !lastShift.up { onCommand?(.shiftUp) }
        if down && !lastShift.down { onCommand?(.shiftDown) }
        lastShift = (up, down)
        let menu = pad.buttonMenu.isPressed
        if menu && !menuDown { onCommand?(.pause) }; menuDown = menu
        onPad?(RidePadMap.actions(s))
    }
    private var menuDown = false

    func play(_ feel: RideFeel) {
        guard enabled else { return }
        let now = ProcessInfo.processInfo.systemUptime
        let (key, gap): (String, Double)
        switch feel {
        case .landing: (key, gap) = ("landing", 0.12)
        case .crash: (key, gap) = ("crash", 0.4)
        case .finish: (key, gap) = ("finish", 0.5)
        case .balance: (key, gap) = ("balance", 0.35)
        case .coin, .secret: (key, gap) = ("coin", 0.1)
        case .shift: (key, gap) = ("shift", 0.1)
        case .obstacle, .obstacleFront, .obstacleRear: (key, gap) = ("obstacle", 0.15)
        }
        if let last = lastEvent[key], now - last < gap { return }
        lastEvent[key] = now
        let performer = NSHapticFeedbackManager.defaultPerformer
        switch feel {
        case .landing(let impact): performer.perform(impact > 4 ? .levelChange : .generic, performanceTime: .now); rumble(min(1, impact / 8), 0.12)
        case .crash: performer.perform(.levelChange, performanceTime: .now); rumble(1, 0.45)
        case .finish: performer.perform(.levelChange, performanceTime: .now); rumble(0.6, 0.3)
        case .balance: performer.perform(.alignment, performanceTime: .now); rumble(0.2, 0.06)
        case .coin, .secret: performer.perform(.alignment, performanceTime: .now); rumble(0.25, 0.05)
        case .shift: performer.perform(.alignment, performanceTime: .now); rumble(0.3, 0.05)
        case .obstacle: performer.perform(.generic, performanceTime: .now); rumble(0.7, 0.15)
        case .obstacleFront: performer.perform(.generic, performanceTime: .now); rumble(0.8, 0.15, side: .front)
        case .obstacleRear: performer.perform(.generic, performanceTime: .now); rumble(0.8, 0.15, side: .rear)
        }
    }
    private func rumble(_ strength: Double, _ duration: Double, side: Side = .both) {
        guard padEnabled, strength > 0 else { return }
        for set in engines.values {
            // A pad without separate handles falls back to its whole-body motor.
            guard let engine = set[side] ?? set[.both] else { continue }
            let event = CHHapticEvent(eventType: .hapticContinuous, parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(strength)),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)], relativeTime: 0, duration: duration)
            if let pattern = try? CHHapticPattern(events: [event], parameters: []), let player = try? engine.makePlayer(with: pattern) { try? player.start(atTime: 0) }
        }
    }
}
