import Cocoa

/// The workshop: one full-window scene with the bike on the road of the chosen route. Name and record top left, the ten
/// vehicles along the bottom and, on the right, the «hoja de salida»: mode, difficulty, route, mission and «Rodar».
final class GarageScreen: NSView {
    enum Page { case garage, progress }
    enum SheetPage { case main, look, setup }
    private unowned let game: RideView
    private(set) var page = Page.garage
    private(set) var sheetPage = SheetPage.main

    static let lengthTitles = ["Clásica · 1.200 m", "Larga · 3.000 m", "Maratón · 6.000 m"]
    /// The three modes everybody wants, side by side; the rest live behind «Retos».
    static let mainModes: [RideChallengeKind] = [.free, .endless, .race]
    /// «Carrera» is one mode with two shapes: against one rival, or three laps against three.
    static let races: [RideChallengeKind] = [.race, .circuit]
    static let challenges: [RideChallengeKind] = RideChallengeKind.allCases.filter { !mainModes.contains($0) && !races.contains($0) }
    /// Cheapest first; the stored choice is still the index in `BikeKind.allCases`.
    static let ordered: [BikeKind] = BikeKind.allCases.enumerated().sorted {
        (RideUnlock.vehicle($0.element).cost, $0.offset) < (RideUnlock.vehicle($1.element).cost, $1.offset)
    }.map(\.element)
    static let sheetWidth = 300.0

    // Top bar
    private let wordmark = WordmarkView(), tabsPlate = RidePlate(), coins = RideCoins()
    private var garageTab: RideButton!, progressTab: RideButton!, settingsTab: RideButton!
    // Stage
    private let nameLabel = Theme.label("", Theme.display(50)), detailLabel = Theme.label("", Theme.text(15, .semibold))
    private let carousel = RidePlate()
    private(set) var tiles: [RideVehicleTile] = []
    // Departure sheet
    private let sheet = RidePlate(), scroll = HintScrollView(fade: Theme.ink), footer = NSStackView()
    private var pages: [SheetPage: NSStackView] = [:]
    private var modes: RideSegments!, race: RideCycler!, rival: RideCycler!, challenge: RideCycler!, difficulty: RideSegments!
    private var route: RideCycler!, length: RideCycler!
    private let challengeDetail = Theme.label("", Theme.text(13, .medium), Theme.smoke, wraps: true)
    private let difficultyHint = Theme.label("", Theme.text(13, .medium), Theme.smoke, wraps: true)
    private let missionHeading = Theme.label("", Theme.text(13, .bold), Theme.smoke)
    private let missionReward = Theme.label("", Theme.text(13, .heavy), Theme.amber)
    private let missionTitle = Theme.label("", Theme.text(14, .bold), Theme.cream, wraps: true)
    private let missionBar = RideMeter(height: 8)
    private var helmet: RideCycler!, jacket: RideCycler!, livery: RideCycler!
    private var swatches: [String: RideSwatches] = [:]
    private var toggles: [String: RideToggle] = [:]
    private var transmission: RideSegments!
    private let transmissionHint = Theme.label("", Theme.text(13, .medium), Theme.smoke, wraps: true)
    private let specs = Theme.label("", Theme.text(13, .medium), Theme.smoke, wraps: true)
    private var liveryRow: NSView!, transmissionRow: NSView!
    let progressPage: ProgressPage

    override var isFlipped: Bool { true }

    init(game: RideView) {
        self.game = game
        progressPage = ProgressPage(game: game)
        super.init(frame: game.bounds)
        appearance = NSAppearance(named: .darkAqua)
        buildTopBar(); buildStage(); buildSheet()
        addSubview(progressPage); addSubview(tabsPlate); addSubview(coins); addSubview(wordmark)
        progressPage.isHidden = true
        refresh()
    }
    required init?(coder: NSCoder) { nil }

    // MARK: Building
    private func buildTopBar() {
        garageTab = RideButton("Taller", kind: .tab, size: 13) { [weak self] in self?.show(.garage) }
        progressTab = RideButton("Progreso", kind: .tab, size: 13) { [weak self] in self?.show(.progress) }
        settingsTab = RideButton("Ajustes", kind: .tab, size: 13) { [weak self] in self?.game.onShowSettings?() }
        progressTab.toolTip = "Progreso · ⌥⌘J"; settingsTab.toolTip = "Ajustes · ⌘,"
        let row = Theme.stack([garageTab, progressTab, settingsTab], 4, horizontal: true)
        row.translatesAutoresizingMaskIntoConstraints = false; tabsPlate.addSubview(row)
        NSLayoutConstraint.activate([row.centerXAnchor.constraint(equalTo: tabsPlate.centerXAnchor), row.centerYAnchor.constraint(equalTo: tabsPlate.centerYAnchor, constant: -2)])
    }
    private func buildStage() {
        nameLabel.shadow = Self.lift; detailLabel.shadow = Self.lift
        addSubview(nameLabel); addSubview(detailLabel)
        tiles = Self.ordered.map { kind in
            let tile = RideVehicleTile(kind: kind)
            tile.handler = { [weak self] in self?.select(kind) }
            tile.onArrow = { [weak self] step in self?.stepVehicle(step) }
            return tile
        }
        tiles.forEach { carousel.addSubview($0) }
        carousel.fillAlpha = 0; carousel.edge = 0
        carousel.setAccessibilityElement(true); carousel.setAccessibilityRole(.group); carousel.setAccessibilityLabel("Vehículos del taller")
        addSubview(carousel)
    }
    private static var lift: NSShadow {
        let s = NSShadow(); s.shadowColor = NSColor.black.withAlphaComponent(0.75); s.shadowOffset = NSSize(width: 0, height: -2); s.shadowBlurRadius = 6
        return s
    }
    private func block(_ title: String, _ views: [NSView]) -> NSStackView {
        let s = Theme.stack([Theme.heading(title)] + views, 6)
        for v in views { v.widthAnchor.constraint(equalTo: s.widthAnchor).isActive = true }
        return s
    }
    private func column(_ views: [NSView]) -> NSStackView {
        let s = Theme.stack(views, 12)
        for v in views { v.widthAnchor.constraint(equalTo: s.widthAnchor).isActive = true }
        return s
    }
    private func buildSheet() {
        // Main page
        modes = RideSegments(["Libre", "Sin fin", "Carrera", "Retos"], label: "Modo")
        modes.onChange = { [weak self] i in self?.modeChosen(i) }
        race = RideCycler(["Contra un rival", "Circuito · 3 vueltas"], label: "Tipo de carrera")
        race.onChange = { [weak self] i in self?.choose(Self.races[i]) }
        rival = RideCycler(RivalLevel.allCases.map(\.title), label: "Nivel del rival")
        rival.onChange = { [weak self] i in
            guard let self, self.editable, let level = RivalLevel(rawValue: i) else { return }
            self.game.rivalLevel = level; self.game.prefs.set(i, forKey: "rivalLevel"); self.game.syncState()
        }
        challenge = RideCycler(Self.challenges.map(\.title), label: "Reto de la partida")
        challenge.onChange = { [weak self] i in self?.choose(Self.challenges[i]) }
        difficulty = RideSegments(BikePhysics.Assist.offered.map(\.levelTitle), label: "Dificultad")
        difficulty.onChange = { [weak self] i in
            guard let self, self.editable else { return }
            let level = BikePhysics.Assist.offered[i]
            self.game.difficulty = level; self.game.prefs.set(level.rawValue, forKey: "difficulty"); self.game.bike.assist = level; self.game.loadRecords(); self.game.syncState()
        }
        route = RideCycler(Array(BikePhysics.routeNames.prefix(BikePhysics.routeCount)), label: "Ruta", picture: true)
        route.onChange = { [weak self] i in
            guard let self, self.editable else { return }
            self.game.bike.route = i; self.game.prefs.set(i, forKey: "route"); self.game.cameraY = 0; self.game.loadRecords(); self.game.syncState()
        }
        length = RideCycler(Self.lengthTitles, label: "Longitud de la ruta")
        length.onChange = { [weak self] i in
            guard let self, self.editable else { return }
            self.game.lengthIndex = i; self.game.prefs.set(i, forKey: "routeLength"); self.game.loadRecords(); self.game.syncState()
        }
        let mission = RidePlate(); mission.fill = Theme.well; mission.radius = 10; mission.edge = 0
        let head = Theme.stack([missionHeading, NSView(), missionReward], 6, horizontal: true)
        let missionStack = Theme.stack([head, missionTitle, missionBar], 5)
        missionStack.translatesAutoresizingMaskIntoConstraints = false; mission.addSubview(missionStack)
        NSLayoutConstraint.activate([
            missionStack.leadingAnchor.constraint(equalTo: mission.leadingAnchor, constant: 12), missionStack.trailingAnchor.constraint(equalTo: mission.trailingAnchor, constant: -12),
            missionStack.topAnchor.constraint(equalTo: mission.topAnchor, constant: 9), missionStack.bottomAnchor.constraint(equalTo: mission.bottomAnchor, constant: -9),
            head.widthAnchor.constraint(equalTo: missionStack.widthAnchor), missionBar.widthAnchor.constraint(equalTo: missionStack.widthAnchor), missionTitle.widthAnchor.constraint(equalTo: missionStack.widthAnchor)
        ])
        let look = RideButton("Aspecto", kind: .quiet, size: 13) { [weak self] in self?.open(.look) }
        let setup = RideButton("Condiciones", kind: .quiet, size: 13) { [weak self] in self?.open(.setup) }
        let extras = Theme.stack([look, setup], 8, horizontal: true); extras.distribution = .fillEqually
        pages[.main] = column([block("Modo", [modes, race, rival, challenge, challengeDetail]), block("Dificultad", [difficulty, difficultyHint]), block("Ruta", [route, length]), mission])
        missionPlate = mission; extrasRow = extras

        // Look page
        let paints: [String: [NSColor]] = [
            "body": [0xE9AD27, 0xD8352B, 0x2A62E0, 0x2FA4D9, 0x35D07F, 0x7A1F2B, 0xF4EBD9, 0x23262E].map { NSColor(hex: $0) },
            "jacket": [0x2164A7, 0xC0392B, 0x2E7D4F, 0xE8A21F, 0x6B4C9A, 0x23262E, 0x8A9099, 0xF4EBD9].map { NSColor(hex: $0) },
            "helmetColor": [0xE6E9EC, 0xD8352B, 0x2A62E0, 0xFFC53D, 0x35D07F, 0x23262E, 0x8A9099, 0xF27BA8].map { NSColor(hex: $0) },
            "skin": [0xF6D3B8, 0xE8B894, 0xDDA480, 0xB57A50, 0x94603C, 0x6E442A, 0x4F3021, 0xF0C7A0].map { NSColor(hex: $0) },
        ]
        var lookViews: [NSView] = [backButton()]
        for (title, key, name) in [("Moto", "body", "Color de moto"), ("Chaqueta", "jacket", "Color de chaqueta"), ("Casco", "helmetColor", "Color de casco"), ("Piel", "skin", "Color de piel")] {
            let row = RideSwatches(paints[key]!, label: name)
            row.onPick = { [weak self] colour in self?.paint(key, colour) }
            swatches[key] = row
            lookViews.append(block(title, [row]))
        }
        helmet = RideCycler(HelmetStyle.allCases.map(\.title), label: "Estilo del casco")
        helmet.onChange = { [weak self] i in self?.style { $0.art.helmetStyle = HelmetStyle(rawValue: i) ?? .standard; $0.prefs.set(i, forKey: "helmetStyle") } }
        jacket = RideCycler(JacketStyle.allCases.map(\.title), label: "Estilo de la chaqueta")
        jacket.onChange = { [weak self] i in self?.style { $0.art.jacketStyle = JacketStyle(rawValue: i) ?? .standard; $0.prefs.set(i, forKey: "jacketStyle") } }
        livery = RideCycler(Livery.allCases.map(\.title), label: "Decoración de la moto")
        livery.onChange = { [weak self] i in self?.style { $0.art.livery = Livery(rawValue: i) ?? .none; $0.prefs.set(i, forKey: "livery") } }
        liveryRow = block("Decoración de la moto", [livery])
        lookViews += [block("Estilo del casco", [helmet]), block("Estilo de la chaqueta", [jacket]), liveryRow, option("Usar casco", "helmet"), option("Llevar acompañante", "passenger")]
        pages[.look] = column(lookViews)

        // Bike and conditions page
        transmission = RideSegments(["Automático", "Manual"], label: "Cambio de marchas")
        transmission.onChange = { [weak self] i in
            guard let self, self.editable, self.hasGearbox else { return }
            self.game.bike.transmission.automatic = i == 0; self.game.prefs.set(i == 0, forKey: "automatic"); self.game.bike.reset(); self.game.syncState()
        }
        transmissionRow = block("Cambio de marchas", [transmission, transmissionHint])
        pages[.setup] = column([backButton(), option("Noche", "night"), option("Obstáculos y charcos", "obstacles"), option("Clima dinámico", "weather"), transmissionRow, block("Ficha", [specs])])

        let document = FlippedView(); scroll.documentView = document
        scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true; scroll.scrollerStyle = .overlay
        document.translatesAutoresizingMaskIntoConstraints = false
        for stack in [pages[.main]!, pages[.look]!, pages[.setup]!] {
            stack.translatesAutoresizingMaskIntoConstraints = false; document.addSubview(stack)
            NSLayoutConstraint.activate([stack.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 16), stack.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -16), stack.topAnchor.constraint(equalTo: document.topAnchor, constant: 14)])
        }
        NSLayoutConstraint.activate([document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor)])

        // Footer: what is missing or the purchase, and the one big «Rodar».
        let need = Theme.label("", Theme.text(13, .bold), Theme.cream, wraps: true); need.alignment = .center; need.preferredMaxLayoutWidth = Self.sheetWidth - 32
        let buy = RideButton("Desbloquear", kind: .secondary, size: 13) { [weak self] in self?.game.unlockSelection() }
        buy.toolTip = "Se ganan al rodar: 1 cada 80 m y 1 por cada 200 puntos."
        let ride = RideButton("Rodar  ↵", kind: .primary, size: 22) { [weak self] in self?.game.garageRide() }
        ride.keyEquivalent = "\r"; ride.setAccessibilityHelp("Comenzar con el vehículo y la ruta seleccionados")
        game.garageNeedLabel = need; game.garageBuyButton = buy; game.garageRideButton = ride
        footer.setViews([extrasRow, need, buy, ride], in: .leading); footer.orientation = .vertical; footer.alignment = .centerX; footer.spacing = 8
        for v in [extrasRow, need, buy, ride] as [NSView] { v.widthAnchor.constraint(equalTo: footer.widthAnchor).isActive = true }
        ride.heightAnchor.constraint(equalToConstant: 66).isActive = true
        sheet.addSubview(scroll); sheet.addSubview(footer); addSubview(sheet)
        open(.main)
    }
    private var missionPlate: NSView!, extrasRow: NSView!
    private func backButton() -> RideButton {
        RideButton("Volver", kind: .quiet, size: 13, symbol: "chevron.left") { [weak self] in self?.open(.main) }
    }
    private func option(_ title: String, _ key: String) -> RideToggle {
        let toggle = RideToggle(title)
        toggle.onChange = { [weak self] on in self?.set(key, on) }
        toggles[key] = toggle
        return toggle
    }

    // MARK: Layout
    override func layout() {
        super.layout()
        let w = bounds.width, h = bounds.height
        let fullScreen = window?.styleMask.contains(.fullScreen) ?? false
        wordmark.isHidden = w < 1080
        wordmark.frame = NSRect(x: fullScreen ? 24 : 88, y: 15, width: 210, height: 28)
        let tabsW = ([garageTab, progressTab, settingsTab] as [RideButton]).reduce(24.0) { $0 + $1.intrinsicContentSize.width }
        tabsPlate.frame = NSRect(x: (w - tabsW) / 2, y: 8, width: tabsW, height: 46)
        let coinsW = coins.intrinsicContentSize.width
        coins.frame = NSRect(x: w - coinsW - 20, y: 11, width: coinsW, height: 40)
        progressPage.frame = NSRect(x: 0, y: 0, width: w, height: h)
        let sheetX = w - Self.sheetWidth - 20
        sheet.frame = NSRect(x: sheetX, y: 64, width: Self.sheetWidth, height: max(200, h - 64 - 16))
        footer.layoutSubtreeIfNeeded()
        let footerH = footer.fittingSize.height
        footer.frame = NSRect(x: 16, y: sheet.bounds.height - footerH - 16, width: Self.sheetWidth - 32, height: footerH)
        scroll.frame = NSRect(x: 0, y: 2, width: Self.sheetWidth, height: max(80, sheet.bounds.height - footerH - 30))
        sizeDocument()
        let size = min(48.0, max(30, sheetX * 0.06))
        nameLabel.font = Theme.display(size)
        nameLabel.frame = NSRect(x: 26, y: 70, width: sheetX - 40, height: ceil(size * 1.25))
        detailLabel.frame = NSRect(x: 28, y: nameLabel.frame.maxY + 2, width: sheetX - 40, height: 22)
        let available = sheetX - 36, gap = 6.0
        let tileW = min(92, (available - gap * Double(tiles.count - 1)) / Double(tiles.count))
        carousel.frame = NSRect(x: 18, y: h - 106, width: available, height: 92)
        for (i, tile) in tiles.enumerated() { tile.frame = NSRect(x: Double(i) * (tileW + gap), y: 0, width: tileW, height: 92) }
    }
    private func sizeDocument() {
        guard let document = scroll.documentView, let stack = pages[sheetPage] else { return }
        document.layoutSubtreeIfNeeded()
        let height = stack.fittingSize.height + 24
        for constraint in document.constraints where constraint.identifier == "height" { constraint.isActive = false }
        let c = document.heightAnchor.constraint(equalToConstant: max(height, 10)); c.identifier = "height"; c.isActive = true
    }
    /// A scrim behind the name and the top bar, so they read over any sky.
    override func draw(_ dirtyRect: NSRect) {
        NSGradient(colors: [Theme.ink.withAlphaComponent(0.72), Theme.ink.withAlphaComponent(0)])?.draw(in: NSRect(x: 0, y: 0, width: bounds.width, height: 190), angle: 90)
    }
    override func mouseDown(with event: NSEvent) { window?.makeFirstResponder(game) }

    // MARK: Navigation
    func show(_ page: Page) {
        guard game.mode == .garage, window?.attachedSheet == nil else { return }
        self.page = page
        progressPage.isHidden = page != .progress
        if page == .progress { progressPage.refresh(); window?.makeFirstResponder(game) } else { window?.makeFirstResponder(game) }
        for view in [sheet, carousel, nameLabel, detailLabel] as [NSView] { view.isHidden = page != .garage }
        garageTab.chosen = page == .garage; progressTab.chosen = page == .progress
    }
    func open(_ page: SheetPage) {
        sheetPage = page
        extrasRow.isHidden = page != .main
        for (key, stack) in pages { stack.isHidden = key != page }
        sizeDocument()
        scroll.contentView.scroll(to: .zero)
        if window != nil, window?.firstResponder !== game { window?.makeFirstResponder(game) }
    }
    /// Escape goes back one step. Returns false when there was nowhere to go.
    @discardableResult func goBack() -> Bool {
        if page != .garage { show(.garage); return true }
        if sheetPage != .main { open(.main); return true }
        return false
    }

    // MARK: Changes
    private var editable: Bool { game.mode == .garage }
    private var hasGearbox: Bool { ![BikeKind.bmx, .scooter, .electric].contains(game.bike.kind) }
    func select(_ kind: BikeKind) {
        guard editable else { return }
        game.bike.kind = kind
        game.prefs.set(BikeKind.allCases.firstIndex(of: kind) ?? 0, forKey: "vehicle")
        game.loadHandlingPreferences(); game.loadRecords(); game.syncState()
    }
    /// Left and right in the workshop walk along the ten vehicles.
    func stepVehicle(_ step: Int) {
        guard editable, page == .garage, let i = Self.ordered.firstIndex(of: game.bike.kind) else { return }
        let next = max(0, min(Self.ordered.count - 1, i + step))
        if next != i { select(Self.ordered[next]) }
        if window?.firstResponder is RideVehicleTile { window?.makeFirstResponder(tiles[next]) }
    }
    private func choose(_ kind: RideChallengeKind) {
        guard editable else { return }
        game.challengeKind = kind
        game.prefs.set(kind.rawValue, forKey: "challenge"); game.syncState()
    }
    private func modeChosen(_ i: Int) {
        if i < Self.mainModes.count {
            let mode = Self.mainModes[i]
            // Choosing «Carrera» again keeps the circuit if that is the race chosen.
            choose(mode == .race && Self.races.contains(game.challengeKind) ? game.challengeKind : mode)
        } else if !Self.challenges.contains(game.challengeKind) { choose(.wheelie) }
    }
    private func paint(_ key: String, _ colour: NSColor) {
        guard editable else { return }
        switch key {
        case "jacket": game.art.jacket = colour
        case "helmetColor": game.art.helmet = colour
        case "skin": game.art.skin = colour
        default: game.art.body = colour
        }
        game.saveColor(colour, key); game.syncState()
    }
    private func style(_ change: (RideView) -> Void) {
        guard editable else { return }
        change(game); game.syncState()
    }
    private func set(_ key: String, _ value: Bool) {
        guard editable else { return }
        switch key {
        case "helmet": game.art.helmetOn = value
        case "passenger": game.art.passenger = value
        case "weather": game.weatherOn = value; game.loadRecords()
        case "night": game.night = value
        default: game.obstacles = value
        }
        game.prefs.set(value, forKey: key); game.syncState()
    }

    // MARK: Reading the model
    func refresh() {
        let kind = game.bike.kind, progress = game.progress, current = game.challengeKind
        let locked = !progress.isUnlocked(.vehicle(kind))
        nameLabel.stringValue = kind.title.uppercased()
        let cost = RideUnlock.vehicle(kind).cost
        let note = locked ? "Bloqueada · \(cost) monedas" : game.best >= 1 ? "récord de caballito \(Int(game.best)) m" : ""
        detailLabel.stringValue = note.isEmpty ? RideLanguage.tr(kind.subtitle) : RideLanguage.tr(kind.subtitle) + "  ·  " + RideLanguage.tr(note)
        coins.value = progress.wallet
        for tile in tiles {
            let item = RideUnlock.vehicle(tile.kind)
            tile.configure(chosen: tile.kind == kind, cost: progress.isUnlocked(item) ? nil : item.cost, affordable: progress.wallet >= item.cost, paint: GarageThumbnails.paint(tile.kind))
        }

        modes.select(Self.mainModes.firstIndex(of: Self.races.contains(current) ? .race : current) ?? Self.mainModes.count)
        modes.toolTip = current.detail
        race.index = Self.races.firstIndex(of: current) ?? 0; race.isHidden = !Self.races.contains(current)
        rival.index = game.rivalLevel.rawValue; rival.isHidden = !Self.races.contains(current); rival.isEnabled = editable && Self.races.contains(current)
        challenge.index = Self.challenges.firstIndex(of: current) ?? 0; challenge.isHidden = !Self.challenges.contains(current)
        challengeDetail.stringValue = current.detail; challengeDetail.isHidden = Self.mainModes.contains(current)
        difficulty.select(BikePhysics.Assist.offered.firstIndex(of: game.difficulty) ?? 1)
        difficulty.toolTip = game.difficulty.detail
        let assisted = game.access.autoBalance && game.difficulty != .relaxed
        difficultyHint.stringValue = assisted ? "Con equilibrio asistido (Ajustes, ⌘,)." : game.difficulty.detail
        difficultyHint.isHidden = game.difficulty == .normal && !game.access.autoBalance

        let r = max(0, min(BikePhysics.routeCount - 1, game.bike.route))
        route.index = r
        route.picture = RideRouteThumbnails.image(route: r, night: game.night)
        let found = game.secretsFound, stars = RideSecrets.forRoute(r).filter { found.contains($0.id) }.count
        let routeItem = RideUnlock.route(r)
        route.note = progress.isUnlocked(routeItem) ? String(repeating: "★", count: stars) + String(repeating: "☆", count: max(0, 3 - stars)) : "\(RideLanguage.tr("Bloqueada")) · \(routeItem.cost)"
        length.index = game.lengthIndex; length.isHidden = !(current == .free || current == .race)

        game.missions.refresh(); showMission()
        missionPlate.isHidden = Self.races.contains(current)

        swatches["body"]?.colour = game.art.body; swatches["jacket"]?.colour = game.art.jacket
        swatches["helmetColor"]?.colour = game.art.helmet; swatches["skin"]?.colour = game.art.skin
        func priced(_ item: RideUnlock, _ title: String) -> String { progress.isUnlocked(item) ? title : "\(RideLanguage.tr(title)) · \(item.cost)" }
        helmet.items = HelmetStyle.allCases.map { priced(.helmet($0), $0.title) }; helmet.index = game.art.helmetStyle.rawValue
        jacket.items = JacketStyle.allCases.map { priced(.jacket($0), $0.title) }; jacket.index = game.art.jacketStyle.rawValue
        livery.items = Livery.allCases.map { priced(.livery($0), $0.title) }; livery.index = game.art.livery.rawValue
        liveryRow.isHidden = kind == .bmx                           // decorations are not drawn on a BMX
        toggles["helmet"]?.isOn = game.art.helmetOn
        toggles["passenger"]?.isOn = game.art.passenger && kind.supportsPassenger
        toggles["passenger"]?.isHidden = !kind.supportsPassenger
        toggles["night"]?.isOn = game.night
        toggles["obstacles"]?.isOn = game.obstacles
        toggles["weather"]?.isOn = game.weatherOn
        transmission.select(game.bike.transmission.automatic ? 0 : 1)
        transmissionRow.isHidden = !hasGearbox
        transmissionHint.stringValue = "Manual: Q baja marcha y F sube marcha. También puedes usar la Touch Bar."
        transmissionHint.isHidden = game.bike.transmission.automatic
        specs.stringValue = Self.specs(kind)

        if page == .progress { progressPage.refresh() }
        needsLayout = true
    }
    static func specs(_ kind: BikeKind) -> String {
        let rig = kind.rig
        let suspension = kind == .bmx ? "rígida" : "\(Int(rig.frontTravel * 1000)) / \(Int(rig.rearTravel * 1000)) mm"
        return "\(Int((kind.topSpeed * 3.6).rounded())) km/h · \(String(format: "%.1f", kind.engineAcceleration).replacingOccurrences(of: ".", with: ",")) m/s² · suspensión \(suspension) · \(Int(rig.sprungMass)) kg"
    }
    /// One mission: today's closest to being done, otherwise the weekly one.
    private func showMission() {
        let missions = game.missions
        let open = missions.daily.indices.filter { !missions.isDone(daily: $0) }
        let best = open.max { missions.progress(daily: $0) / Double(missions.daily[$0].target) < missions.progress(daily: $1) / Double(missions.daily[$1].target) }
        let shown: (heading: String, mission: Mission, progress: Double)? = best.map { ("Misión de hoy", missions.daily[$0], missions.progress(daily: $0)) }
            ?? (missions.weeklyDone ? nil : ("Misión semanal", missions.weekly, missions.weeklyProgress))
        missionHeading.stringValue = shown?.heading ?? "Misiones"
        missionReward.stringValue = shown.map { "+\($0.mission.reward)" } ?? ""
        missionTitle.stringValue = shown?.mission.title ?? "Todo completado"
        missionBar.fraction = shown.map { min(1, $0.progress / Double(max(1, $0.mission.target))) } ?? 1
        missionBar.setAccessibilityLabel(shown?.mission.title ?? "Misiones")
    }

    // MARK: Hooks that drive the real controls for the automated UI flow test
    func uiSelectRoute(_ index: Int) { route.step(index - route.index) }
    func uiSelectChallenge(_ kind: RideChallengeKind) {
        if let i = Self.races.firstIndex(of: kind) { modeChosen(2); race.step(i - race.index); if game.challengeKind != kind { race.onChange?(i) }; return }
        if let i = Self.mainModes.firstIndex(of: kind) { modeChosen(i); return }
        modeChosen(Self.mainModes.count)
        let i = Self.challenges.firstIndex(of: kind) ?? 0
        challenge.index = i; challenge.onChange?(i)
    }
    func uiSelectRival(_ level: RivalLevel) { rival.step(level.rawValue - rival.index) }
    func uiSelectDifficulty(_ level: BikePhysics.Assist) { difficulty.onChange?(BikePhysics.Assist.offered.firstIndex(of: level) ?? 1) }
    func uiSelectHelmet(_ style: HelmetStyle) { helmet.step(style.rawValue - helmet.index) }
    func uiSelectJacket(_ style: JacketStyle) { jacket.step(style.rawValue - jacket.index) }
    func uiSelectLivery(_ style: Livery) { livery.step(style.rawValue - livery.index) }
    func uiToggle(_ key: String) { toggles[key]?.flip() }
    var uiMissionTitle: String { missionTitle.stringValue }
    var uiRivalEnabled: Bool { !rival.isHidden && rival.isEnabled }
}

/// «WHEELIE RIDE», the second word in amber.
private final class WordmarkView: NSView {
    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
    override func draw(_ dirtyRect: NSRect) {
        let s = NSMutableAttributedString(string: "WHEELIE ", attributes: [.font: Theme.display(15), .foregroundColor: Theme.cream])
        s.append(NSAttributedString(string: "RIDE", attributes: [.font: Theme.display(15), .foregroundColor: Theme.amber]))
        s.draw(at: NSPoint(x: 0, y: 4))
    }
}

/// One vehicle of the carousel: its drawing, and its price while it still has to be bought.
final class RideVehicleTile: NSButton {
    let kind: BikeKind
    var handler: (() -> Void)?
    var onArrow: ((Int) -> Void)?
    private var chosen = false, cost: Int?, affordable = false, paint = NSColor.gray
    init(kind: BikeKind) {
        self.kind = kind
        super.init(frame: .zero)
        title = ""; isBordered = false; target = self; action = #selector(fire)
    }
    required init?(coder: NSCoder) { nil }
    @objc private func fire() { handler?() }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { true }
    override var canBecomeKeyView: Bool { !isHiddenOrHasHiddenAncestor }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 123: onArrow?(-1)
        case 124: onArrow?(1)
        case 36, 76, 49: performClick(nil)      // Return and Space pick this vehicle, they do not start a ride
        default: super.keyDown(with: event)
        }
    }
    func configure(chosen: Bool, cost: Int?, affordable: Bool, paint: NSColor) {
        self.chosen = chosen; self.cost = cost; self.affordable = affordable; self.paint = paint
        var label = kind.title
        if let cost { label += ", " + RideLanguage.tr("Bloqueada") + ", \(cost) " + RideLanguage.tr("monedas") }
        setAccessibilityLabel(label); setAccessibilityValue(chosen ? "seleccionado" : "")
        toolTip = label + "\n" + GarageScreen.specs(kind)
        needsDisplay = true
    }
    override func draw(_ dirtyRect: NSRect) {
        let box = bounds.insetBy(dx: 2, dy: 2)
        Theme.plate(box, radius: 10, fill: chosen ? Theme.raised : Theme.ink, alpha: 0.92, edge: 3)
        let image = GarageThumbnails.image(for: kind)
        let room = NSRect(x: box.minX + 1, y: box.minY + 6, width: box.width - 2, height: box.height - (cost == nil ? 14 : 28))
        let ratio = min(room.width / image.size.width, room.height / image.size.height)
        let size = NSSize(width: image.size.width * ratio, height: image.size.height * ratio)
        image.draw(in: NSRect(x: room.midX - size.width / 2, y: room.midY - size.height / 2, width: size.width, height: size.height), from: .zero, operation: .sourceOver, fraction: cost == nil || affordable ? 1 : 0.65, respectFlipped: true, hints: nil)
        if let cost {
            let text = "\(cost)", w = Theme.width(text, Theme.figure(15))
            let x = box.midX - (w + 16) / 2
            RideCoins.medallion(at: NSPoint(x: x + 6, y: box.maxY - 14), radius: 6)
            Theme.draw(text, in: NSRect(x: x + 16, y: box.maxY - 24, width: w + 2, height: 20), font: Theme.figure(15), colour: affordable ? Theme.amber : Theme.smoke, align: .left)
        }
        let path = NSBezierPath(roundedRect: box.insetBy(dx: 1, dy: 1), xRadius: 9, yRadius: 9)
        if chosen { Theme.amber.setStroke(); path.lineWidth = 2.5; path.stroke() }
        if window?.firstResponder === self { Theme.cream.setStroke(); let ring = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 11, yRadius: 11); ring.lineWidth = 2; ring.stroke() }
    }
}

/// A named switch across the whole width.
final class RideToggle: NSButton {
    var isOn = false { didSet { needsDisplay = true; setAccessibilityValue(NSNumber(value: isOn)) } }
    var onChange: ((Bool) -> Void)?
    private let name: String
    init(_ name: String, help: String? = nil) {
        self.name = name
        super.init(frame: .zero)
        title = name; isBordered = false; target = self; action = #selector(flip)
        setAccessibilityRole(.checkBox); setAccessibilityLabel(name); setAccessibilityValue(NSNumber(value: false))
        if let help { toolTip = help; setAccessibilityHelp(help) }
        heightAnchor.constraint(greaterThanOrEqualToConstant: 34).isActive = true
        setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
    }
    required init?(coder: NSCoder) { nil }
    @objc func flip() { guard isEnabled else { return }; isOn.toggle(); onChange?(isOn) }
    override var intrinsicContentSize: NSSize { NSSize(width: NSView.noIntrinsicMetric, height: 34) }
    override var isFlipped: Bool { true }
    override var acceptsFirstResponder: Bool { isEnabled }
    override var canBecomeKeyView: Bool { isEnabled && !isHiddenOrHasHiddenAncestor }
    override func becomeFirstResponder() -> Bool { needsDisplay = true; return true }
    override func resignFirstResponder() -> Bool { needsDisplay = true; return true }
    override func keyDown(with event: NSEvent) {
        if [36, 76, 49].contains(event.keyCode) { performClick(nil) } else { super.keyDown(with: event) }
    }
    override func draw(_ dirtyRect: NSRect) {
        let p = NSMutableParagraphStyle(); p.lineBreakMode = .byWordWrapping
        let attributes: [NSAttributedString.Key: Any] = [.font: Theme.text(13.5, .semibold), .foregroundColor: Theme.cream, .paragraphStyle: p]
        let text = RideLanguage.tr(name) as NSString, width = bounds.width - 56
        let h = text.boundingRect(with: NSSize(width: width, height: 200), options: .usesLineFragmentOrigin, attributes: attributes).height
        text.draw(with: NSRect(x: 0, y: (bounds.height - h) / 2, width: width, height: h), options: .usesLineFragmentOrigin, attributes: attributes)
        let track = NSRect(x: bounds.width - 46, y: bounds.midY - 12, width: 44, height: 24)
        (isOn ? Theme.amber : Theme.well).setFill(); NSBezierPath(roundedRect: track, xRadius: 12, yRadius: 12).fill()
        Theme.line.setStroke(); let rim = NSBezierPath(roundedRect: track, xRadius: 12, yRadius: 12); rim.lineWidth = 1; rim.stroke()
        (isOn ? Theme.ink : Theme.smoke).setFill()
        NSBezierPath(ovalIn: NSRect(x: isOn ? track.maxX - 21 : track.minX + 3, y: track.minY + 3, width: 18, height: 18)).fill()
        if window?.firstResponder === self { Theme.cream.setStroke(); let ring = NSBezierPath(roundedRect: track.insetBy(dx: -3, dy: -3), xRadius: 15, yRadius: 15); ring.lineWidth = 2; ring.stroke() }
    }
}

/// A picture of each route, composed by the same layers that paint its sky.
enum RideRouteThumbnails {
    private static var cache: [String: NSImage] = [:]
    static func image(route: Int, night: Bool) -> NSImage {
        let key = "\(route).\(night)"
        if let cached = cache[key] { return cached }
        let art = RideRenderer()
        art.viewWidth = 1280; art.viewHeight = 720; art.groundY = 720 * 0.636
        let backdrop = RideBackdrop(art: art)
        backdrop.configure(route: route, night: night, width: 1280, height: 720, backing: 1)
        backdrop.update(camera: 0)
        let image = NSImage(size: NSSize(width: 536, height: 216))
        image.lockFocus()
        if let cg = NSGraphicsContext.current?.cgContext {
            // The middle band of the scene: sky, mountains and the far trees.
            cg.scaleBy(x: 0.5, y: 0.5); cg.translateBy(x: -104, y: -160)
            backdrop.root.render(in: cg)
        }
        image.unlockFocus()
        cache[key] = image
        return image
    }
}
