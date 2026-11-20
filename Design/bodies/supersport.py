"""Sport 600, designed directly in game units (rear axle 0,0, y down; front axle 110,0; wheel radius 24).
Anchors (VehicleRig): fork top (85,-57), swingarm pivot (43,-10), shock top (27,-36), seat (29,-50), peg (39,-11).
A 2000s 600 supersport, part by part:
- one full fairing: nose, side panel and belly pan are a single shell (a separate belly pan read as a floating
  piece), with only the back of the engine showing behind its rear edge, where the rider's knee is;
- under-seat exhaust: the link pipe climbs behind the engine and the silencer sits inside the tail with twin
  outlets under the tail light (the old side can crossed the rear wheel with nothing holding it);
- black inner mudguard and the link pipe hide the monoshock (it was a bare red spring under an empty tail);
- rearset hanger plate carrying the peg, a short, near-level tail and a plate hanger."""
import sys, math; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'

def build():
    # --- z0: inner mudguard, engine, frame spar, link pipe of the under-seat exhaust ---
    inner=[(47,-38),(32,-39.4),(17,-40),(9.6,-38.4,1),(15,-35.4),(25,-34),(35,-31.6),(45,-27,1)]   # clear of the tyre at full rear travel
    spar=[(84,-55),(70,-50),(56,-38),(47,-22),(44,-12),(49,-10.5),(53,-21),(61,-35),(73,-45.5),(85,-50)]
    crank=[(40,-26),(66,-29),(74,-21,1),(73,-6),(64,1),(46,1),(39,-8,1)]
    cyl=[(54,-27),(58,-45),(77,-50),(78,-28)]
    link=pipe(smooth([(62,5.6),(50,3.6),(40,-3),(32.6,-14),(27.6,-26),(25,-37)],False),3.2)
    z0=panel(smooth(inner),'gBk',.8)+panel(poly(cyl),'gMd')+panel(smooth(crank),'gMd')+panel(smooth(spar),'gMe')
    z0+=stroke(line([(52,-23),(64,-40),(78,-48)]),.7,'#FFFFFF',.5)+link
    # --- z1: rearset hanger, tail with the silencer inside, seats, tank ---
    hanger=[(33,-10,1),(38,-19),(46,-27.6),(53.4,-27,1),(55,-19),(51,-9),(43,-4.6,1)]
    z1=panel(smooth(hanger),'gMe',.8)+circ(50,-20.6,1.5,'gDk',.5)+circ(43,-10,2.6,'gMd',.6)+circ(43,-10,1,'gDk',.4)
    # silencer box under the tail: heat shield, black end with twin oval outlets
    muff=[(27,-39),(14,-41.6),(2,-44.6),(-9.6,-47.6,1),(-11.2,-41.4,1),(-2,-38.4),(10,-35.8),(22,-34.4),(28.4,-36)]
    endc=[(-6,-46.8),(-9.6,-47.6,1),(-11.2,-41.4,1),(-7.4,-40.4,1)]
    z1+=panel(smooth(muff),'gMe',.8)+stroke(smooth([(24,-37.4),(12,-39),(0,-41.6)],False),.8,'#FFFFFF',.55)+panel(smooth(endc),'gDk',.7)
    z1+=SOL(smooth([(-9.8,-46.6),(-10.6,-45.6),(-10.2,-44.2),(-9.4,-45.2)]),'#0B1014',.3)+SOL(smooth([(-10.4,-43.8),(-11,-42.6),(-10.6,-41.6),(-9.9,-42.6)]),'#0B1014',.3)
    # plate hanger, plate and blinker
    z1+=tube(line([(-8,-46.4),(-12.6,-40.6)]),1.6,'#232C32')
    z1+=SOL(poly([(-17,-41.6),(-10.6,-42),(-10.4,-36.4),(-16.6,-36)]),'#EEEBDD',.6)+panel(smooth([(-13,-43),(-15.6,-44),(-16,-42.6),(-13.4,-42)]),'gGold',.5)
    tail=[(50,-46),(40,-45),(30,-45),(18,-46.2),(8,-48.6),(-2,-51.6),(-10,-54.4),(-14.2,-55.6,1),(-13.2,-52),(-9.4,-48.4,1),(-2,-45.6),(10,-42.4),(22,-40),(34,-38.6),(46,-39.6)]
    hump=[(15,-48.8),(6,-50.6),(-3,-53.2),(-11.4,-56,1),(-12.2,-54.2),(-4,-51.4),(6,-48.4),(14,-46.4)]
    seat=[(52,-51.5),(42,-48.6),(30,-47),(18,-47.4),(13,-49,1),(16,-45.4),(28,-44),(40,-44.4),(51,-47)]
    light=[(-13.6,-56),(-15.8,-55),(-15.2,-51.6),(-13,-52.2)]
    tank=[(82,-56),(76,-62.6),(66,-65),(57,-62.6),(51,-56.6),(55,-51.6),(68,-50.6),(80,-52.4)]
    knee=[(58,-56),(66,-57.6),(72,-54.4),(64,-52.6)]
    z1+=panel(smooth(tail),'gP')+panel(smooth(hump),'gSeat',.8)+panel(smooth(seat),'gSeat')+panel(smooth(light),'gRed',.6)
    z1+=stroke(smooth([(44,-41.6),(30,-40.6),(14,-43.4),(0,-47.6),(-9,-51.4)],False),.8,'#FFFFFF',.55)
    z1+=panel(smooth(tank),'gP')+stroke(smooth([(57,-60),(68,-62.4),(78,-60)],False),1.1,'#FFFFFF',.6)+SOL(smooth(knee),'#232C32',.4)
    # --- z2: front mudguard, the one-piece fairing, screen, lights, mirror ---
    z2=panel(smooth(arcband(110,25.4,27.6,42,128)),'gP',.8)
    fair=[(95,-63),(104,-58.6),(111,-50.4),(114.6,-42,1),(112,-37.6),(104,-31.6),(97,-26),(91.8,-19),(89.4,-11),(86.6,-3.4),(81,2.4),(71,5.6),(59,6.2),(50.4,3.8,1),(54,-3),(59,-12.6),(63.2,-22.6),(64.8,-33),(66.2,-43),(68,-52,1),(78,-55.4),(88,-60.4)]
    z2+=panel(smooth(fair),'gP',.95)
    # panel seams: upper fairing / side panel, side panel / belly
    z2+=stroke(smooth([(98,-61.6),(93,-50),(92,-38),(96,-27.4)],False),.8,'#141B20',.55)
    z2+=stroke(smooth([(56,-6),(68,-9.6),(80,-10),(89.6,-12.4)],False),.8,'#141B20',.55)
    z2+=''.join(stroke(line([(72+i*4.4,-29.6+i*.2),(77+i*4.4,-23.4+i*.2)]),1.1,'#141B20',.8) for i in range(3))
    z2+=panel(smooth([(70,-37.4),(84.6,-39.6),(91.4,-35,1),(76,-33.2)]),'gBk',.7)
    # lower vent showing the radiator behind
    z2+=panel(smooth([(83,-20,1),(88.6,-18.6,1),(86.2,-8.6,1),(80.4,-11,1)]),'gBk',.6)+''.join(stroke(line([(82+i*1.6,-17.8+i*.4),(81.2+i*1.5,-12.2+i*.6)]),.5,'#55626A',.9) for i in range(3))
    z2+=stroke(line([(62,-40),(76,-42),(92,-41),(106,-45),(113,-43)]),.9,'#FFFFFF',.6)
    z2+=stroke(smooth([(58,2.6),(70,1.6),(82,-2)],False),.8,'#FFFFFF',.45)
    # twin headlights and the ram-air slot under them
    z2+=panel(smooth([(103.6,-53),(110.4,-49),(112.6,-44.6),(107,-46.4)]),'gDk',.8)+panel(smooth([(105.6,-51.4),(110,-48.6),(111.2,-46.2),(107.4,-47.6)]),'gLamp',.5)
    z2+=panel(smooth([(106.4,-41.6,1),(112.6,-41,1),(110.6,-38.4,1),(105,-39.4,1)]),'gBk',.6)
    z2+=panel(smooth([(84,-60.4),(89.6,-67.6),(97,-69.4),(103,-60.6),(95.6,-62.4)]),'gGlass',.8,.9)
    z2+=tube(line([(92.6,-66.6),(91.6,-62.6)]),1.4,'#39454D')+panel(smooth([(90,-71),(96.6,-70.6),(97,-66.8),(90.6,-66.6)]),'gDk',.8)
    return z0,z1,z2

def write(kind,board):
    z0,z1,z2=build()
    for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/'+board,g,c)
