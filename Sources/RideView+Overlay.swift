import Cocoa

/// Pause and results. Pause is a column down the left side; results is a plate across the bottom, so the fall stays in sight.
extension RideView {
    func buildStateOverlay() {
        let dim=RideDimView(frame:bounds); dim.autoresizingMask=[.width,.height]; dim.appearance=NSAppearance(named:.darkAqua); stateOverlay=dim; addSubview(dim)

        // Pause
        let pausePanel=RidePlate(); pausePanel.radius=0; pausePanel.edge=0; pausePanel.fillAlpha=0.96
        pausePanel.translatesAutoresizingMaskIntoConstraints=false; dim.addSubview(pausePanel); self.pausePanel=pausePanel
        let pauseTitle=Theme.label("EN PAUSA",Theme.display(30))
        pauseSubtitle=Theme.label("",Theme.text(13,.semibold),Theme.smoke)
        continueButton=RideButton("Continuar  ↵",kind:.primary,size:18) { [weak self] in self?.resumeAction() }; continueButton.keyEquivalent="\r"
        pauseRetry=RideButton("Reiniciar ruta",kind:.row,size:14) { [weak self] in self?.retryAction() }
        let settings=RideButton("Ajustes",kind:.row,size:14) { [weak self] in self?.onShowSettings?() }
        pauseHome=RideButton("Volver al taller",kind:.row,size:14) { [weak self] in self?.garageAction() }
        pauseButtons=[continueButton as! RideButton,pauseRetry,settings,pauseHome]
        controlsView=RideControlsView()
        tricksButton=RideButton("Trucos ›",kind:.quiet,size:13) { [weak self] in self?.toggleTricks() }
        controlsHeading=Theme.heading("Controles")
        let pauseStack=Theme.stack([pauseTitle,pauseSubtitle,continueButton,pauseRetry,settings,pauseHome,controlsHeading,controlsView,tricksButton],8)
        pauseStack.setCustomSpacing(0,after:pauseTitle); pauseStack.setCustomSpacing(18,after:pauseSubtitle); pauseStack.setCustomSpacing(22,after:pauseHome); pauseStack.setCustomSpacing(12,after:controlsView)
        pauseStack.translatesAutoresizingMaskIntoConstraints=false; pausePanel.addSubview(pauseStack)
        for view in [continueButton!,pauseRetry!,settings,pauseHome!,controlsView!,tricksButton!] as [NSView] { view.widthAnchor.constraint(equalTo:pauseStack.widthAnchor).isActive=true }
        continueButton.heightAnchor.constraint(equalToConstant:54).isActive=true
        for button in [pauseRetry!,settings,pauseHome!] { button.heightAnchor.constraint(equalToConstant:42).isActive=true }
        NSLayoutConstraint.activate([
            pausePanel.leadingAnchor.constraint(equalTo:dim.leadingAnchor),pausePanel.topAnchor.constraint(equalTo:dim.topAnchor),pausePanel.bottomAnchor.constraint(equalTo:dim.bottomAnchor),pausePanel.widthAnchor.constraint(equalToConstant:340),
            pauseStack.leadingAnchor.constraint(equalTo:pausePanel.leadingAnchor,constant:28),pauseStack.trailingAnchor.constraint(equalTo:pausePanel.trailingAnchor,constant:-28),pauseStack.topAnchor.constraint(equalTo:pausePanel.topAnchor,constant:44)])

        // Results
        let resultPanel=RidePlate(); resultPanel.radius=18; resultPanel.fillAlpha=0.96
        resultPanel.translatesAutoresizingMaskIntoConstraints=false; dim.addSubview(resultPanel); self.resultPanel=resultPanel
        stateEyebrow=Theme.label("",Theme.font(12.5,.heavy,.expanded),Theme.smoke)
        stateTitle=Theme.label("",Theme.figure(84))
        stateSubtitle=Theme.label("",Theme.text(14,.bold),Theme.cream,wraps:true)
        recordMeter=RideMeter(height:8)
        stateTip=Theme.label("",Theme.text(19,.heavy),Theme.cream,wraps:true)
        stateDetail=Theme.label("",Theme.text(13,.semibold),Theme.smoke,wraps:true)
        unlockBar=RideUnlockBar()
        buyButton=RideButton("Comprar",kind:.secondary,size:13) { [weak self] in self?.buyNextVehicle() }
        resultRetry=RideButton("Otra vez  ↵",kind:.primary,size:22) { [weak self] in self?.retryAction() }
        resultHome=RideButton("Taller  ·  esc",kind:.quiet,size:13) { [weak self] in self?.garageAction() }
        retryButton=resultRetry; homeButton=resultHome
        let figures=Theme.stack([stateEyebrow,stateTitle,stateSubtitle,recordMeter],2)
        figures.setCustomSpacing(8,after:stateSubtitle)
        let next=Theme.stack([unlockBar,buyButton],10,horizontal:true)
        let notes=Theme.stack([stateTip,stateDetail,next],8)
        let actions=Theme.stack([resultRetry,resultHome],10)
        for stack in [figures,notes,actions] { stack.translatesAutoresizingMaskIntoConstraints=false; resultPanel.addSubview(stack) }
        for view in [stateSubtitle!,recordMeter!] as [NSView] { view.widthAnchor.constraint(equalTo:figures.widthAnchor).isActive=true }
        for view in [stateTip!,stateDetail!,next] as [NSView] { view.widthAnchor.constraint(equalTo:notes.widthAnchor).isActive=true }
        for view in [resultRetry!,resultHome!] { view.widthAnchor.constraint(equalTo:actions.widthAnchor).isActive=true }
        resultRetry.heightAnchor.constraint(equalToConstant:66).isActive=true; resultHome.heightAnchor.constraint(equalToConstant:38).isActive=true
        buyButton.setContentHuggingPriority(.required,for:.horizontal)
        let wide=resultPanel.widthAnchor.constraint(equalTo:dim.widthAnchor,constant:-32); wide.priority = .defaultHigh
        NSLayoutConstraint.activate([
            wide,resultPanel.widthAnchor.constraint(lessThanOrEqualToConstant:1120),resultPanel.centerXAnchor.constraint(equalTo:dim.centerXAnchor),resultPanel.bottomAnchor.constraint(equalTo:dim.bottomAnchor,constant:-16),
            resultPanel.heightAnchor.constraint(greaterThanOrEqualToConstant:196),
            figures.leadingAnchor.constraint(equalTo:resultPanel.leadingAnchor,constant:26),figures.widthAnchor.constraint(equalToConstant:250),figures.centerYAnchor.constraint(equalTo:resultPanel.centerYAnchor),
            figures.topAnchor.constraint(greaterThanOrEqualTo:resultPanel.topAnchor,constant:16),
            notes.leadingAnchor.constraint(equalTo:figures.trailingAnchor,constant:28),notes.trailingAnchor.constraint(equalTo:actions.leadingAnchor,constant:-28),notes.centerYAnchor.constraint(equalTo:resultPanel.centerYAnchor),
            notes.topAnchor.constraint(greaterThanOrEqualTo:resultPanel.topAnchor,constant:16),
            actions.trailingAnchor.constraint(equalTo:resultPanel.trailingAnchor,constant:-24),actions.widthAnchor.constraint(equalToConstant:220),actions.centerYAnchor.constraint(equalTo:resultPanel.centerYAnchor)])
        dim.isHidden=true
    }
    @objc func resumeAction() { pause(); window?.makeFirstResponder(self) }
    @objc func retryAction() { start() }
    @objc func garageAction() { garage() }
    @objc func toggleTricks() { showingTricks.toggle(); showControls() }
    func showControls() {
        controlsView.show(showingTricks ? trickControls : basicControls,columns:1)
        controlsHeading.stringValue=showingTricks ? "TRUCOS" : "CONTROLES"
        tricksButton.title = showingTricks ? "‹ Controles" : "Trucos ›"
    }
    /// Up and down walk the pause menu.
    func movePauseFocus(_ step:Int) {
        guard mode == .paused else { return }
        let all=pauseButtons+[tricksButton as! RideButton]
        let current=all.firstIndex { window?.firstResponder === $0 } ?? (step>0 ? -1 : 0)
        window?.makeFirstResponder(all[(current+step+all.count)%all.count])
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
        pausePanel.isHidden = mode != .paused
        resultPanel.isHidden = !result
        retryButton = result ? resultRetry : pauseRetry
        homeButton = result ? resultHome : pauseHome
        continueButton.isHidden = mode != .paused
        continueButton.keyEquivalent = mode == .paused ? "\r" : ""
        resultRetry.keyEquivalent = result ? "\r" : ""
        (stateOverlay as? RideDimView)?.paused = mode == .paused
        if mode != .paused { showingTricks=false }
        if mode != .result { resultLift=0 }
        if mode == .paused {
            pauseSubtitle.stringValue="\(bike.kind.title) · \(BikePhysics.routeNames[max(0,min(BikePhysics.routeCount-1,bike.route))]) · \(Int(bike.distance)) m"
            showControls()
        }
        guard result else { return }
        // The big figure: the wheelie, or the ground covered when there was none.
        let wheelie=bike.bestWheelie, metres=wheelie>=1 ? wheelie : bike.distance
        stateTitle.stringValue="\(Int(metres)) m"
        stateEyebrow.stringValue=bike.finished ? "RUTA COMPLETADA" : "CAÍDA"
        var colour=Theme.cream
        if wheelie<1 { stateSubtitle.stringValue="recorridos" }
        else if wheelie>runStartBest && runStartBest>=1 { stateSubtitle.stringValue="★ ¡Nuevo récord de caballito!"; colour=Theme.amber }
        else if Int(runStartBest)>Int(wheelie) { stateSubtitle.stringValue="de caballito · a \(Int(runStartBest)-Int(wheelie)) m de tu récord" }
        else { stateSubtitle.stringValue="de caballito" }
        stateSubtitle.textColor=colour
        recordMeter.isHidden = wheelie<1 || runStartBest<1
        let top=max(runStartBest,wheelie,1)
        recordMeter.fraction=wheelie/top; recordMeter.mark=runStartBest/top
        recordMeter.setAccessibilityLabel("Récord de caballito \(Int(runStartBest)) m")
        stateTip.isHidden = bike.finished || crashTip.isEmpty
        stateTip.stringValue = stateTip.isHidden ? "" : crashTip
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
        // The daily mission closest to done: the reason for one more go.
        let open=missions.daily.indices.filter { !missions.isDone(daily:$0) }
        if let i=open.max(by:{ missions.progress(daily:$0)/Double(missions.daily[$0].target)<missions.progress(daily:$1)/Double(missions.daily[$1].target) }) {
            lines.append("Te queda: \(missions.daily[i].title) · \(Int(missions.progress(daily:i)))/\(missions.daily[i].target)")
        }
        stateDetail.stringValue=lines.joined(separator:"\n"); stateDetail.isHidden=lines.isEmpty
        unlockBar.isHidden=true; buyButton.isHidden=true
        if let next=nextVehicle {
            let cost=RideUnlock.vehicle(next).cost
            unlockBar.show(name:next.title,wallet:progress.wallet,cost:cost); unlockBar.isHidden=false
            buyButton.title="Comprar · \(cost)"; buyButton.isHidden=progress.wallet<cost
        }
        // Raise the road above the plate so the bike and the rider stay in sight.
        stateOverlay.layoutSubtreeIfNeeded(); updateGeometry()
        let clear=(bounds.height-resultPanel.frame.height-16-34)/max(0.1,viewportScale)
        resultLift=max(0,art.groundY+min(0,sceneHeight-690)-clear)
        needsDisplay=true
    }
}

/// How close the next vehicle is: its name, the coins still missing and a bar.
final class RideUnlockBar:NSView {
    private let label=Theme.label("",Theme.text(13,.bold))
    private let meter=RideMeter(height:8)
    override init(frame:NSRect) {
        super.init(frame:frame)
        for view in [label,meter] as [NSView] { view.translatesAutoresizingMaskIntoConstraints=false; addSubview(view) }
        NSLayoutConstraint.activate([label.topAnchor.constraint(equalTo:topAnchor),label.leadingAnchor.constraint(equalTo:leadingAnchor),label.trailingAnchor.constraint(equalTo:trailingAnchor),
            meter.topAnchor.constraint(equalTo:label.bottomAnchor,constant:4),meter.leadingAnchor.constraint(equalTo:leadingAnchor),meter.trailingAnchor.constraint(equalTo:trailingAnchor),meter.bottomAnchor.constraint(equalTo:bottomAnchor)])
        setContentHuggingPriority(.defaultLow,for:.horizontal)
    }
    required init?(coder:NSCoder) { nil }
    var text:String { label.stringValue }
    func show(name:String,wallet:Int,cost:Int) {
        meter.fraction=max(0,min(1,Double(wallet)/Double(max(1,cost))))
        meter.setAccessibilityLabel(name)
        label.stringValue = wallet>=cost ? "\(name) · ya te llega" : "\(name) · te faltan \(cost-wallet) monedas"
    }
}

private final class RideDimView:NSView {
    var paused=false { didSet { needsDisplay=true } }
    override var isFlipped:Bool { true }
    override func draw(_ dirtyRect:NSRect) { Theme.ink.withAlphaComponent(paused ? 0.42 : 0.12).setFill(); bounds.fill(using:.sourceOver) }
}
