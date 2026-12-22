import Cocoa

/// The garage library uses a source-list table, preserving native keyboard
/// selection, accessibility and the user's light/dark appearance.
final class GarageSidebarController: NSViewController, NSTableViewDataSource, NSTableViewDelegate {
    private let table = NSTableView()
    private var selectedKind: BikeKind
    private let onSelect: (BikeKind) -> Void
    private let lockText: (BikeKind) -> String?
    private var synchronizing = false

    init(kind: BikeKind, lockText: @escaping (BikeKind) -> String? = { _ in nil }, onSelect: @escaping (BikeKind) -> Void) {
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
        let footer = NSTextField(wrappingLabelWithString: "Selecciona un vehículo para preparar tu próxima salida.")
        footer.font = .systemFont(ofSize: 11)
        footer.textColor = .tertiaryLabelColor
        for child in [heading, scroll, footer] { child.translatesAutoresizingMaskIntoConstraints = false; background.addSubview(child) }
        NSLayoutConstraint.activate([
            heading.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 20),
            heading.topAnchor.constraint(equalTo: background.topAnchor, constant: 22),
            heading.trailingAnchor.constraint(lessThanOrEqualTo: background.trailingAnchor, constant: -16),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 12),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 8),
            scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -8),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -16),
            footer.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 20),
            footer.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -20),
            footer.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -20)
        ])
        // Source-list reloads may auto-select the first row when an empty
        // selection is disallowed. Never publish that transient selection.
        synchronizing = true
        table.reloadData()
        table.selectRowIndexes(IndexSet(integer: BikeKind.allCases.firstIndex(of: selectedKind) ?? 0), byExtendingSelection: false)
        synchronizing = false
    }
    /// Refresh lock labels after coins are spent or earned.
    func reload() {
        guard isViewLoaded else { return }
        synchronizing = true
        table.reloadData()
        table.selectRowIndexes(IndexSet(integer: BikeKind.allCases.firstIndex(of: selectedKind) ?? 0), byExtendingSelection: false)
        synchronizing = false
    }
    func sync(kind: BikeKind) {
        selectedKind = kind
        guard isViewLoaded else { return }
        let index = BikeKind.allCases.firstIndex(of: kind) ?? 0
        guard table.selectedRow != index else { return }
        synchronizing = true
        table.selectRowIndexes(IndexSet(integer: index), byExtendingSelection: false)
        synchronizing = false
    }
    func numberOfRows(in tableView: NSTableView) -> Int { BikeKind.allCases.count }
    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        guard BikeKind.allCases.indices.contains(row) else { return nil }
        let identifier = NSUserInterfaceItemIdentifier("GarageVehicleCell")
        let cell = (tableView.makeView(withIdentifier: identifier, owner: self) as? GarageVehicleCell) ?? GarageVehicleCell()
        cell.identifier = identifier
        let kind = BikeKind.allCases[row]
        let lock = lockText(kind)
        cell.configure(title: kind.title, subtitle: lock ?? kind.subtitle, image: GarageThumbnails.image(for: kind), tint: GarageThumbnails.paint(kind), locked: lock != nil)
        return cell
    }
    func tableViewSelectionDidChange(_ notification: Notification) {
        guard !synchronizing, BikeKind.allCases.indices.contains(table.selectedRow) else { return }
        let kind = BikeKind.allCases[table.selectedRow]
        guard selectedKind != kind else { return }
        selectedKind = kind
        onSelect(kind)
    }
}

private final class GarageVehicleCell: NSTableCellView {
    private let subtitle = NSTextField(labelWithString: "")
    private let tile = NSView()
    private var tint = NSColor.systemGray
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let title = NSTextField(labelWithString: "")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        title.lineBreakMode = .byTruncatingTail
        subtitle.font = .systemFont(ofSize: 11)
        subtitle.lineBreakMode = .byTruncatingTail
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
    /// `locked` shows a padlock symbol (instead of an emoji) in front of the price text.
    func configure(title: String, subtitle text: String, image: NSImage, tint: NSColor, locked: Bool) {
        textField?.stringValue = title
        self.tint = tint
        if locked {
            let attachment = NSTextAttachment()
            attachment.image = NSImage(systemSymbolName: "lock.fill", accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 9, weight: .semibold))
            let line = NSMutableAttributedString(attachment: attachment)
            line.append(NSAttributedString(string: "  " + RideLanguage.tr(text)))
            line.addAttribute(.font, value: NSFont.systemFont(ofSize: 11), range: NSRange(location: 0, length: line.length))
            subtitle.attributedStringValue = line
        } else { subtitle.stringValue = text }
        imageView?.image = image
        imageView?.alphaValue = locked ? 0.55 : 1
        setAccessibilityLabel("\(title), \(locked ? RideLanguage.tr("Bloqueado") + ", " : "")\(text)")
        updateColors()
    }
    override var backgroundStyle: NSView.BackgroundStyle { didSet { updateColors() } }
    private func updateColors() {
        let selected = backgroundStyle == .emphasized
        textField?.textColor = selected ? .alternateSelectedControlTextColor : .labelColor
        subtitle.textColor = selected ? NSColor.alternateSelectedControlTextColor.withAlphaComponent(0.8) : .secondaryLabelColor
        tile.layer?.backgroundColor = (selected ? NSColor.white.withAlphaComponent(0.22) : tint.withAlphaComponent(0.16)).cgColor
    }
}

/// A scrollable, native inspector. Changes flow into RideView's existing model;
/// refresh() only reads it and never calls the change callback.
final class GarageInspectorController: NSViewController {
    private unowned let game: RideView
    private let onPlay: () -> Void
    private let onChange: () -> Void
    /// Selects a vehicle (the sidebar list does the same on wide windows).
    var onVehicle: ((BikeKind) -> Void)?
    private var vehiclePopup: NSPopUpButton!, lengthPopup: NSPopUpButton!, routeHint: NSTextField!
    /// Controls that only make sense for some vehicles or challenges: hidden (not just greyed out) when they do not apply.
    private var transmissionViews:[NSView]=[],suspensionViews:[NSView]=[],rivalViews:[NSView]=[],ghostViews:[NSView]=[],lengthViews:[NSView]=[],liveryViews:[NSView]=[]
    static let lengthTitles = ["Clásica · 1.200 m", "Larga · 3.000 m", "Maratón · 6.000 m"]
    /// The inspector is a list of collapsible sections: a header button and a body stack each.
    private struct SectionGroup { let title: String; let header: NSButton; let body: NSStackView }
    private var groups: [SectionGroup] = []
    private var documentView: NSView?
    private var currentBody: NSStackView?
    private weak var mainStack: NSStackView?
    /// Top to bottom. Only the first three start open; what is open is remembered between launches.
    private static let sectionOrder = ["VEHÍCULO", "RUTA", "RETO", "PERSONALIZAR", "AFINADO", "PROGRESO"]
    /// Everything under «Más ajustes» is folded away until the player asks for it; the first three are all you need to ride.
    private static let advancedSections: Set<String> = ["PERSONALIZAR", "AFINADO", "PROGRESO"]
    private static let openByDefault: Set<String> = ["VEHÍCULO", "RUTA", "RETO"]
    private static let moreKey = "garage.moreOpen"
    private var moreOpen = UserDefaults.standard.bool(forKey: "garage.moreOpen")
    private var openState: [String: Bool] = [:]
    private var moreButton: NSButton!
    private var summaryLabel: NSTextField!
    private var updating = false
    static let cardInset: CGFloat = 14
    private var routePopup: NSPopUpButton!
    private var nightSwitch: NSSwitch!
    private var transmissionPopup: NSPopUpButton!
    private var transmissionHint: NSTextField!
    private var stiffnessSlider: NSSlider!, dampingSlider: NSSlider!
    private var stiffnessValue: NSTextField!, dampingValue: NSTextField!
    private var challengePopup: NSPopUpButton!
    private var challengeDetail: NSTextField!
    private var ghostCheckbox: NSButton!
    private var wells: [String: NSColorWell] = [:]
    private var options: [String: NSButton] = [:]
    private var distanceLabel: NSTextField!, wheelieLabel: NSTextField!, stoppieLabel: NSTextField!, scoreLabel: NSTextField!
    private var walletLabel: NSTextField!, unlockButton: NSButton!, unlockHint: NSTextField!
    private var missionLabels: [NSTextField] = []
    private var rivalPopup: NSPopUpButton!, rivalSameCheckbox: NSButton!
    private var difficultyControl: NSSegmentedControl!, difficultyHint: NSTextField!
    private var helmetPopup: NSPopUpButton!, jacketPopup: NSPopUpButton!, liveryPopup: NSPopUpButton!
    private static let routeTitles = ["Valle · asfalto", "Sierra · tierra", "Dunas · atardecer", "Nieve · hielo y pinos", "Ciudad · lluvia"]
    private var playButton: NSButton!
    private var outfitLabel: NSTextField!
    private var editableControls: [NSControl] = []

    init(game: RideView, onPlay: @escaping () -> Void, onChange: @escaping () -> Void) {
        self.game = game; self.onPlay = onPlay; self.onChange = onChange
        super.init(nibName: nil, bundle: nil)
    }
    required init?(coder: NSCoder) { nil }
    override func loadView() {
        let background = NSVisualEffectView()
        background.material = .underWindowBackground
        background.blendingMode = .withinWindow
        background.state = .followsWindowActiveState
        view = background
        let heading = NSTextField(labelWithString: "Ajustes de salida")
        heading.font = .systemFont(ofSize: 24, weight: .bold)
        let separator = NSBox(); separator.boxType = .separator
        let scroll = NSScrollView(); scroll.drawsBackground = false; scroll.hasVerticalScroller = true; scroll.autohidesScrollers = true
        let document = FlippedGarageDocumentView()
        scroll.documentView = document
        documentView = document
        let stack = NSStackView(); stack.orientation = .vertical; stack.alignment = .leading; stack.spacing = 12
        document.addSubview(stack); stack.translatesAutoresizingMaskIntoConstraints = false
        document.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            document.widthAnchor.constraint(equalTo: scroll.contentView.widthAnchor),
            stack.leadingAnchor.constraint(equalTo: document.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: document.trailingAnchor, constant: -16),
            stack.topAnchor.constraint(equalTo: document.topAnchor, constant: 14),
            stack.bottomAnchor.constraint(equalTo: document.bottomAnchor, constant: -22)
        ])
        addSection("VEHÍCULO", to: stack)
        vehiclePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        vehiclePopup.addItems(withTitles: BikeKind.allCases.map(\.title))
        vehiclePopup.target = self; vehiclePopup.action = #selector(vehicleChanged(_:)); vehiclePopup.setAccessibilityLabel("Vehículo")
        editableControls.append(vehiclePopup); addFullWidth(vehiclePopup, to: stack)
        addDivider(to: stack)
        addSection("RUTA", to: stack)
        routePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        routePopup.addItems(withTitles: Self.routeTitles)
        routeHint = NSTextField(wrappingLabelWithString: "")   // kept as state only: the challenge text already says what the route is
        routePopup.target = self; routePopup.action = #selector(routeChanged(_:)); routePopup.setAccessibilityLabel("Ruta")
        editableControls.append(routePopup); addFullWidth(routePopup, to: stack)
        lengthPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        lengthPopup.addItems(withTitles: Self.lengthTitles)
        lengthPopup.target = self; lengthPopup.action = #selector(lengthChanged(_:)); lengthPopup.setAccessibilityLabel("Longitud de la ruta")
        editableControls.append(lengthPopup); let lengthRow=labeledRow("Longitud", control: lengthPopup); addFullWidth(lengthRow, to: stack); lengthViews=[lengthRow]
        nightSwitch = NSSwitch(); nightSwitch.target = self; nightSwitch.action = #selector(nightChanged(_:)); nightSwitch.setAccessibilityLabel("Noche")
        editableControls.append(nightSwitch); addFullWidth(labeledRow("Noche", control: nightSwitch), to: stack)
        addDivider(to: stack)
        addSection("RETO", to: stack)
        challengePopup = NSPopUpButton(frame: .zero, pullsDown: false)
        challengePopup.addItems(withTitles: RideChallengeKind.allCases.map(\.title))
        challengePopup.target = self; challengePopup.action = #selector(challengeChanged(_:))
        challengePopup.setAccessibilityLabel("Reto de la partida")
        editableControls.append(challengePopup); addFullWidth(challengePopup, to: stack)
        challengeDetail = NSTextField(wrappingLabelWithString: "")
        challengeDetail.font = .systemFont(ofSize: 11); challengeDetail.textColor = .secondaryLabelColor
        addFullWidth(challengeDetail, to: stack)
        // One difficulty control: it also decides the gas and balance help (the fine switches live under Accessibility › Advanced).
        difficultyControl = NSSegmentedControl(labels: BikePhysics.Assist.offered.map { RideLanguage.tr($0.levelTitle) }, trackingMode: .selectOne, target: self, action: #selector(difficultyChanged(_:)))
        difficultyControl.segmentStyle = .rounded; difficultyControl.setAccessibilityLabel("Dificultad")
        editableControls.append(difficultyControl); addFullWidth(difficultyControl, to: stack)
        difficultyHint = NSTextField(wrappingLabelWithString: "")
        difficultyHint.font = .systemFont(ofSize: 11); difficultyHint.textColor = .secondaryLabelColor
        addFullWidth(difficultyHint, to: stack)
        rivalPopup = NSPopUpButton(frame: .zero, pullsDown: false)
        rivalPopup.addItems(withTitles: RivalLevel.allCases.map(\.title))
        rivalPopup.target = self; rivalPopup.action = #selector(rivalLevelChanged(_:)); rivalPopup.setAccessibilityLabel("Nivel del rival")
        editableControls.append(rivalPopup); addFullWidth(rivalPopup, to: stack); rivalViews=[rivalPopup]
        rivalSameCheckbox = NSButton(checkboxWithTitle: "El rival usa mi mismo vehículo", target: self, action: #selector(rivalSameChanged(_:)))
        editableControls.append(rivalSameCheckbox); addFullWidth(rivalSameCheckbox, to: stack); rivalViews.append(rivalSameCheckbox)
        ghostCheckbox = NSButton(checkboxWithTitle: "Mostrar mi mejor recorrido", target: self, action: #selector(ghostChanged(_:)))
        ghostCheckbox.setAccessibilityHelp("El fantasma aparece después de completar una ruta; compites contra tu mejor tiempo con estos ajustes.")
        editableControls.append(ghostCheckbox); addFullWidth(ghostCheckbox, to: stack); ghostViews=[ghostCheckbox]
        addDivider(to: stack)
        addSection("PERSONALIZAR", to: stack)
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
        addDivider(to: stack)
        addSection("AFINADO", to: stack)
        outfitLabel = NSTextField(wrappingLabelWithString: game.bike.kind.outfitDescription)   // state only, not shown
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
        for (title, key) in [("Usar casco", "helmet"), ("Llevar acompañante", "passenger"), ("Frenos ABS", "abs"), ("Obstáculos y charcos", "obstacles"), ("Clima dinámico (niebla y tormentas)", "weather")] {
            let checkbox = NSButton(checkboxWithTitle: title, target: self, action: #selector(optionChanged(_:)))
            checkbox.font = .systemFont(ofSize: 12); checkbox.identifier = NSUserInterfaceItemIdentifier(key)
            options[key] = checkbox; editableControls.append(checkbox); addFullWidth(checkbox, to: stack)
        }
        addDivider(to: stack)
        addSection("PROGRESO", to: stack)
        walletLabel = metricLabel()
        addFullWidth(labeledRow("Saldo", control: walletLabel), to: stack)
        for _ in 0..<4 {
            let label = NSTextField(wrappingLabelWithString: "")
            label.font = .systemFont(ofSize: 11); label.textColor = .labelColor
            missionLabels.append(label); addFullWidth(label, to: stack)
        }
        let statsButton = NSButton(title: "Estadísticas y logros…", target: self, action: #selector(showStats))
        statsButton.bezelStyle = .rounded; addFullWidth(statsButton, to: stack)
        distanceLabel = metricLabel(); wheelieLabel = metricLabel(); stoppieLabel = metricLabel(); scoreLabel = metricLabel()
        addFullWidth(labeledRow("Récord · distancia", control: distanceLabel), to: stack)
        addFullWidth(labeledRow("Caballito", control: wheelieLabel), to: stack)
        addFullWidth(labeledRow("Invertido", control: stoppieLabel), to: stack)
        addFullWidth(labeledRow("Puntos", control: scoreLabel), to: stack)
        // Unlock + Play live in a fixed footer, so a locked selection can always be bought without opening anything.
        unlockHint = NSTextField(wrappingLabelWithString: "")
        unlockHint.font = .systemFont(ofSize: 11); unlockHint.textColor = .secondaryLabelColor
        unlockButton = NSButton(title: "Desbloquear", target: self, action: #selector(unlockSelection))
        unlockButton.bezelStyle = .rounded; unlockButton.bezelColor = .controlAccentColor
        summaryLabel = NSTextField(labelWithString: "")
        summaryLabel.font = .systemFont(ofSize: 12); summaryLabel.textColor = .secondaryLabelColor
        arrangeSections(in: stack)
        playButton = NSButton(title: "Rodar", target: self, action: #selector(play))
        playButton.bezelStyle = .rounded; playButton.controlSize = .large; playButton.keyEquivalent = "\r"
        playButton.bezelColor = .controlAccentColor
        if #available(macOS 26.0, *) { playButton.controlSize = .extraLarge }
        playButton.font = .systemFont(ofSize: 15, weight: .semibold)
        playButton.setAccessibilityHelp("Comenzar con el vehículo y la ruta seleccionados")
        let footer = NSStackView(views: [unlockHint, unlockButton, playButton]); footer.orientation = .vertical; footer.alignment = .width; footer.spacing = 8
        for child in [heading, summaryLabel!, separator, scroll, footer] { child.translatesAutoresizingMaskIntoConstraints = false; background.addSubview(child) }
        NSLayoutConstraint.activate([
            heading.topAnchor.constraint(equalTo: background.topAnchor, constant: 22),
            heading.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 18),
            heading.trailingAnchor.constraint(lessThanOrEqualTo: background.trailingAnchor, constant: -18),
            summaryLabel.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 4),
            summaryLabel.leadingAnchor.constraint(equalTo: heading.leadingAnchor),
            summaryLabel.trailingAnchor.constraint(lessThanOrEqualTo: background.trailingAnchor, constant: -18),
            separator.topAnchor.constraint(equalTo: summaryLabel.bottomAnchor, constant: 14),
            separator.leadingAnchor.constraint(equalTo: background.leadingAnchor), separator.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: separator.bottomAnchor, constant: 1),
            scroll.leadingAnchor.constraint(equalTo: background.leadingAnchor), scroll.trailingAnchor.constraint(equalTo: background.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: footer.topAnchor, constant: -14),
            footer.leadingAnchor.constraint(equalTo: background.leadingAnchor, constant: 18),
            footer.trailingAnchor.constraint(equalTo: background.trailingAnchor, constant: -18),
            footer.bottomAnchor.constraint(equalTo: background.bottomAnchor, constant: -18),
            playButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 32),
            playButton.widthAnchor.constraint(equalTo: footer.widthAnchor), unlockButton.widthAnchor.constraint(equalTo: footer.widthAnchor), unlockHint.widthAnchor.constraint(equalTo: footer.widthAnchor)
        ])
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
        mainStack = stack
        let header = NSButton(title: title, target: self, action: #selector(toggleSection(_:)))
        header.isBordered = false; header.alignment = .left; header.imagePosition = .imageLeading; header.imageHugsTitle = true
        header.font = .systemFont(ofSize: 13, weight: .semibold); header.contentTintColor = .labelColor
        header.identifier = NSUserInterfaceItemIdentifier(title); header.setAccessibilityLabel(title.capitalized)
        let body = SettingsCard(); body.orientation = .vertical; body.alignment = .leading; body.spacing = 12; body.edgeInsets = NSEdgeInsets(top: 14, left: Self.cardInset, bottom: 14, right: Self.cardInset)
        for view in [header, body] {
            view.translatesAutoresizingMaskIntoConstraints = false; stack.addArrangedSubview(view)
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        let group = SectionGroup(title: title, header: header, body: body)
        Self.styleHeader(header)
        groups.append(group); currentBody = body
        setSection(group, open: UserDefaults.standard.object(forKey: "garage.open." + title) as? Bool ?? Self.openByDefault.contains(title))
    }
    /// Section titles are stored in capitals (they are identifiers); they are shown in sentence case, as system settings do.
    static func styleHeader(_ header: NSButton) {
        let shown = RideLanguage.tr(header.title), sentence = shown.prefix(1).uppercased() + shown.dropFirst().lowercased()
        header.attributedTitle = NSAttributedString(string: sentence, attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.labelColor])
    }
    private func setSection(_ group: SectionGroup, open: Bool) {
        openState[group.title] = open
        let hiddenByMore = Self.advancedSections.contains(group.title) && !moreOpen
        group.header.isHidden = hiddenByMore
        group.body.isHidden = !open || hiddenByMore
        group.header.image = NSImage(systemSymbolName: open ? "chevron.down" : "chevron.right", accessibilityDescription: open ? "Plegar" : "Desplegar")?
            .withSymbolConfiguration(.init(pointSize: 8, weight: .bold))
        group.header.setAccessibilityValue(open ? "desplegada" : "plegada")
    }
    @objc private func toggleSection(_ sender: NSButton) {
        guard let group = groups.first(where: { $0.header === sender }) else { return }
        let open = !(openState[group.title] ?? false)
        setSection(group, open: open)
        UserDefaults.standard.set(open, forKey: "garage.open." + group.title)
    }
    /// «Más ajustes»: shows or hides every advanced section at once.
    private func setMore(_ open: Bool) {
        moreOpen = open
        moreButton.image = NSImage(systemSymbolName: open ? "chevron.down" : "chevron.right", accessibilityDescription: open ? "Plegar" : "Desplegar")?
            .withSymbolConfiguration(.init(pointSize: 8, weight: .bold))
        moreButton.setAccessibilityValue(open ? "desplegada" : "plegada")
        for group in groups where Self.advancedSections.contains(group.title) { setSection(group, open: openState[group.title] ?? false) }
    }
    @objc private func toggleMore() { setMore(!moreOpen); UserDefaults.standard.set(moreOpen, forKey: Self.moreKey) }
    /// Reorders the sections into `sectionOrder` and puts a hairline between them.
    private func arrangeSections(in stack: NSStackView) {
        currentBody = nil
        for view in stack.arrangedSubviews { stack.removeArrangedSubview(view) }
        moreButton = NSButton(title: "Más ajustes", target: self, action: #selector(toggleMore))
        moreButton.isBordered = false; moreButton.alignment = .left; moreButton.imagePosition = .imageLeading; moreButton.imageHugsTitle = true
        moreButton.contentTintColor = .controlAccentColor; moreButton.setAccessibilityLabel("Más ajustes")
        moreButton.attributedTitle = NSAttributedString(string: RideLanguage.tr("Más ajustes"), attributes: [.font: NSFont.systemFont(ofSize: 13, weight: .semibold), .foregroundColor: NSColor.controlAccentColor])
        moreButton.translatesAutoresizingMaskIntoConstraints = false
        let ordered = Self.sectionOrder.compactMap { title in groups.first { $0.title == title } }
        for group in ordered {
            if group.title == Self.sectionOrder.first(where: { Self.advancedSections.contains($0) }) {
                stack.addArrangedSubview(moreButton); moreButton.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
                stack.setCustomSpacing(10, after: moreButton)
            }
            stack.addArrangedSubview(group.header); stack.addArrangedSubview(group.body)
            stack.setCustomSpacing(8, after: group.header)
            stack.setCustomSpacing(22, after: group.body)
        }
        setMore(moreOpen)
    }
    private func addDivider(to stack: NSStackView) { currentBody = nil }   // sections are separated by their headers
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
        let locked = lockedItems()
        walletLabel.stringValue = "\(game.progress.wallet) monedas"
        let affordable: Bool
        if locked.isEmpty { affordable = true } else {
            let cost = locked.reduce(0) { $0 + $1.cost }
            affordable = game.progress.wallet >= cost
            unlockButton.title = "Desbloquear \(locked.map(\.title).joined(separator: " y ")) · \(cost)"
            unlockButton.isEnabled = game.mode == .garage && affordable
            unlockHint.stringValue = affordable ? "" : "Te faltan \(cost - game.progress.wallet) monedas. Se ganan al rodar: 1 cada 80 m y 1 por cada 200 puntos."
        }
        unlockButton.isHidden = locked.isEmpty; unlockHint.isHidden = locked.isEmpty || affordable
        nightSwitch.state = game.night ? .on : .off
        transmissionPopup.selectItem(at: game.bike.transmission.automatic ? 0 : 1)
        transmissionHint.stringValue = game.bike.kind == .bmx ? "La BMX conserva su desarrollo fijo y rueda libre; su cuadro es rígido, sin suspensión que ajustar." : game.bike.kind == .scooter ? "El scooter ajusta su transmisión automáticamente." : game.bike.kind == .electric ? "La eléctrica tiene una sola marcha: el par es instantáneo." : "Manual: Q baja marcha y F sube marcha. También puedes usar la Touch Bar."
        stiffnessSlider.doubleValue = game.bike.suspensionStiffness
        dampingSlider.doubleValue = game.bike.suspensionDamping
        stiffnessValue.stringValue = "\(Int((game.bike.suspensionStiffness * 100).rounded())) %"
        dampingValue.stringValue = "\(Int((game.bike.suspensionDamping * 100).rounded())) %"
        challengePopup.selectItem(at: RideChallengeKind.allCases.firstIndex(of: game.challengeKind) ?? 0)
        challengeDetail.stringValue = game.challengeKind.detail
        lengthPopup.selectItem(at: game.lengthIndex)
        let longRoutes = game.challengeKind == .free || game.challengeKind == .race
        lengthPopup.isEnabled = longRoutes && game.mode == .garage
        routeHint.stringValue = game.challengeKind == .endless ? "Terreno sin fin que cambia de zona y se endurece con la distancia."
            : game.challengeKind == .circuit ? "Circuito cerrado de 1.200 m."
            : game.activeRouteLength > 1200 ? "\(Int(game.activeRouteLength)) m · terreno variado con bifurcaciones."
            : "1.200 m · cuatro tramos de dificultad creciente."
        ghostCheckbox.state = game.ghostEnabled ? .on : .off
        rivalPopup.selectItem(at: game.rivalLevel.rawValue)
        difficultyControl.selectedSegment = BikePhysics.Assist.offered.firstIndex(of: game.difficulty) ?? 1; difficultyHint.stringValue = game.difficulty.detail
        rivalSameCheckbox.state = game.rivalSameVehicle ? .on : .off
        game.missions.refresh()
        for (i, mission) in game.missions.daily.enumerated() {
            let done = game.missions.isDone(daily: i)
            missionLabels[i].stringValue = "\(done ? "✓" : "○") \(mission.title) · \(min(Int(game.missions.progress(daily: i)), mission.target))/\(mission.target) · +\(mission.reward)"
        }
        let week = game.missions.weekly
        let missionsDone = (0..<game.missions.daily.count).filter { game.missions.isDone(daily: $0) }.count + (game.missions.weeklyDone ? 1 : 0)
        summaryLabel.stringValue = "\(game.progress.wallet) monedas · misiones \(missionsDone)/\(game.missions.daily.count + 1)"
        missionLabels[3].stringValue = "\(game.missions.weeklyDone ? "✓" : "★") Semanal: \(week.title) · \(min(Int(game.missions.weeklyProgress), week.target))/\(week.target) · +\(week.reward)"
        wells["body"]?.color = game.art.body; wells["jacket"]?.color = game.art.jacket
        wells["helmetColor"]?.color = game.art.helmet; wells["skin"]?.color = game.art.skin
        outfitLabel.stringValue = game.bike.kind.outfitDescription
        options["helmet"]?.state = game.art.helmetOn ? .on : .off
        options["passenger"]?.state = game.art.passenger ? .on : .off
        options["obstacles"]?.state = game.obstacles ? .on : .off
        options["abs"]?.state = game.absOn ? .on : .off
        options["weather"]?.state = game.weatherOn ? .on : .off
        scoreLabel.stringValue = "\(Int(game.bestScore))"
        distanceLabel.stringValue = "\(Int(game.record)) m"; wheelieLabel.stringValue = "\(Int(game.best)) m"; stoppieLabel.stringValue = String(format:"%.1f m",game.bestStoppie)
        let canEdit = game.mode == .garage
        editableControls.forEach { $0.isEnabled = canEdit }
        rivalPopup.isEnabled = canEdit && game.challengeKind == .race
        rivalSameCheckbox.isEnabled = canEdit && game.challengeKind == .race
        transmissionPopup.isEnabled = canEdit && game.bike.kind != .bmx && game.bike.kind != .scooter && game.bike.kind != .electric
        options["passenger"]?.isEnabled = canEdit && game.bike.kind.supportsPassenger
        playButton.isEnabled = canEdit
        playButton.title = locked.isEmpty ? "Rodar" : "Rodar con lo desbloqueado"
        applyContext()
    }
    /// Hides the controls that do not apply to the selected vehicle or challenge, instead of leaving them greyed out.
    private func applyContext() {
        let kind = game.bike.kind, challenge = game.challengeKind
        let hasGearbox = kind != .bmx && kind != .scooter && kind != .electric
        transmissionViews.forEach { $0.isHidden = !hasGearbox }
        suspensionViews.forEach { $0.isHidden = kind == .bmx }                       // a rigid frame has nothing to tune
        rivalViews.forEach { $0.isHidden = !(challenge == .race || challenge == .circuit) }
        ghostViews.forEach { $0.isHidden = challenge == .endless || challenge == .tutorial }
        lengthViews.forEach { $0.isHidden = !(challenge == .free || challenge == .race) }
        liveryViews.forEach { $0.isHidden = kind == .bmx }                           // decorations are not drawn on a BMX
        options["passenger"]?.isHidden = !kind.supportsPassenger
        options["abs"]?.isHidden = kind == .bmx
    }
    /// Developer aid: the whole inspector (every section open, nothing saved) as one tall image.
    func uiFullImage(width: CGFloat = 330) -> NSImage? {
        guard let document = documentView else { return nil }
        let saved = groups.map { openState[$0.title] ?? false }, savedMore = moreOpen
        setMore(true); groups.forEach { setSection($0, open: true) }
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
        setMore(savedMore)
        return image
    }
    // Hooks that drive the real controls (popups, checkboxes, buttons) for the automated UI flow test.
    func uiSelectRoute(_ index: Int) { routePopup.selectItem(at: index); routeChanged(routePopup) }
    func uiSelectChallenge(_ kind: RideChallengeKind) { challengePopup.selectItem(at: RideChallengeKind.allCases.firstIndex(of: kind) ?? 0); challengeChanged(challengePopup) }
    func uiSelectRival(_ level: RivalLevel) { rivalPopup.selectItem(at: level.rawValue); rivalLevelChanged(rivalPopup) }
    func uiToggle(_ key: String) { guard let b = options[key] else { return }; b.state = b.state == .on ? .off : .on; optionChanged(b) }
    func uiToggleRivalVehicle() { rivalSameCheckbox.state = rivalSameCheckbox.state == .on ? .off : .on; rivalSameChanged(rivalSameCheckbox) }
    func uiUnlock() { unlockSelection() }
    func uiPlay() { play() }
    var uiPlayEnabled: Bool { playButton.isEnabled }
    var uiUnlockVisible: Bool { !unlockButton.isHidden }
    var uiUnlockEnabled: Bool { unlockButton.isEnabled }
    var uiUnlockTitle: String { unlockButton.title }
    var uiWalletText: String { walletLabel.stringValue }
    var uiMissionTexts: [String] { missionLabels.map(\.stringValue) }
    var uiRivalEnabled: Bool { rivalPopup.isEnabled && rivalSameCheckbox.isEnabled }
    private func lockedItems() -> [RideUnlock] {
        ([RideUnlock.vehicle(game.bike.kind), RideUnlock.route(game.bike.route)] + game.cosmeticItems).filter { !game.progress.isUnlocked($0) }
    }
    @objc private func unlockSelection() {
        guard game.mode == .garage else { return }
        let items = lockedItems(), cost = items.reduce(0) { $0 + $1.cost }
        guard game.progress.wallet >= cost else { game.audio.play(.denied); NSSound.beep(); return }
        items.forEach { game.progress.unlock($0) }
        game.audio.play(.coin)
        onChange()
    }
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
    @objc private func challengeChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, RideChallengeKind.allCases.indices.contains(sender.indexOfSelectedItem) else { return }
        game.challengeKind = RideChallengeKind.allCases[sender.indexOfSelectedItem]
        game.prefs.set(game.challengeKind.rawValue, forKey: "challenge"); onChange()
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
    /// ⌘, on the garage: opens the advanced settings and brings them into view.
    func revealMore() {
        guard isViewLoaded else { return }
        setMore(true); view.layoutSubtreeIfNeeded()
        groups.first { Self.advancedSections.contains($0.title) }.map { setSection($0, open: true) }
        view.layoutSubtreeIfNeeded()
        if let body = groups.first(where: { Self.advancedSections.contains($0.title) })?.body { body.scrollToVisible(body.bounds) }
        moreButton.scrollToVisible(moreButton.bounds)
    }
    /// Test hooks for the folded sections.
    var uiMoreOpen: Bool { moreOpen }
    func uiSetMore(_ open: Bool) { setMore(open) }
    var uiAdvancedHidden: Bool { groups.filter { Self.advancedSections.contains($0.title) }.allSatisfy { $0.header.isHidden } }
    @objc private func rivalLevelChanged(_ sender: NSPopUpButton) {
        guard !updating, game.mode == .garage, let level = RivalLevel(rawValue: sender.indexOfSelectedItem) else { return }
        game.rivalLevel = level; game.prefs.set(level.rawValue, forKey: "rivalLevel"); onChange()
    }
    @objc private func rivalSameChanged(_ sender: NSButton) {
        guard !updating, game.mode == .garage else { return }
        game.rivalSameVehicle = sender.state == .on; game.prefs.set(game.rivalSameVehicle, forKey: "rivalSame"); onChange()
    }
    /// Lifetime statistics and the achievement list, shown as a sheet.
    var statsText: String {
        let earned = game.stats.earned
        let lines = RideAchievement.all.map { "\(earned.contains($0.id) ? "✓" : "○") \($0.title) — \($0.detail)" }
        return (game.stats.summary + ["", "LOGROS (\(earned.count)/\(RideAchievement.all.count))"] + lines).joined(separator: "\n")
    }
    @objc private func showStats() {
        guard let window = view.window, window.attachedSheet == nil else { return }
        let alert = NSAlert()
        alert.messageText = "Estadísticas y logros"; alert.informativeText = statsText
        alert.addButton(withTitle: "Cerrar")
        alert.beginSheetModal(for: window) { _ in }
    }
    @objc private func play() { guard game.mode == .garage else { return }; onPlay() }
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
