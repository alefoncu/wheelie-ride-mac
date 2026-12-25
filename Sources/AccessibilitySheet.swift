import Cocoa

/// A button that records the next key pressed, for remapping controls. Drawn as the key itself.
final class KeyCaptureButton: NSButton {
    var onKey: ((UInt16) -> Bool)?
    var idle = ""
    override var title: String { didSet { needsDisplay = true } }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { !isHiddenOrHasHiddenAncestor }
    override func keyDown(with event: NSEvent) {
        guard window?.firstResponder === self else { return }
        if title != "Pulsa una tecla…" && title != RideLanguage.tr("Pulsa una tecla…") {
            // Focused by Tab and not yet recording: Space or Return starts, Tab moves on.
            if [36, 76, 49].contains(event.keyCode) { performClick(nil) } else { super.keyDown(with: event) }
            return
        }
        if event.keyCode == 53 { title = idle; window?.makeFirstResponder(nil); return }
        if onKey?(event.keyCode) == false { NSSound.beep(); title = "Reservada"; return }
        window?.makeFirstResponder(nil)
    }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { if title == "Pulsa una tecla…" || title == RideLanguage.tr("Pulsa una tecla…") { title = idle }; needsDisplay = true; return true }
    override func draw(_ dirtyRect: NSRect) {
        let recording = window?.firstResponder === self
        var face = bounds.insetBy(dx: 2, dy: 2); face.size.height -= 3
        Theme.creamEdge.setFill(); NSBezierPath(roundedRect: face.offsetBy(dx: 0, dy: 3), xRadius: 6, yRadius: 6).fill()
        (recording ? Theme.amber : Theme.cream).setFill(); NSBezierPath(roundedRect: face, xRadius: 6, yRadius: 6).fill()
        Theme.draw(title, in: face.insetBy(dx: 6, dy: 0), font: Theme.text(13, .bold), colour: Theme.ink)
    }
}

/// «Ajustes» (⌘,): the game, accessibility and the keys, in one place.
final class AccessibilitySheet {
    private let game: RideView, done: () -> Void, soundChanged: () -> Void
    let panel: NSPanel
    private var captureButtons = [RideAction: KeyCaptureButton]()
    private let labels: [(RideAction, String)] = [(.throttle, "Acelerar"), (.brake, "Frenos"), (.leanBack, "Levantar (caballito)"), (.leanForward, "Peso delante"), (.jump, "Saltar"),
                                                  (.stunt, "Voltereta"), (.stoppie, "Invertido"), (.frontBrake, "Freno delantero"), (.rearBrake, "Freno trasero"), (.noHands, "Sin manos"), (.spin, "Giro 360°"), (.superman, "Superman")]

    init(game: RideView, soundChanged: @escaping () -> Void = {}, done: @escaping () -> Void) {
        self.game = game; self.done = done; self.soundChanged = soundChanged
        panel = EscapePanel(contentRect: NSRect(x: 0, y: 0, width: 560, height: 560), styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        panel.title = "Ajustes"; panel.titleVisibility = .hidden; panel.titlebarAppearsTransparent = true
        panel.appearance = NSAppearance(named: .darkAqua); panel.backgroundColor = Theme.panel
        panel.autorecalculatesKeyViewLoop = true
        (panel as? EscapePanel)?.onEscape = done
        build()
    }
    private func check(_ title: String, _ on: Bool, _ help: String, _ action: @escaping (Bool) -> Void) -> NSView {
        let toggle = RideToggle(title, help: help)
        toggle.isOn = on; toggle.onChange = action
        return toggle
    }
    private var panes: [NSView] = [], tabs: RideSegments!
    private func cycler(_ items: [String], selected: Int, label: String, help: String? = nil, change: @escaping (Int) -> Void) -> RideCycler {
        let c = RideCycler(items, label: label)
        c.index = max(0, min(items.count - 1, selected)); c.onChange = change
        if let help { c.toolTip = help; c.setAccessibilityHelp(help) }
        return c
    }
    private func build() {
        let content = NSView(); panel.contentView = content
        content.wantsLayer = true; content.layer?.backgroundColor = Theme.panel.cgColor   // its own ink, not the sheet material
        let title = Theme.label("AJUSTES", Theme.display(24))
        tabs = RideSegments(["Juego", "Accesibilidad", "Teclas"], label: "Sección")
        tabs.onChange = { [weak self] i in self?.uiShowTab(i) }
        panes = [buildGame(), buildAccessibility(), buildKeys()]; uiShowTab(0)
        let ok = RideButton("Listo", kind: .primary, size: 15) { [weak self] in self?.close() }; ok.keyEquivalent = "\r"
        for view in [title, tabs!] + panes + [ok] { view.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(view) }
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), title.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            tabs.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), tabs.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            tabs.widthAnchor.constraint(equalToConstant: 360),
            ok.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -26), ok.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -16),
            ok.widthAnchor.constraint(equalToConstant: 140), ok.heightAnchor.constraint(equalToConstant: 46),
            content.widthAnchor.constraint(equalToConstant: 560), content.heightAnchor.constraint(equalToConstant: 560)
        ])
        for pane in panes {
            NSLayoutConstraint.activate([
                pane.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 22), pane.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -22),
                pane.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 14), pane.bottomAnchor.constraint(equalTo: ok.topAnchor, constant: -10)
            ])
        }
    }
    func uiShowTab(_ index: Int) {
        for (i, pane) in panes.enumerated() { pane.isHidden = i != index }
        tabs.select(index)
    }
    var uiTab: Int { tabs.selected }
    private func scrollingStack(_ stack: NSStackView) -> NSScrollView {
        let scroll = HintScrollView(fade: Theme.panel); scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true; scroll.borderType = .noBorder
        let document = FlippedView(); scroll.documentView = document
        document.translatesAutoresizingMaskIntoConstraints = false; stack.translatesAutoresizingMaskIntoConstraints = false; document.addSubview(stack)
        NSLayoutConstraint.activate([
            document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            stack.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 6), stack.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -6),
            stack.topAnchor.constraint(equalTo: document.topAnchor, constant: 4), stack.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -8)
        ])
        return scroll
    }
    private func column(_ views: [NSView]) -> NSScrollView {
        let stack = Theme.stack(views, 8)
        for view in views { view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true }
        return scrollingStack(stack)
    }
    private func toggle(_ title: String, _ key: WritableKeyPath<RideAccess, Bool>, _ help: String) -> NSView {
        check(title, game.access[keyPath: key], help) { [game] in game.access[keyPath: key] = $0; game.applyAccess() }
    }
    private func buildGame() -> NSView {
        let padName = game.feedback.controllerName.map { "Mando de juego (\($0) conectado)" } ?? "Mando de juego (ninguno conectado)"
        return column([
            cycler(["Idioma: automático (sistema)", "Idioma: español", "Idioma: English"], selected: ["auto", "es", "en"].firstIndex(of: RideLanguage.resolvedPreference(game.prefs)) ?? 0,
                   label: "Idioma", help: "Se aplica al volver a abrir el juego.") { [game] i in game.prefs.set(["auto", "es", "en"][i], forKey: RideLanguage.preferenceKey) },
            check("Sonido", game.sound, "Motor, efectos y ambiente.") { [weak self] on in
                guard let self else { return }
                self.game.sound = on; self.game.audio.enabled = on; self.game.prefs.set(on, forKey: "sound"); self.soundChanged()
            },
            cycler(["Indicaciones: siempre", "Indicaciones: hasta que hagas el gesto", "Indicaciones: nunca"], selected: game.access.hintsMode, label: "Indicaciones en marcha") { [game] i in game.access.hintsMode = i; game.applyAccess() },
            toggle("Frases del comentarista", \.commentary, "Una frase breve en el resultado."),
            toggle("Háptica del trackpad", \.haptics, "Pulso al aterrizar, en el punto de equilibrio y al caer."),
            toggle(padName, \.gamepad, "RT acelera, LT/B frenan, stick o cruceta inclinan, X salta, Y voltereta, LB invertido, RB sin manos, Menú pausa.")
        ])
    }
    private func buildAccessibility() -> NSView {
        let note = Theme.label("Los ajustes del sistema (Reducir movimiento, Aumentar contraste, Diferenciar sin color) se respetan siempre; aquí puedes activarlos solo para el juego. La dificultad se elige en el taller.", Theme.text(13, .medium), Theme.smoke, wraps: true)
        note.preferredMaxLayoutWidth = 490
        return column([
            note,
            Theme.heading("Vista"),
            toggle("Reducir movimiento (sin zoom de cámara, menos polvo, sin relámpagos)", \.reduceMotionApp, "Menos movimiento en pantalla."),
            toggle("Aumentar contraste del marcador", \.highContrastApp, "Placas oscuras tras los textos."),
            toggle("No depender solo del color (símbolos ▲ ▼ ★ ⚠)", \.noColorOnlyApp, "Añade símbolos a los estados que usan color."),
            cycler(["Texto del marcador: normal", "Texto del marcador: grande", "Texto del marcador: muy grande"], selected: RideAccess.textScales.firstIndex(of: game.access.textScale) ?? 0,
                   label: "Tamaño del texto del marcador") { [game] i in game.access.textScale = RideAccess.textScales[i]; game.applyAccess() },
            cycler(["Colores: estándar", "Colores: aptos para daltonismo (azul y naranja)"], selected: game.access.palette, label: "Paleta de colores") { [game] i in game.access.palette = i; game.applyAccess() },
            Theme.heading("Ritmo y ayudas"),
            cycler(["Velocidad del juego: 100 %", "Velocidad del juego: 80 %", "Velocidad del juego: 60 %"], selected: RideAccess.gameSpeeds.firstIndex(of: game.access.gameSpeed) ?? 0, label: "Velocidad del juego",
                   help: "Más tiempo para reaccionar. Los récords siguen comparándose en tiempo de juego.") { [game] i in game.access.gameSpeed = RideAccess.gameSpeeds[i]; game.applyAccess() },
            toggle("Equilibrio asistido (corrige caballito e invertido antes de caer)", \.autoBalance, "Empuja el peso del piloto para no volcar."),
            toggle("Ayuda automática tras caídas seguidas", \.dynamicAssist, "Activa el equilibrio asistido tras tres caídas cortas y lo retira al completar una buena vuelta. No actúa en Experto."),
            toggle("Cámara lenta al borde de la caída", \.slowMotion, "Un instante de cámara lenta cuando el caballito llega al límite. Se desactiva con Reducir movimiento."),
            toggle("Tono de equilibrio (sube con el ángulo del caballito)", \.balanceTone, "Un sonido que sube de tono con el caballito y vibra cerca del límite, para jugar sin mirar.")
        ])
    }
    /// The 12 remappable keys, on their own tab, and the fixed ones below.
    private func buildKeys() -> NSView {
        let stack = Theme.stack([], 6)
        stack.addArrangedSubview(Theme.label("Pulsa una tecla para cambiarla. Esc cancela.", Theme.text(13, .medium), Theme.smoke))
        for (action, name) in labels {
            let label = Theme.label(name, Theme.text(13.5)); label.widthAnchor.constraint(equalToConstant: 260).isActive = true
            let b = KeyCaptureButton(title: game.keyMap.label(action), target: self, action: #selector(capture(_:)))
            b.isBordered = false; b.idle = b.title; b.identifier = NSUserInterfaceItemIdentifier(action.rawValue); b.setAccessibilityLabel("Tecla de \(name)")
            b.widthAnchor.constraint(equalToConstant: 160).isActive = true; b.heightAnchor.constraint(equalToConstant: 30).isActive = true
            b.onKey = { [weak self] code in
                guard let self else { return true }
                guard self.game.keyMap.assign(action, key: code) else { return false }
                self.game.keyMap.save(self.game.prefs); self.refreshKeys(); return true
            }
            captureButtons[action] = b
            stack.addArrangedSubview(Theme.stack([label, b], 10, horizontal: true))
        }
        let reset = RideButton("Restaurar teclas", kind: .quiet, size: 13) { [weak self] in self?.resetKeys() }
        stack.addArrangedSubview(reset)
        stack.addArrangedSubview(Theme.heading("Teclas fijas"))
        for (key, name) in [("P · Esc", "Pausa"), ("R", "Reiniciar (mantener)"), ("Q · F", "Bajar y subir marcha"), ("C", "Elegir camino en una bifurcación"), ("↵", "Rodar, continuar u otra vez")] {
            let label = Theme.label(name, Theme.text(13.5)); label.widthAnchor.constraint(equalToConstant: 260).isActive = true
            stack.addArrangedSubview(Theme.stack([label, Theme.label(key, Theme.text(13.5, .bold), Theme.smoke)], 10, horizontal: true))
        }
        return scrollingStack(stack)
    }
    @objc private func capture(_ s: KeyCaptureButton) { s.title = "Pulsa una tecla…"; panel.makeFirstResponder(s) }
    private func refreshKeys() { for (a, b) in captureButtons { b.title = game.keyMap.label(a); b.idle = b.title } }
    private func resetKeys() { game.keyMap.reset(); game.keyMap.save(game.prefs); refreshKeys() }
    private func close() { done() }
}

/// Top-left origin, so a scroll view starts at the first row.
final class FlippedView: NSView { override var isFlipped: Bool { true } }

/// Escape closes the sheet, like «Listo».
private final class EscapePanel: NSPanel {
    var onEscape: (() -> Void)?
    override func cancelOperation(_ sender: Any?) { onEscape?() }
}
