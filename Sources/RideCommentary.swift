import Foundation

/// Short commentator lines: dry humour, never mean, never repeating the same line twice in a row.
enum RideCommentary {
    enum Event: Equatable {
        case obstacleHit, bankedBig(Int), wheelieMilestone(Int), crash(distance: Double, wasWheelie: Bool), finish(newBest: Bool), retryStreak(Int)
    }

    static func lines(for event: Event) -> [String] {
        switch event {
        case .obstacleHit:
            return ["Ese cono no se lo esperaba.", "Tocado, pero seguimos.", "El cono pide un minuto de silencio.", "Eso ha sonado a plástico."]
        case .bankedBig:
            return ["Eso sí que es estilo.", "Cadena cobrada. Se nota la práctica.", "Ahí va una buena tanda de puntos.", "Limpio y sin rozar el suelo."]
        case .wheelieMilestone(let metres):
            return ["\(metres) metros a una rueda. Sin red.", "\(metres) metros y sigue en el aire.", "Caballito de \(metres) metros: la física lo permite."]
        case .crash(let distance, let wasWheelie):
            if wasWheelie { return ["Se pasó de ángulo. Pasa a los mejores.", "El caballito ganó esta vez.", "Un poco menos de gas la próxima."] }
            if distance < 150 { return ["Salida movida. Otra vez, que va a ser buena.", "El suelo es duro; tú, perseverante.", "Calentando motores, claramente."] }
            return ["Esa vuelta valía la pena. Prueba otra.", "Casi. Al siguiente salto con más calma.", "Buena ruta, mala caída."]
        case .finish(let newBest):
            return newBest ? ["Récord nuevo. Se apunta en el libro.", "Marca personal. Con eso se celebra."] : ["Meta. Todo entero y con estilo.", "Ruta completada, y con las dos ruedas en su sitio."]
        case .retryStreak:
            return ["Vamos a echarte una mano con el equilibrio.", "Tres seguidas: toca ayuda de equilibrio."]
        }
    }

    /// The line for an event; `seed` rotates the choice and `avoiding` skips the line used last time.
    static func line(for event: Event, seed: Int, avoiding last: String? = nil) -> String {
        let all = lines(for: event)
        var index = abs(seed) % all.count
        if all.count > 1, all[index] == last { index = (index + 1) % all.count }
        return all[index]
    }
}
