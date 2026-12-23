import Cocoa

/// Pause and result overlay: native panel, buttons and the result text.
extension RideView {
    func buildStateOverlay() {
        let dim=RideDimView(frame:bounds); dim.autoresizingMask=[.width,.height]; stateOverlay=dim; addSubview(dim)
        // Liquid Glass where the system has it; the classic HUD material otherwise.
        let inner=NSView()
        if #available(macOS 26.0, *) {
            let glass=NSGlassEffectView(); glass.cornerRadius=30; glass.contentView=inner; statePanel=glass
        } else {
            let effect=NSVisualEffectView(); effect.material = .hudWindow; effect.blendingMode = .withinWindow; effect.state = .active
            effect.wantsLayer=true; effect.layer?.cornerRadius=26; effect.addSubview(inner); statePanel=effect
            inner.translatesAutoresizingMaskIntoConstraints=false
            NSLayoutConstraint.activate([inner.leadingAnchor.constraint(equalTo:effect.leadingAnchor),inner.trailingAnchor.constraint(equalTo:effect.trailingAnchor),inner.topAnchor.constraint(equalTo:effect.topAnchor),inner.bottomAnchor.constraint(equalTo:effect.bottomAnchor)])
        }
        statePanel.translatesAutoresizingMaskIntoConstraints=false; dim.addSubview(statePanel)
        func label(_ size:Double,_ weight:NSFont.Weight,_ color:NSColor) -> NSTextField {
            let field=NSTextField(wrappingLabelWithString:""); field.font = .systemFont(ofSize:size,weight:weight); field.textColor=color; field.alignment = .center; field.isSelectable=false; return field
        }
        stateEyebrow=label(13,.semibold,.secondaryLabelColor); stateTitle=label(30,.bold,.labelColor); stateSubtitle=label(15,.medium,.secondaryLabelColor)
        stateTip=label(17,.semibold,.labelColor); stateDetail=label(13,.regular,.secondaryLabelColor); unlockBar=RideUnlockBar()
        continueButton=NSButton(title:"Continuar",target:self,action:#selector(resumeAction)); continueButton.bezelStyle = .rounded; continueButton.controlSize = .large; if #available(macOS 26.0,*) { continueButton.controlSize = .extraLarge }; continueButton.keyEquivalent="\r"; continueButton.bezelColor = .controlAccentColor
        retryButton=NSButton(title:"Reiniciar ruta",target:self,action:#selector(retryAction)); retryButton.bezelStyle = .rounded; retryButton.controlSize = .large; if #available(macOS 26.0,*) { retryButton.controlSize = .extraLarge }
        homeButton=NSButton(title:"Volver al taller",target:self,action:#selector(garageAction)); homeButton.bezelStyle = .rounded
        controlsView=RideControlsView()
        tricksButton=NSButton(title:"Trucos ›",target:self,action:#selector(toggleTricks)); tricksButton.isBordered=false; tricksButton.font = .systemFont(ofSize:13,weight:.semibold); tricksButton.contentTintColor = NSColor(hex:0xFFB020)
        let stack=NSStackView(views:[stateEyebrow,stateTitle,stateSubtitle,stateTip,stateDetail,controlsView,tricksButton,continueButton,retryButton,unlockBar,homeButton]); stack.orientation = .vertical; stack.spacing=12; stack.alignment = .centerX; inner.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints=false
        stack.setCustomSpacing(2,after:stateEyebrow); stack.setCustomSpacing(0,after:stateTitle); stack.setCustomSpacing(20,after:stateSubtitle); stack.setCustomSpacing(18,after:stateDetail)
        panelCentred=statePanel.centerXAnchor.constraint(equalTo:dim.centerXAnchor)
        panelTrailing=statePanel.trailingAnchor.constraint(equalTo:dim.trailingAnchor,constant:-32)
        homeWide=homeButton.widthAnchor.constraint(equalTo:stack.widthAnchor)
        retryHeight=retryButton.heightAnchor.constraint(equalToConstant:40)
        NSLayoutConstraint.activate([panelCentred,statePanel.centerYAnchor.constraint(equalTo:dim.centerYAnchor),statePanel.widthAnchor.constraint(equalToConstant:360),stack.leadingAnchor.constraint(equalTo:inner.leadingAnchor,constant:30),stack.trailingAnchor.constraint(equalTo:inner.trailingAnchor,constant:-30),stack.topAnchor.constraint(equalTo:inner.topAnchor,constant:28),stack.bottomAnchor.constraint(equalTo:inner.bottomAnchor,constant:-24),continueButton.widthAnchor.constraint(equalTo:stack.widthAnchor),retryButton.widthAnchor.constraint(equalTo:stack.widthAnchor),unlockBar.widthAnchor.constraint(equalTo:stack.widthAnchor),stateDetail.widthAnchor.constraint(equalTo:stack.widthAnchor),stateTip.widthAnchor.constraint(equalTo:stack.widthAnchor),stateSubtitle.widthAnchor.constraint(equalTo:stack.widthAnchor),controlsView.widthAnchor.constraint(equalTo:stack.widthAnchor)])
        dim.isHidden=true
    }
    @objc func resumeAction() { pause(); window?.makeFirstResponder(self) }
    @objc func retryAction() { start() }
    @objc func garageAction() { garage() }
    @objc func toggleTricks() { showingTricks.toggle(); showControls(); window?.makeFirstResponder(self) }
    func showControls() {
        controlsView.show(showingTricks ? trickControls : basicControls,columns:showingTricks ? 2 : 1)
        tricksButton.title = showingTricks ? "‹ Controles" : "Trucos ›"
    }
    /// The one thing to change next time, from the way the run ended.
    func tipForCrash(landing:Bool)->String {
        func key(_ action:RideAction)->String { keyMap.codes(action).last.map(RideKeyMap.name(for:)) ?? "" }
        if elapsed-lastObstacleHit<1.5 { return "Salta antes del obstáculo (\(key(.jump)))" }
        if landing { return "Nivela la moto antes de aterrizar" }
        if bike.angle>0.5 { return "Suelta \(key(.leanBack)) un poco antes" }
        if bike.angle < -0.4 { return "Suelta el freno un poco antes" }
        return "Entra con menos velocidad"
    }
    /// The cheapest vehicle still locked: what the coins of this run were for.
    var nextVehicle:BikeKind? {
        BikeKind.allCases.filter { !progress.isUnlocked(.vehicle($0)) }.min { RideUnlock.vehicle($0).cost<RideUnlock.vehicle($1).cost }
    }
    func updateStateOverlay() {
        stateOverlay.isHidden = mode != .paused && mode != .result
        let result = mode == .result
        continueButton.isHidden = mode != .paused
        panelCentred.isActive=false; panelTrailing.isActive=false
        (result ? panelTrailing : panelCentred)?.isActive=true           // on the right, so the fall stays in sight
        for view in [stateEyebrow,stateSubtitle,stateTip,unlockBar,controlsView,tricksButton] as [NSView] { view.isHidden=true }
        if mode != .paused { showingTricks=false }
        (stateTitle.superview as? NSStackView)?.setCustomSpacing(result ? 0 : 16,after:stateTitle)
        retryButton.title = result ? "Otra vez  ↵" : "Reiniciar ruta"
        retryButton.keyEquivalent = result ? "\r" : ""
        retryButton.isBordered = !result
        retryButton.wantsLayer=true; retryButton.layer?.cornerRadius = result ? 20 : 0
        retryButton.layer?.backgroundColor = result ? NSColor(hex:0xFFB020).cgColor : nil
        retryHeight.isActive=result
        if result { retryButton.attributedTitle=NSAttributedString(string:RideLanguage.tr("Otra vez  ↵"),attributes:[.font:NSFont.systemFont(ofSize:16,weight:.bold),.foregroundColor:NSColor(white:0.1,alpha:1),.paragraphStyle:{ let p=NSMutableParagraphStyle(); p.alignment = .center; return p }()]) }
        homeButton.title = result ? "Taller" : "Volver al taller"
        homeButton.controlSize = result ? .small : .large
        homeWide.isActive = !result
        guard result else {
            stateTitle.font = .systemFont(ofSize:30,weight:.bold); stateTitle.stringValue="En pausa"
            stateDetail.stringValue=""; stateDetail.isHidden=true
            showControls(); controlsView.isHidden=false; tricksButton.isHidden=false
            return
        }
        // The big figure: the wheelie, or the ground covered when there was none.
        let wheelie=bike.bestWheelie, metres=wheelie>=1 ? wheelie : bike.distance
        let rounded=NSFont.systemFont(ofSize:72,weight:.bold).fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor:$0,size:72) }
        stateTitle.font=rounded ?? .systemFont(ofSize:72,weight:.bold); stateTitle.stringValue="\(Int(metres)) m"
        stateEyebrow.stringValue="Ruta completada"; stateEyebrow.isHidden = !bike.finished
        stateSubtitle.isHidden=false; stateSubtitle.textColor = .secondaryLabelColor
        if wheelie<1 { stateSubtitle.stringValue="recorridos" }
        else if wheelie>runStartBest && runStartBest>=1 { stateSubtitle.stringValue="¡Nuevo récord de caballito!"; stateSubtitle.textColor = .systemYellow }
        else if Int(runStartBest)>Int(wheelie) { stateSubtitle.stringValue="de caballito · a \(Int(runStartBest)-Int(wheelie)) m de tu récord" }
        else { stateSubtitle.stringValue="de caballito" }
        if !bike.finished && !crashTip.isEmpty { stateTip.stringValue=crashTip; stateTip.isHidden=false }
        // A few quiet lines; anything that is zero is left out.
        var lines:[String]=[]
        var tally:[String]=[]
        if score.total>0 { tally.append("\(score.total) puntos") }
        if lastReward>0 { tally.append("+\(lastReward) monedas") }
        if !tally.isEmpty { lines.append(tally.joined(separator:" · ")) }
        if !rivalRuns.isEmpty {
            var line=bike.finished ? "Posición \(racePosition)/\(rivalRuns.count+1)" : "Te caíste en la posición \(racePosition)/\(rivalRuns.count+1)"
            if challengeKind == .race && challenges.completed { line+=" · ¡Ganaste a tu rival!" }
            else if challengeKind == .circuit && challenges.completed { line+=" · ¡podio!" }
            lines.append(line)
        }
        if challengeKind != .free && challengeKind != .race && challengeKind != .circuit && challengeKind != .tutorial && challengeKind != .endless { lines.append(challenges.progressText) }
        let rewards=["Logro","Misión","Premio","Reto","Tutorial"]
        let notes=runNotes.filter { n in rewards.contains { n.hasPrefix($0) } }+runNotes.filter { n in !rewards.contains { n.hasPrefix($0) } }
        lines+=notes.prefix(3)
        stateDetail.stringValue=lines.joined(separator:"\n"); stateDetail.isHidden=lines.isEmpty
        if let next=nextVehicle {
            unlockBar.show(name:next.title,wallet:progress.wallet,cost:RideUnlock.vehicle(next).cost); unlockBar.isHidden=false
        }
    }
}

/// How close the next vehicle is: its name, the coins still missing and a bar.
final class RideUnlockBar:NSView {
    private let label=NSTextField(labelWithString:"")
    private var fraction=0.0
    override init(frame:NSRect) {
        super.init(frame:frame)
        label.font = .systemFont(ofSize:13,weight:.medium); label.alignment = .center; label.textColor = .labelColor
        label.translatesAutoresizingMaskIntoConstraints=false; addSubview(label)
        NSLayoutConstraint.activate([label.topAnchor.constraint(equalTo:topAnchor),label.leadingAnchor.constraint(equalTo:leadingAnchor),label.trailingAnchor.constraint(equalTo:trailingAnchor),heightAnchor.constraint(equalToConstant:30)])
    }
    required init?(coder:NSCoder) { nil }
    var text:String { label.stringValue }
    func show(name:String,wallet:Int,cost:Int) {
        fraction=max(0,min(1,Double(wallet)/Double(max(1,cost))))
        label.stringValue = wallet>=cost ? "\(name) · ya puedes comprarla" : "\(name) · te faltan \(cost-wallet) monedas"
        needsDisplay=true
    }
    override func draw(_ dirtyRect:NSRect) {
        let track=NSRect(x:0,y:2,width:bounds.width,height:6)
        NSColor.labelColor.withAlphaComponent(0.18).setFill(); NSBezierPath(roundedRect:track,xRadius:3,yRadius:3).fill()
        NSColor(hex:0xFFB020).setFill(); NSBezierPath(roundedRect:NSRect(x:0,y:2,width:max(6,track.width*fraction),height:6),xRadius:3,yRadius:3).fill()
    }
}

private final class RideDimView:NSView {
    override var isFlipped:Bool { true }
    override func draw(_ dirtyRect:NSRect) { NSColor.black.withAlphaComponent(0.28).setFill(); bounds.fill() }
}
