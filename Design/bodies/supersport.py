"""Sport 600 and Hyper R 1000, designed directly in game units (rear axle 0,0, y down, wheel radius ~24).
Drawn for the Sport's wheelbase (front axle 110) and stretched in x for the Hyper (114).
Anchors (Sport): fork top (85,-57), swingarm pivot (43,-10), shock top (27,-36), seat (29,-50), peg (39,-11).
A real superbike silhouette: full fairing closed under the engine, tank behind it, a near-level seat line and a
short tail with little rise (the old trace dropped towards the nose and climbed steeply at the tail, so the bike
looked crooked, and its fairing was a balloon with the engine hanging below)."""
import sys, math; sys.path.insert(0,'..')
from trace import *

def build(kind):
    hyper=kind=='hyper'
    W=114 if hyper else 110
    k=W/110
    def T(L): return [(x*k,y)+tuple(r) for x,y,*r in L]
    def G(L,closed=True): return smooth(T(L),closed)
    def GL(L): return line(T(L))
    def arc(cx,r0,r1,a0,a1,n=9):
        out=[(cx+r1*math.cos(math.radians(a0+(a1-a0)*i/(n-1))),-r1*math.sin(math.radians(a0+(a1-a0)*i/(n-1)))) for i in range(n)]
        out+=[(cx+r0*math.cos(math.radians(a1-(a1-a0)*i/(n-1))),-r0*math.sin(math.radians(a1-(a1-a0)*i/(n-1)))) for i in range(n)]
        return out
    # --- z0: frame spar and the engine (only its rear shows behind the fairing) ---
    spar=[(84,-55),(70,-50),(56,-38),(47,-22),(44,-12),(49,-10.5),(53,-21),(61,-35),(73,-45.5),(85,-50)]
    crank=[(40,-26),(66,-29),(74,-21,1),(73,-6),(64,1),(46,1),(39,-8,1)]
    cyl=[(54,-27),(58,-45),(77,-50),(78,-28)]
    cover=[(44,-18),(50,-21),(56,-18),(56,-11),(50,-8),(44,-11)]
    z0=panel(G(cyl),'gMd')+panel(G(crank),'gMd')+panel(G(cover),'gMe',.7)+panel(G(spar),'gMe')+stroke(GL([(52,-23),(64,-40),(78,-48)]),.7,'#FFFFFF',.5)
    # --- z1: exhaust, tail, seat, tank ---
    if hyper:
        # high-angled titanium can beside the tail with a carbon shield and a black end cap
        link=G([(70,4),(56,5.6),(44,3),(34,-4),(28,-10)],False)
        can=[(30,-7),(33,-12.6),(8,-28.6),(3,-27),(1.4,-22.6),(6,-19.6)]
        shield=[(27,-12.4),(30.4,-15),(18,-23),(15,-20.6)]
        cap=[(8,-28.6),(4,-30.6),(0,-27.4),(1.4,-22.6),(3,-27)]
        ex=pipe(link,3.2)+panel(G(can),'gCh')+panel(G(shield),'gBk',.6)+panel(G(cap),'gBk',.7)
    else:
        # short side can above the swingarm, joined to the collector under the engine
        link=G([(66,4),(50,5.4),(34,3),(22,-3)],False)
        can=[(24,-1.6),(26.6,-7.6),(8,-19.6),(3.4,-18.6),(2.6,-13.4),(6.4,-10.4)]
        cap=[(8,-19.6),(4.6,-21.4),(1.2,-17.6),(2.6,-13.4),(3.4,-18.6)]
        ex=pipe(link,3)+panel(G(can),'gCh')+panel(G(cap),'gDk',.7)
    tail=[(48,-45.5),(36,-43.6),(24,-44),(12,-46.6),(0,-50.4),(-10,-54),(-14.4,-55.4,1),(-13.6,-51.6),(-8,-48),(0,-44.4),(10,-40),(20,-37),(32,-35.4),(46,-37.6)]
    seat=[(52,-51.5),(42,-48.4),(30,-46.6),(18,-47.2),(13,-48.8,1),(16,-45),(28,-43.4),(40,-44),(51,-47)]
    hump=[(14,-49),(6,-51.2),(-4,-54.2),(-11.6,-56.4),(-12.4,-54.6),(-4,-51.8),(6,-48.6),(13,-46.4)]
    light=[(-13.6,-56),(-15.6,-55),(-15.2,-52),(-13.2,-52.4)]
    hugger=[(-6,-47.6),(-10.6,-43.4),(-12.6,-39),(-10.4,-38.8),(-8,-42.6),(-3,-45.6)]
    plate=[(-15.6,-42.4),(-9.4,-42.8),(-9.2,-37.4),(-15.2,-37)]
    tank=[(82,-56),(76,-62.6),(66,-65),(57,-62.6),(51,-56.6),(55,-51.6),(68,-50.6),(80,-52.4)]
    z1=ex+panel(G(hugger),'gBk',.6)+'<path d="%s" fill="#EEEBDD" stroke="#141B20" stroke-width=".6"/>'%G(plate)
    z1+=panel(G(tail),'gP')+panel(G(hump),'gBk' if hyper else 'gSeat',.8)+panel(G(seat),'gSeat')+panel(G(light),'gRed',.6)
    z1+=stroke(GL([(44,-41),(28,-39.4),(12,-42),(0,-46.4),(-10,-50.6)]),.8,'#FFFFFF',.55)
    z1+=panel(G(tank),'gP')+stroke(GL([(57,-60),(68,-62.4),(78,-60)]),1.1,'#FFFFFF',.6)
    # --- z2: front fender, full fairing (upper + side + belly pan), screen, lights, mirror ---
    fender=arc(110,25.6,27.8,48,128)
    # side fairing ends ahead of the rider's knee and above the crankcase; a separate belly pan closes underneath,
    # so the rear of the engine and the frame show in the gap like on a real superbike
    nose=(114.6,-42) if not hyper else (117,-42.4)
    fair=[(95,-63),(104,-58.6),(111,-50.4),(nose[0],nose[1],1),(nose[0]-2.6,nose[1]+5.4),(104,-31.6),(97,-26),(91.6,-19),(87,-12.4),(78,-10.4),(70,-13),(65.6,-20,1),(64.8,-32),(66.4,-44),(68,-52,1),(78,-55.4),(88,-60.4)]
    belly=[(89.6,-13.4),(87.4,-5),(81,1.6),(70,5.4),(56,6),(47.6,3,1),(48.6,-2.6),(57,-3.8),(68,-5),(79,-7.6)]
    screen=[(84,-60.4),(89.6,-67.6),(97,-69.4),(103,-60.6),(95.6,-62.4)]
    vent=[(70,-37.4),(84.6,-39.6),(91.4,-35,1),(76,-33.2)]
    gills=''.join(stroke(GL([(72+i*4.4,-29.6+i*.2),(77+i*4.4,-23.4+i*.2)]),1.1,'#141B20',.8) for i in range(3))
    seam=stroke(G([(98,-61.6),(93,-50),(92,-38),(96,-27.4)],False),.8,'#141B20',.55)
    stripe=GL([(62,-40),(76,-42),(92,-41),(106,-45),(113,-43)])
    z2=panel(smooth(fender),'gBk' if hyper else 'gP',.8)
    z2+=panel(G(belly),'gBk' if hyper else 'gP',.9)+panel(G(fair),'gP',.95)+seam+gills
    if hyper:
        # carbon lower half of the side fairing and belly: a two-tone race look the Sport doesn't have
        lowbk=[(113,-37.4),(104,-33.4),(96,-29.4),(86,-27),(74,-25.4),(66,-24.6),(65.6,-20,1),(70,-13),(78,-10.4),(87,-12.4),(91.6,-19),(97,-26),(104,-31.6),(114.4,-37)]
        z2+=panel(G(lowbk),'gBk',.6)
        wing=[(98,-44),(111.6,-44.8),(114,-41.4,1),(100,-40.4)]
        wing2=[(96,-38.6),(108.4,-39),(110.6,-36,1),(98,-35.4)]
        z2+=panel(G(wing),'gBk',.7)+panel(G(wing2),'gBk',.7)
        eye=[(104.6,-52.6),(112,-48.6),(113,-46.4),(106,-48.6)]
        z2+=panel(G(eye),'gLamp',.6)+stroke(GL([(100,-55.6),(108.6,-51.6)]),.9,'#141B20',.9)
        z2+=stroke(GL([(64,-46),(78,-49.6),(94,-52),(108,-53.6)]),1.2,'#FFFFFF',.7)
    else:
        lamp=[(103.6,-53),(110.4,-49),(112.6,-44.6),(107,-46.4)]
        z2+=panel(G(lamp),'gDk',.8)+panel(G([(105.6,-51.4),(110,-48.6),(111.2,-46.2),(107.4,-47.6)]),'gLamp',.5)
        z2+=stroke(stripe,.9,'#FFFFFF',.6)
    z2+=panel(G(vent),'gBk',.7)+panel(G(screen),'gGlass',.8,.9)
    mirror=[(90,-71),(96.6,-70.6),(97,-66.8),(90.6,-66.6)]
    z2+=tube(GL([(92.6,-66.6),(91.6,-62.6)]),1.4,'#39454D')+panel(G(mirror),'gDk',.8)
    return z0,z1,z2

def write(kind,board):
    z0,z1,z2=build(kind)
    for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/'+board,g,c)
