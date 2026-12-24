import Cocoa

/// What sits under the bike in the workshop: the one big «Rodar», and the purchase of whatever is being previewed.
extension RideView {
    static let garageRideColour = NSColor(hex:0xFFB020)
    /// Height kept free at the bottom of the stage, so the bike never moves when a purchase appears.
    static let garageBarReserve = 150.0

    func buildGarageBar() {
        func centred(_ text:String,_ size:Double,_ weight:NSFont.Weight,_ colour:NSColor)->NSAttributedString {
            let paragraph=NSMutableParagraphStyle(); paragraph.alignment = .center
            return NSAttributedString(string:text,attributes:[.font:NSFont.systemFont(ofSize:size,weight:weight),.foregroundColor:colour,.paragraphStyle:paragraph])
        }
        garageRideButton=NSButton(title:"Rodar",target:self,action:#selector(garageRide))
        garageRideButton.isBordered=false; garageRideButton.keyEquivalent="\r"
        garageRideButton.wantsLayer=true; garageRideButton.layer?.cornerRadius=28; garageRideButton.layer?.backgroundColor=Self.garageRideColour.cgColor
        garageRideButton.setAccessibilityHelp("Comenzar con el vehículo y la ruta seleccionados")
        garageBuyButton=NSButton(title:"Desbloquear",target:self,action:#selector(unlockSelection))
        garageBuyButton.bezelStyle = .rounded; garageBuyButton.controlSize = .large; garageBuyButton.bezelColor = NSColor(white:0.32,alpha:1)
        garageNeedLabel=NSTextField(wrappingLabelWithString:""); garageNeedLabel.alignment = .center; garageNeedLabel.isSelectable=false; garageNeedLabel.preferredMaxLayoutWidth=340; garageNeedLabel.font = .systemFont(ofSize:13,weight:.semibold); garageNeedLabel.textColor = NSColor.white.withAlphaComponent(0.82)
        let stack=NSStackView(views:[garageNeedLabel,garageBuyButton,garageRideButton]); stack.orientation = .vertical; stack.alignment = .centerX; stack.spacing=10
        stack.appearance=NSAppearance(named:.darkAqua)            // the stage is dark in light mode too
        stack.translatesAutoresizingMaskIntoConstraints=false; addSubview(stack); garageBar=stack
        NSLayoutConstraint.activate([stack.centerXAnchor.constraint(equalTo:centerXAnchor),stack.bottomAnchor.constraint(equalTo:bottomAnchor,constant:-26),
            garageRideButton.widthAnchor.constraint(equalToConstant:300),garageRideButton.heightAnchor.constraint(equalToConstant:56)])
        garageCentred=centred
        updateGarageBar()
    }

    /// Everything in the current selection that still has to be bought.
    var lockedSelection:[RideUnlock] {
        ([RideUnlock.vehicle(bike.kind),RideUnlock.route(bike.route)]+cosmeticItems).filter { !progress.isUnlocked($0) }
    }
    var garageBuyTitle:String {
        let locked=lockedSelection
        return locked.isEmpty ? "" : "Desbloquear \(locked.map(\.title).joined(separator:" y ")) · \(locked.reduce(0){ $0+$1.cost })"
    }
    func updateGarageBar() {
        guard garageBar != nil else { return }
        garageBar.isHidden = mode != .garage
        guard mode == .garage else { return }
        let locked=lockedSelection, cost=locked.reduce(0){ $0+$1.cost }, affordable=progress.wallet>=cost
        garageBuyButton.title=garageBuyTitle
        // A greyed-out button on the dark stage cannot be read: until there are coins enough, a line says what is missing.
        garageBuyButton.isHidden=locked.isEmpty || !affordable; garageBuyButton.isEnabled=affordable
        garageBuyButton.toolTip="Se ganan al rodar: 1 cada 80 m y 1 por cada 200 puntos."
        garageNeedLabel.isHidden=locked.isEmpty || affordable
        garageNeedLabel.stringValue="Te faltan \(max(0,cost-progress.wallet)) monedas para \(locked.map(\.title).joined(separator:" y "))"
        let text=locked.isEmpty ? "Rodar  ↵" : "Rodar con lo desbloqueado  ↵"
        garageRideButton.attributedTitle=garageCentred(RideLanguage.tr(text),locked.isEmpty ? 20 : 16,.bold,NSColor(white:0.1,alpha:1))
    }
    @objc func garageRide() { guard mode == .garage else { return }; start() }
    @objc func unlockSelection() {
        guard mode == .garage else { return }
        let items=lockedSelection, cost=items.reduce(0){ $0+$1.cost }
        guard progress.wallet>=cost else { audio.play(.denied); NSSound.beep(); return }
        items.forEach { progress.unlock($0) }
        audio.play(.coin)
        syncState()
    }
}
