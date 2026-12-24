import Cocoa

/// A button that records the next key pressed, for remapping controls.
final class KeyCaptureButton: NSButton {
    var onKey: ((UInt16) -> Bool)?
    var idle = ""
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) {
        guard window?.firstResponder === self else { return }
        if event.keyCode == 53 { title = idle; window?.makeFirstResponder(nil); return }
        if onKey?(event.keyCode) == false { NSSound.beep(); title = "Reservada"; return }
        window?.makeFirstResponder(nil)
    }
    override func resignFirstResponder() -> Bool { if title == "Pulsa una tecla…" { title = idle }; return super.resignFirstResponder() }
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
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 520, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "Ajustes"
        build()
    }
    private func check(_ title: String, _ on: Bool, _ help: String, _ action: @escaping (Bool) -> Void) -> NSView {
        let b = ClosureButton(checkboxWithTitle: title, target: nil, action: nil)
        b.state = on ? .on : .off; b.handler = { action($0.state == .on) }; b.setAccessibilityHelp(help); b.toolTip = help
        return b
    }
    private func heading(_ t: String) -> NSTextField { let l = NSTextField(labelWithString: t); l.font = .systemFont(ofSize: 13, weight: .semibold); return l }
    private var panes: [NSView] = [], tabs: NSSegmentedControl!
    private func popup(_ items: [String], selected: Int, label: String, help: String? = nil, action: Selector) -> NSPopUpButton {
        let p = NSPopUpButton(frame: .zero, pullsDown: false); p.addItems(withTitles: items); p.selectItem(at: max(0, min(items.count - 1, selected)))
        p.setAccessibilityLabel(label); if let help { p.setAccessibilityHelp(help) }
        p.target = self; p.action = action; return p
    }
    private func build() {
        let content = NSView(); panel.contentView = content
        let title = NSTextField(labelWithString: "Ajustes"); title.font = .systemFont(ofSize: 20, weight: .bold)
        tabs = NSSegmentedControl(labels: ["Juego", "Accesibilidad", "Teclas"].map { RideLanguage.tr($0) }, trackingMode: .selectOne, target: self, action: #selector(tabChanged(_:)))
        tabs.selectedSegment = 0; tabs.setAccessibilityLabel("Sección")
        panes = [buildGame(), buildAccessibility(), buildKeys()]; uiShowTab(0)
        let ok = NSButton(title: "Listo", target: self, action: #selector(close)); ok.bezelStyle = .rounded; ok.keyEquivalent = "\r"; ok.bezelColor = .controlAccentColor
        for view in [title, tabs!] + panes + [ok] { view.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(view) }
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), title.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            tabs.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), tabs.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            tabs.widthAnchor.constraint(equalToConstant: 320),
            ok.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -26), ok.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -18), ok.widthAnchor.constraint(equalToConstant: 96)
        ])
        for pane in panes {
            NSLayoutConstraint.activate([
                pane.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 22), pane.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -22),
                pane.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 12), pane.bottomAnchor.constraint(equalTo: ok.topAnchor, constant: -12)
            ])
        }
    }
    func uiShowTab(_ index: Int) {
        for (i, pane) in panes.enumerated() { pane.isHidden = i != index }
        tabs.selectedSegment = index
    }
    var uiTab: Int { tabs.selectedSegment }
    @objc private func tabChanged(_ s: NSSegmentedControl) { uiShowTab(s.selectedSegment) }
    private func scrollingStack(_ stack: NSStackView) -> NSScrollView {
        let scroll = NSScrollView(); scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true; scroll.borderType = .noBorder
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
        let stack = NSStackView(views: views); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        return scrollingStack(stack)
    }
    private func toggle(_ title: String, _ key: WritableKeyPath<RideAccess, Bool>, _ help: String) -> NSView {
        check(title, game.access[keyPath: key], help) { [game] in game.access[keyPath: key] = $0; game.applyAccess() }
    }
    private func buildGame() -> NSView {
        hintsPopup = popup(["Indicaciones: siempre", "Indicaciones: hasta que hagas el gesto", "Indicaciones: nunca"], selected: game.access.hintsMode, label: "Indicaciones en marcha", action: #selector(hintsChanged(_:)))
        let padName = game.feedback.controllerName.map { "Mando de juego (\($0) conectado)" } ?? "Mando de juego (ninguno conectado)"
        return column([
            popup(["Idioma: automático (sistema)", "Idioma: español", "Idioma: English"], selected: ["auto", "es", "en"].firstIndex(of: RideLanguage.resolvedPreference(game.prefs)) ?? 0,
                  label: "Idioma", help: "Se aplica al volver a abrir el juego.", action: #selector(languageChanged(_:))),
            check("Sonido", game.sound, "Motor, efectos y ambiente.") { [weak self] on in
                guard let self else { return }
                self.game.sound = on; self.game.audio.enabled = on; self.game.prefs.set(on, forKey: "sound"); self.soundChanged()
            },
            hintsPopup,
            toggle("Frases del comentarista", \.commentary, "Una frase breve en el resultado."),
            toggle("Háptica del trackpad", \.haptics, "Pulso al aterrizar, en el punto de equilibrio y al caer."),
            toggle(padName, \.gamepad, "RT acelera, LT/B frenan, stick o cruceta inclinan, X salta, Y voltereta, LB invertido, RB sin manos, Menú pausa.")
        ])
    }
    private func buildAccessibility() -> NSView {
        let note = NSTextField(wrappingLabelWithString: "Los ajustes del sistema (Reducir movimiento, Aumentar contraste, Diferenciar sin color) se respetan siempre; aquí puedes activarlos solo para el juego. La dificultad se elige en el taller.")
        note.font = .systemFont(ofSize: 11); note.textColor = .secondaryLabelColor; note.preferredMaxLayoutWidth = 440
        sizePopup = popup(["Texto del marcador: normal", "Texto del marcador: grande", "Texto del marcador: muy grande"], selected: RideAccess.textScales.firstIndex(of: game.access.textScale) ?? 0,
                          label: "Tamaño del texto del marcador", action: #selector(sizeChanged(_:)))
        return column([
            note,
            heading("Vista"),
            toggle("Reducir movimiento (sin zoom de cámara, menos polvo, sin relámpagos)", \.reduceMotionApp, "Menos movimiento en pantalla."),
            toggle("Aumentar contraste del marcador", \.highContrastApp, "Placas oscuras tras los textos."),
            toggle("No depender solo del color (símbolos ▲ ▼ ★ ⚠)", \.noColorOnlyApp, "Añade símbolos a los estados que usan color."),
            sizePopup,
            popup(["Colores: estándar", "Colores: aptos para daltonismo (azul y naranja)"], selected: game.access.palette, label: "Paleta de colores", action: #selector(paletteChanged(_:))),
            heading("Ritmo y ayudas"),
            popup(["Velocidad del juego: 100 %", "Velocidad del juego: 80 %", "Velocidad del juego: 60 %"], selected: RideAccess.gameSpeeds.firstIndex(of: game.access.gameSpeed) ?? 0, label: "Velocidad del juego",
                  help: "Más tiempo para reaccionar. Los récords siguen comparándose en tiempo de juego.", action: #selector(speedChanged(_:))),
            toggle("Equilibrio asistido (corrige caballito e invertido antes de caer)", \.autoBalance, "Empuja el peso del piloto para no volcar."),
            toggle("Ayuda automática tras caídas seguidas", \.dynamicAssist, "Activa el equilibrio asistido tras tres caídas cortas y lo retira al completar una buena vuelta. No actúa en Experto."),
            toggle("Cámara lenta al borde de la caída", \.slowMotion, "Un instante de cámara lenta cuando el caballito llega al límite. Se desactiva con Reducir movimiento."),
            toggle("Tono de equilibrio (sube con el ángulo del caballito)", \.balanceTone, "Un sonido que sube de tono con el caballito y vibra cerca del límite, para jugar sin mirar.")
        ])
    }
    /// The 12 remappable keys, on their own tab.
    private func buildKeys() -> NSView {
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 6
        let note = NSTextField(wrappingLabelWithString: "Pulsa una tecla para cambiarla. Esc cancela."); note.font = .systemFont(ofSize: 11); note.textColor = .secondaryLabelColor
        stack.addArrangedSubview(note)
        for (action, name) in labels {
            let label = NSTextField(labelWithString: name); label.font = .systemFont(ofSize: 12); label.widthAnchor.constraint(equalToConstant: 200).isActive = true
            let b = KeyCaptureButton(title: game.keyMap.label(action), target: self, action: #selector(capture(_:)))
            b.bezelStyle = .rounded; b.controlSize = .small; b.idle = b.title; b.identifier = NSUserInterfaceItemIdentifier(action.rawValue); b.setAccessibilityLabel("Tecla de \(name)")
            b.widthAnchor.constraint(equalToConstant: 150).isActive = true
            b.onKey = { [weak self] code in
                guard let self else { return true }
                guard self.game.keyMap.assign(action, key: code) else { return false }
                self.game.keyMap.save(self.game.prefs); self.refreshKeys(); return true
            }
            captureButtons[action] = b
            let row = NSStackView(views: [label, b]); row.orientation = .horizontal; row.spacing = 10
            stack.addArrangedSubview(row)
        }
        let reset = NSButton(title: "Restaurar teclas", target: self, action: #selector(resetKeys)); reset.controlSize = .small
        stack.addArrangedSubview(reset); stack.setCustomSpacing(12, after: stack.arrangedSubviews[stack.arrangedSubviews.count - 2])
        return scrollingStack(stack)
    }
    private var sizePopup: NSPopUpButton!, hintsPopup: NSPopUpButton!
    @objc private func sizeChanged(_ s: NSPopUpButton) { game.access.textScale = RideAccess.textScales[max(0, s.indexOfSelectedItem)]; game.applyAccess() }
    @objc private func languageChanged(_ s: NSPopUpButton) { game.prefs.set(["auto", "es", "en"][max(0, s.indexOfSelectedItem)], forKey: RideLanguage.preferenceKey) }
    @objc private func paletteChanged(_ s: NSPopUpButton) { game.access.palette = s.indexOfSelectedItem; game.applyAccess() }
    @objc private func speedChanged(_ s: NSPopUpButton) { game.access.gameSpeed = RideAccess.gameSpeeds[max(0, s.indexOfSelectedItem)]; game.applyAccess() }
    @objc private func hintsChanged(_ s: NSPopUpButton) { game.access.hintsMode = s.indexOfSelectedItem; game.applyAccess() }
    @objc private func capture(_ s: KeyCaptureButton) { s.title = "Pulsa una tecla…"; panel.makeFirstResponder(s) }
    private func refreshKeys() { for (a, b) in captureButtons { b.title = game.keyMap.label(a); b.idle = b.title } }
    @objc private func resetKeys() { game.keyMap.reset(); game.keyMap.save(game.prefs); refreshKeys() }
    @objc private func close() { done() }
}

/// Top-left origin, so a scroll view starts at the first row.
final class FlippedView: NSView { override var isFlipped: Bool { true } }

/// A checkbox that reports its own state to a closure.
final class ClosureButton: NSButton {
    var handler: ((NSButton) -> Void)?
    override init(frame: NSRect) { super.init(frame: frame); wire() }
    required init?(coder: NSCoder) { super.init(coder: coder); wire() }
    convenience init(checkboxWithTitle t: String, target: AnyObject?, action: Selector?) { self.init(frame: .zero); setButtonType(.switch); title = t }
    private func wire() { target = self; action = #selector(fire) }
    @objc private func fire() { handler?(self) }
}
