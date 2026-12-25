import Cocoa
import CoreSpotlight

/// Today's missions and the weekly one, as the lines shown under «Progreso».
extension RideView {
    var missionLines: [String] {
        let daily = missions.daily.enumerated().map { i, mission in
            "\(missions.isDone(daily: i) ? "✓" : "○") \(mission.title) · \(min(Int(missions.progress(daily: i)), mission.target))/\(mission.target) · +\(mission.reward)"
        }
        let week = missions.weekly
        return daily + ["\(missions.weeklyDone ? "✓" : "★") Semanal: \(week.title) · \(min(Int(missions.weeklyProgress), week.target))/\(week.target) · +\(week.reward)"]
    }
}

/// «Progreso»: coins, missions, records, stars and workshop challenges, in one window.
final class PilotCenter: NSObject {
    private let game: RideView
    let window: NSWindow
    private var onStart: () -> Void

    init(game: RideView, onStart: @escaping () -> Void) {
        self.game = game; self.onStart = onStart
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 520), styleMask: [.titled, .closable, .resizable], backing: .buffered, defer: false)
        window.title = "Progreso"; window.isReleasedWhenClosed = false; window.minSize = NSSize(width: 480, height: 400)
        super.init()
        let tabs = NSTabView()
        game.missions.refresh()
        for (title, view) in [("Resumen", summaryView()), ("Retos de taller", puzzleView()), ("Estrellas", secretsView())] {
            let item = NSTabViewItem(identifier: title); item.label = title; item.view = view; tabs.addTabViewItem(item)
        }
        window.contentView = tabs
        window.center()
    }

    private func textView(_ text: NSAttributedString) -> NSScrollView {
        let scroll = NSTextView.scrollableTextView(); scroll.hasVerticalScroller = true
        guard let tv = scroll.documentView as? NSTextView else { return scroll }
        tv.isEditable = false; tv.textContainerInset = NSSize(width: 14, height: 14); tv.textStorage?.setAttributedString(text)
        tv.setAccessibilityLabel("Contenido")
        return scroll
    }
    private func body(_ s: String, bold: Bool = false, color: NSColor = .labelColor, size: CGFloat = 13) -> NSAttributedString {
        let p = NSMutableParagraphStyle(); p.paragraphSpacing = 4
        return NSAttributedString(string: s, attributes: [.font: bold ? NSFont.systemFont(ofSize: size, weight: .semibold) : NSFont.systemFont(ofSize: size), .foregroundColor: color, .paragraphStyle: p])
    }

    var summaryText: String {
        let records = "Distancia \(Int(game.record)) m · caballito \(Int(game.best)) m · invertido \(String(format: "%.1f m", game.bestStoppie)) · \(Int(game.bestScore)) puntos"
        let earned = game.stats.earned
        let achievements = RideAchievement.all.map { "\(earned.contains($0.id) ? "✓" : "○") \($0.title) — \($0.detail)" }
        var lines = ["\(game.progress.wallet) monedas"]
        if let next = game.nextVehicle {
            let missing = RideUnlock.vehicle(next).cost - game.progress.wallet
            lines.append(missing > 0 ? "\(next.title) · te faltan \(missing) monedas" : "\(next.title) · ya puedes comprarla")
        }
        return (lines + ["", "MISIONES"] + game.missionLines + ["", "RÉCORDS CON ESTOS AJUSTES", records, ""] + game.stats.summary
                + ["", "LOGROS (\(earned.count)/\(RideAchievement.all.count))"] + achievements).joined(separator: "\n")
    }
    private func summaryView() -> NSView {
        let out = NSMutableAttributedString()
        for (i, line) in summaryText.components(separatedBy: "\n").enumerated() {
            let heading = line == "MISIONES" || line == "RÉCORDS CON ESTOS AJUSTES" || line.hasPrefix("LOGROS (")
            out.append(body(RideLanguage.tr(line) + "\n", bold: i == 0 || heading, size: i == 0 ? 22 : 13))
        }
        return textView(out)
    }

    private func puzzleView() -> NSView {
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 14
        stack.edgeInsets = NSEdgeInsets(top: 16, left: 18, bottom: 16, right: 18)
        let solved = game.solvedPuzzles
        let head = NSTextField(wrappingLabelWithString: "Cada reto fija moto, ruta y ajuste de suspensión. Cumple el objetivo para ganar monedas (\(solved.count)/\(RidePuzzle.all.count) resueltos).")
        head.font = .systemFont(ofSize: 12); head.textColor = .secondaryLabelColor; head.preferredMaxLayoutWidth = 500; stack.addArrangedSubview(head)
        for (i, p) in RidePuzzle.all.enumerated() {
            let title = NSTextField(labelWithString: (solved.contains(p.id) ? "✓ " : "") + p.title + "  ·  +\(p.reward)")
            title.font = .systemFont(ofSize: 13, weight: .semibold)
            let story = NSTextField(wrappingLabelWithString: "\(p.story)\n\(p.vehicle.title) · \(BikePhysics.routeNames[p.route]) · \(p.challenge.title)")
            story.font = .systemFont(ofSize: 11); story.textColor = .secondaryLabelColor; story.preferredMaxLayoutWidth = 380
            let go = NSButton(title: solved.contains(p.id) ? "Repetir" : "Empezar", target: self, action: #selector(startPuzzle(_:))); go.tag = i; go.bezelStyle = .rounded
            go.setAccessibilityLabel("Empezar reto \(p.title)")
            let text = NSStackView(views: [title, story]); text.orientation = .vertical; text.alignment = .leading; text.spacing = 2
            let row = NSStackView(views: [text, go]); row.orientation = .horizontal; row.alignment = .centerY; row.distribution = .fill
            go.setContentHuggingPriority(.required, for: .horizontal)
            stack.addArrangedSubview(row); row.widthAnchor.constraint(equalToConstant: 520).isActive = true
        }
        let scroll = NSScrollView(); scroll.hasVerticalScroller = true; scroll.documentView = stack; scroll.drawsBackground = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        return scroll
    }
    @objc private func startPuzzle(_ s: NSButton) {
        guard RidePuzzle.all.indices.contains(s.tag) else { return }
        window.orderOut(nil); game.startPuzzle(RidePuzzle.all[s.tag]); onStart()
    }

    private func secretsView() -> NSView {
        let found = game.secretsFound, out = NSMutableAttributedString()
        out.append(body("Estrellas ocultas · \(found.count)/\(RideSecrets.all().count)\n\n", bold: true, size: 16))
        out.append(body("Cada ruta esconde tres estrellas sobre la carretera. Salta para alcanzarlas: dan 15 monedas.\n\n", color: .secondaryLabelColor, size: 12))
        for route in 0..<BikePhysics.routeCount {
            let n = RideSecrets.forRoute(route).filter { found.contains($0.id) }.count
            out.append(body("\(BikePhysics.routeNames[route]): \(String(repeating: "★", count: n))\(String(repeating: "☆", count: 3 - n))\n"))
        }
        return textView(out)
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
