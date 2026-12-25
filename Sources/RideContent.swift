import Foundation

// MARK: Secrets: stars hidden above each route, reachable only in the air.

struct RideSecret: Equatable { let id: String, route: Int, x: Double }

enum RideSecrets {
    static func all() -> [RideSecret] {
        (0..<5).flatMap { route in (0..<3).map { i in RideSecret(id: "s.\(route).\(i)", route: route, x: 260 + Double(i) * 340 + Double(route) * 23) } }
    }
    static func forRoute(_ route: Int) -> [RideSecret] { all().filter { $0.route == route } }
    /// A secret is caught by passing near it in the air, above a small hop.
    static func isCollected(_ s: RideSecret, bikeX: Double, bikeHeight: Double, airborne: Bool) -> Bool {
        airborne && abs(bikeX - s.x) < 3 && bikeHeight >= 0.3
    }
}

// MARK: Workshop puzzles

struct RidePuzzle: Equatable {
    let id: String, title: String, story: String
    let vehicle: BikeKind, route: Int, challenge: RideChallengeKind
    let stiffness: Double, damping: Double, reward: Int
    static let all: [RidePuzzle] = [
        RidePuzzle(id: "p1", title: "El caballito del trial", story: "La Trial tiene tanto par que se levanta sola. Mantén 15 m con la suspensión más dura.", vehicle: .trials, route: 0, challenge: .wheelie, stiffness: 1.3, damping: 1.2, reward: 40),
        RidePuzzle(id: "p2", title: "Invertido bajo la lluvia", story: "El asfalto mojado agarra menos. Dosifica el freno delantero en la ciudad.", vehicle: .commuter, route: 4, challenge: .stoppie, stiffness: 1.0, damping: 1.0, reward: 40),
        RidePuzzle(id: "p3", title: "El salto de la duna", story: "Con la suspensión blanda la arena perdona el aterrizaje. Supera la altura y no te caigas.", vehicle: .scrambler, route: 2, challenge: .jump, stiffness: 0.7, damping: 0.8, reward: 30),
        RidePuzzle(id: "p4", title: "Contrarreloj en la sierra", story: "Una Sport rígida y rápida: 1.200 m en 4 minutos sin perder tracción en las curvas.", vehicle: .sport, route: 1, challenge: .timeTrial, stiffness: 1.3, damping: 0.9, reward: 50),
        RidePuzzle(id: "p5", title: "Caballito silencioso", story: "La Volt E-8 no hace ruido que te avise. Llega a 15 m de caballito en la nieve.", vehicle: .electric, route: 3, challenge: .wheelie, stiffness: 1.0, damping: 1.1, reward: 40),
        RidePuzzle(id: "p6", title: "BMX a contrarreloj", story: "Sin motor ni marchas: solo tú. Completa la ruta del valle en 4 minutos o menos.", vehicle: .bmx, route: 0, challenge: .timeTrial, stiffness: 1.0, damping: 1.0, reward: 50),
    ]
}
