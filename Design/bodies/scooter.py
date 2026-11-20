"""Scooter 80, designed in game units (rear axle 0,0, y down; front axle 100,0; wheel radius 20).
Anchors from VehicleRig: steering top (75,-57), seat (27,-43), floor peg (59,-4), grip (79,-67).
Classic step-through layout: a broad leg shield that hides the steering column (only a short link arm shows at
the wheel), a flat floorboard, a rounded rear body over the engine with the seat at hip height, a fender that
turns with the front wheel and the headlight in the handlebar cowl. The old trace had a thin strip for a shield
with the whole telescopic fork drawn in front of it and a horn-shaped fender."""
import sys, math; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
# rear body: one rounded shell over the engine and the top half of the rear wheel
body=[(50,-31),(40,-33.4),(24,-33.6),(8,-32.6),(-6,-29.6),(-15,-23.6),(-19.4,-15),(-18.6,-7.4,1),(-10,-6.2),(4,-6.6),(18,-8),(32,-8.6),(44,-9.6),(50.6,-13),(52,-22)]
# side cowl bulge with louvres and a chrome trim strip
cowl=[(42,-27),(24,-28.4),(8,-26.8),(-4,-22.6),(-9.6,-16),(-7,-11),(6,-10.6),(24,-12),(38,-14),(43.6,-19)]
louvres=''.join(stroke(line([(10+i*6,-22.4),(16+i*6,-22.4)]),.9,'#141B20',.6)+stroke(line([(10+i*6,-19.6),(16+i*6,-19.6)]),.9,'#141B20',.6) for i in range(4))
trim=stroke(smooth([(46,-29.6),(26,-30.8),(8,-29.6),(-6,-26.4),(-15,-20)],False),1.1,'#E4E9EA',.9)
seat=[(51,-31.6),(46,-36.4),(34,-38),(18,-37.8),(4,-36.6),(-6,-33.6),(-9.6,-30.6,1),(-4,-29.8),(8,-31),(24,-31.6),(40,-31.6)]
seatline=stroke(smooth([(46,-34.6),(30,-35.6),(12,-35.2),(-2,-32.6)],False),.7,'#66737B',.8)
light=[(-16.4,-24.6),(-19.6,-21.6),(-20.4,-17.4),(-17.6,-17.6),(-15.2,-21)]
plate=SOL(poly([(-25,-15.6),(-17.6,-16.2),(-17.4,-9.8),(-24.6,-9.4)]),'#EEEBDD',.6)
# floorboard with rubber strips
floor=[(50,-10.6),(70,-9.4),(73.6,-6.6),(72.6,-3.2),(50,-3.6,1)]
strips=''.join(stroke(line([(53+i*4.4,-8.6),(54.4+i*4.4,-4.8)]),.8,'#141B20',.55) for i in range(4))
# leg shield: broad curved panel from the floor up to the steering head, its front face curving forward
shield=[(70.6,-8.6),(78,-6.2),(85.4,-10.4),(90.6,-20),(92.6,-32),(91.4,-44),(86.6,-54),(79,-60.6,1),(72.4,-59.6),(70,-50),(68.6,-38),(68,-24),(68.6,-14)]
shieldline=stroke(smooth([(88.6,-18),(90.6,-32),(89.4,-45),(84.6,-54)],False),.8,'#FFFFFF',.55)
horn=SOL(smooth([(85.6,-46.4),(89.6,-45.6),(89.4,-39.8),(85.4,-40.4)]),'#C9D1D4',.6)+''.join(stroke(line([(86.4,-44.6+i*1.4),(88.8,-44.4+i*1.4)]),.5,'#39454D',.8) for i in range(3))
# front mudguard turning with the wheel: rounded, close over the tyre
fender=[(86,-15),(90,-20.6),(98,-23.2),(106,-22.6),(113,-19),(117.6,-13.2,1),(115.6,-12),(110,-16.8),(102,-19.6),(94,-19),(88.6,-14.6)]
# handlebar cowl with the headlight (drawn over the bars)
hcowl=[(69,-60),(74,-65.6),(83.4,-66),(89,-62.6),(88,-57.4),(80,-55.6),(71.6,-56)]
lamp=circ(88.4,-60.4,3.0,'gLamp',.6)+stroke(smooth([(86.2,-63),(89.4,-61.4),(89.6,-58.2)],False),.6,'#FFFFFF',.8)
z1=panel(smooth(body),'gP')+panel(smooth(cowl),'gP',.8)+louvres+trim+panel(smooth(light),'gRed',.6)+plate+panel(smooth(seat),'gSeat')+seatline+panel(smooth(floor),'gDk',.8)+strips
z2=panel(smooth(fender),'gP')+panel(smooth(shield),'gP')+shieldline+horn
z3=panel(smooth(hcowl),'gP',.9)+lamp
for g,c in (('z0',''),('z1',z1),('z2',z2),('z3',z3)): set_group('../canvas/project/Scooter.dc.html',g,c)
