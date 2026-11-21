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

/// "Accesibilidad y controles": system-aware accessibility options, assists, feedback and key remapping.
final class AccessibilitySheet {
    private let game: RideView, done: () -> Void
    let panel: NSPanel
    private var captureButtons = [RideAction: KeyCaptureButton]()
    private let labels: [(RideAction, String)] = [(.throttle, "Acelerar"), (.brake, "Frenos"), (.leanBack, "Levantar (caballito)"), (.leanForward, "Peso delante"), (.jump, "Saltar"),
                                                  (.stunt, "Voltereta"), (.stoppie, "Invertido"), (.frontBrake, "Freno delantero"), (.rearBrake, "Freno trasero"), (.noHands, "Sin manos"), (.spin, "Giro 360°"), (.superman, "Superman")]

    init(game: RideView, done: @escaping () -> Void) {
        self.game = game; self.done = done
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 520, height: 600), styleMask: [.titled], backing: .buffered, defer: false)
        panel.title = "Accesibilidad y controles"
        build()
    }
    private func check(_ title: String, _ on: Bool, _ help: String, _ action: @escaping (Bool) -> Void) -> NSView {
        let b = ClosureButton(checkboxWithTitle: title, target: nil, action: nil)
        b.state = on ? .on : .off; b.handler = { action($0.state == .on) }; b.setAccessibilityHelp(help); b.toolTip = help
        return b
    }
    private func heading(_ t: String) -> NSTextField { let l = NSTextField(labelWithString: t); l.font = .systemFont(ofSize: 13, weight: .semibold); return l }
    private var settingsPane: NSView!, keysPane: NSView!
    private var advancedBody: NSStackView!, advancedButton: NSButton!
    private static let advancedKey = "acc.advancedOpen"
    private func popup(_ items: [String], selected: Int, label: String, help: String? = nil, action: Selector) -> NSPopUpButton {
        let p = NSPopUpButton(frame: .zero, pullsDown: false); p.addItems(withTitles: items); p.selectItem(at: max(0, min(items.count - 1, selected)))
        p.setAccessibilityLabel(label); if let help { p.setAccessibilityHelp(help) }
        p.target = self; p.action = action; return p
    }
    private func build() {
        let content = NSView(); panel.contentView = content
        let title = NSTextField(labelWithString: "Accesibilidad y controles"); title.font = .systemFont(ofSize: 20, weight: .bold)
        let tabs = NSSegmentedControl(labels: ["Ajustes", "Teclas"].map { RideLanguage.tr($0) }, trackingMode: .selectOne, target: self, action: #selector(tabChanged(_:)))
        tabs.selectedSegment = 0; tabs.setAccessibilityLabel("Sección")
        settingsPane = buildSettings(); keysPane = buildKeys(); keysPane.isHidden = true
        let ok = NSButton(title: "Listo", target: self, action: #selector(close)); ok.bezelStyle = .rounded; ok.keyEquivalent = "\r"; ok.bezelColor = .controlAccentColor
        for view in [title, tabs, settingsPane!, keysPane!, ok] { view.translatesAutoresizingMaskIntoConstraints = false; content.addSubview(view) }
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), title.topAnchor.constraint(equalTo: content.topAnchor, constant: 22),
            tabs.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 28), tabs.topAnchor.constraint(equalTo: title.bottomAnchor, constant: 12),
            tabs.widthAnchor.constraint(equalToConstant: 180),
            ok.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -26), ok.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -18), ok.widthAnchor.constraint(equalToConstant: 96)
        ])
        for pane in [settingsPane!, keysPane!] {
            NSLayoutConstraint.activate([
                pane.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 22), pane.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -22),
                pane.topAnchor.constraint(equalTo: tabs.bottomAnchor, constant: 12), pane.bottomAnchor.constraint(equalTo: ok.topAnchor, constant: -12)
            ])
        }
    }
    func uiShowTab(_ index: Int) { settingsPane.isHidden = index != 0; keysPane.isHidden = index != 1 }
    @objc private func tabChanged(_ s: NSSegmentedControl) { settingsPane.isHidden = s.selectedSegment != 0; keysPane.isHidden = s.selectedSegment != 1 }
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
    /// What most people need is always in view; the fine-tuning folds under «Avanzado».
    private func buildSettings() -> NSView {
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        let note = NSTextField(wrappingLabelWithString: "Los ajustes del sistema (Reducir movimiento, Aumentar contraste, Diferenciar sin color) se respetan siempre; aquí puedes activarlos solo para el juego. La dificultad se elige en el taller.")
        note.font = .systemFont(ofSize: 11); note.textColor = .secondaryLabelColor; note.preferredMaxLayoutWidth = 440; stack.addArrangedSubview(note)
        stack.addArrangedSubview(popup(["Idioma: automático (sistema)", "Idioma: español", "Idioma: English"], selected: ["auto", "es", "en"].firstIndex(of: RideLanguage.resolvedPreference(game.prefs)) ?? 0,
                                       label: "Idioma", help: "Se aplica al volver a abrir el juego.", action: #selector(languageChanged(_:))))
        stack.addArrangedSubview(check("Reducir movimiento (sin zoom de cámara, menos polvo, sin relámpagos)", game.access.reduceMotionApp, "Menos movimiento en pantalla.") { [game] in game.access.reduceMotionApp = $0; game.applyAccess() })
        stack.addArrangedSubview(check("Aumentar contraste del marcador", game.access.highContrastApp, "Placas oscuras tras los textos.") { [game] in game.access.highContrastApp = $0; game.applyAccess() })
        sizePopup = popup(["Texto del marcador: normal", "Texto del marcador: grande", "Texto del marcador: muy grande"], selected: RideAccess.textScales.firstIndex(of: game.access.textScale) ?? 0,
                          label: "Tamaño del texto del marcador", action: #selector(sizeChanged(_:)))
        stack.addArrangedSubview(sizePopup)

        advancedButton = NSButton(title: "Avanzado", target: self, action: #selector(toggleAdvanced))
        advancedButton.isBordered = false; advancedButton.imagePosition = .imageLeading; advancedButton.imageHugsTitle = true; advancedButton.alignment = .left
        advancedButton.contentTintColor = .controlAccentColor; advancedButton.setAccessibilityLabel("Avanzado")
        advancedButton.attributedTitle = NSAttributedString(string: RideLanguage.tr("Avanzado"), attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.controlAccentColor])
        stack.addArrangedSubview(advancedButton); stack.setCustomSpacing(14, after: sizePopup)

        let more = NSStackView(); more.orientation = .vertical; more.alignment = .leading; more.spacing = 8
        more.addArrangedSubview(heading("Vista"))
        more.addArrangedSubview(check("No depender solo del color (símbolos ▲ ▼ ★ ⚠)", game.access.noColorOnlyApp, "Añade símbolos a los estados que usan color.") { [game] in game.access.noColorOnlyApp = $0; game.applyAccess() })
        more.addArrangedSubview(popup(["Colores: estándar", "Colores: aptos para daltonismo (azul y naranja)"], selected: game.access.palette, label: "Paleta de colores", action: #selector(paletteChanged(_:))))
        hintsPopup = popup(["Ayudas de teclas: siempre", "Ayudas de teclas: solo las primeras salidas", "Ayudas de teclas: nunca"], selected: game.access.hintsMode, label: "Ayudas de teclas", action: #selector(hintsChanged(_:)))
        more.addArrangedSubview(hintsPopup)
        more.addArrangedSubview(heading("Ritmo y ayudas"))
        more.addArrangedSubview(popup(["Velocidad del juego: 100 %", "Velocidad del juego: 80 %", "Velocidad del juego: 60 %"], selected: RideAccess.gameSpeeds.firstIndex(of: game.access.gameSpeed) ?? 0, label: "Velocidad del juego",
                                      help: "Más tiempo para reaccionar. Los récords siguen comparándose en tiempo de juego.", action: #selector(speedChanged(_:))))
        more.addArrangedSubview(check("Modo sencillo: gas y equilibrio automáticos", game.access.simpleMode, "El juego acelera y equilibra; tú frenas, saltas y haces trucos. Se suma a la dificultad elegida.") { [game] in game.access.simpleMode = $0; game.applyAccess() })
        more.addArrangedSubview(check("Equilibrio asistido (corrige caballito e invertido antes de caer)", game.access.autoBalance, "Empuja el peso del piloto para no volcar.") { [game] in game.access.autoBalance = $0; game.applyAccess() })
        more.addArrangedSubview(check("Ayuda automática tras caídas seguidas", game.access.dynamicAssist, "Activa el equilibrio asistido tras tres caídas cortas y lo retira al completar una buena vuelta. No actúa en Experto.") { [game] in game.access.dynamicAssist = $0; game.applyAccess() })
        more.addArrangedSubview(check("Cámara lenta al borde de la caída", game.access.slowMotion, "Un instante de cámara lenta cuando el caballito llega al límite. Se desactiva con Reducir movimiento.") { [game] in game.access.slowMotion = $0; game.applyAccess() })
        more.addArrangedSubview(check("Tono de equilibrio (sube con el ángulo del caballito)", game.access.balanceTone, "Un sonido que sube de tono con el caballito y vibra cerca del límite, para jugar sin mirar.") { [game] in game.access.balanceTone = $0; game.applyAccess() })
        more.addArrangedSubview(check("Frases del comentarista", game.access.commentary, "Frases breves tras caídas y buenas rachas.") { [game] in game.access.commentary = $0; game.applyAccess() })
        more.addArrangedSubview(heading("Sensaciones"))
        more.addArrangedSubview(check("Háptica del trackpad", game.access.haptics, "Pulso al aterrizar, en el punto de equilibrio y al caer.") { [game] in game.access.haptics = $0; game.applyAccess() })
        let padName = game.feedback.controllerName.map { "Mando de juego (\($0) conectado)" } ?? "Mando de juego (ninguno conectado)"
        more.addArrangedSubview(check(padName, game.access.gamepad, "RT acelera, LT/B frenan, stick o cruceta inclinan, X salta, Y voltereta, LB invertido, RB sin manos, Menú pausa.") { [game] in game.access.gamepad = $0; game.applyAccess() })
        advancedBody = more; stack.addArrangedSubview(more)
        setAdvanced(game.prefs.bool(forKey: Self.advancedKey))
        return scrollingStack(stack)
    }
    private func setAdvanced(_ open: Bool) {
        advancedBody.isHidden = !open
        advancedButton.image = NSImage(systemSymbolName: open ? "chevron.down" : "chevron.right", accessibilityDescription: open ? "Plegar" : "Desplegar")?.withSymbolConfiguration(.init(pointSize: 8, weight: .bold))
        advancedButton.setAccessibilityValue(open ? "desplegada" : "plegada")
    }
    @objc private func toggleAdvanced() { let open = advancedBody.isHidden; setAdvanced(open); game.prefs.set(open, forKey: Self.advancedKey) }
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
