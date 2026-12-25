import Cocoa

/// The garage library uses a source-list table, preserving native keyboard
/// selection, accessibility and the user's light/dark appearance.
final class GarageSidebarController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let table = GarageTableView()
    private var selectedKind: BikeKind
    private let onSelect: (BikeKind) -> Void
    private let lockText: (BikeKind) -> GarageLock?
    private var synchronizing = false
    /// «Rodar» from the list, so Space works while the list has the focus.
    var onPlay: (() -> Void)?
    static let shortList = 6
    /// Cheapest first; the stored choice is still the index in `BikeKind.allCases`.
    static let ordered: [BikeKind] = BikeKind.allCases.enumerated().sorted {
        (RideUnlock.vehicle($0.element).cost, $0.offset) < (RideUnlock.vehicle($1.element).cost, $1.offset)
    }.map(\.element)
    private var showAll = false
    /// The selected vehicle is never folded away.
    private var expanded: Bool { showAll || (Self.ordered.firstIndex(of: selectedKind) ?? 0) >= Self.shortList }
    var visibleKinds: [BikeKind] { expanded ? Self.ordered : Array(Self.ordered.prefix(Self.shortList)) }
    private var hasMoreRow: Bool { (Self.ordered.firstIndex(of: selectedKind) ?? 0) < Self.shortList }
    @objc func toggleMoreVehicles() { showAll.toggle(); reload() }

    init(kind: BikeKind, lockText: @escaping (BikeKind) -> GarageLock? = { _ in nil }, onSelect: @escaping (BikeKind) -> Void) {
        selectedKind = kind
        self.onSelect = onSelect
        self.lockText = lockText
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }

    override func loadView() {
        let background = NSVisualEffectView()
        background.material = .sidebar
        background.blendingMode = .behindWindow
        background.state = .followsWindowActiveState
        view = background
        let heading = NSTextField(labelWithString: "Vehículos")
        heading.font = .systemFont(ofSize: 24, weight: .bold)
        heading.textColor = .labelColor
        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        let column = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("vehicle"))
        table.addTableColumn(column)
        table.headerView = nil
        table.backgroundColor = .clear
        table.style = .sourceList
        table.rowHeight = 64
        table.intercellSpacing = NSSize(width: 0, height: 3)
        table.allowsEmptySelection = false
        table.allowsMultipleSelection = false
        table.focusRingType = .none
        table.dataSource = self
        table.delegate = self
        table.setAccessibilityLabel("Vehículos del taller")
        scroll.documentView = table
        table.onSpace = { [weak self] in self?.onPlay?() }
        for child in [heading, scroll] { child.translatesAutoresizingMaskIntoConstraints = false; background.addSubview(child) }
        NSLayoutConstraint.activate([
            heading.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 20),
            heading.topAnchor.constraint(equalTo: background.topAnchor, constant: 22),
            heading.trailingAnchor.constraint(lessThanOrEqualTo: background.trailingAnchor, constant: -16),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -8),
            scroll.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -12)
        ])
        // Source-list reloads may auto-select the first row when an empty
        // selection is disallowed. Never publish that transient selection.
        reload()
    }
    private func selectCurrent() {
        let row = visibleKinds.firstIndex(of: selectedKind) ?? 0
        table.selectRowIndexes(IndexSet(integer: row), byExtendingSelection: false)
        table.scrollRowToVisible(row)
    }
    /// Refresh lock labels after coins are spent or earned.
    func reload() {
        guard isViewLoaded else { return }
        synchronizing = true
        table.reloadData()
        selectCurrent()
        synchronizing = false
    }
    func sync(kind: BikeKind) {
        guard selectedKind != kind else { return }
        selectedKind = kind
        reload()
    }
    func numberOfRows(in tableView: NSTableView) -> Int { visibleKinds.count + (hasMoreRow ? 1 : 0) }
    func tableView(_ tableView: NSTableView, shouldSelectRow row: Int) -> Bool { visibleKinds.indices.contains(row) }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let kinds = visibleKinds
        guard kinds.indices.contains(row) else {
            let title = expanded ? "Menos motos" : "Más motos · \(Self.ordered.count - Self.shortList)"
            let button = NSButton(title: title, target: self, action: #selector(toggleMoreVehicles))
            button.isBordered = false; button.font = .systemFont(ofSize: 13, weight: .semibold); button.contentTintColor = .controlAccentColor
            return button
        }
        let identifier = NSUserInterfaceItemIdentifier("GarageVehicleCell")
        let cell = (tableView.makeView(withIdentifier: identifier, owner: self) as? GarageVehicleCell) ?? GarageVehicleCell()
        cell.identifier = identifier
        let kind = kinds[row]
        cell.configure(title: kind.title, subtitle: kind.subtitle, image: GarageThumbnails.image(for: kind), tint: GarageThumbnails.paint(kind), lock: lockText(kind))
        cell.toolTip = Self.specs(kind)
        return cell
    }
    /// The figures that used to crowd the stage, on demand.
    static func specs(_ kind: BikeKind) -> String {
        let rig = kind.rig
        let suspension = kind == .bmx ? "rígida" : "\(Int(rig.frontTravel * 1000)) / \(Int(rig.rearTravel * 1000)) mm"
        return "\(Int((kind.topSpeed * 3.6).rounded())) km/h · \(String(format: "%.1f m/s²", kind.engineAcceleration)) · suspensión \(suspension) · \(Int(rig.sprungMass)) kg"
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        let kinds = visibleKinds
        guard !synchronizing, kinds.indices.contains(table.selectedRow) else { return }
        let kind = kinds[table.selectedRow]
        guard selectedKind != kind else { return }
        selectedKind = kind
        onSelect(kind)
    }
}

/// A vehicle still to be bought: its price, or how far the wallet is from it.
struct GarageLock { let cost: Int, missing: Int }

private final class GarageTableView: NSTableView {
    var onSpace: (() -> Void)?
    override func keyDown(with event: NSEvent) { if event.keyCode == 49 { onSpace?() } else { super.keyDown(with: event) } }
}

private final class GarageVehicleCell: NSTableCellView {
    private let subtitle = NSTextField(labelWithString: "")
    private let tile = NSView()
    private var tint = NSColor.systemGray
    private var buyable = false
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let title = NSTextField(labelWithString: "")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.lineBreakMode = .byTruncatingTail
        subtitle.font = .systemFont(ofSize: 11)
        subtitle.lineBreakMode = .byTruncatingTail; subtitle.usesSingleLineMode = true
        tile.wantsLayer = true; tile.layer?.cornerRadius = 11; tile.layer?.cornerCurve = .continuous
        let icon = NSImageView()
        icon.imageScaling = .scaleProportionallyDown
        imageView = icon; textField = title
        for child in [tile, icon, title, subtitle] { child.translatesAutoresizingMaskIntoConstraints = false; addSubview(child) }
        NSLayoutConstraint.activate([
            tile.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 6),
            tile.centerYAnchor.constraint(equalTo: centerYAnchor),
            tile.widthAnchor.constraint(equalToConstant: 68), tile.heightAnchor.constraint(equalToConstant: 46),
            icon.centerXAnchor.constraint(equalTo: tile.centerXAnchor), icon.centerYAnchor.constraint(equalTo: tile.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 60), icon.heightAnchor.constraint(equalToConstant: 38),
            title.leadingAnchor.constraint(equalTo: tile.trailingAnchor, constant: 10),
            title.bottomAnchor.constraint(equalTo: centerYAnchor, constant: -1),
            title.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            subtitle.leadingAnchor.constraint(equalTo: title.leadingAnchor),
            subtitle.topAnchor.constraint(equalTo: centerYAnchor, constant: 2),
            subtitle.trailingAnchor.constraint(equalTo: title.trailingAnchor)
        ])
        updateColors()
    }
    required init?(coder: NSCoder) { nil }
    /// A locked vehicle shows a padlock and how much is missing; one you can already buy is highlighted.
    func configure(title: String, subtitle text: String, image: NSImage, tint: NSColor, lock: GarageLock?) {
        textField?.stringValue = title
        self.tint = tint
        buyable = lock?.missing == 0
        var shown = text
        if let lock {
            shown = lock.missing == 0 ? "Comprar · \(lock.cost)" : "\(lock.cost) · faltan \(lock.missing)"
            let attachment = NSTextAttachment()
            attachment.image = NSImage(systemSymbolName: buyable ? "lock.open.fill" : "lock.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 9, weight: .semibold))
            let line = NSMutableAttributedString(attachment: attachment)
            line.append(NSAttributedString(string: "  " + RideLanguage.tr(shown)))
            line.addAttribute(.font, value: NSFont.systemFont(ofSize: 11, weight: buyable ? .semibold : .regular), range: NSRange(location: 0, length: line.length))
            subtitle.attributedStringValue = line
        } else { subtitle.stringValue = shown }
        imageView?.image = image
        imageView?.alphaValue = lock != nil && !buyable ? 0.55 : 1
        setAccessibilityLabel("\(title), \(lock != nil ? RideLanguage.tr("Bloqueado") + ", " : "")\(RideLanguage.tr(shown))")
        updateColors()
    }
    override var backgroundStyle: NSView.BackgroundStyle { didSet { updateColors() } }
    private func updateColors() {
        let selected = backgroundStyle == .emphasized
        textField?.textColor = selected ? .alternateSelectedControlTextColor : .labelColor
        subtitle.textColor = selected ? NSColor.alternateSelectedControlTextColor.withAlphaComponent(0.8) : buyable ? .controlAccentColor : .secondaryLabelColor
        tile.layer?.backgroundColor = (selected ? NSColor.white.withAlphaComponent(0.22) : tint.withAlphaComponent(0.16)).cgColor
    }
}

/// A scrollable, native inspector. Changes flow into RideView's existing model;
/// refresh() only reads it and never calls the change callback.
final class GarageInspectorController: NSViewController {
    private unowned let game: RideView
    private let onChange: () -> Void
    /// Selects a vehicle (the sidebar list does the same on wide windows).
    var onVehicle: ((BikeKind) -> Void)?
    /// Opens «Progreso».
    var onProgress: (() -> Void)?
    /// The vehicle popup only exists for when the list on the left is hidden.
    var listHidden = false { didSet { if isViewLoaded && oldValue != listHidden { applyContext() } } }
    private var vehiclePopup: NSPopUpButton!, lengthPopup: NSPopUpButton!
    /// Controls that only make sense for some vehicles or modes: hidden (not just greyed out) when they do not apply.
    private var transmissionViews:[NSView]=[],suspensionViews:[NSView]=[],rivalViews:[NSView]=[],sameViews:[NSView]=[],ghostViews:[NSView]=[],lengthViews:[NSView]=[],liveryViews:[NSView]=[],challengeViews:[NSView]=[],detailViews:[NSView]=[],raceViews:[NSView]=[]
    static let lengthTitles = ["Clásica · 1.200 m", "Larga · 3.000 m", "Maratón · 6.000 m"]
    /// The three modes everybody wants, side by side; the rest live behind «Retos».
    static let mainModes: [RideChallengeKind] = [.free, .endless, .race]
    /// «Carrera» is one mode with two shapes: against one rival, or three laps against three.
    static let races: [RideChallengeKind] = [.race, .circuit]
    static let challenges: [RideChallengeKind] = RideChallengeKind.allCases.filter { !mainModes.contains($0) && !races.contains($0) }
    /// The inspector is a list of sections: a header and a card each. Only the last two fold.
    private struct SectionGroup { let title: String; let header: NSButton; let body: NSStackView }
    private var groups: [SectionGroup] = []
    private var documentView: NSView?
    private var currentBody: NSStackView?
    private static let foldingSections: Set<String> = ["ASPECTO", "MOTO Y CONDICIONES"]
    private var openState: [String: Bool] = [:]
    private var updating = false
    static let cardInset: CGFloat = 14
    private var routePopup: NSPopUpButton!
    private var nightSwitch: NSSwitch!
    private var transmissionPopup: NSPopUpButton!
    private var transmissionHint: NSTextField!
    private var stiffnessSlider: NSSlider!, dampingSlider: NSSlider!
    private var stiffnessValue: NSTextField!, dampingValue: NSTextField!
    private var modeControl: NSSegmentedControl!, challengePopup: NSPopUpButton!, racePopup: NSPopUpButton!
    private var challengeDetail: NSTextField!
    private var ghostCheckbox: NSButton!
    private var wells: [String: NSColorWell] = [:]
    private var options: [String: NSButton] = [:]
    private var missionHeading: NSTextField!, missionTitle: NSTextField!, missionBar: NSProgressIndicator!
    private var rivalPopup: NSPopUpButton!, rivalSameCheckbox: NSButton!
    private var difficultyControl: NSSegmentedControl!, difficultyHint: NSTextField!
    private var helmetPopup: NSPopUpButton!, jacketPopup: NSPopUpButton!, liveryPopup: NSPopUpButton!
    private static let routeTitles = ["Valle · asfalto", "Sierra · tierra", "Dunas · atardecer", "Nieve · hielo y pinos", "Ciudad · lluvia"]
    private var editableControls: [NSControl] = []

    init(game: RideView, onChange: @escaping () -> Void) {
        self.game = game; self.onChange = onChange
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }
    override func loadView() {
        let background = NSVisualEffectView()
        background.material = .underWindowBackground
        background.blendingMode = .withinWindow
        background.state = .followsWindowActiveState
        view = background
        let scroll = NSScrollView(); scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true
        let document = FlippedGarageDocumentView()
        scroll.documentView = document
        documentView = document
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 8
        document.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        document.translatesAutoresizingMaskIntoConstraints = false
        scroll.translatesAutoresizingMaskIntoConstraints = false; background.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: background.topAnchor), scroll.bottomAnchor.constraint(equalTo: background.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            stack.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: document.topAnchor, constant: 18),
            stack.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -22)
        ])
        addSection("VEHÍCULO", to: stack)
        vehiclePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        vehiclePopup.addItems(withTitles: BikeKind.allCases.map(\.title))
        vehiclePopup.target = self; vehiclePopup.action = #selector(vehicleChanged(_:)); vehiclePopup.setAccessibilityLabel("Vehículo")
        editableControls.append(vehiclePopup); addFullWidth(vehiclePopup, to: stack)

        addSection("MODO", to: stack)
        modeControl = NSSegmentedControl(labels: ["Libre", "Sin fin", "Carrera", "Retos"].map { RideLanguage.tr($0) }, trackingMode: .selectOne, target: self, action: #selector(modeChanged(_:)))
        modeControl.segmentStyle = .rounded; modeControl.segmentDistribution = .fillProportionally; modeControl.setAccessibilityLabel("Modo")
        editableControls.append(modeControl); addFullWidth(modeControl, to: stack)
        racePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        racePopup.addItems(withTitles: ["Contra un rival", "Circuito · 3 vueltas"])
        racePopup.target = self; racePopup.action = #selector(raceChanged(_:)); racePopup.setAccessibilityLabel("Tipo de carrera")
        editableControls.append(racePopup); addFullWidth(racePopup, to: stack); raceViews = [racePopup]
        challengePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        challengePopup.addItems(withTitles: Self.challenges.map(\.title))
        challengePopup.target = self; challengePopup.action = #selector(challengeChanged(_:)); challengePopup.setAccessibilityLabel("Reto de la partida")
        editableControls.append(challengePopup); addFullWidth(challengePopup, to: stack)
        challengeDetail = NSTextField(wrappingLabelWithString: "")
        challengeDetail.font = .systemFont(ofSize: 11); challengeDetail.textColor = .secondaryLabelColor
        addFullWidth(challengeDetail, to: stack); challengeViews = [challengePopup]; detailViews = [challengeDetail]
        rivalPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        rivalPopup.addItems(withTitles: RivalLevel.allCases.map(\.title))
        rivalPopup.target = self; rivalPopup.action = #selector(rivalLevelChanged(_:)); rivalPopup.setAccessibilityLabel("Nivel del rival")
        editableControls.append(rivalPopup); addFullWidth(rivalPopup, to: stack); rivalViews = [rivalPopup]

        addSection("DIFICULTAD", to: stack)
        // One difficulty control: it also decides the gas and balance help (the fine switches live under Accessibility › Advanced).
        difficultyControl = NSSegmentedControl(labels: BikePhysics.Assist.offered.map { RideLanguage.tr($0.levelTitle) }, trackingMode: .selectOne, target: self, action: #selector(difficultyChanged(_:)))
        difficultyControl.segmentStyle = .rounded; difficultyControl.setAccessibilityLabel("Dificultad")
        editableControls.append(difficultyControl); addFullWidth(difficultyControl, to: stack)
        difficultyHint = NSTextField(wrappingLabelWithString: "")
        difficultyHint.font = .systemFont(ofSize: 11); difficultyHint.textColor = .secondaryLabelColor
        addFullWidth(difficultyHint, to: stack)

        addSection("RUTA", to: stack)
        routePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        routePopup.addItems(withTitles: Self.routeTitles)
        routePopup.target = self; routePopup.action = #selector(routeChanged(_:)); routePopup.setAccessibilityLabel("Ruta")
        editableControls.append(routePopup); addFullWidth(routePopup, to: stack)
        lengthPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        lengthPopup.addItems(withTitles: Self.lengthTitles)
        lengthPopup.target = self; lengthPopup.action = #selector(lengthChanged(_:)); lengthPopup.setAccessibilityLabel("Longitud de la ruta")
        editableControls.append(lengthPopup); addFullWidth(lengthPopup, to: stack); lengthViews = [lengthPopup]

        addSection("MISIÓN", to: stack)
        missionHeading = NSTextField(labelWithString: ""); missionHeading.font = .systemFont(ofSize: 11, weight: .medium); missionHeading.textColor = .secondaryLabelColor
        addFullWidth(missionHeading, to: stack)
        missionTitle = NSTextField(wrappingLabelWithString: ""); missionTitle.font = .systemFont(ofSize: 14, weight: .semibold)
        addFullWidth(missionTitle, to: stack)
        missionBar = NSProgressIndicator(); missionBar.style = .bar; missionBar.isIndeterminate = false; missionBar.minValue = 0; missionBar.maxValue = 1
        missionBar.setAccessibilityLabel("Misión")
        addFullWidth(missionBar, to: stack)
        let statsButton = NSButton(title: "Progreso ›", target: self, action: #selector(showProgress))
        statsButton.isBordered = false; statsButton.alignment = .left; statsButton.font = .systemFont(ofSize: 12, weight: .semibold); statsButton.contentTintColor = .controlAccentColor
        addFullWidth(statsButton, to: stack)

        addSection("ASPECTO", to: stack)
        for (title, key) in [("Moto", "body"), ("Chaqueta", "jacket"), ("Casco", "helmetColor"), ("Piel", "skin")] {
            let well = NSColorWell(frame: .zero)
            well.target = self; well.action = #selector(colorChanged(_:)); well.identifier = NSUserInterfaceItemIdentifier(key)
            well.controlSize = .small; well.setAccessibilityLabel("Color de \(title.lowercased())")
            well.widthAnchor.constraint(equalToConstant: 50).isActive = true; well.heightAnchor.constraint(equalToConstant: 23).isActive = true
            wells[key] = well; editableControls.append(well)
            addFullWidth(labeledRow(title, control: well), to: stack)
        }
        helmetPopup = NSPopUpButton(frame: .zero, pullsDown: false); helmetPopup.addItems(withTitles: HelmetStyle.allCases.map(\.title))
        jacketPopup = NSPopUpButton(frame: .zero, pullsDown: false); jacketPopup.addItems(withTitles: JacketStyle.allCases.map(\.title))
        liveryPopup = NSPopUpButton(frame: .zero, pullsDown: false); liveryPopup.addItems(withTitles: Livery.allCases.map(\.title))
        for (title, popup, action) in [("Estilo del casco", helmetPopup!, #selector(helmetChanged(_:))), ("Estilo de la chaqueta", jacketPopup!, #selector(jacketChanged(_:))), ("Decoración de la moto", liveryPopup!, #selector(liveryChanged(_:)))] {
            popup.target = self; popup.action = action; popup.setAccessibilityLabel(title)
            editableControls.append(popup)
            // The caption sits above the control: the longest titles ("Bandas reflectantes") no longer squash it.
            let caption = NSTextField(labelWithString: title); caption.font = .systemFont(ofSize: 11); caption.textColor = .secondaryLabelColor
            let column = NSStackView(views: [caption, popup]); column.orientation = .vertical; column.alignment = .leading; column.spacing = 3
            popup.translatesAutoresizingMaskIntoConstraints = false; popup.widthAnchor.constraint(equalTo: column.widthAnchor).isActive = true
            addFullWidth(column, to: stack)
            if popup === liveryPopup { liveryViews = [column] }
        }
        for (title, key) in [("Usar casco", "helmet"), ("Llevar acompañante", "passenger")] { addOption(title, key, to: stack) }

        addSection("MOTO Y CONDICIONES", to: stack)
        nightSwitch = NSSwitch(); nightSwitch.target = self; nightSwitch.action = #selector(nightChanged(_:)); nightSwitch.setAccessibilityLabel("Noche")
        editableControls.append(nightSwitch); addFullWidth(labeledRow("Noche", control: nightSwitch), to: stack)
        for (title, key) in [("Obstáculos y charcos", "obstacles"), ("Clima dinámico (niebla y tormentas)", "weather"), ("Frenos ABS", "abs")] { addOption(title, key, to: stack) }
        ghostCheckbox = NSButton(checkboxWithTitle: "Mostrar mi mejor recorrido", target: self, action: #selector(ghostChanged(_:)))
        ghostCheckbox.font = .systemFont(ofSize: 12)
        ghostCheckbox.setAccessibilityHelp("El fantasma aparece después de completar una ruta; compites contra tu mejor tiempo con estos ajustes.")
        editableControls.append(ghostCheckbox); addFullWidth(ghostCheckbox, to: stack); ghostViews = [ghostCheckbox]
        rivalSameCheckbox = NSButton(checkboxWithTitle: "El rival usa mi mismo vehículo", target: self, action: #selector(rivalSameChanged(_:)))
        rivalSameCheckbox.font = .systemFont(ofSize: 12)
        editableControls.append(rivalSameCheckbox); addFullWidth(rivalSameCheckbox, to: stack); sameViews = [rivalSameCheckbox]
        transmissionPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        transmissionPopup.addItems(withTitles: ["Cambio automático", "Cambio manual"])
        transmissionPopup.target = self; transmissionPopup.action = #selector(transmissionChanged(_:))
        transmissionPopup.setAccessibilityLabel("Cambio de marchas")
        editableControls.append(transmissionPopup); addFullWidth(transmissionPopup, to: stack); transmissionViews=[transmissionPopup]
        transmissionHint = NSTextField(wrappingLabelWithString: "")
        transmissionHint.font = .systemFont(ofSize: 11); transmissionHint.textColor = .secondaryLabelColor
        addFullWidth(transmissionHint, to: stack)
        stiffnessSlider = NSSlider(value: 1, minValue: 0.65, maxValue: 1.45, target: self, action: #selector(suspensionChanged(_:)))
        dampingSlider = NSSlider(value: 1, minValue: 0.6, maxValue: 1.6, target: self, action: #selector(suspensionChanged(_:)))
        stiffnessValue = metricLabel(); dampingValue = metricLabel()
        for (title, slider, value) in [("Dureza", stiffnessSlider!, stiffnessValue!), ("Amortiguación", dampingSlider!, dampingValue!)] {
            slider.isContinuous = true; slider.setAccessibilityLabel(title + " de suspensión")
            editableControls.append(slider)
            let row=labeledRow(title, control: value)
            addFullWidth(row, to: stack)
            addFullWidth(slider, to: stack)
            suspensionViews += [row, slider]
        }
        let restore = NSButton(title: "Restaurar suspensión", target: self, action: #selector(restoreSuspension))
        restore.bezelStyle = .rounded; editableControls.append(restore); addFullWidth(restore, to: stack); suspensionViews.append(restore)
        let suspensionHint = NSTextField(wrappingLabelWithString: "Blanda absorbe baches; dura reduce el hundimiento.")
        suspensionHint.font = .systemFont(ofSize: 11); suspensionHint.textColor = .secondaryLabelColor
        addFullWidth(suspensionHint, to: stack); suspensionViews.append(suspensionHint)
        refresh()
    }
    override func viewDidLoad() {
        super.viewDidLoad()
        refresh()
    }
    private func metricLabel() -> NSTextField {
        let field = NSTextField(labelWithString: "—")
        field.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        field.alignment = .right
        return field
    }
    private func addSection(_ title: String, to stack: NSStackView) {
        let folding = Self.foldingSections.contains(title)
        let header = NSButton(title: title, target: self, action: #selector(toggleSection(_:)))
        header.isBordered = false; header.alignment = .left; header.imagePosition = .imageLeading; header.imageHugsTitle = true
        header.identifier = NSUserInterfaceItemIdentifier(title); header.setAccessibilityLabel(title.capitalized)
        let body = SettingsCard(); body.orientation = .vertical; body.alignment = .leading; body.spacing = 10; body.edgeInsets = NSEdgeInsets(top: 12, left: Self.cardInset, bottom: 12, right: Self.cardInset)
        for view in [header, body] {
            view.translatesAutoresizingMaskIntoConstraints = false; stack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        stack.setCustomSpacing(6, after: header); stack.setCustomSpacing(14, after: body)
        // The mission card says what it is by itself.
        header.isHidden = title == "MISIÓN"
        let group = SectionGroup(title: title, header: header, body: body)
        Self.styleHeader(header)
        groups.append(group); currentBody = body
        setSection(group, open: !folding || UserDefaults.standard.bool(forKey: "garage.open." + title))
    }
    /// Section titles are stored in capitals (they are identifiers); they are shown in sentence case, as system settings do.
    static func styleHeader(_ header: NSButton) {
        let shown = RideLanguage.tr(header.title), sentence = shown.prefix(1).uppercased() + shown.dropFirst().lowercased()
        header.attributedTitle = NSAttributedString(string: sentence, attributes: [.font: NSFont.systemFont(ofSize: 12, weight: .semibold), .foregroundColor: NSColor.secondaryLabelColor])
    }
    private func setSection(_ group: SectionGroup, open: Bool) {
        openState[group.title] = open
        group.body.isHidden = !open
        guard Self.foldingSections.contains(group.title) else { return }
        group.header.image = NSImage(systemSymbolName: open ? "chevron.down" : "chevron.right", accessibilityDescription: open ? "Plegar" : "Desplegar")?
            .withSymbolConfiguration(.init(pointSize: 8, weight: .bold))
        group.header.setAccessibilityValue(open ? "desplegada" : "plegada")
    }
    @objc private func toggleSection(_ sender: NSButton) {
        guard let group = groups.first(where: { $0.header === sender }), Self.foldingSections.contains(group.title) else { return }
        let open = !(openState[group.title] ?? false)
        setSection(group, open: open)
        UserDefaults.standard.set(open, forKey: "garage.open." + group.title)
    }
    private func addOption(_ title: String, _ key: String, to stack: NSStackView) {
        let checkbox = NSButton(checkboxWithTitle: title, target: self, action: #selector(optionChanged(_:)))
        checkbox.font = .systemFont(ofSize: 12); checkbox.identifier = NSUserInterfaceItemIdentifier(key)
        options[key] = checkbox; editableControls.append(checkbox); addFullWidth(checkbox, to: stack)
    }
    private func addFullWidth(_ child: NSView, to stack: NSStackView) {
        let target = currentBody ?? stack
        child.translatesAutoresizingMaskIntoConstraints = false; target.addArrangedSubview(child)
        if currentBody != nil {   // inside a card: keep the content inside its padding
            child.leadingAnchor.constraint(equalTo: target.leadingAnchor, constant: Self.cardInset).isActive = true
            child.trailingAnchor.constraint(equalTo: target.trailingAnchor, constant: -Self.cardInset).isActive = true
        } else { child.widthAnchor.constraint(equalTo: target.widthAnchor).isActive = true }
    }
    private func labeledRow(_ title: String, control: NSView) -> NSView {
        let row = NSView(); let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: 12)
        label.translatesAutoresizingMaskIntoConstraints = false; control.translatesAutoresizingMaskIntoConstraints = false
        row.addSubview(label); row.addSubview(control)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: row.leadingAnchor), label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            control.trailingAnchor.constraint(equalTo: row.trailingAnchor), control.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: control.leadingAnchor, constant: -10),
            row.heightAnchor.constraint(greaterThanOrEqualToConstant: 25),
            row.heightAnchor.constraint(greaterThanOrEqualTo: control.heightAnchor)
        ])
        control.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return row
    }
    func endEditing() {
        wells.values.forEach { $0.deactivate() }
        NSColorPanel.shared.orderOut(nil)
    }
    func refresh() {
        guard isViewLoaded else { return }
        updating = true
        defer { updating = false }
        for (i, title) in Self.routeTitles.enumerated() {
            let item = RideUnlock.route(i)
            routePopup.item(at: i)?.title = game.progress.isUnlocked(item) ? title : "\(title) · 🔒 \(item.cost)"
        }
        routePopup.selectItem(at: max(0, min(BikePhysics.routeCount - 1, game.bike.route)))
        for (i, kind) in BikeKind.allCases.enumerated() {
            let item = RideUnlock.vehicle(kind)
            vehiclePopup.item(at: i)?.title = game.progress.isUnlocked(item) ? kind.title : "\(kind.title) · 🔒 \(item.cost)"
        }
        vehiclePopup.selectItem(at: BikeKind.allCases.firstIndex(of: game.bike.kind) ?? 0)
        func lockText(_ item: RideUnlock, _ title: String) -> String { game.progress.isUnlocked(item) ? title : "\(title) · 🔒 \(item.cost)" }
        for (i, style) in HelmetStyle.allCases.enumerated() { helmetPopup.item(at: i)?.title = lockText(.helmet(style), style.title) }
        for (i, style) in JacketStyle.allCases.enumerated() { jacketPopup.item(at: i)?.title = lockText(.jacket(style), style.title) }
        for (i, style) in Livery.allCases.enumerated() { liveryPopup.item(at: i)?.title = lockText(.livery(style), style.title) }
        helmetPopup.selectItem(at: game.art.helmetStyle.rawValue); jacketPopup.selectItem(at: game.art.jacketStyle.rawValue); liveryPopup.selectItem(at: game.art.livery.rawValue)
        nightSwitch.state = game.night ? .on : .off
        transmissionPopup.selectItem(at: game.bike.transmission.automatic ? 0 : 1)
        transmissionHint.stringValue = game.bike.kind == .bmx ? "La BMX conserva su desarrollo fijo y rueda libre; su cuadro es rígido, sin suspensión que ajustar." : game.bike.kind == .scooter ? "El scooter ajusta su transmisión automáticamente." : game.bike.kind == .electric ? "La eléctrica tiene una sola marcha: el par es instantáneo." : "Manual: Q baja marcha y F sube marcha. También puedes usar la Touch Bar."
        stiffnessSlider.doubleValue = game.bike.suspensionStiffness
        dampingSlider.doubleValue = game.bike.suspensionDamping
        stiffnessValue.stringValue = "\(Int((game.bike.suspensionStiffness * 100).rounded())) %"
        dampingValue.stringValue = "\(Int((game.bike.suspensionDamping * 100).rounded())) %"
        modeControl.selectedSegment = Self.mainModes.firstIndex(of: Self.races.contains(game.challengeKind) ? .race : game.challengeKind) ?? Self.mainModes.count
        if let index = Self.races.firstIndex(of: game.challengeKind) { racePopup.selectItem(at: index) }
        modeControl.toolTip = game.challengeKind.detail
        if let index = Self.challenges.firstIndex(of: game.challengeKind) { challengePopup.selectItem(at: index) }
        challengeDetail.stringValue = game.challengeKind.detail
        lengthPopup.selectItem(at: game.lengthIndex)
        let longRoutes = game.challengeKind == .free || game.challengeKind == .race
        lengthPopup.isEnabled = longRoutes && game.mode == .garage
        ghostCheckbox.state = game.ghostEnabled ? .on : .off
        rivalPopup.selectItem(at: game.rivalLevel.rawValue)
        difficultyControl.selectedSegment = BikePhysics.Assist.offered.firstIndex(of: game.difficulty) ?? 1; difficultyHint.stringValue = game.difficulty.detail
        difficultyControl.toolTip = game.difficulty.detail
        // Balance help lives in the difficulty: «Relajado» includes it, the other levels say when it is added.
        if game.access.autoBalance && game.difficulty != .relaxed { difficultyHint.stringValue = "Con equilibrio asistido (Ajustes, ⌘,)." }
        difficultyHint.isHidden = game.difficulty == .normal && !game.access.autoBalance
        rivalSameCheckbox.state = game.rivalSameVehicle ? .on : .off
        game.missions.refresh()
        showMission()
        wells["body"]?.color = game.art.body; wells["jacket"]?.color = game.art.jacket
        wells["helmetColor"]?.color = game.art.helmet; wells["skin"]?.color = game.art.skin
        options["helmet"]?.state = game.art.helmetOn ? .on : .off
        options["passenger"]?.state = game.art.passenger ? .on : .off
        options["obstacles"]?.state = game.obstacles ? .on : .off
        options["abs"]?.state = game.absOn ? .on : .off
        options["weather"]?.state = game.weatherOn ? .on : .off
        let canEdit = game.mode == .garage
        editableControls.forEach { $0.isEnabled = canEdit }
        rivalPopup.isEnabled = canEdit && Self.races.contains(game.challengeKind)
        rivalSameCheckbox.isEnabled = canEdit && Self.races.contains(game.challengeKind)
        transmissionPopup.isEnabled = canEdit && game.bike.kind != .bmx && game.bike.kind != .scooter && game.bike.kind != .electric
        options["passenger"]?.isEnabled = canEdit && game.bike.kind.supportsPassenger
        applyContext()
    }
    /// Hides the controls that do not apply to the selected vehicle or mode, instead of leaving them greyed out.
    private func applyContext() {
        let kind = game.bike.kind, challenge = game.challengeKind
        let hasGearbox = kind != .bmx && kind != .scooter && kind != .electric
        transmissionViews.forEach { $0.isHidden = !hasGearbox }
        suspensionViews.forEach { $0.isHidden = kind == .bmx }                       // a rigid frame has nothing to tune
        rivalViews.forEach { $0.isHidden = !(challenge == .race || challenge == .circuit) }
        sameViews.forEach { $0.isHidden = !(challenge == .race || challenge == .circuit) }
        raceViews.forEach { $0.isHidden = !Self.races.contains(challenge) }
        challengeViews.forEach { $0.isHidden = !Self.challenges.contains(challenge) }
        detailViews.forEach { $0.isHidden = Self.mainModes.contains(challenge) }
        ghostViews.forEach { $0.isHidden = challenge == .endless || challenge == .tutorial }
        lengthViews.forEach { $0.isHidden = !(challenge == .free || challenge == .race) }
        liveryViews.forEach { $0.isHidden = kind == .bmx }                           // decorations are not drawn on a BMX
        options["passenger"]?.isHidden = !kind.supportsPassenger
        options["abs"]?.isHidden = kind == .bmx
        groups.first { $0.title == "VEHÍCULO" }.map { $0.header.isHidden = !listHidden; $0.body.isHidden = !listHidden }
    }
    /// One mission: today's closest to being done, otherwise the weekly one.
    private func showMission() {
        let missions = game.missions
        let open = missions.daily.indices.filter { !missions.isDone(daily: $0) }
        let best = open.max { missions.progress(daily: $0) / Double(missions.daily[$0].target) < missions.progress(daily: $1) / Double(missions.daily[$1].target) }
        let shown: (heading: String, mission: Mission, progress: Double)? = best.map { ("Misión de hoy", missions.daily[$0], missions.progress(daily: $0)) }
            ?? (missions.weeklyDone ? nil : ("Misión semanal", missions.weekly, missions.weeklyProgress))
        missionHeading.stringValue = shown.map { "\($0.heading) · +\($0.mission.reward)" } ?? "Misiones"
        missionTitle.stringValue = shown?.mission.title ?? "Todo completado"
        missionBar.doubleValue = shown.map { min(1, $0.progress / Double(max(1, $0.mission.target))) } ?? 1
        missionBar.setAccessibilityValueDescription(shown.map { "\(Int($0.progress))/\($0.mission.target)" } ?? "")
    }
    /// Developer aid: the whole inspector (every section open, nothing saved) as one tall image.
    func uiFullImage(width: CGFloat = 330) -> NSImage? {
        guard let document = documentView else { return nil }
        let saved = groups.map { openState[$0.title] ?? false }
        groups.forEach { setSection($0, open: true) }
        document.frame = NSRect(x: 0, y: 0, width: width, height: 10)
        document.layoutSubtreeIfNeeded()
        let height = document.fittingSize.height
        document.frame = NSRect(x: 0, y: 0, width: width, height: height); document.layoutSubtreeIfNeeded()
        var image: NSImage?
        if let rep = document.bitmapImageRepForCachingDisplay(in: document.bounds) {
            document.cacheDisplay(in: document.bounds, to: rep)
            image = NSImage(size: document.bounds.size); image?.addRepresentation(rep)
        }
        for (group, open) in zip(groups, saved) { setSection(group, open: open) }
        applyContext()
        return image
    }
    // Hooks that drive the real controls (popups, checkboxes, buttons) for the automated UI flow test.
    func uiSelectRoute(_ index: Int) { routePopup.selectItem(at: index); routeChanged(routePopup) }
    func uiSelectChallenge(_ kind: RideChallengeKind) {
        if let i = Self.races.firstIndex(of: kind) { modeControl.selectedSegment = 2; modeChanged(modeControl); racePopup.selectItem(at: i); raceChanged(racePopup); return }
        if let i = Self.mainModes.firstIndex(of: kind) { modeControl.selectedSegment = i; modeChanged(modeControl); return }
        modeControl.selectedSegment = Self.mainModes.count; modeChanged(modeControl)
        challengePopup.selectItem(at: Self.challenges.firstIndex(of: kind) ?? 0); challengeChanged(challengePopup)
    }
    func uiSelectRival(_ level: RivalLevel) { rivalPopup.selectItem(at: level.rawValue); rivalLevelChanged(rivalPopup) }
    func uiToggle(_ key: String) { guard let b = options[key] else { return }; b.state = b.state == .on ? .off : .on; optionChanged(b) }
    func uiToggleRivalVehicle() { rivalSameCheckbox.state = rivalSameCheckbox.state == .on ? .off : .on; rivalSameChanged(rivalSameCheckbox) }
    var uiMissionTitle: String { missionTitle.stringValue }
    var uiRivalEnabled: Bool { rivalPopup.isEnabled && rivalSameCheckbox.isEnabled }
    @objc private func vehicleChanged(_ sender: NSPopUpButton) {
        guard !updating, sender.indexOfSelectedItem >= 0, sender.indexOfSelectedItem < BikeKind.allCases.count else { return }
        onVehicle?(BikeKind.allCases[sender.indexOfSelectedItem])
    }
    @objc private func transmissionChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, game.bike.kind != .bmx, game.bike.kind != .scooter, game.bike.kind != .electric else { return }
        game.bike.transmission.automatic = sender.indexOfSelectedItem == 0
        game.prefs.set(game.bike.transmission.automatic, forKey: "automatic")
        game.bike.reset(); game.needsDisplay = true; onChange()
    }
    @objc private func suspensionChanged(_ sender: NSSlider) {
        guard !updating, game.mode == .garage else { return }
        game.bike.suspensionStiffness = stiffnessSlider.doubleValue
        game.bike.suspensionDamping = dampingSlider.doubleValue
        persistSuspension()
    }
    @objc private func restoreSuspension() {
        guard !updating, game.mode == .garage else { return }
        game.bike.suspensionStiffness = 1; game.bike.suspensionDamping = 1
        persistSuspension()
    }
    private func persistSuspension() {
        let prefix = "suspension." + game.bike.kind.rawValue
        game.prefs.set(game.bike.suspensionStiffness, forKey: prefix + ".stiffness")
        game.prefs.set(game.bike.suspensionDamping, forKey: prefix + ".damping")
        game.bike.reset(); game.needsDisplay = true; onChange()
    }
    private func choose(_ kind: RideChallengeKind) {
        game.challengeKind = kind
        game.prefs.set(kind.rawValue, forKey: "challenge"); onChange()
    }
    @objc private func modeChanged(_ sender: NSSegmentedControl) {
        guard !updating, game.mode == .garage, sender.selectedSegment >= 0 else { return }
        if sender.selectedSegment < Self.mainModes.count {
            let mode = Self.mainModes[sender.selectedSegment]
            // Clicking «Carrera» again keeps the circuit if that is the race chosen.
            choose(mode == .race && Self.races.contains(game.challengeKind) ? game.challengeKind : mode)
        } else if !Self.challenges.contains(game.challengeKind) { choose(.wheelie) }
    }
    @objc private func raceChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, Self.races.indices.contains(sender.indexOfSelectedItem) else { return }
        choose(Self.races[sender.indexOfSelectedItem])
    }
    @objc private func challengeChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, Self.challenges.indices.contains(sender.indexOfSelectedItem) else { return }
        choose(Self.challenges[sender.indexOfSelectedItem])
    }
    @objc private func lengthChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, sender.indexOfSelectedItem >= 0, sender.indexOfSelectedItem < BikePhysics.routeLengths.count else { return }
        game.lengthIndex = sender.indexOfSelectedItem
        game.prefs.set(game.lengthIndex, forKey: "routeLength"); game.loadRecords(); onChange()
    }
    @objc private func ghostChanged(_ sender: NSButton) {
        guard !updating, game.mode == .garage else { return }
        game.ghostEnabled = sender.state == .on
        game.prefs.set(game.ghostEnabled, forKey: "ghost"); onChange()
    }
    @objc private func helmetChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, let style = HelmetStyle(rawValue: sender.indexOfSelectedItem) else { return }
        game.art.helmetStyle = style; game.prefs.set(style.rawValue, forKey: "helmetStyle"); onChange()
    }
    @objc private func jacketChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, let style = JacketStyle(rawValue: sender.indexOfSelectedItem) else { return }
        game.art.jacketStyle = style; game.prefs.set(style.rawValue, forKey: "jacketStyle"); onChange()
    }
    @objc private func liveryChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, let style = Livery(rawValue: sender.indexOfSelectedItem) else { return }
        game.art.livery = style; game.prefs.set(style.rawValue, forKey: "livery"); onChange()
    }
    func uiSelectHelmet(_ style: HelmetStyle) { helmetPopup.selectItem(at: style.rawValue); helmetChanged(helmetPopup) }
    func uiSelectJacket(_ style: JacketStyle) { jacketPopup.selectItem(at: style.rawValue); jacketChanged(jacketPopup) }
    func uiSelectLivery(_ style: Livery) { liveryPopup.selectItem(at: style.rawValue); liveryChanged(liveryPopup) }
    @objc private func difficultyChanged(_ sender: NSSegmentedControl) {
        guard !updating, game.mode == .garage, BikePhysics.Assist.offered.indices.contains(sender.selectedSegment) else { return }
        let level = BikePhysics.Assist.offered[sender.selectedSegment]
        game.difficulty = level; game.prefs.set(level.rawValue, forKey: "difficulty"); game.bike.assist = level; game.loadRecords(); onChange()
    }
    func uiSelectDifficulty(_ level: BikePhysics.Assist) { difficultyControl.selectedSegment = BikePhysics.Assist.offered.firstIndex(of: level) ?? 1; difficultyChanged(difficultyControl) }
    /// Test hooks for the folded sections.
    func uiSetExtras(_ open: Bool) { groups.filter { Self.foldingSections.contains($0.title) }.forEach { setSection($0, open: open) } }
    var uiExtrasHidden: Bool { groups.filter { Self.foldingSections.contains($0.title) }.allSatisfy { $0.body.isHidden } }
    var uiVehiclePopupHidden: Bool { groups.first { $0.title == "VEHÍCULO" }?.body.isHidden ?? true }
    @objc private func rivalLevelChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, let level = RivalLevel(rawValue: sender.indexOfSelectedItem) else { return }
        game.rivalLevel = level; game.prefs.set(level.rawValue, forKey: "rivalLevel"); onChange()
    }
    @objc private func rivalSameChanged(_ sender: NSButton) {
        guard !updating, game.mode == .garage else { return }
        game.rivalSameVehicle = sender.state == .on; game.prefs.set(game.rivalSameVehicle, forKey: "rivalSame"); onChange()
    }
    @objc private func showProgress() { onProgress?() }
    @objc private func routeChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage else { return }
        game.bike.route = max(0, min(BikePhysics.routeCount - 1, sender.indexOfSelectedItem))
        game.prefs.set(game.bike.route, forKey: "route"); game.cameraY = 0; game.loadRecords(); onChange()
    }
    @objc private func nightChanged(_ sender: NSSwitch) {
        guard !updating, game.mode == .garage else { return }
        game.night = sender.state == .on; game.prefs.set(game.night, forKey: "night"); onChange()
    }
    @objc private func colorChanged(_ sender: NSColorWell) {
        guard !updating, game.mode == .garage, let key = sender.identifier?.rawValue else { return }
        switch key {
        case "jacket": game.art.jacket = sender.color
        case "helmetColor": game.art.helmet = sender.color
        case "skin": game.art.skin = sender.color
        default: game.art.body = sender.color
        }
        game.saveColor(sender.color, key); onChange()
    }
    @objc private func optionChanged(_ sender: NSButton) {
        guard !updating, game.mode == .garage, let key = sender.identifier?.rawValue else { return }
        let value = sender.state == .on
        switch key { case "helmet": game.art.helmetOn = value; case "passenger": game.art.passenger = value; case "abs": game.absOn = value; game.loadRecords(); case "weather": game.weatherOn = value; game.loadRecords(); default: game.obstacles = value }
        game.prefs.set(value, forKey: key); onChange()
    }
}

private final class FlippedGarageDocumentView: NSView {
    override var isFlipped: Bool { true }
}


/// A grouped, inset container for one section of settings, like the rounded groups in System Settings.
final class SettingsCard: NSStackView {
    override init(frame frameRect: NSRect) { super.init(frame: frameRect); wantsLayer = true; layer?.cornerRadius = 14; layer?.cornerCurve = .continuous; layer?.borderWidth = 0.5 }
    required init?(coder: NSCoder) { nil }
    override func viewDidChangeEffectiveAppearance() { super.viewDidChangeEffectiveAppearance(); refreshColors() }
    override func viewDidMoveToWindow() { super.viewDidMoveToWindow(); refreshColors() }
    private func refreshColors() {
        effectiveAppearance.performAsCurrentDrawingAppearance {
            layer?.backgroundColor = NSColor.labelColor.withAlphaComponent(0.045).cgColor
            layer?.borderColor = NSColor.separatorColor.cgColor
        }
    }
}
