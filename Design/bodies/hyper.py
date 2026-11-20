"""Hyper R 1000, designed on its own in game units (rear axle 0,0, y down; front axle 114,0; wheel radius 25).
Anchors from VehicleRig: fork top (89,-57), swingarm pivot (43,-10), shock top (27,-36), seat (31,-51),
peg (41,-12). A current hypersport: angular panels with sharp edges, a pointed nose with slit LED eyes,
winglets, a big side intake, carbon lower fairing and belly pan, a short sharp tail and a stubby low exhaust
(the shared rounded body looked like a 90s sport-tourer, with a long thin tail and a can across the wheel)."""
import sys, math; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
# --- z0: frame spar and the engine block behind the fairing ---
spar=[(87,-55),(72,-50.6),(58,-38),(48,-22),(44.6,-12),(50,-10.6),(54,-21),(62,-35),(75,-45.6),(88,-50)]
crank=[(40,-27),(66,-30),(75,-22,1),(74,-6),(65,1),(46,1),(39,-8,1)]
cyl=[(54,-28),(58,-46),(78,-51),(79,-29)]
z0=panel(poly(cyl),'gMd')+panel(smooth(crank),'gMd')+circ(50,-15,4.8,'gMe',.7)+panel(smooth(spar),'gMe')
# --- z1: exhaust, front fender (between the fork legs), tail, seat, tank ---
link=pipe(smooth([(66,4.4),(56,5.6),(46,4.4)],False),3)
can=[(47,1.4,1),(47.6,7.6,1),(28,4.4,1),(25,-0.6,1),(26.6,-5,1)]
cap=[(28,4.4,1),(23.4,3,1),(22,-1.6,1),(25,-0.6,1),(26.6,-5,1),(24.6,-5.4,1)]
ex=link+panel(smooth(can),'gCh')+stroke(line([(45.6,2.6),(28.6,-2)]),.8,'#FFFFFF',.7)+panel(smooth(cap),'gBk',.7)
fender=arcband(114,26.6,28.8,48,130)
tail=[(50,-44.6),(38,-42),(24,-42.4),(13,-45.4),(3,-49.4),(-7,-53.8),(-12.4,-55.8,1),(-11,-52.4),(-4,-48.2),(4,-44),(14,-39.8),(26,-37),(38,-36),(49,-38)]
pillion=[(15,-46.6),(6,-49.6),(-3,-53),(-10.4,-55.4,1),(-9.6,-53.4),(-1.4,-50.4),(7,-47),(14,-45)]
seat=[(53,-50.8),(43,-47.4),(31,-45.4),(19,-45.6),(14.4,-47.2,1),(18,-43.6),(30,-42.4),(42,-43.4),(52,-46.8)]
light=[(-12.4,-55.8,1),(-14.4,-55,1),(-13.6,-52.4,1),(-11,-52.4,1)]
undertail=[(5,-43.6),(-4,-46.4),(-8.4,-43.6),(-10,-39.6,1),(-7,-40),(-2,-42.4),(5,-41)]
plate=SOL(poly([(-14,-40.6),(-7.8,-41),(-7.6,-35.8),(-13.6,-35.4)]),'#EEEBDD',.6)
tank=[(85,-55),(79,-62,1),(67,-65),(57,-63,1),(51,-57,1),(55,-51.6),(68,-50.4),(81,-52)]
z1=ex+panel(smooth(fender),'gBk',.8)+panel(smooth(undertail),'gBk',.7)+plate+panel(smooth(tail),'gP')+panel(smooth(pillion),'gBk',.7)+panel(smooth(seat),'gSeat')+panel(smooth(light),'gRed',.6)
z1+=stroke(smooth([(46,-40.6),(30,-39.2),(14,-41.8),(2,-46.6),(-8,-51.4)],False),.9,'#FFFFFF',.6)
z1+=panel(smooth(tank),'gP')+SOL(smooth([(80,-60,1),(68,-63,1),(58,-61,1),(60,-58.6,1),(69,-60.4,1),(79,-57.6,1)]),'#141B20',.4)
# --- z2: belly pan, angular fairing (paint top, carbon bottom), intake, winglets, LED eyes, screen, mirror ---
belly=[(92,-14),(88,-5),(80,1.8),(68,5.4),(54,5.8),(46,3,1),(48,-2),(58,-3.6),(70,-4.6),(82,-8)]
fair=[(92,-62),(102,-58.4),(110,-52.4),(121,-44.4,1),(117,-40.2),(110,-36.4,1),(102,-31),(96,-24),(92,-15.4),(82,-11,1),(72,-13),(66,-20,1),(65,-32),(67,-44),(70,-52,1),(80,-56),(88,-60.4)]
lower=[(118.6,-42.2),(110,-36.4,1),(102,-31),(96,-24),(92,-15.4),(82,-11,1),(72,-13),(66,-20,1),(65.6,-27,1),(78,-28.6),(92,-31.4),(104,-36),(112,-40)]
intake=[(72,-41.4,1),(89,-45,1),(98,-40.4,1),(80,-36.4,1)]
gills=''.join(stroke(line([(74+i*5,-24.6),(78.6+i*5,-17.6)]),1.2,'#55626A',.9) for i in range(3))
wing=[(99,-48,1),(112,-49.4,1),(116.6,-46,1),(102,-44.4,1)]
wing2=[(98,-42.4,1),(109,-43,1),(112.4,-40.2,1),(100,-39.2,1)]
eye=[(106,-51.4,1),(116.6,-47,1),(118.4,-45.2,1),(108,-48.2,1)]
brow=stroke(line([(103,-53.6),(116,-48.6)]),1.0,'#141B20',.9)
screen=[(87.6,-60.8),(94,-68),(101.4,-69,1),(106.4,-59.6,1),(98,-61.6)]
edge=stroke(smooth([(66,-46),(80,-50.6),(96,-54),(110,-51.6)],False),1.1,'#FFFFFF',.7)
z2=panel(smooth(belly),'gBk',.9)+panel(smooth(fair),'gP',.95)+panel(smooth(lower),'gBk',.7)+gills+panel(smooth(intake),'gBk',.8)+edge
z2+=panel(smooth(wing),'gBk',.7)+panel(smooth(wing2),'gBk',.7)+panel(smooth(eye),'gLamp',.6)+brow+panel(smooth(screen),'gGlass',.8,.9)
z2+=tube(line([(95.4,-65.6),(94.4,-61.6)]),1.4,'#39454D')+panel(smooth([(92,-70.4,1),(98.6,-70,1),(99,-66.4,1),(92.6,-66.4,1)]),'gDk',.8)
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Hyper.dc.html',g,c)
