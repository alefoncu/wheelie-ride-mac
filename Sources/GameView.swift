import Cocoa

final class RideView: NSView {
    enum Mode { case garage, riding, paused, crashing, result }
    let bike = BikePhysics(), art = RideRenderer(), audio = EngineAudio()
    let prefs:UserDefaults
    var mode = Mode.garage { didSet { if mode != oldValue { updateLayerVisibility() } } }
    // Layers, back to front: backdrop (GPU) / world (CPU) / screen-edge shading (GPU) / HUD (CPU).
    lazy var backdrop = RideBackdrop(art:art)
    let overlay = RideOverlay()
    var backdropHost:RideLayerHost!, sceneView:RideDrawView!, overlayHost:RideLayerHost!, hudView:RideDrawView!
    /// Any redraw request also refreshes the layered scene, so existing `needsDisplay = true` calls keep working.
    override var needsDisplay:Bool {
        get { super.needsDisplay }
        set { super.needsDisplay=newValue; if newValue { invalidateLayers() } }   // use the assigned value: the getter reads false for a window that is not on screen
    }
    var keys = Set<UInt16>(), touchHeld = Set<RideAction>()
    var timer: Timer?, previous = ProcessInfo.processInfo.systemUptime
    var elapsed = 0.0, animationTime = 0.0, crashTime = 0.0, cameraY = 0.0, riderLean = 0.0
    var riderLift=0.0,riderLiftVelocity=0.0,pedalPhase=0.0
    var ragdoll:RiderRagdoll?, passengerRagdoll:RiderRagdoll?
    var knockedCones=Set<Int>()
    var viewportScale = 1.0, origin = NSPoint.zero
    var sceneHeight=720.0,sceneWidth=1280.0
    /// The rider's own momentum, a short low-pass of the bike's velocity: when the bike stops dead in a flip the rider keeps flying.
    var riderVelocity=RideVector.zero
    /// While the rider tumbles away from the bike the camera follows them: metres added to the bike's x. Zero while riding.
    var crashCamShift=0.0
    var camX:Double { bike.x+crashCamShift }
    /// The fork the bike is crossing, and whether it has been on the elevated road (paid out when the fork ends).
    var forkEnd:Double?,forkHigh=false
    var presentationOffset:Double { min(0,sceneHeight-690)-resultLift }
    var night = false, obstacles = false, sound = true
    var record = 0.0, best = 0.0, bestStoppie = 0.0, bestTime = 0.0
    var challengeKind:RideChallengeKind = .free
    /// Route length for rodar libre and carrera: index into `BikePhysics.routeLengths` (1.200, 3.000 or 6.000 m).
    var lengthIndex=0
    /// Developer diagnostics can replay one procedural course; ordinary runs keep fresh seeds.
    var diagnosticCourseSeed:UInt64?
    /// ABS comes with «Relajado».
    var absOn:Bool { difficulty == .relaxed }
    /// Dynamic weather: fog banks, storms and blizzards along the route (its own records when on).
    var weatherOn=true
    var weather=WeatherState(), lastWeatherTime=0.0
    var weatherSeed:UInt64 { UInt64(stats.totals.runs+1)*0x9E3779B1 }
    /// The styles currently selected, each of which must be owned before riding.
    var cosmeticItems:[RideUnlock] { [.helmet(art.helmetStyle),.jacket(art.jacketStyle),.livery(art.livery)] }
    /// Seconds R has been held during a ride: restarting needs half a second, so it cannot happen by accident.
    var restartHold:Double?
    static let restartHoldTime=0.5
    /// Seconds into a fall after which Return or Space starts again.
    static let crashRetryDelay=0.6
    var difficulty=BikePhysics.Assist.normal
    var score=RideScore(), bestScore=0.0
    lazy var progress=RideProgress(preferences:prefs)
    var rewarded=false, lastReward=0
    /// Freeze the record context when starting; changing garage selections cannot rewrite the previous run.
    var runRecordKey:String?, runCoinMultiplier=1.0
    var lastWheelie=0.0, lastStoppie=0.0, lastLandingSerial=0, lastStage=0
    var passedObstacles=Set<Int>()
    var splitDeltas:[Double?]=[], splitText="", splitAge=99.0
    /// Rivals in the current race: one in a duel, three on the circuit.
    var rivalRuns:[RideRival]=[]
    var rivalRun:RideRival? { rivalRuns.first }
    var rival:BikePhysics? { rivalRun?.bike }
    var rivalFinishTimes:[Double?]=[], playerFinishTime:Double?
    var overtakeTracker=RideRace.OvertakeTracker()
    var racePosition=1
    static let rivalPalette:[NSColor]=[.systemTeal,.systemOrange,.systemPurple]
    /// Standings entries for the player and every rival, for positions and prizes.
    var playerEntry:RaceEntry { RaceEntry(distance:bike.distance,finishTime:playerFinishTime,crashed:bike.crashed) }
    var rivalEntries:[RaceEntry] { rivalRuns.enumerated().map { i,r in RaceEntry(distance:r.bike.distance,finishTime:i<rivalFinishTimes.count ? rivalFinishTimes[i] : nil,crashed:r.crashed) } }
    var rivalLevel=RivalLevel.normal
    lazy var stats=RideStats(preferences:prefs)
    lazy var missions=RideMissions(preferences:prefs)
    var tutorial=RideTutorial(), tutorialToast="", tutorialToastAge=99.0
    var report=RunReport(), reported=false, runNotes:[String]=[]
    var riderHandsOff=0.0, riderSuperman=0.0
    struct Toast { let text:String; var age:Double }
    var toasts:[Toast]=[]
    var lastBanked=0, lastMultiplier=1.0
    var supermanTime=0.0, lastSupermanTime=0.0, airborneWas=false
    var noHandsHeld:Bool { held(.noHands) }
    var spinHeld:Bool { held(.spin) }
    var supermanHeld:Bool { held(.superman) }
    /// Obstacles and puddles are off in the tutorial so each step is about one skill.
    var obstaclesOn:Bool { obstacles && challengeKind != .tutorial }
    lazy var circuitList=BikePhysics.circuitObstaclePositions(laps:3)
    var lapTimes:[Double]=[], lapStart=0.0
    var obstacleList:[Int] { BikePhysics.circuit ? circuitList : BikePhysics.procedural ? BikePhysics.proceduralObstacles : BikePhysics.obstaclePositions }
    func obstacleApplies(at position: Int) -> Bool {
        !knockedCones.contains(position) && (bike.lane == 0 || BikePhysics.fork(containing: Double(position)) == nil)
    }
    /// The route length that applies to the selected challenge: only rodar libre and carrera use the longer routes.
    var activeRouteLength:Double { challengeKind == .free || challengeKind == .race ? BikePhysics.routeLengths[lengthIndex] : 1200 }
    /// Selects the terrain generator for the run about to start (classic, long procedural, or endless).
    func configureCourse() {
        BikePhysics.endlessCourse = challengeKind == .endless
        BikePhysics.routeLength = BikePhysics.circuit ? 1200 : activeRouteLength
        BikePhysics.procedural = !BikePhysics.circuit && (BikePhysics.endlessCourse || BikePhysics.routeLength>1200)
        bike.lanePreference=0; bike.lane=0; forkEnd=nil; forkHigh=false
        guard BikePhysics.procedural else { return }
        // Endless runs are never the same twice; long routes are fixed so records and ghosts compare like with like.
        BikePhysics.seed = BikePhysics.endlessCourse ? (diagnosticCourseSeed ?? UInt64.random(in:1...UInt64.max/2)) : UInt64(bike.route*7919+Int(BikePhysics.routeLength))
        BikePhysics.rebuildProceduralCourse()
    }
    func resetCourse() { BikePhysics.procedural=false; BikePhysics.endlessCourse=false; BikePhysics.routeLength=1200 }
    lazy var challenges=RideChallengeSession(preferences:prefs)
    struct Dust {
        var x: Double, y: Double, vx: Double, vy: Double, life: Double
        let maxLife: Double, lane: Int
        var smoke = false
    }
    var dust: [Dust] = [], dustClock = 0.0
    struct Skid {
        let x0: Double, x1: Double, lane: Int
        var life = 14.0
    }
    var skids: [Skid] = []
    var frontSkidX: Double?, rearSkidX: Double?, skidLane = 0
    var smokeClock = 0.0, windDistance = 0.0
    var onStateChange: (() -> Void)?
    /// Accessibility, assists, remappable keys and haptics/controller feedback.
    lazy var access=RideAccess.load(prefs)
    lazy var keyMap=RideKeyMap.load(prefs)
    let feedback=RideFeedback()
    var padHeld=Set<RideAction>()
    /// Short crashes in a row, whether the automatic balance assist is on, and the remaining slow-motion time of this wheelie.
    var crashStreak=0, assistActive=false, slowBudget=0.5, slowFactor=1.0
    /// Seconds left of the rider's celebration (one hand up) and of commentator pacing.
    var celebrate=0.0, lastComment="", commentSeed=0
    var announcedFork:Double?, nearLimitAnnounced=false
    var inBalanceZone=false, lastAnnouncedWheelie=0, announceClock=0.0, lastTutorialStep=0
    lazy var bar = TouchBarController(onHold: { [weak self] action, down in
        guard let self else { return }; if down && self.mode == .riding { self.touchHeld.insert(action) } else { self.touchHeld.remove(action) }
    }, onCommand: { [weak self] command in
        switch command { case .pause: self?.pause(); case .restart: self?.start(); case .garage: self?.garage(); case .shiftUp:self?.shift(up:true);case .shiftDown:self?.shift(up:false) }
    })
    var stateOverlay:NSView!, pausePanel:RidePlate!, resultPanel:RidePlate!, homeButton:NSButton!
    var pauseButtons:[RideButton]=[], pauseRetry:RideButton!, resultRetry:RideButton!, pauseHome:RideButton!, resultHome:RideButton!
    var controlsHeading:NSTextField!, buyButton:RideButton!, recordMeter:RideMeter!, pauseSubtitle:NSTextField!
    /// How far the road is raised on the results screen, so the plate at the bottom does not hide the fall.
    var resultLift=0.0
    var stateEyebrow:NSTextField!, stateSubtitle:NSTextField!, stateTip:NSTextField!, unlockBar:RideUnlockBar!
    /// What the results screen needs to remember about the run: the record to beat and why it ended.
    var runStartBest=0.0, crashTip="", lastObstacleHit = -10.0
    var gesturesShown=Set<RideGesture>()
    var controlsView:RideControlsView!, tricksButton:NSButton!, showingTricks=false
    var contentSettled=false
    var garageScreen:GarageScreen!, garageBar:NSView!, garageRideButton:NSButton!, garageBuyButton:NSButton!, garageNeedLabel:NSTextField!
    /// Opens the settings sheet (the window owns it).
    var onShowSettings:(()->Void)?
    var stateTitle:NSTextField!, stateDetail:NSTextField!, continueButton:NSButton!, retryButton:NSButton!
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override func makeTouchBar() -> NSTouchBar? { bar.touchBar }
    init(frame:NSRect,preferences:UserDefaults = .standard) {
        prefs=preferences
        super.init(frame:frame)
        bike.kind = BikeKind.allCases[max(0,min(BikeKind.allCases.count-1,prefs.integer(forKey:"vehicle")))]
        bike.route=max(0,min(BikePhysics.routeCount-1,prefs.integer(forKey:"route")))
        night=prefs.bool(forKey:"night"); obstacles=prefs.bool(forKey:"obstacles")
        lengthIndex=max(0,min(BikePhysics.routeLengths.count-1,prefs.integer(forKey:"routeLength")))
        sound = prefs.object(forKey:"sound") == nil ? true : prefs.bool(forKey:"sound")
        art.helmetOn = prefs.object(forKey:"helmet") == nil ? true : prefs.bool(forKey:"helmet")
        art.passenger=prefs.bool(forKey:"passenger")
        if let c=loadColor("body") { art.body=c }; if let c=loadColor("jacket") { art.jacket=c }; if let c=loadColor("helmetColor") { art.helmet=c }; if let c=loadColor("skin") { art.skin=c }
        challengeKind=RideChallengeKind(rawValue:prefs.string(forKey:"challenge") ?? "free") ?? .free
        art.helmetStyle=HelmetStyle(rawValue:prefs.integer(forKey:"helmetStyle")) ?? .standard
        art.jacketStyle=JacketStyle(rawValue:prefs.integer(forKey:"jacketStyle")) ?? .standard
        art.livery=Livery(rawValue:prefs.integer(forKey:"livery")) ?? .none
        weatherOn=prefs.object(forKey:"weather") == nil ? true : prefs.bool(forKey:"weather")
        difficulty=BikePhysics.Assist(rawValue:prefs.object(forKey:"difficulty") == nil ? 1 : prefs.integer(forKey:"difficulty")) ?? .normal
        if difficulty == .assisted { difficulty = .normal; prefs.set(difficulty.rawValue, forKey:"difficulty") }   // «Asistido» was folded into Normal (help after falls is automatic)
        rivalLevel=RivalLevel(rawValue:prefs.integer(forKey:"rivalLevel")) ?? .normal
        retireTuningOptions()
        loadHandlingPreferences()
        retireSimpleMode()
        audio.enabled=sound; loadRecords(); buildLayers(); buildStateOverlay(); buildGarageBar()
        feedback.enabled=access.haptics; feedback.setPadEnabled(access.gamepad)
        feedback.onPad={ [weak self] set in self?.padHeld = self?.mode == .riding ? set : [] }
        feedback.onCommand={ [weak self] command in
            guard let self else { return }
            switch command { case .pause: if self.mode == .garage || self.mode == .result || self.canRetryCrash { self.start() } else { self.pause() }; case .shiftUp: self.shift(up:true); case .shiftDown: self.shift(up:false); default: break }
        }
        let t=Timer(timeInterval:1/60,repeats:true) { [weak self] _ in self?.tick() }; timer=t; RunLoop.main.add(t,forMode:.common)
        NotificationCenter.default.addObserver(self,selector:#selector(deactivate),name:NSApplication.didResignActiveNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(windowResigned(_:)),name:NSWindow.didResignKeyNotification,object:nil)
        setAccessibilityElement(true); setAccessibilityRole(.group); setAccessibilityLabel("Wheelie Ride, taller")
        syncState()
    }
    required init?(coder:NSCoder) { nil }
    func loadColor(_ key:String)->NSColor? {
        guard let v=prefs.array(forKey:key) as? [Double],v.count==3 else { return nil }
        return NSColor(srgbRed:v[0],green:v[1],blue:v[2],alpha:1)
    }
    func saveColor(_ c:NSColor,_ key:String) { guard let c=c.usingColorSpace(.sRGB) else { return }; prefs.set([c.redComponent,c.greenComponent,c.blueComponent],forKey:key); needsDisplay=true }
    func loadHandlingPreferences() {
        bike.transmission.automatic=prefs.object(forKey:"automatic") == nil ? true : prefs.bool(forKey:"automatic")
        bike.suspensionStiffness=1; bike.suspensionDamping=1
        bike.reset()
    }
    func shift(up:Bool) {
        guard mode == .riding,window?.attachedSheet == nil else { return }
        bike.transmission.shift(up:up,kind:bike.kind);feedback.play(.shift);updateTouchBar();needsDisplay=true
    }
    func clearInput() { keys.removeAll(); touchHeld.removeAll(); padHeld.removeAll(); bar.releaseAll(); restartHold=nil }
    var canRetryCrash:Bool { mode == .crashing && crashTime>=Self.crashRetryDelay }
    /// Keeps note of the last selection the player owns, so looking at a locked item never stops them riding.
    func rememberOwnedSelection() {
        if progress.isUnlocked(.vehicle(bike.kind)) { prefs.set(BikeKind.allCases.firstIndex(of:bike.kind) ?? 0,forKey:"owned.vehicle") }
        if progress.isUnlocked(.route(bike.route)) { prefs.set(bike.route,forKey:"owned.route") }
        if progress.isUnlocked(.helmet(art.helmetStyle)) { prefs.set(art.helmetStyle.rawValue,forKey:"owned.helmetStyle") }
        if progress.isUnlocked(.jacket(art.jacketStyle)) { prefs.set(art.jacketStyle.rawValue,forKey:"owned.jacketStyle") }
        if progress.isUnlocked(.livery(art.livery)) { prefs.set(art.livery.rawValue,forKey:"owned.livery") }
    }
    /// Swaps every locked item of the current selection for the last owned one.
    func fallBackToOwned() {
        if !progress.isUnlocked(.vehicle(bike.kind)) {
            let i=max(0,min(BikeKind.allCases.count-1,prefs.integer(forKey:"owned.vehicle")))
            bike.kind=progress.isUnlocked(.vehicle(BikeKind.allCases[i])) ? BikeKind.allCases[i] : .commuter
            prefs.set(BikeKind.allCases.firstIndex(of:bike.kind) ?? 0,forKey:"vehicle"); loadHandlingPreferences()
        }
        if !progress.isUnlocked(.route(bike.route)) {
            let r=max(0,min(BikePhysics.routeCount-1,prefs.integer(forKey:"owned.route")))
            bike.route=progress.isUnlocked(.route(r)) ? r : 0; prefs.set(bike.route,forKey:"route")
        }
        if !progress.isUnlocked(.helmet(art.helmetStyle)) {
            let s=HelmetStyle(rawValue:prefs.integer(forKey:"owned.helmetStyle")) ?? .standard
            art.helmetStyle=progress.isUnlocked(.helmet(s)) ? s : .standard; prefs.set(art.helmetStyle.rawValue,forKey:"helmetStyle")
        }
        if !progress.isUnlocked(.jacket(art.jacketStyle)) {
            let s=JacketStyle(rawValue:prefs.integer(forKey:"owned.jacketStyle")) ?? .standard
            art.jacketStyle=progress.isUnlocked(.jacket(s)) ? s : .standard; prefs.set(art.jacketStyle.rawValue,forKey:"jacketStyle")
        }
        if !progress.isUnlocked(.livery(art.livery)) {
            let s=Livery(rawValue:prefs.integer(forKey:"owned.livery")) ?? .none
            art.livery=progress.isUnlocked(.livery(s)) ? s : .none; prefs.set(art.livery.rawValue,forKey:"livery")
        }
    }
    @objc func windowResigned(_ notification:Notification) {
        guard let resigned=notification.object as? NSWindow, resigned === window else { return }
        deactivate()
    }
    /// «Modo sencillo» did the same as «Relajado» (automatic throttle and balance): whoever had it now rides on «Relajado».
    func retireSimpleMode() {
        guard prefs.bool(forKey:"acc.simple") else { return }
        difficulty = .relaxed; bike.assist = .relaxed
        prefs.set(BikePhysics.Assist.relaxed.rawValue,forKey:"difficulty"); prefs.removeObject(forKey:"acc.simple")
    }
    var touchBarMode:RideTouchBarMode {
        if window?.attachedSheet != nil { return .blocked }
        switch mode { case .garage:return .garage; case .riding:return .riding; case .paused:return .paused; case .result:return .result; case .crashing:return .blocked }
    }
    func updateTouchBar() { bar.update(mode:touchBarMode,speed:bike.speed,wheelie:bike.wheelieDistance,stoppie:bike.stoppieDistance,gear:bike.transmission.gear,rpm:bike.transmission.rpm,automatic:bike.transmission.automatic) }
    @objc func deactivate() { clearInput(); if mode == .riding { mode = .paused }; audio.update(speed:0,throttle:false,vehicle:0,active:false); syncState() }
    func start() { guard window?.attachedSheet == nil else { return }
        // Restarting or retrying inside the lesson keeps the step the player had reached.
        let lesson = mode != .garage && challengeKind == .tutorial && !tutorial.finished ? tutorial : nil
        NSColorPanel.shared.orderOut(nil); preserveRun(); fallBackToOwned(); challenges.abandon(); bike.hazards=obstaclesOn; bike.absEnabled=absOn; bike.assist=difficulty; bike.endless=challengeKind == .endless; BikePhysics.circuit=challengeKind == .circuit; configureCourse(); challenges.courseLength=BikePhysics.finish; bike.laps=3; bike.reset(); resetRunState(); if var lesson { lesson.restartStep(); tutorial=lesson }; runRecordKey=runContext; runCoinMultiplier=difficulty.coinMultiplier; loadRecords(); runStartBest=best; crashTip=""; lastObstacleHit = -10; startRival(); art.metresToPixels=RideScene.metresToPixels; elapsed=0; crashTime=0; cameraY=0; riderLean=0; riderLift=0; riderLiftVelocity=0; pedalPhase=0; challenges.selected=challengeKind; challenges.start(contextKey:runContext,initialFrame:ghostSnapshot()); ragdoll=nil; passengerRagdoll=nil; riderVelocity=RideVector.zero; crashCamShift=0; clearInput(); mode = .riding; previous=ProcessInfo.processInfo.systemUptime; window?.makeFirstResponder(self); syncState() }
    func garage() { guard window?.attachedSheet == nil else { return }; preserveRun(); challenges.abandon(); clearInput(); mode = .garage; rivalRuns=[]; BikePhysics.circuit=false; resetCourse(); bike.suspensionStiffness=1; bike.suspensionDamping=1; bike.hazards=obstacles; bike.endless=false; bike.absEnabled=absOn; bike.assist=difficulty; bike.reset(); resetRunState(); runRecordKey=nil; loadRecords(); art.metresToPixels=RideScene.metresToPixels; cameraY=0; ragdoll=nil; passengerRagdoll=nil; crashCamShift=0; audio.update(speed:0,throttle:false,vehicle:0,active:false); syncState() }
    func pause() {
        guard window?.attachedSheet == nil, mode == .riding || mode == .paused else { return }
        clearInput(); mode = mode == .riding ? .paused : .riding; previous=ProcessInfo.processInfo.systemUptime
        audio.update(speed:bike.speed,throttle:false,vehicle:bike.kind.audioProfile,active:mode == .riding); if mode == .riding { window?.makeFirstResponder(self) }; syncState()
    }
    func syncState() {
        updateTouchBar()
        setAccessibilityLabel(mode == .garage ? "Wheelie Ride, taller. Elige vehículo y ruta." : "Wheelie Ride, \(mode == .paused ? "en pausa" : "partida"). Flechas o WASD para conducir; espacio para saltar; P para pausar; E o freno + peso delante para invertido.")
        rememberOwnedSelection(); updateStateOverlay(); updateGarageBar(); onStateChange?(); needsDisplay=true
    }
    func held(_ action:RideAction)->Bool {
        if (action == .brake || action == .leanForward) && (touchHeld.contains(.stoppie) || padHeld.contains(.stoppie) || keyMap.codes(.stoppie).contains(where:keys.contains)) { return true }
        return touchHeld.contains(action) || padHeld.contains(action) || keyMap.codes(action).contains(where:keys.contains)
    }
    override func keyDown(with event:NSEvent) {
        guard !event.modifierFlags.contains(.command),!event.isARepeat else { return }
        switch event.keyCode {
        case 36,76: if mode == .garage { garageRide() } else if mode == .result || canRetryCrash { start() } else if mode == .paused { pause() }
        case 49 where mode == .garage || mode == .crashing: if mode == .garage { garageRide() } else if canRetryCrash { start() }
        case 53 where mode == .garage: garageScreen.goBack()
        case 53,35: if mode == .result { garage() } else { pause() }
        case 15: if mode == .riding { restartHold=0 } else if mode != .garage { start() }
        case 12: shift(up:false)
        case 3: shift(up:true)
        case 8: if mode == .riding { toggleLane() }
        case 123 where mode == .garage: garageScreen.stepVehicle(-1)
        case 124 where mode == .garage: garageScreen.stepVehicle(1)
        case 125 where mode == .paused: movePauseFocus(1)
        case 126 where mode == .paused: movePauseFocus(-1)
        case 48 where mode != .riding: if event.modifierFlags.contains(.shift) { window?.selectPreviousKeyView(self) } else { window?.selectNextKeyView(self) }
        default: if mode == .riding { keys.insert(event.keyCode) } else { super.keyDown(with:event) }
        }
    }
    /// C: choose the elevated or the ground road for the next fork (it takes effect where the roads part).
    func toggleLane() {
        guard BikePhysics.forksEnabled else { return }
        bike.lanePreference = 1-bike.lanePreference
        splitText = bike.lanePreference == 1 ? "Camino alto" : "Camino normal"; splitAge=0
        audio.play(.coin)
    }
    override func keyUp(with event:NSEvent) { if event.keyCode == 15 { restartHold=nil; needsDisplay=true }; keys.remove(event.keyCode) }
    override func mouseDown(with event:NSEvent) { window?.makeFirstResponder(self) }
}
