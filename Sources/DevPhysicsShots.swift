import Cocoa

/// Developer aid (`--physicsshots <dir>`): close-ups of the bike in a wheelie and in an inverted take-off, driven by the real physics.
extension AppDelegate {
    /// Fixed poses at a fraction of the suspension travel (`--fraction`, default 0.6): rear fully loaded, then front fully loaded, one row per vehicle.
    func clearanceShots(to directory:String) {
        try? FileManager.default.createDirectory(atPath:directory,withIntermediateDirectories:true)
        let fraction=CommandLine.arguments.firstIndex(of:"--fraction").flatMap { $0+1<CommandLine.arguments.count ? Double(CommandLine.arguments[$0+1]) : nil } ?? 0.6
        let kinds=BikeKind.allCases,cw=520,ch=330
        guard let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:cw*4,pixelsHigh:ch*3,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0),
              let g=NSGraphicsContext(bitmapImageRep:rep) else { return }
        let cg=g.cgContext
        NSGraphicsContext.saveGraphicsState()
        cg.translateBy(x:0,y:CGFloat(ch*3)); cg.scaleBy(x:1,y:-1)
        NSGraphicsContext.current=NSGraphicsContext(cgContext:cg,flipped:true)
        let art=RideRenderer()
        NSGradient(colors:[NSColor(hex:0xCFE0EA),NSColor(hex:0xEEF3F2)])?.draw(in:NSRect(x:0,y:0,width:Double(cw*4),height:Double(ch*3)),angle:90)
        // Each cell shows one vehicle with the rear wheel at the chosen compression (cells 0-4, 5-9) and, in the last two, the front wheel of the first two.
        var cells:[(BikeKind,Bool)]=kinds.map { ($0,false) }
        cells.append((.sport,true)); cells.append((.cruiser,true))
        for (i,(kind,front)) in cells.enumerated() {
            let rig=kind.rig,u=rig.drawingUnitsPerMetre,ppm=0.92*Double(cw)/(rig.wheelbase+0.85)
            let ox=Double((i%4)*cw),oy=Double((i/4)*ch)
            cg.saveGState(); cg.clip(to:CGRect(x:ox,y:oy,width:Double(cw),height:Double(ch)))
            let rc=front ? 0 : rig.rearTravel*fraction,fc=front ? rig.frontTravel*fraction : 0
            art.motorcycle(x:ox+0.40*ppm,y:oy+Double(ch)-30-rig.wheelRadius*ppm,scale:ppm/u,angle:0,kind:kind,rotation:0.4,time:0,rearWheelLocal:RideVector(0,rc),frontWheelLocal:RideVector(rig.wheelbase,fc),frontCompression:fc,rearCompression:rc,frontRotation:0.4)
            NSString(string:kind.rawValue+(front ? " front" : " rear")).draw(at:NSPoint(x:ox+6,y:oy+4),withAttributes:[.font:NSFont.systemFont(ofSize:13)])
            cg.restoreGState()
        }
        NSGraphicsContext.restoreGraphicsState()
        try? rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:directory+"/clearance.png"))
        NSApp.terminate(nil)
    }
    func physicsShots(to directory:String) {
        if CommandLine.arguments.contains("--clearance") { clearanceShots(to:directory); return }
        try? FileManager.default.createDirectory(atPath:directory,withIntermediateDirectories:true)
        let only=CommandLine.arguments.firstIndex(of:"--only").flatMap { $0+1<CommandLine.arguments.count ? CommandLine.arguments[$0+1] : nil }
        for kind in BikeKind.allCases where only == nil || only == kind.rawValue {
            let bike=BikePhysics(); bike.kind=kind; bike.route=0; bike.reset(at:400)
            var frames:[(RideVector,RideVector,RideVector,Double,Double,Double,Double,Double)]=[]
            let rig=kind.rig
            for i in 0..<720 {
                let lift = i>150
                bike.update(1.0/60,throttle:i>20,brake:false,leanBack:lift && bike.angle<0.62,leanForward:lift && bike.angle>0.78)
                if i>150 && i%60==0 && frames.count<6 { frames.append((bike.chassisPosition,bike.rearWheelPosition,bike.frontWheelPosition,bike.pitch,bike.rearCompression,bike.frontCompression,bike.angle,bike.speed)) }
                if bike.crashed { break }
            }
            let cw=700,ch=520,cols=3,rows=2
            guard let rep=NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:cw*cols,pixelsHigh:ch*rows,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0),
                  let g=NSGraphicsContext(bitmapImageRep:rep) else { continue }
            let cg=g.cgContext
            NSGraphicsContext.saveGraphicsState()
            cg.translateBy(x:0,y:CGFloat(ch*rows)); cg.scaleBy(x:1,y:-1)
            NSGraphicsContext.current=NSGraphicsContext(cgContext:cg,flipped:true)
            let art=RideRenderer()
            NSGradient(colors:[NSColor(hex:0xCFE0EA),NSColor(hex:0xEEF3F2)])?.draw(in:NSRect(x:0,y:0,width:Double(cw*cols),height:Double(ch*rows)),angle:90)
            let ppm=300.0
            for (i,f) in frames.enumerated() {
                let ox=Double((i%cols)*cw),oy=Double((i/cols)*ch)
                cg.saveGState(); cg.clip(to:CGRect(x:ox,y:oy,width:Double(cw),height:Double(ch)))
                let ground=oy+Double(ch)-60
                let c=cos(f.3),s=sin(f.3)
                func local(_ p:RideVector)->RideVector { let d=p-f.0; return RideVector(c*d.x+s*d.y,-s*d.x+c*d.y) }
                let gy=BikePhysics.ground(f.1.x,route:0)
                let bodyX=ox+Double(cw)*0.42+(f.0.x-(f.1.x+f.2.x)/2)*ppm,bodyY=ground-(f.0.y-gy)*ppm
                NSColor(hex:0x7C8A8D).setFill(); NSBezierPath(rect:NSRect(x:ox,y:ground,width:Double(cw),height:60)).fill()
                art.motorcycle(x:bodyX,y:bodyY,scale:ppm/rig.drawingUnitsPerMetre,angle:f.3,kind:kind,rotation:0.4,time:0,rearWheelLocal:local(f.1),frontWheelLocal:local(f.2),frontCompression:f.5,rearCompression:f.4,frontRotation:0.4)
                NSString(string:String(format:"ang %.2f  rc %.2f fc %.2f v %.1f",f.6,f.4,f.5,f.7)).draw(at:NSPoint(x:ox+8,y:oy+6),withAttributes:[.font:NSFont.systemFont(ofSize:14)])
                cg.restoreGState()
            }
            NSGraphicsContext.restoreGraphicsState()
            try? rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:directory+"/wheelie-"+kind.rawValue+".png"))
            print(kind.rawValue,"frames",frames.count,"crashed",bike.crashed,"best",bike.bestWheelie)
        }
        NSApp.terminate(nil)
    }
}
