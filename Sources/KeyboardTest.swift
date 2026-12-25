import Cocoa

/// `--keyboard-test`: Return, Space and Escape sent through NSApp.sendEvent, the same path as real key presses,
/// with the focus on each kind of control. Prints one line per case and fails if any of them is wrong.
extension AppDelegate {
    func keyboardTest() {
        window.setFrameAutosaveName(""); window.setContentSize(NSSize(width:1280,height:720)); game.audio.enabled=false
        var failures=0
        func pump(_ s:Double=0.15) { RunLoop.current.run(until:Date(timeIntervalSinceNow:s)) }
        func press(_ code:UInt16,_ chars:String) {
            let target:NSWindow=window.attachedSheet ?? window
            target.makeKey(); pump(0.05)
            for type in [NSEvent.EventType.keyDown,.keyUp] {
                NSApp.sendEvent(NSEvent.keyEvent(with:type,location:.zero,modifierFlags:[],timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:target.windowNumber,context:nil,characters:chars,charactersIgnoringModifiers:chars,isARepeat:false,keyCode:code)!)
            }
            pump()
        }
        func enter() { press(36,"\r") }
        func space() { press(49," ") }
        func esc() { press(53,"\u{1b}") }
        func check(_ name:String,_ ok:Bool) { print("\(ok ? "bien " : "FALLA") \(name)"); if !ok { failures += 1 } }
        func all<T:NSView>(_ type:T.Type,in view:NSView)->[T] { (view as? T).map { [$0] } ?? view.subviews.flatMap { all(type,in:$0) } }
        func button(_ title:String,in view:NSView)->NSButton? { all(NSButton.self,in:view).first { $0.title == title && !$0.isHiddenOrHasHiddenAncestor } }
        func focus(_ view:NSView?) { guard let view else { check("control encontrado",false); return }; view.window?.makeFirstResponder(view) }
        func home() {
            if window.attachedSheet != nil { closeSettings(); pump(0.4) }
            if game.mode != .garage { game.garage() }
            game.garageScreen.show(.garage); game.garageScreen.open(.main); window.makeFirstResponder(game); pump()
        }
        func ride() { home(); game.start(); game.keys=[126]; for _ in 0..<40 { game.advanceFrame(1/60) }; game.keys=[]; pump() }
        let screen:GarageScreen=game.garageScreen
        NSApp.activate(ignoringOtherApps:true); window.makeKeyAndOrderFront(nil); pump(0.8)
        check("la ventana recibe el teclado",window.isKeyWindow)

        // Taller
        home(); enter(); check("Taller: Intro sale a rodar",game.mode == .riding)
        home(); press(76,"\u{3}"); check("Taller: Intro del teclado numérico sale a rodar",game.mode == .riding)
        home(); space(); check("Taller: Espacio sale a rodar",game.mode == .riding)
        home(); focus(button("Progreso",in:screen)); enter(); check("Taller: Intro sobre «Progreso» abre Progreso",game.mode == .garage && screen.page == .progress)
        home(); focus(button("Aspecto",in:screen)); enter(); check("Taller: Intro sobre «Aspecto» abre Aspecto",game.mode == .garage && button("Volver",in:screen) != nil)
        home(); focus(button("Condiciones",in:screen)); space(); check("Taller: Espacio sobre «Condiciones» abre Condiciones",game.mode == .garage && button("Volver",in:screen) != nil)
        focus(button("Volver",in:screen)); enter(); check("Aspecto: Intro sobre «Volver» vuelve",game.mode == .garage && button("Volver",in:screen) == nil)
        home(); screen.open(.look); pump(); esc(); check("Aspecto: Esc vuelve",game.mode == .garage && button("Volver",in:screen) == nil)
        home(); screen.open(.look); pump(); focus(button("Volver",in:screen)); esc(); check("Aspecto: Esc con un botón seleccionado vuelve",button("Volver",in:screen) == nil)
        home(); screen.open(.look); pump()
        if let row=all(RideSwatches.self,in:screen).first(where:{ !$0.isHiddenOrHasHiddenAncestor }) {
            let before=row.colour; focus(row); space(); check("Aspecto: Espacio sobre los colores cambia el color sin salir",game.mode == .garage && row.colour != before)
            esc(); check("Aspecto: Esc desde los colores vuelve",button("Volver",in:screen) == nil)
        } else { check("fila de colores encontrada",false) }
        home(); let first=screen.tiles[1]; focus(first); enter(); check("Taller: Intro sobre un vehículo lo elige sin salir",game.mode == .garage && game.bike.kind == first.kind)
        home(); let second=screen.tiles[2]; focus(second); space(); check("Taller: Espacio sobre un vehículo lo elige",game.mode == .garage && game.bike.kind == second.kind)

        // Progreso
        home(); screen.show(.progress); pump(); esc(); check("Progreso: Esc vuelve al taller",screen.page == .garage)
        home(); screen.show(.progress); pump(); focus(button("Progreso",in:screen)); esc(); check("Progreso: Esc con una pestaña seleccionada vuelve",screen.page == .garage)
        home(); screen.show(.progress); pump(); enter(); check("Progreso: Intro no arranca una partida a ciegas",game.mode == .garage)

        // Pausa
        ride(); esc(); check("En marcha: Esc pausa",game.mode == .paused)
        esc(); check("Pausa: Esc continúa",game.mode == .riding)
        ride(); esc(); enter(); check("Pausa: Intro continúa",game.mode == .riding)
        ride(); esc(); focus(game.pauseButtons[3]); enter(); check("Pausa: Intro sobre «Volver al taller» vuelve",game.mode == .garage)
        ride(); esc(); focus(game.pauseButtons[2]); space(); pump(0.4); check("Pausa: Espacio sobre «Ajustes» abre Ajustes",window.attachedSheet != nil)
        esc(); pump(0.4); check("Ajustes (desde pausa): Esc cierra y sigue en pausa",window.attachedSheet == nil && game.mode == .paused)
        ride(); esc(); focus(game.tricksButton); enter(); check("Pausa: Intro sobre «Trucos» los enseña",game.mode == .paused && game.showingTricks)

        // Ajustes
        home(); showSettings(); pump(0.5); esc(); pump(0.4); check("Ajustes: Esc cierra",window.attachedSheet == nil)
        home(); showSettings(); pump(0.5); enter(); pump(0.4); check("Ajustes: Intro cierra («Listo»)",window.attachedSheet == nil)
        home(); showSettings(); pump(0.5)
        if let sheet=window.attachedSheet?.contentView, let toggle=all(RideToggle.self,in:sheet).first(where:{ !$0.isHiddenOrHasHiddenAncestor }) {
            let before=toggle.isOn; focus(toggle); space(); check("Ajustes: Espacio cambia una casilla",toggle.isOn != before && window.attachedSheet != nil)
            enter(); check("Ajustes: Intro cambia una casilla sin cerrar",toggle.isOn == before && window.attachedSheet != nil)
            esc(); pump(0.4); check("Ajustes: Esc con una casilla seleccionada cierra",window.attachedSheet == nil)
        } else { check("casilla encontrada",false) }
        home(); presentSettings(tab:2); pump(0.5)
        if let sheet=window.attachedSheet?.contentView, let key=all(KeyCaptureButton.self,in:sheet).first {
            let idle=key.title; focus(key); enter(); check("Teclas: Intro empieza a grabar sin cerrar",window.attachedSheet != nil && key.title != idle)
            esc(); check("Teclas: Esc cancela la grabación sin cerrar",window.attachedSheet != nil && key.title == idle)
            focus(key); space(); check("Teclas: Espacio empieza a grabar",key.title != idle)
            press(38,"j"); check("Teclas: la siguiente tecla queda asignada",key.title == "J" && window.attachedSheet != nil)
            esc(); pump(0.4); check("Teclas: Esc después cierra",window.attachedSheet == nil)
        } else { check("tecla encontrada",false) }

        // Listas largas
        home(); presentSettings(tab:2); pump(0.5)
        if let sheet=window.attachedSheet?.contentView, let list=all(HintScrollView.self,in:sheet).first(where:{ !$0.isHiddenOrHasHiddenAncestor }), let last=all(KeyCaptureButton.self,in:list).last {
            check("Teclas: avisa de que la lista sigue",list.saysMoreBelow)
            focus(last); pump()
            check("Teclas: el control seleccionado queda a la vista",list.contentView.bounds.contains(last.convert(last.bounds,to:list.documentView)))
            if let document=list.documentView { document.scroll(NSPoint(x:0,y:document.frame.height)); pump() }
            check("Teclas: al llegar al final se quita el aviso",!list.saysMoreBelow)
        } else { check("lista de teclas encontrada",false) }
        closeSettings(); pump(0.4)

        // Resultado
        game.keyMap.reset(); game.keyMap.save(game.prefs)
        ride(); game.keys=[123,126]; for _ in 0..<900 where game.mode != .result { game.advanceFrame(1/60) }; game.keys=[]; pump(0.5)
        check("se llega al resultado",game.mode == .result)
        enter(); check("Resultado: Intro sale otra vez",game.mode == .riding)
        game.keys=[123,126]; for _ in 0..<900 where game.mode != .result { game.advanceFrame(1/60) }; game.keys=[]; pump(0.5)
        esc(); check("Resultado: Esc vuelve al taller",game.mode == .garage)

        print(failures == 0 ? "Teclado: todo bien" : "Teclado: \(failures) fallos")
        if failures == 0 { NSApp.terminate(nil) } else { exit(1) }
    }
}
