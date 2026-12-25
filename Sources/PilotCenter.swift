import Cocoa
import CoreSpotlight

/// Today's missions and the weekly one, and the whole progress as plain text (VoiceOver and tests).
extension RideView {
    var missionLines: [String] {
        let daily = missions.daily.enumerated().map { i, mission in
            "\(missions.isDone(daily: i) ? "✓" : "○") \(mission.title) · \(min(Int(missions.progress(daily: i)), mission.target))/\(mission.target) · +\(mission.reward)"
        }
        let week = missions.weekly
        return daily + ["\(missions.weeklyDone ? "✓" : "★") Semanal: \(week.title) · \(min(Int(missions.weeklyProgress), week.target))/\(week.target) · +\(week.reward)"]
    }
    var recordsLine: String {
        "Distancia \(Int(record)) m · caballito \(Int(best)) m · invertido \(String(format: "%.1f m", bestStoppie)) · \(Int(bestScore)) puntos"
    }
    var progressSummary: String {
        let earned = stats.earned
        let achievements = RideAchievement.all.map { "\(earned.contains($0.id) ? "✓" : "○") \($0.title) — \($0.detail)" }
        var lines = ["\(progress.wallet) monedas"]
        if let next = nextVehicle {
            let missing = RideUnlock.vehicle(next).cost - progress.wallet
            lines.append(missing > 0 ? "\(next.title) · te faltan \(missing) monedas" : "\(next.title) · ya puedes comprarla")
        }
        return (lines + ["", "MISIONES"] + missionLines + ["", "RÉCORDS CON ESTOS AJUSTES", recordsLine, ""] + stats.summary
                + ["", "LOGROS (\(earned.count)/\(RideAchievement.all.count))"] + achievements).joined(separator: "\n")
    }
}

/// «Progreso», a page of the workshop: records, missions, workshop challenges, stars and achievements in cards.
final class ProgressPage: NSView {
    private unowned let game: RideView
    private let scroll = NSScrollView(), content = NSStackView()
    private(set) var firstControl: NSView?
    private(set) var puzzleButtons: [RideButton] = []

    init(game: RideView) {
        self.game = game
        super.init(frame: .zero)
        let document = FlippedView(); scroll.documentView = document
        scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true
        content.orientation = .vertical; content.alignment = .centerX; content.spacing = 12
        content.translatesAutoresizingMaskIntoConstraints = false; document.translatesAutoresizingMaskIntoConstraints = false
        document.addSubview(content); addSubview(scroll)
        NSLayoutConstraint.activate([
            document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            content.centerXAnchor.constraint(equalTo: document.centerXAnchor),
            content.widthAnchor.constraint(equalTo: document.widthAnchor, constant: -48),
            content.topAnchor.constraint(equalTo: document.topAnchor, constant: 8),
            content.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -28)
        ])
        let limit = content.widthAnchor.constraint(lessThanOrEqualToConstant: 1040); limit.priority = .required; limit.isActive = true
        setAccessibilityElement(true); setAccessibilityRole(.group); setAccessibilityLabel("Progreso")
    }
    required init?(coder: NSCoder) { nil }
    override var isFlipped: Bool { true }
    override func layout() { super.layout(); scroll.frame = NSRect(x: 0, y: 62, width: bounds.width, height: max(0, bounds.height - 62)) }
    override func draw(_ dirtyRect: NSRect) { Theme.ink.setFill(); bounds.fill() }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(game) }

    // MARK: Pieces
    private func card(_ views: [NSView], spacing: Double = 6) -> RidePlate {
        let plate = RidePlate(); plate.fill = Theme.panel; plate.radius = 12
        let stack = Theme.stack(views, spacing)
        stack.translatesAutoresizingMaskIntoConstraints = false; plate.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: plate.leadingAnchor, constant: 16), stack.trailingAnchor.constraint(equalTo: plate.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: plate.topAnchor, constant: 12), stack.bottomAnchor.constraint(equalTo: plate.bottomAnchor, constant: -16)
        ])
        for v in views { v.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        plate.translatesAutoresizingMaskIntoConstraints = false
        return plate
    }
    private func add(_ view: NSView, after: Double? = nil) {
        content.addArrangedSubview(view)
        view.widthAnchor.constraint(equalTo: content.widthAnchor).isActive = true
        if let after { content.setCustomSpacing(after, after: view) }
    }
    private func section(_ title: String) {
        if let last = content.arrangedSubviews.last { content.setCustomSpacing(24, after: last) }
        add(Theme.heading(title), after: 10)
    }
    private func grid(_ cards: [NSView], columns: Int) {
        var i = 0
        while i < cards.count {
            var row = Array(cards[i..<min(cards.count, i + columns)])
            while row.count < columns { row.append(NSView()) }
            let stack = Theme.stack(row, 12, horizontal: true, align: .top); stack.distribution = .fillEqually
            add(stack)
            i += columns
        }
    }
    private func line(_ s: String, _ size: Double = 13, _ weight: NSFont.Weight = .semibold, _ colour: NSColor = Theme.cream) -> NSTextField {
        Theme.label(s, Theme.text(size, weight), colour, wraps: true)
    }

    // MARK: Content
    func refresh() {
        content.arrangedSubviews.forEach { content.removeArrangedSubview($0); $0.removeFromSuperview() }
        game.missions.refresh()
        let wide = bounds.width == 0 || bounds.width >= 1000

        let title = Theme.label("PROGRESO", Theme.display(34))
        add(title)
        if let next = game.nextVehicle {
            let cost = RideUnlock.vehicle(next).cost, wallet = game.progress.wallet
            let meter = RideMeter(height: 10); meter.fraction = Double(wallet) / Double(max(1, cost))
            meter.setAccessibilityLabel(next.title)
            add(card([line(wallet >= cost ? "\(next.title) · ya te llega para comprarla en el taller" : "\(next.title) · te faltan \(cost - wallet) monedas", 14, .bold), meter]))
        }

        section("Récords con estos ajustes")
        let records: [(String, String)] = [("\(Int(game.best)) m", "Mejor caballito"), ("\(Int(game.record)) m", "Mejor distancia"),
                                           ("\(Int(game.bestScore))", "Mejor puntuación"), (String(format: "%.1f m", game.bestStoppie).replacingOccurrences(of: ".", with: ","), "Mejor invertido")]
            + (game.bestTime > 0 ? [(String(format: "%02d:%04.1f", Int(game.bestTime) / 60, game.bestTime.truncatingRemainder(dividingBy: 60)), "Mejor tiempo")] : [])
        grid(records.map { value, name in card([Theme.label(value, Theme.figure(40)), line(name, 13, .semibold, Theme.smoke)], spacing: 0) }, columns: wide ? records.count : 2)

        section("Misiones")
        let missions = game.missions
        var list = missions.daily.indices.map { (missions.daily[$0], missions.progress(daily: $0), missions.isDone(daily: $0), "Hoy") }
        list.append((missions.weekly, missions.weeklyProgress, missions.weeklyDone, "Semanal"))
        grid(list.map { mission, done, complete, kind in
            let meter = RideMeter(height: 8); meter.fraction = complete ? 1 : done / Double(max(1, mission.target))
            meter.colour = complete ? Theme.good : Theme.amber; meter.setAccessibilityLabel(mission.title)
            let status = complete ? "✓ \(RideLanguage.tr("Conseguida"))" : "\(min(Int(done), mission.target)) / \(mission.target)"
            let head = Theme.stack([Theme.label(kind, Theme.text(13, .bold), Theme.smoke), NSView(), Theme.label("+\(mission.reward)", Theme.text(13, .heavy), Theme.amber)], 6, horizontal: true)
            return card([head, line(mission.title, 14, .bold), meter, line(status, 13, .semibold, complete ? Theme.good : Theme.smoke)])
        }, columns: wide ? 4 : 2)

        let solved = game.solvedPuzzles
        section("\(RideLanguage.tr("Retos de taller")) · \(solved.count)/\(RidePuzzle.all.count)")
        puzzleButtons = []
        grid(RidePuzzle.all.enumerated().map { i, puzzle in
            let done = solved.contains(puzzle.id)
            let missingBike = !game.progress.isUnlocked(.vehicle(puzzle.vehicle)), missingRoute = !game.progress.isUnlocked(.route(puzzle.route))
            let go = RideButton(done ? "Repetir" : "Empezar", kind: .secondary, size: 13) { [weak self] in self?.game.startPuzzle(puzzle) }
            go.setAccessibilityLabel("Empezar reto \(puzzle.title)")
            go.isEnabled = !missingBike && !missingRoute
            puzzleButtons.append(go)
            let status: String, colour: NSColor
            if done { status = "✓ Conseguido"; colour = Theme.good }
            else if missingBike { status = "Falta la moto: \(puzzle.vehicle.title)"; colour = Theme.smoke }
            else if missingRoute { status = "Falta la ruta \(BikePhysics.routeNames[puzzle.route])"; colour = Theme.smoke }
            else { status = "+\(puzzle.reward) monedas"; colour = Theme.amber }
            let picture = NSImageView(image: GarageThumbnails.image(for: puzzle.vehicle)); picture.imageScaling = .scaleProportionallyUpOrDown
            picture.widthAnchor.constraint(equalToConstant: 76).isActive = true; picture.heightAnchor.constraint(equalToConstant: 46).isActive = true
            let text = Theme.stack([line(puzzle.title, 14, .bold), line(status, 13, .semibold, colour)], 2)
            let top = Theme.stack([picture, text], 10, horizontal: true)
            let story = line("\(puzzle.story)", 13, .regular, Theme.smoke)
            go.widthAnchor.constraint(greaterThanOrEqualToConstant: 100).isActive = true
            let foot = Theme.stack([line("\(puzzle.vehicle.title) · \(BikePhysics.routeNames[puzzle.route])", 13, .semibold, Theme.smoke), NSView(), go], 8, horizontal: true)
            return card([top, story, foot], spacing: 8)
        }, columns: wide ? 3 : 2)
        firstControl = puzzleButtons.first { $0.isEnabled }

        let found = game.secretsFound
        section("\(RideLanguage.tr("Estrellas")) · \(found.count)/\(RideSecrets.all().count)")
        grid((0..<BikePhysics.routeCount).map { r in
            let n = RideSecrets.forRoute(r).filter { found.contains($0.id) }.count
            let stars = Theme.label(String(repeating: "★", count: n) + String(repeating: "☆", count: max(0, 3 - n)), Theme.text(22, .bold), Theme.amber)
            stars.setAccessibilityLabel("\(n) / 3")
            return card([line(BikePhysics.routeNames[r], 13, .bold), stars], spacing: 2)
        }, columns: wide ? 5 : 3)
        add(line("Cada ruta esconde tres estrellas sobre la carretera. Salta para alcanzarlas: dan 15 monedas.", 13, .medium, Theme.smoke))

        let earned = game.stats.earned
        section("\(RideLanguage.tr("Logros")) · \(earned.count)/\(RideAchievement.all.count)")
        grid(RideAchievement.all.map { a in
            let done = earned.contains(a.id)
            let head = line((done ? "✓ " : "") + RideLanguage.tr(a.title), 14, .bold, done ? Theme.good : Theme.cream)
            return card([head, line(a.detail, 13, .medium, Theme.smoke)], spacing: 2)
        }, columns: wide ? 3 : 2)

        section("En total")
        add(card(game.stats.summary.map { line($0, 13, .semibold) }, spacing: 6))
        needsLayout = true
    }
}

/// Spotlight entries for every vehicle and route, opened through wheelieride:// links.
enum RideSpotlight {
    static func index() {
        guard !CommandLine.arguments.contains(where: { $0.hasPrefix("--") }) else { return }
        var items = [CSSearchableItem]()
        for kind in BikeKind.allCases {
            let a = CSSearchableItemAttributeSet(contentType: .content); a.title = "\(kind.title) · Wheelie Ride"; a.contentDescription = "Sal a rodar con la \(kind.title)."
            items.append(CSSearchableItem(uniqueIdentifier: "wheelieride://start?vehicle=\(kind.rawValue)", domainIdentifier: "vehicles", attributeSet: a))
        }
        for (i, name) in BikePhysics.routeNames.enumerated() {
            let a = CSSearchableItemAttributeSet(contentType: .content); a.title = "Ruta \(name) · Wheelie Ride"; a.contentDescription = "Rueda por la ruta \(name)."
            items.append(CSSearchableItem(uniqueIdentifier: "wheelieride://start?route=\(i)", domainIdentifier: "routes", attributeSet: a))
        }
        CSSearchableIndex.default().indexSearchableItems(items) { _ in }
    }
}
