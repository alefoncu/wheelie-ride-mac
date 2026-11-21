import Cocoa

/// Assists, feedback events and VoiceOver announcements during a ride.
extension RideView {
    /// Throttle and weight after the player's assists: relaxed mode keeps the gas open, auto-balance
    /// pushes the weight back before a wheelie or a stoppie tips over.
    func effectiveInputs()->(throttle:Bool,back:Bool,forward:Bool) {
        var throttle=held(.throttle),back=held(.leanBack),forward=held(.leanForward)
        if (difficulty == .relaxed || access.simpleMode) && !held(.brake) { throttle=true }
        if access.autoBalance || access.simpleMode || assistActive || difficulty == .relaxed {
            if bike.rearContact && !bike.frontContact && bike.wheelieBalance>1.0 { forward=true; back=false }
            else if bike.isStoppie && bike.stoppieBalance>0.85 { back=true; forward=false }
        }
        return (throttle,back,forward)
    }
    /// Game-time scale for this frame: the player's speed setting times a brief slow motion at the tipping point of a wheelie.
    func timeScale(real dt:Double)->Double {
        var factor=access.gameSpeed
        let tipping=mode == .riding && bike.rearContact && !bike.frontContact && bike.wheelieBalance>1.08 && !bike.crashed
        if access.slowMotion && !access.reduceMotion && tipping && slowBudget>0 {
            slowBudget-=dt; slowFactor=0.35
        } else {
            slowFactor=1
            if !(bike.rearContact && !bike.frontContact && bike.wheelieBalance>0.9) { slowBudget=0.5 }
        }
        factor*=slowFactor
        return factor
    }
    /// Counts short crashes to offer balance help, and clears the help after a good run.
    func registerRunEnd(crashed:Bool,distance:Double) {
        if crashed && distance<250 { crashStreak+=1 } else if distance>=600 || !crashed { crashStreak=0; assistActive=false }
        if access.dynamicAssist && difficulty != .realistic && crashStreak>=3 && !assistActive { assistActive=true; runNotes.append("Ayuda de equilibrio activada") }
    }
    /// Puts a commentator line on screen (at most one every few seconds) and returns it; nil when it is off.
    @discardableResult func say(_ event:RideCommentary.Event,toast:Bool=true,force:Bool=false)->String? {
        guard access.commentary else { return nil }
        if toast && !force && commentClock>0 { return nil }
        commentSeed+=1
        let text=RideCommentary.line(for:event,seed:commentSeed &+ stats.totals.runs,avoiding:lastComment)
        lastComment=text
        if toast { commentClock=6; toasts.append(Toast(text:text,age:0)); if toasts.count>3 { toasts.removeFirst(toasts.count-3) } }
        return text
    }
    func announce(_ text:String) {
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        NSAccessibility.post(element:self,notification:.announcementRequested,userInfo:[.announcement:RideLanguage.tr(text),.priority:NSAccessibilityPriorityLevel.high.rawValue])
    }
    func announceLanding() { if bike.landingImpact>4 { announce("Aterrizaje fuerte") } else if bike.landingImpact>1.5 { announce("Aterrizaje") } }
    func updateFeedback(_ dt:Double) {
        let wheelie=bike.rearContact && !bike.frontContact && bike.angle>0.2
        let zone=wheelie && bike.wheelieBalance>0.75 && bike.wheelieBalance<=1.0
        if zone && !inBalanceZone { feedback.play(.balance); announce("Zona de equilibrio") }
        inBalanceZone=zone
        let limit=wheelie && bike.wheelieBalance>1.0
        if limit && !nearLimitAnnounced { announce("Cerca del límite, baja el peso") }
        nearLimitAnnounced=limit
        if let fork=BikePhysics.fork(containing:bike.x+90),announcedFork != fork.end { announcedFork=fork.end; announce("Bifurcación en 90 metros. Pulsa C para el camino alto.") }
        if wheelie {
            let metres=Int(bike.wheelieDistance/25)*25
            if metres>0 && metres != lastAnnouncedWheelie { lastAnnouncedWheelie=metres; announce("Caballito, \(metres) metros") }
        } else { lastAnnouncedWheelie=0 }
        announceClock+=dt
        if announceClock>1 {
            announceClock=0
            setAccessibilityValue("\(Int(bike.speed*3.6)) kilómetros por hora, \(Int(bike.distance)) metros recorridos"+(wheelie ? ", caballito de \(Int(bike.wheelieDistance)) metros" : ""))
        }
        if challengeKind == .tutorial && !tutorial.finished && tutorial.stepNumber != lastTutorialStep {
            lastTutorialStep=tutorial.stepNumber; announce("Paso \(tutorial.stepNumber). \(tutorial.title). \(tutorial.instruction)")
        }
    }
    func applyAccess() {
        feedback.enabled=access.haptics; feedback.setPadEnabled(access.gamepad); access.save(prefs); needsDisplay=true
    }
}

extension RideView {
    /// How far along the route the bike is, 0...1 (endless runs cycle every 3.000 m).
    var routeProgress: Double {
        if bike.endless { return bike.x.truncatingRemainder(dividingBy: 3000) / 3000 }
        return max(0, min(1, bike.x / max(1, BikePhysics.finish)))
    }
}

extension RideView {
    /// Photo mode: saves the current frame as a PNG in Pictures/Wheelie Ride and returns its location.
    @discardableResult func savePhoto()->URL? {
        guard let rep=snapshotRep(scale:2),let data=rep.representation(using:.png,properties:[:]) else { announce("No se pudo guardar la captura"); return nil }
        let folder=FileManager.default.urls(for:.picturesDirectory,in:.userDomainMask).first!.appendingPathComponent("Wheelie Ride",isDirectory:true)
        let formatter=DateFormatter(); formatter.dateFormat="yyyy-MM-dd HH.mm.ss"; formatter.locale=Locale(identifier:"en_US_POSIX")
        let url=folder.appendingPathComponent("Wheelie Ride \(formatter.string(from:Date())).png")
        do {
            try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
            try data.write(to:url)
        } catch { announce("No se pudo guardar la captura"); NSSound.beep(); return nil }
        toasts.append(Toast(text:"Captura guardada en Imágenes",age:0)); if toasts.count>3 { toasts.removeFirst(toasts.count-3) }
        announce("Captura guardada"); audio.play(.chime); needsDisplay=true
        return url
    }
}
