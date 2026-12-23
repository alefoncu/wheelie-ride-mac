import Foundation

/// A guided first ride in three steps: accelerate, lift the front, hold it in the green band.
/// Pure state machine; the game feeds it one observation per frame.
struct TutorialObservation {
    var speed = 0.0, wheelieDistance = 0.0
    var inZone = false, crashed = false
    var dt = 1.0 / 60
}

struct RideTutorial {
    enum Step: Int, CaseIterable { case accelerate, wheelie, hold, done }
    static let holdSeconds = 3.0
    private(set) var step = Step.accelerate
    private(set) var progress = 0.0
    private var held = 0.0
    var finished: Bool { step == .done }
    var stepNumber: Int { min(step.rawValue + 1, Step.allCases.count - 1) }
    static var stepCount: Int { Step.allCases.count - 1 }

    var title: String {
        switch step {
        case .accelerate: return "Acelera"
        case .wheelie: return "Levanta la rueda"
        case .hold: return "Aguanta en verde"
        case .done: return "Tutorial completado"
        }
    }
    /// One short line, with whatever keys the player has set.
    func instruction(throttle: String = "↑", back: String = "←", forward: String = "→") -> String {
        switch step {
        case .accelerate: return "Mantén " + throttle
        case .wheelie: return "Mantén " + throttle + " + " + back
        case .hold: return back + " sube · " + forward + " baja"
        case .done: return "Ya sabes lo importante."
        }
    }

    /// The same step again from its beginning, after a fall or a restart.
    mutating func restartStep() { progress = 0; held = 0 }

    /// Returns true when the observation completed a step.
    @discardableResult mutating func update(_ o: TutorialObservation) -> Bool {
        guard !finished, !o.crashed else { return false }
        switch step {
        case .accelerate:
            progress = min(1, o.speed / 5.6)
            if o.speed >= 5.6 { return advance() }
        case .wheelie:
            progress = min(1, o.wheelieDistance / 2)
            if o.wheelieDistance >= 2 { return advance() }
        case .hold:
            // Time in the band adds up; leaving it gives some back, so a wobble is not a fresh start.
            held = o.inZone ? held + o.dt : max(0, held - o.dt * 0.5)
            progress = min(1, held / Self.holdSeconds)
            if held >= Self.holdSeconds - 1e-9 { return advance() }
        case .done: break
        }
        return false
    }
    private mutating func advance() -> Bool {
        step = Step(rawValue: step.rawValue + 1) ?? .done
        progress = 0; held = 0
        return true
    }
}
