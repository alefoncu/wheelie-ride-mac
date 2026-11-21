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
seat=[(51,-31.4),(47,-37.6),(36,-39.8),(24,-39.6),(16,-38.4),(10,-40),(0,-39.4),(-7,-36.4),(-10.4,-31.4,1),(-4,-29.8),(8,-31),(24,-31.4),(40,-31.4)]   # thick, with the pillion step
seatline=stroke(smooth([(46,-35.6),(30,-36.8),(16,-35.8),(0,-36.6),(-6,-34)],False),.7,'#66737B',.8)
light=[(-16.4,-24.6),(-19.6,-21.6),(-20.4,-17.4),(-17.6,-17.6),(-15.2,-21)]
plate=SOL(poly([(-25,-15.6),(-17.6,-16.2),(-17.4,-9.8),(-24.6,-9.4)]),'#EEEBDD',.6)
# leg shield and floorboard are one pressed panel, as on a Vespa: the floor curves up into the back of the shield
# (it was a separate pill standing on a grey slab); rubber mat strips on the floor
shield=[(48,-10.8),(60,-10.4),(65.4,-13.6),(67.6,-22),(68.4,-36),(69.6,-50),(72.4,-59.6),(79,-60.8,1),(86.6,-54),(91.4,-44),(92.2,-32),(89.6,-21),(84.8,-13.6),(78.6,-6.8),(71,-3.4),(48,-3.6,1)]
strips=SOL(smooth([(49,-10.2),(62,-9.8),(63,-8.2),(49,-8.6)]),'#232C32',.5)+''.join(stroke(line([(51+i*3,-9.6),(51+i*3,-8.8)]),.5,'#55626A',.8) for i in range(4))
shieldline=stroke(smooth([(88.6,-18),(90.6,-32),(89.4,-45),(84.6,-54)],False),.8,'#FFFFFF',.55)+stroke(smooth([(52,-5.6),(66,-5.8),(76,-7.6)],False),1.0,'#E4E9EA',.85)
horn=SOL(smooth([(85.6,-46.4),(89.6,-45.6),(89.4,-39.8),(85.4,-40.4)]),'#C9D1D4',.6)+''.join(stroke(line([(86.4,-44.6+i*1.4),(88.8,-44.4+i*1.4)]),.5,'#39454D',.8) for i in range(3))
# the front mudguard is drawn in Swift on the front suspension (deep Vespa-style), so it follows the wheel
# handlebar cowl with the headlight (drawn over the bars)
hcowl=[(69,-60),(74,-65.6),(83.4,-66),(89,-62.6),(88,-57.4),(80,-55.6),(71.6,-56)]
lamp=circ(88.4,-60.4,3.0,'gLamp',.6)+stroke(smooth([(86.2,-63),(89.4,-61.4),(89.6,-58.2)],False),.6,'#FFFFFF',.8)
z1=panel(smooth(body),'gP')+panel(smooth(cowl),'gP',.8)+louvres+trim+panel(smooth(light),'gRed',.6)+plate+panel(smooth(seat),'gSeat')+seatline
z2=panel(smooth(shield),'gP')+strips+shieldline+horn
z3=panel(smooth(hcowl),'gP',.9)+lamp
for g,c in (('z0',''),('z1',z1),('z2',z2),('z3',z3)): set_group('../canvas/project/Scooter.dc.html',g,c)
