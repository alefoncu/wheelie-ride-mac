import Cocoa

/// Scene drawing: garage, ride, obstacles, rival, ghost and the rider.
extension RideView {
    /// Everything is drawn by four child views (see `buildLayers`); in the workshop only the backdrop and the scene show.
    func buildLayers() {
        backdropHost=RideLayerHost(content:backdrop.root)
        sceneView=RideDrawView(role:.scene); sceneView.game=self
        overlayHost=RideLayerHost(content:overlay.root)
        hudView=RideDrawView(role:.hud); hudView.game=self
        for view in [backdropHost!,sceneView!,overlayHost!,hudView!] { view.frame=bounds; addSubview(view) }
        updateLayerVisibility()
    }
    func updateLayerVisibility() {
        guard backdropHost != nil else { return }
        for view in [overlayHost!,hudView!] as [NSView] { view.isHidden = mode == .garage }
        invalidateLayers()
    }
    /// The scene is laid out in logical points whose height is normally 720: the view scales to its height, so a wide window shows
    /// more road and a short one never cuts the bike off. The logical width stays within 900...1700 (the backdrop tiles cover that).
    /// Backdrop layers are built in coarse width steps so a live resize does not rebuild them on every pixel.
    var backdropWidth:Double { sceneWidth<=1280 ? 1280 : sceneWidth<=1500 ? 1500 : 1700 }
    func updateGeometry() {
        let w=max(1,bounds.width),h=max(1,bounds.height)
        var s=h/720
        if w/s>1700 { s=w/1700 } else if w/s<900 { s=w/900 }
        viewportScale=s; origin = .zero; sceneWidth=w/s; sceneHeight=h/s
        art.viewWidth=sceneWidth; art.viewHeight=sceneHeight; art.focusX=max(210,min(470,sceneWidth*0.29)); art.groundY=sceneHeight*0.636
        if mode == .paused { art.focusX+=300/s }                      // clear of the pause column
    }
    /// Refresh the GPU layers (cheap: a few positions) and ask the two drawing views to redraw.
    func invalidateLayers() {
        guard backdropHost != nil else { return }
        if mode == .garage {
            updateGeometry()
            backdrop.configure(route:bike.route,night:night,width:backdropWidth,height:sceneHeight,backing:window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2)
            backdrop.update(camera:0); backdrop.setFog(0)
            backdropHost.fit(scale:viewportScale); sceneView.needsDisplay=true
            return
        }
        RideProfile.section("capas") {
            updateGeometry()
            let density=window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
            backdrop.configure(route:bike.route,night:night,width:backdropWidth,height:sceneHeight,backing:density)
            backdrop.update(camera:camX*RideScene.metresToPixels)
            overlay.configure(width:backdropWidth,height:sceneHeight)
            backdrop.setFog(weather.fog*0.6)
            overlay.setWeather(fog:weather.fog*0.2,flash:access.reduceMotion ? 0 : weather.flash*0.55)
            let wash=RideDaylight.wash(progress:routeProgress,night:night); overlay.setTint(wash.color,opacity:wash.opacity)
            backdropHost.fit(scale:viewportScale); overlayHost.fit(scale:viewportScale)
        }
        sceneView.needsDisplay=true; hudView.needsDisplay=true
    }
    /// The world: snow, scenery, road, obstacles, rival, ghost, rider and weather (the backdrop is layers).
    func drawScene() {
        if mode == .garage { drawGarage(); return }
        updateGeometry()
        NSGraphicsContext.saveGraphicsState(); let transform=NSAffineTransform(); transform.translateX(by:origin.x,yBy:origin.y); transform.scale(by:viewportScale); transform.concat()
        NSBezierPath(rect:NSRect(x:0,y:0,width:sceneWidth,height:sceneHeight)).addClip()
        art.snowfall(route:bike.route,time:animationTime)
        RideProfile.section("carretera y escenario") { art.scenery(cameraX:camX,cameraY:cameraY+presentationOffset,route:bike.route,night:night,limit:bike.endless ? .infinity : bike.finishDistance) }
        art.forkRoads(cameraX:camX,cameraY:cameraY+presentationOffset,route:bike.route,night:night)
        drawRide()
        NSGraphicsContext.restoreGraphicsState()
    }
    /// Scores, timers, banners and hints, above the screen-edge shading.
    func drawHUDLayer() {
        guard mode != .garage && mode != .paused && mode != .result else { return }
        updateGeometry()
        NSGraphicsContext.saveGraphicsState(); let transform=NSAffineTransform(); transform.translateX(by:origin.x,yBy:origin.y); transform.scale(by:viewportScale); transform.concat()
        NSBezierPath(rect:NSRect(x:0,y:0,width:sceneWidth,height:sceneHeight)).addClip()
        RideProfile.section("HUD") { hud(); drawControls(); drawRestartPrompt() }
        NSGraphicsContext.restoreGraphicsState()
    }
    /// World-space bounds of a rival, including its rider. Use the viewport, which changes with
    /// window size and camera zoom, instead of an arbitrary fixed-distance culling radius.
    func rivalIsVisible(_ r:BikePhysics,fully:Bool=false)->Bool {
        let ppm=art.metresToPixels
        let left=art.focusX+(min(r.rearWheelPosition.x,r.frontWheelPosition.x)-camX-0.5)*ppm
        let right=art.focusX+(max(r.rearWheelPosition.x,r.frontWheelPosition.x)-camX+0.5)*ppm
        return fully ? left>=0 && right<=sceneWidth : right>=0 && left<=sceneWidth
    }
    func drawRide() {
        let ppm=art.metresToPixels,rig=bike.kind.rig,camY=cameraY+presentationOffset
        RideProfile.section("obstáculos") { if obstaclesOn {
            for p in BikePhysics.window(BikePhysics.puddlePositions,from:camX-12,to:camX+sceneWidth/ppm+12) { art.puddle(center:Double(p),halfLength:BikePhysics.puddleHalfLength,cameraX:camX,cameraY:camY,route:bike.route) }
            for m in BikePhysics.window(obstacleList,from:camX-12,to:camX+sceneWidth/ppm+12) {
                let knocked=knockedCones.contains(m)
                switch BikePhysics.obstacleKind(at:m) {
                case .cone: art.cone(Double(m),cameraX:camX,cameraY:camY,route:bike.route,knocked:knocked)
                case .barrel: art.barrel(Double(m),cameraX:camX,cameraY:camY,route:bike.route,knocked:knocked)
                case .log: art.log(Double(m),cameraX:camX,cameraY:camY,route:bike.route,knocked:knocked)
                }
            }
        } }
        drawSecrets(ppm:ppm,camY:camY)
        for k in skids {
            let ax=art.focusX+(k.x0-camX)*ppm,bx=art.focusX+(k.x1-camX)*ppm
            if max(ax, bx) < -20 || min(ax, bx) > sceneWidth + 20 { continue }
            let ay = art.ground(k.x0, at: camX, cameraY: camY, route: bike.route, lane: k.lane) + 2
            let by = art.ground(k.x1, at: camX, cameraY: camY, route: bike.route, lane: k.lane) + 2
            art.line(ax,ay,bx,by,3,NSColor.black.withAlphaComponent(0.32*min(1,k.life/4)))
        }
        for p in dust {
            let x = art.focusX + (p.x - camX) * ppm
            let y = art.groundY + camY - p.y * ppm
            let size=2+(1-p.life/p.maxLife)*10
            art.ellipse(x-size,y-size,size*2,size,p.smoke ? NSColor(hex:0x3A3A3C,alpha:(p.life/p.maxLife)*0.32) : NSColor(hex:bike.route==0 ? 0xCFD0C7 : bike.route==3 ? 0xFFFFFF : bike.route==4 ? 0xB8C0C8 : 0xD6BD91,alpha:(p.life/p.maxLife)*0.17))
        }
        RideProfile.section("rival") { for (index,run) in rivalRuns.enumerated() { let r=run.bike
            if !rivalIsVisible(r) { continue }
            let c=cos(r.pitch),s=sin(r.pitch),rrig=r.kind.rig
            func localRival(_ point:RideVector)->RideVector { let d=point-r.chassisPosition; return RideVector(c*d.x+s*d.y,-s*d.x+c*d.y) }
            let savedBody=art.body,savedJacket=art.jacket
            art.body=Self.rivalPalette[index%Self.rivalPalette.count]; art.jacket=NSColor.systemRed
            NSGraphicsContext.saveGraphicsState(); NSGraphicsContext.current?.cgContext.setAlpha(0.8)
            art.wheelBlur=art.blur(speed:r.speed,radius:rrig.wheelRadius); art.motorcycle(x:art.focusX+(r.chassisPosition.x-camX)*ppm,y:art.groundY+camY-r.chassisPosition.y*ppm,scale:ppm/rrig.drawingUnitsPerMetre,angle:r.pitch,kind:r.kind,rotation:-r.rearWheelRotation,time:animationTime,showRider:!r.crashed,rearWheelLocal:localRival(r.rearWheelPosition),frontWheelLocal:localRival(r.frontWheelPosition),frontCompression:r.frontCompression,rearCompression:r.rearCompression,frontRotation:-r.frontWheelRotation,pedalPhase:r.pedalPhase)
            NSGraphicsContext.restoreGraphicsState()
            art.body=savedBody; art.jacket=savedJacket
        } }
        if let ghost=challenges.ghostFrame(at:elapsed) {
            let c=cos(ghost.pitch),s=sin(ghost.pitch)
            func localGhost(_ x:Double,_ y:Double)->RideVector {
                let dx=x-ghost.x,dy=y-ghost.y
                return RideVector(c*dx+s*dy,-s*dx+c*dy)
            }
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setAlpha(0.28)
            art.wheelBlur=art.blur(speed:ghost.speed,radius:rig.wheelRadius); art.motorcycle(x:art.focusX+(ghost.x-camX)*ppm,y:art.groundY+camY-ghost.y*ppm,
                scale:ppm/rig.drawingUnitsPerMetre,angle:ghost.pitch,kind:bike.kind,
                rotation:-ghost.wheelRotation,time:elapsed,showRider:true,
                rearWheelLocal:localGhost(ghost.rearWheelX,ghost.rearWheelY),
                frontWheelLocal:localGhost(ghost.frontWheelX,ghost.frontWheelY))
            NSGraphicsContext.restoreGraphicsState()
        }
        let ground=art.ground(bike.x,at:camX,cameraY:camY,route:bike.route,lane:bike.lane)
        let shadowX=bike.crashed ? art.focusX+((bike.rearWheelPosition.x+bike.frontWheelPosition.x)/2-camX)*ppm : art.focusX+rig.wheelbase*ppm*0.4
        art.shadow(x:shadowX,y:ground+4,width:rig.wheelbase*ppm+50,height:10,alpha:max(0.05,0.24-bike.height*0.045))
        let c=cos(bike.pitch),s=sin(bike.pitch)
        func local(_ point:RideVector)->RideVector { let d=point-bike.chassisPosition; return RideVector(c*d.x+s*d.y,-s*d.x+c*d.y) }
        let bodyX=art.focusX+(bike.chassisPosition.x-camX)*ppm,bodyY=art.groundY+camY-bike.chassisPosition.y*ppm
        if night { art.headlight(x:bodyX,y:bodyY,angle:bike.pitch,wheelbasePixels:rig.wheelbase*ppm) }
        // A 360 is shown as the bike turning about its vertical axis: a horizontal squash that
        // mirrors past 90 degrees, with fading afterimages either side to suggest the motion.
        func drawBike(yaw:Double,alpha:Double) {
            let scaleX=abs(cos(yaw))<0.18 ? 0.18*(cos(yaw)<0 ? -1 : 1) : cos(yaw)
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current?.cgContext.setAlpha(alpha)
            if scaleX != 1 { let t=NSAffineTransform(); t.translateX(by:bodyX,yBy:0); t.scaleX(by:scaleX,yBy:1); t.translateX(by:-bodyX,yBy:0); t.concat() }
            art.wheelBlur=art.blur(speed:bike.speed,radius:rig.wheelRadius); art.motorcycle(x:bodyX,y:bodyY,scale:ppm/rig.drawingUnitsPerMetre,angle:bike.pitch,kind:bike.kind,rotation:-bike.rearWheelRotation,time:animationTime,lean:riderLean,stunt:held(.stunt),handsOff:riderHandsOff,superman:riderSuperman,showRider:ragdoll == nil,rearWheelLocal:local(bike.rearWheelPosition),frontWheelLocal:local(bike.frontWheelPosition),frontCompression:bike.frontCompression,rearCompression:bike.rearCompression,frontRotation:-bike.frontWheelRotation,pedalPhase:pedalPhase,riderLift:riderLift)
            NSGraphicsContext.restoreGraphicsState()
        }
        drawBalanceArc()
        if bike.spinYaw != 0 {
            let direction=bike.spinYaw>0 ? 1.0 : -1.0
            drawBike(yaw:bike.spinYaw-0.55*direction,alpha:0.12); drawBike(yaw:bike.spinYaw-0.28*direction,alpha:0.22)
        }
        RideProfile.section("moto y piloto") { drawBike(yaw:bike.spinYaw,alpha:1) }
        if ragdoll != nil {
            NSGraphicsContext.saveGraphicsState(); let t=NSAffineTransform(); t.translateX(by:art.focusX-camX*ppm,yBy:art.groundY+camY); t.concat()
            if let companion=passengerRagdoll { art.drawRider(companion.displayPose,units:ppm,kind:bike.kind,passenger:true,detached:true) }
            if let ragdoll { art.drawRider(ragdoll.displayPose,units:ppm,kind:bike.kind,detached:true) }
            NSGraphicsContext.restoreGraphicsState()
        }
        // Wind streaks make speed readable: nothing below about 65 km/h, a rushing sky above 150.
        if !access.reduceMotion && bike.speed>18 {
            let strength=min(1,(bike.speed-18)/34),count=6+Int(strength*14)
            for k in 0..<count {
                let r1=art.hash(Double(k)*7.31+1),r2=art.hash(Double(k)*3.17+9)
                let y = sceneHeight * (0.10 + 0.48 * r1)
                let length = min(550, 50 + bike.speed * (3 + 3 * r2))
                let travel = sceneWidth + 650
                let phase = animationTime * 900 + windDistance * 40 * (0.6 + r2) + r1 * 5000
                let x = sceneWidth + 50 - phase.truncatingRemainder(dividingBy: travel)
                art.line(x,y,x+length,y,1+r2*1.2,NSColor.white.withAlphaComponent(0.08+0.2*strength*(0.4+0.6*r1)))
            }
        }
        RideProfile.section("lluvia") { art.weather(intensity:weather.rain,time:animationTime) }
    }
}
