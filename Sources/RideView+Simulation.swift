import Cocoa

/// The frame loop: input to physics, obstacle collisions, rider animation, camera and dust.
extension RideView {
    func tick() {
        let now=ProcessInfo.processInfo.systemUptime,dt=min(0.05,max(0,now-previous)); previous=now
        advanceFrame(dt*timeScale(real:dt))
    }
    /// The same frame loop with an explicit step, so diagnostics are independent of CPU scheduling.
    /// Interactive play continues to use the wall clock through tick().
    func advanceFrame(_ step:Double) {
        guard step.isFinite,step>=0 else { return }
        let dt=min(0.05,step)
        if mode == .riding || mode == .crashing { animationTime += dt }
        celebrate=max(0,celebrate-dt)
        if mode == .riding, let held=restartHold {
            restartHold=held+dt
            if held+dt>=Self.restartHoldTime { start(); return }
        }
        if mode == .riding {
            let previousFront=bike.frontWheelPosition,previousRear=bike.rearWheelPosition,previousSpeed=bike.speed,previousVertical=bike.verticalVelocity
            let inputs=effectiveInputs()
            let wasAirborne = !bike.frontContact && !bike.rearContact
            bike.update(dt,throttle:inputs.throttle,brake:held(.brake),leanBack:inputs.back,leanForward:inputs.forward,jump:held(.jump),frontBrake:held(.frontBrake),rearBrake:held(.rearBrake),trick:held(.stunt),spin:spinHeld,noHands:noHandsHeld)
            elapsed += dt
            updateWeather()
            checkSecrets()
            updateRival(dt)
            updateScoring(dt)
            challenges.update(frame:ghostSnapshot(),distance:bike.distance,wheelie:bike.wheelieDistance,
                stoppie:bike.stoppieDistance,airborne:!bike.frontContact && !bike.rearContact,
                height:bike.height,crashed:bike.crashed)
            updateCamera(dt)
            // A small inertial response complements deliberate weight transfer;
            // IK keeps grips/pegs fixed while the torso absorbs acceleration.
            let longitudinalAcceleration=dt>0 ? (bike.speed-previousSpeed)/dt : 0
            // The body follows the bike: it arches back as the front wheel climbs, is thrown forward under braking and over the bars in a
            // stoppie, and settles smoothly instead of snapping to the input.
            let wheelieLean = bike.isWheelie ? -0.55*min(1.2,bike.wheelieBalance) : 0
            let stoppieLean = bike.isStoppie ? 0.6*min(1.2,bike.stoppieBalance) : 0
            let brakeLean = bike.frontBrakePressure*min(1,bike.speed/12)*0.35
            let leanTarget=max(-1,min(1,bike.riderShift-longitudinalAcceleration*0.03+wheelieLean+stoppieLean+brakeLean))
            riderLean += (leanTarget-riderLean)*min(1,dt*9)
            let acceleration=dt>0 ? (bike.verticalVelocity-previousVertical)/dt : 0
            let airNow = !bike.frontContact && !bike.rearContact
            let wantHandsOff=(noHandsHeld || celebrate>0) && bike.speed>6 && !airNow,wantSuperman=airNow && supermanHeld && !bike.crashed
            riderHandsOff+=((wantHandsOff ? 1 : 0)-riderHandsOff)*min(1,dt*9); riderSuperman+=((wantSuperman ? 1 : 0)-riderSuperman)*min(1,dt*9)
            let targetLift=(bike.kind == .trials ? 0.4 : bike.kind == .motocross ? 0.18 : bike.kind == .bmx ? 0.14 : 0.04)+(held(.jump) ? 0.22 : 0)
            riderLiftVelocity += ((targetLift-riderLift)*55-riderLiftVelocity*12-max(-20,min(20,acceleration))*0.10)*dt
            riderLift=max(0,min(1,riderLift+riderLiftVelocity*dt))
            if bike.kind == .bmx { pedalPhase=bike.pedalPhase }
            if obstaclesOn && !bike.finished && !bike.crashed {
                for world in BikePhysics.window(obstacleList,from:bike.x-6,to:bike.x+6) where obstacleApplies(at: world) {
                    if abs(Double(world)-bike.x)>4 { continue }
                    let ground=BikePhysics.ground(Double(world),route:bike.route),kind=BikePhysics.obstacleKind(at:world)
                    let weight=kind == .barrel ? 1.2 : kind == .log ? 0.8 : 1.0
                    if sweptWheelHit(previousFront,bike.frontWheelPosition,obstacle:RideVector(Double(world),ground),radius:bike.kind.rig.wheelRadius,shape:kind) {
                        bike.strikeObstacle(front:true,severity:min(1.5,(0.25+bike.speed/18)*weight)); knockedCones.insert(world); audio.impact(); emitDust(count:5); feedback.play(.obstacleFront); lastObstacleHit=elapsed
                    } else if sweptWheelHit(previousRear,bike.rearWheelPosition,obstacle:RideVector(Double(world),ground),radius:bike.kind.rig.wheelRadius,shape:kind) {
                        bike.strikeObstacle(front:false,severity:min(1.5,(0.2+bike.speed/20)*weight)); knockedCones.insert(world); audio.impact(); emitDust(count:5); feedback.play(.obstacleRear); lastObstacleHit=elapsed
                    }
                }
            }
            if bike.landingImpact>0.7 { emitDust(count:min(15,Int(bike.landingImpact*3))); audio.impact(); feedback.play(.landing(bike.landingImpact)); announceLanding() }
            updateFeedback(dt)
            updateGestures()
            dustClock += dt
            if dustClock>0.06 && bike.speed>2 && bike.rearContact { emitDust(count:abs(bike.rearSlip)>0.2 ? 4 : bike.route==0 ? 1 : 2); dustClock=0 }
            updateSkids(dt)
            if !bike.crashed {
                let follow=1-exp(-dt/0.22)
                riderVelocity += (RideVector(bike.speed,bike.verticalVelocity)-riderVelocity)*follow
            }
            if bike.crashed {
                let pose=RiderRig.solve(vehicle:bike.kind.rig,lean:riderLean,lift:riderLift,pedalPhase:pedalPhase,cycling:bike.kind == .bmx)
                // The rider leaves with what they were carrying (never less than the bike's own speed), and only a part of the bike's spin.
                let velocity=RiderRagdoll.ejectionVelocity(forwardSpeed:max(riderVelocity.x,previousSpeed*0.85),vertical:riderVelocity.y,angle:bike.angle)
                let spin=max(-7,min(7,bike.angularVelocity*0.8))
                ragdoll=RiderRagdoll(pose:pose,origin:bike.chassisPosition,pitch:bike.pitch,velocity:velocity,angularVelocity:spin,route:bike.route)
                if art.passenger && bike.kind.supportsPassenger {
                    let companion=RiderRig.solve(vehicle:bike.kind.rig,lean:riderLean*0.3,lift:riderLift,passenger:true)
                    passengerRagdoll=RiderRagdoll(pose:companion,origin:bike.chassisPosition,pitch:bike.pitch,velocity:velocity,angularVelocity:spin,route:bike.route)
                }
                crashTip=tipForCrash(landing:wasAirborne); score.crash(); registerRunEnd(crashed:true,distance:bike.distance); if let line=say(.crash(distance:bike.distance,wasWheelie:bike.angle>0.5)) { runNotes.append(line) }; mode = .crashing; crashTime=0; clearInput(); audio.impact(); emitDust(count:16); feedback.play(.crash); announce("Caída. \(Int(bike.distance)) metros."); saveRun(); syncState()
            } else if bike.finished { score.finishRun(); registerRunEnd(crashed:false,distance:bike.distance); if let line=say(.finish(newBest:Double(score.total)>bestScore)) { runNotes.append(line) }; playerFinishTime=elapsed; racePosition=RideRace.position(player:playerEntry,rivals:rivalEntries); challenges.raceWon = !rivalRuns.isEmpty && racePosition<=(challengeKind == .circuit ? 2 : 1); mode = .result; clearInput(); feedback.play(.finish); announce("Ruta completada. \(score.total) puntos."); saveRun(); syncState() }
        } else if mode == .crashing {
            // The first instant of the fall plays in slow motion (unless reduced motion is on), then eases back to real time.
            let slow=access.reduceMotion ? 1 : min(1,0.3+crashTime*1.2)
            let dt=dt*slow
            bike.update(dt,throttle:false,brake:false,leanBack:false,leanForward:false)
            let wheel=bike.kind.rig.wheelRadius*0.95
            var solid:[(centre:RideVector,radius:Double)]=[(bike.rearWheelPosition,wheel),(bike.frontWheelPosition,wheel),(bike.chassisPosition,0.28)]
            // Terrain obstacles near the tumbling rider are solid too (cones, barrels and logs as circles resting on the ground).
            if obstaclesOn,let hip=ragdoll?.pose.hip {
                for world in BikePhysics.window(obstacleList,from:hip.x-5,to:hip.x+5) where obstacleApplies(at: world) {
                    let radius:Double
                    switch BikePhysics.obstacleKind(at:world) { case .cone: radius=0.2; case .barrel: radius=0.32; case .log: radius=0.17 }
                    solid.append((RideVector(Double(world),BikePhysics.ground(Double(world),route:bike.route)+radius*0.9),radius))
                }
            }
            ragdoll?.lane=bike.lane; passengerRagdoll?.lane=bike.lane
            ragdoll?.colliders=solid; passengerRagdoll?.colliders=solid
            ragdoll?.update(dt); passengerRagdoll?.update(dt)
            // The camera frames rider and bike in the part of the screen the results panel leaves free.
            if let hip=ragdoll?.pose.hip {
                let target=(hip.x+bike.x)*0.5-(sceneWidth*0.5-art.focusX)/art.metresToPixels-bike.x
                crashCamShift += (max(-30,min(30,target))-crashCamShift)*min(1,dt*6)
            }
            updateCamera(dt)
            crashTime += dt/slow
            if crashTime>2.6 { mode = .result; syncState() }
        }
        if mode == .riding || mode == .crashing {
            for i in dust.indices { dust[i].x += dust[i].vx*dt; dust[i].y += dust[i].vy*dt; dust[i].vy -= 2*dt; dust[i].life -= dt }
            let route = bike.route
            dust.removeAll {
                $0.life <= 0 || ($0.vy < 0 && $0.y < BikePhysics.ground($0.x, route: route, lane: $0.lane) - 0.03)
            }
            windDistance += bike.speed * dt
            for i in skids.indices { skids[i].life -= dt }
            skids.removeAll { $0.life <= 0 || max($0.x0, $0.x1) < bike.x - 40 }
            if skids.count > 600 { skids.removeFirst(skids.count - 600) }
        }
        audio.setAmbient(route:bike.route,speed:bike.speed,rain:weather.rain)
        audio.update(speed:bike.speed,throttle:held(.throttle),vehicle:bike.kind.audioProfile,active:mode == .riding,rpm:bike.transmission.rpm,load:bike.throttlePosition,shifting:bike.transmission.shiftRemaining>0,slip:max(abs(bike.frontSlip),abs(bike.rearSlip)),timbre:bike.kind.engineVoice)
        let wheelieNow=bike.isWheelie && bike.angle>0.2
        audio.setBalanceTone(mode == .riding && access.balanceTone && wheelieNow ? bike.wheelieBalance*1.4 : nil)
        updateTouchBar()
        if mode == .riding || mode == .crashing { needsDisplay=true }
    }
    private func updateSkids(_ dt: Double) {
        let lane = bike.lane
        if skidLane != lane {
            frontSkidX = nil
            rearSkidX = nil
            skidLane = lane
        }
        let front = bike.frontContact && bike.frontSlip < -0.3 ? bike.frontWheelPosition : nil
        let rear = bike.rearContact && bike.rearSlip > 0.3 && bike.speed > 0.5 ? bike.rearWheelPosition : nil

        func leaveMark(from previous: Double?, to wheel: RideVector?) -> Double? {
            guard let x = wheel?.x else { return nil }
            if let previous, abs(x - previous) >= 0.005, abs(x - previous) < 2 {
                skids.append(Skid(x0: previous, x1: x, lane: lane))
            }
            return x
        }
        frontSkidX = leaveMark(from: frontSkidX, to: front)
        rearSkidX = leaveMark(from: rearSkidX, to: rear)

        guard let tyre = rear ?? front else { smokeClock = 0; return }
        smokeClock += dt
        if smokeClock >= 0.05 && dust.count < (access.reduceMotion ? 12 : 120) {
            smokeClock = 0
            let life = Double.random(in: 0.5...1.1)
            let ground = BikePhysics.ground(tyre.x, route: bike.route, lane: lane)
            let y = max(ground, tyre.y - bike.kind.rig.wheelRadius)
            dust.append(Dust(x: tyre.x, y: y, vx: Double.random(in: -1.4 ... -0.3),
                             vy: Double.random(in: 0.3...1.1), life: life, maxLife: life, lane: lane, smoke: true))
        }
    }
    /// Scene width a fall is zoomed to fit in, centred, with air at both sides.
    var freeWidth:Double { max(300,sceneWidth-260) }
    func updateCamera(_ dt:Double) {
        // Keep roughly 0.65 s of road ahead at high speed for every vehicle.
        var zoom=access.reduceMotion ? 1 : min(1,max(0.15,13/max(13,bike.speed)))
        // A fall that leaves the rider far from the bike is zoomed out until both fit.
        if mode == .crashing,let hip=ragdoll?.pose.hip {
            let span=abs(hip.x-bike.x)+4
            zoom=min(zoom,max(0.3,freeWidth/(span*RideScene.metresToPixels)))
        }
        art.metresToPixels += (RideScene.metresToPixels*zoom-art.metresToPixels)*(1-exp(-dt*(mode == .crashing ? 6 : 2.5)))
        let target=(BikePhysics.ground(bike.x,route:bike.route,lane:bike.lane)+max(0,bike.height-0.35)*0.35)*art.metresToPixels
        cameraY += (target-cameraY)*min(1,dt*5)
    }
    private func sweptWheelHit(_ a:RideVector,_ b:RideVector,obstacle:RideVector,radius:Double,shape:BikePhysics.ObstacleKind = .cone)->Bool {
        let outline:[RideVector]
        switch shape {
        case .cone: outline=[RideVector(-0.14,0.02),RideVector(0,0.315),RideVector(0.14,0.02)]
        case .barrel: outline=[RideVector(-0.2,0.02),RideVector(-0.2,0.55),RideVector(0.2,0.55),RideVector(0.2,0.02)]
        case .log: outline=[RideVector(-0.48,0.02),RideVector(-0.4,0.27),RideVector(0.4,0.27),RideVector(0.48,0.02)]
        }
        let triangle=outline.map { obstacle+$0 }
        func distance(_ p:RideVector,_ a:RideVector,_ b:RideVector)->Double {
            let d=b-a,l=d.x*d.x+d.y*d.y
            let t=l>0 ? max(0,min(1,((p-a).x*d.x+(p-a).y*d.y)/l)) : 0
            let delta=p-(a+d*t); return hypot(delta.x,delta.y)
        }
        let n=max(1,Int(ceil(hypot(b.x-a.x,b.y-a.y)/max(0.04,radius*0.45))))
        for i in 0...n {
            let p=a+(b-a)*Double(i)/Double(n)
            for j in 0..<triangle.count where distance(p,triangle[j],triangle[(j+1)%triangle.count])<radius { return true }
        }
        return false
    }
    func emitDust(count:Int) {
        let count=access.reduceMotion ? min(count,1) : count
        for _ in 0..<count where dust.count<(access.reduceMotion ? 12 : 90) {
            let life = Double.random(in: 0.35...0.9)
            let rear = bike.rearWheelPosition, x = rear.x - 0.08
            let ground = BikePhysics.ground(x, route: bike.route, lane: bike.lane)
            let y = max(ground, rear.y - bike.kind.rig.wheelRadius)
            dust.append(Dust(x: x, y: y, vx: Double.random(in: -1.0 ... -0.15),
                             vy: Double.random(in: 0.1...0.6), life: life, maxLife: life, lane: bike.lane))
        }
    }
}
