import Cocoa

/// `--feature-shots <folder>`: real window captures of the settings, progress, the result panel with its
/// chart and the HUD with large text, contrast and symbols, so the new screens can be reviewed without playing.
extension AppDelegate {
    func featureShots(to directory:String) {
        game.audio.enabled=false; game.progress.unlockEverything(); game.obstacles=true; game.bike.kind = .sport
        try? FileManager.default.createDirectory(atPath:directory,withIntermediateDirectories:true)
        func pump(_ seconds:Double) { RunLoop.current.run(until:Date(timeIntervalSinceNow:seconds)) }
        func shot(_ win:NSWindow,_ name:String) {
            pump(0.4)
            if let image=CGWindowListCreateImage(.null,.optionIncludingWindow,CGWindowID(win.windowNumber),[.boundsIgnoreFraming,.bestResolution]) {
                try? NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:directory+"/"+name+".png"))
            }
        }
        // HUD with every accessibility option on.
        game.access.textScale=1.3; game.access.highContrastApp=true; game.access.noColorOnlyApp=true
        game.bike.route=0; game.challengeKind = .race; game.start(); game.bike.x=560
        for _ in 0..<60 { game.keys=[126]; game.advanceFrame(1/60); pump(0.01) }
        shot(window,"hud-accessible")
        game.access.textScale=1; game.access.highContrastApp=false; game.access.noColorOnlyApp=false
        // Result panel with the chart.
        game.challengeKind = .free; game.start()
        var frames=0
        while game.mode != .result && frames<6000 { game.keys=[126]; game.advanceFrame(1/60); frames+=1; if frames%30 == 0 { pump(0.005) } }
        game.syncState(); shot(window,"result-chart")
        // Garage with everything unfolded.
        game.garage(); shot(window,"garage"); game.garageScreen.open(.look); shot(window,"garage-look"); game.garageScreen.open(.setup); shot(window,"garage-setup"); game.garageScreen.open(.main)
        // Settings, every tab.
        game.garage(); showSettings(); pump(0.3)
        if let sheet=accessSheet { for tab in 0..<3 { sheet.uiShowTab(tab); shot(sheet.panel,"settings-\(tab)") } }
        closeSettings()
        // Progress.
        showProgress(); shot(window,"progress"); game.garageScreen.show(.garage)
        NSApp.terminate(nil)
    }
}

/// `--ui-audit <folder>`: every screen a player can reach, as real window captures, in light and dark.
extension AppDelegate {
    func uiAudit(to directory:String) {
        game.audio.enabled=false
        try? FileManager.default.createDirectory(atPath:directory,withIntermediateDirectories:true)
        window.setFrameAutosaveName("")
        func pump(_ seconds:Double) { RunLoop.current.run(until:Date(timeIntervalSinceNow:seconds)) }
        func shot(_ win:NSWindow,_ name:String) {
            pump(0.45)
            if let image=CGWindowListCreateImage(.null,.optionIncludingWindow,CGWindowID(win.windowNumber),[.boundsIgnoreFraming,.nominalResolution]) {
                try? NSBitmapImageRep(cgImage:image).representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:directory+"/"+name+".png"))
            }
        }
        func play(_ frames:Int,_ keys:Set<UInt16>) { for i in 0..<frames { game.keys=keys; game.advanceFrame(1/60); if i%6 == 0 { pump(0.002) } } }
        func garage(_ name:String) { game.garage(); game.syncState(); syncWindow(); shot(window,name) }
        do {
            let mode="ui"
            window.setContentSize(NSSize(width:1280,height:720))
            game.challengeKind = .free; game.bike.kind = .commuter; game.bike.route=0
            garage("\(mode)-01-garage-new-player")
            game.bike.kind = .hyperbike; garage("\(mode)-02-garage-locked-bike")
            game.bike.kind = .commuter
            game.garageScreen.open(.look); shot(window,"\(mode)-03-sheet-look"); game.garageScreen.open(.setup); shot(window,"\(mode)-03-sheet-setup"); game.garageScreen.open(.main)
            game.bike.kind = .commuter; game.challengeKind = .free; game.start(); play(30,[126]); shot(window,"\(mode)-04-first-ride-hint")
            play(52,[126,123]); shot(window,"\(mode)-05-wheelie-balance")
            game.pause(); shot(window,"\(mode)-06-pause"); game.toggleTricks(); shot(window,"\(mode)-07-pause-tricks"); game.pause()
            game.start(); play(30,[126]); var frames=0
            while game.mode == .riding && frames<600 { play(2,[126,123]); frames+=2 }
            play(30,[]); shot(window,"\(mode)-08-crash-falling")
            frames=0; while game.mode != .result && frames<900 { play(10,[]); frames+=10 }
            game.syncState(); shot(window,"\(mode)-09-result-crash")
            game.challengeKind = .tutorial; game.start(); play(40,[126]); shot(window,"\(mode)-10-tutorial")
            game.challengeKind = .race; game.start(); play(90,[126]); shot(window,"\(mode)-11-race")
            game.garage(); showSettings(); pump(0.3)
            if let sheet=accessSheet { for tab in 0..<3 { sheet.uiShowTab(tab); shot(sheet.panel,"\(mode)-12-settings-\(tab)") } }
            closeSettings()
            showProgress(); shot(window,"\(mode)-13-progress"); game.garageScreen.show(.garage)
            garage("\(mode)-14-garage-after-rides")
            showHelp(); pump(0.4); if let help=window.attachedSheet { shot(help,"\(mode)-15-help"); window.endSheet(help); help.orderOut(nil) }
            window.setContentSize(NSSize(width:900,height:600)); pump(0.3); garage("\(mode)-16-garage-narrow")
            window.setContentSize(NSSize(width:1280,height:720))
            game.challengeKind = .free
        }
        NSApp.terminate(nil)
    }
}
