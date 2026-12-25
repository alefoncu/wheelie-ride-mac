import Cocoa

/// The workshop on top of the game view: its screen, the showroom drawing behind it, and buying what is previewed.
extension RideView {
    func buildGarageBar() {
        let screen=GarageScreen(game:self)
        screen.frame=bounds; screen.autoresizingMask=[.width,.height]; addSubview(screen); garageScreen=screen; garageBar=screen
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
        guard garageScreen != nil else { return }
        if mode != .garage && !garageScreen.isHidden { garageScreen.show(.garage) }
        garageScreen.isHidden = mode != .garage
        guard mode == .garage else { return }
        garageScreen.refresh()
        let locked=lockedSelection, cost=locked.reduce(0){ $0+$1.cost }, affordable=progress.wallet>=cost
        garageBuyButton.title=garageBuyTitle
        // A greyed-out button cannot be read: until there are coins enough, a line says what is missing.
        garageBuyButton.isHidden=locked.isEmpty || !affordable; garageBuyButton.isEnabled=affordable
        garageNeedLabel.isHidden=locked.isEmpty || affordable
        garageNeedLabel.stringValue="Te faltan \(max(0,cost-progress.wallet)) monedas para \(locked.map(\.title).joined(separator:" y "))"
        garageRideButton.title=locked.isEmpty ? "Rodar  ↵" : "Rodar con lo tuyo  ↵"
        (garageRideButton as? RideButton)?.fontSize = locked.isEmpty ? 22 : 14
        garageScreen.needsLayout=true
    }
    @objc func garageRide() { guard mode == .garage, garageScreen.page == .garage else { return }; start() }
    /// Buys the next vehicle from the results panel and leaves it selected for the next go.
    func buyNextVehicle() {
        guard mode == .result, let next=nextVehicle, progress.unlock(.vehicle(next)) else { audio.play(.denied); NSSound.beep(); return }
        audio.play(.coin)
        bike.kind=next; prefs.set(BikeKind.allCases.firstIndex(of:next) ?? 0,forKey:"vehicle")
        garage()
    }
    @objc func unlockSelection() {
        guard mode == .garage else { return }
        let items=lockedSelection, cost=items.reduce(0){ $0+$1.cost }
        guard progress.wallet>=cost else { audio.play(.denied); NSSound.beep(); return }
        items.forEach { progress.unlock($0) }
        audio.play(.coin)
        syncState()
    }

    /// The vehicle stood on the road of the chosen route, as large as the space between the name and the carousel allows.
    func drawGarage() {
        let w=bounds.width,h=bounds.height,geo=art.geometry(bike.kind),kind=bike.kind
        let right=GarageScreen.sheetWidth+20
        let centre=(w-right)/2+6
        let floor=max(330,h-136)
        let artworkTop=150.0
        let rig=kind.rig
        let rider=RiderRig.solve(vehicle:rig,lean:0,cycling:kind == .bmx)
        var headY=rider.head.y
        if art.passenger && kind.supportsPassenger { headY=max(headY,RiderRig.solve(vehicle:rig,lean:0,passenger:true).head.y) }
        let silhouetteHeight=(headY+rig.wheelRadius+0.23)*rig.drawingUnitsPerMetre
        let silhouetteWidth=geo.front+2*geo.radius+36
        let z=max(0,min(3.6,(w-right-90)/silhouetteWidth,(floor-artworkTop)/silhouetteHeight))

        // The road: each route's own surface, with its painted edge.
        let surface:[(Int,Int)]=[(0x4A505A,0x2C3038),(0x8A6A48,0x57402C),(0xB98A52,0x7C5A34),(0xC9D6E2,0x8FA3B8),(0x3A3F4B,0x1F232C)]
        let (top,bottom)=surface[max(0,min(surface.count-1,bike.route))]
        let road=NSRect(x:0,y:floor,width:w,height:max(0,h-floor))
        NSGradient(colors:[NSColor(hex:top),NSColor(hex:bottom)])?.draw(in:road,angle:90)
        Theme.cream.withAlphaComponent(0.85).setFill(); NSRect(x:0,y:floor-1,width:w,height:3).fill()
        if bike.route==0 || bike.route==4 {
            Theme.cream.withAlphaComponent(0.55).setFill()
            var x=34.0
            while x<w { NSRect(x:x,y:floor+30,width:54,height:5).fill(); x+=150 }
        }
        if night { Theme.ink.withAlphaComponent(0.35).setFill(); road.fill(using:.sourceOver) }
        NSGradient(colors:[Theme.ink.withAlphaComponent(0),Theme.ink.withAlphaComponent(0.55)])?.draw(in:NSRect(x:0,y:floor+24,width:w,height:max(0,h-floor-24)),angle:90)

        guard z>0 else { return }
        let ppm=z*rig.drawingUnitsPerMetre,c=cos(bike.pitch),s=sin(bike.pitch)
        func local(_ wheel:RideVector)->RideVector { let d=wheel-bike.chassisPosition;return RideVector(c*d.x+s*d.y,-s*d.x+c*d.y) }
        let midpoint=(bike.rearWheelPosition.x+bike.frontWheelPosition.x)*0.5
        let foot=floor+14
        art.shadow(x:centre,y:foot+2,width:geo.front*z+110,height:22,alpha:0.5)
        art.wheelBlur=0
        // Drawn solid even while locked: it is what is being bought, and the name line and the price already say so.
        art.motorcycle(x:centre+(bike.chassisPosition.x-midpoint)*ppm,y:foot-bike.chassisPosition.y*ppm,scale:z,angle:bike.pitch,kind:kind,rotation:0,time:0,rearWheelLocal:local(bike.rearWheelPosition),frontWheelLocal:local(bike.frontWheelPosition),frontCompression:bike.frontCompression,rearCompression:bike.rearCompression)
    }
}
