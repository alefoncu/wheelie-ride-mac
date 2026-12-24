import Cocoa

/// Developer aid (`--language-audit --lang en`): collects the text the player can see and lists whatever still looks Spanish.
extension AppDelegate {
    func languageAudit() {
        var found = [String: String]()
        func note(_ text: String?, _ where_: String) {
            guard let text, !text.isEmpty, RideLanguage.looksSpanish(text) else { return }
            found[text] = found[text] ?? where_
        }
        func scan(_ view: NSView, _ tag: String) {
            if let t = view as? NSTextField { note(t.stringValue, tag + "/label") }
            if let b = view as? NSPopUpButton { for item in b.itemTitles { note(item, tag + "/popup") } }
            else if let b = view as? NSButton { note(b.title, tag + "/button") }
            note(view.toolTip, tag + "/tooltip"); note(view.accessibilityLabel(), tag + "/axlabel"); note(view.accessibilityHelp(), tag + "/axhelp")
            for sub in view.subviews { scan(sub, tag) }
        }
        func scanMenu(_ menu: NSMenu, _ tag: String) { for item in menu.items { note(item.title, tag + "/menu"); if let s = item.submenu { scanMenu(s, tag) } } }
        window.contentView.map { scan($0, "garage") }
        if let m = NSApp.mainMenu { scanMenu(m, "main") }
        for vehicle in BikeKind.allCases { game.bike.kind = vehicle; game.syncState(); inspector.refresh(); window.contentView.map { scan($0, "garage:\(vehicle)") } }
        // Panels
        let sheet = AccessibilitySheet(game: game, done: {}); scan(sheet.panel.contentView!, "accessibility")
        let progress = PilotCenter(game: game, onStart: {})
        if let tabs = progress.window.contentView as? NSTabView { for item in tabs.tabViewItems { note(item.label, "progress/tab"); item.view.map { scan($0, "progress") } } }
        // A ride: HUD text, toasts, results.
        RideRenderer.auditLog = []
        game.audio.enabled = false; game.progress.unlockEverything(); game.obstacles = true
        for challenge in [RideChallengeKind.free, .race, .circuit, .endless, .tutorial] {
            game.garage(); game.challengeKind = challenge; game.night = true; game.start()
            for i in 0..<900 {
                game.keys = i % 200 < 120 ? [126, 123] : (i % 200 < 160 ? [126, 49] : [126])
                game.advanceFrame(1.0 / 60)
                if i % 30 == 0 { _ = game.snapshotRep(scale: 0.25) }
                if game.mode != .riding { break }
            }
            game.syncState()
            for s in game.toasts { note(s.text, "toast") }
            if game.mode != .riding { scan(game.stateOverlay, "result:\(challenge)") }
        }
        game.keys = []
        for text in RideRenderer.auditLog ?? [] { note(text, "hud") }
        RideRenderer.auditLog = nil
        let list = found.keys.sorted()
        print("Language audit (\(RideLanguage.english ? "English" : "Spanish")): \(list.count) strings still look Spanish")
        for t in list { print("  [\(found[t] ?? "?")] \(t.replacingOccurrences(of: "\n", with: "⏎"))") }
        fflush(stdout)
        exit(0)
    }
}
