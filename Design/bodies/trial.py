"""Trial 200, designed in game units (rear axle 0,0, y down; front axle 108,0; wheel radius 27).
Anchors from VehicleRig: fork top (83,-76), swingarm pivot (43,-10), shock top (27,-47), seat (34,-61),
peg (44,-16). A modern trials bike: red aluminium twin-spar frame, small radiator with its fan behind the fork,
two-stroke single with a skid plate, header round the front and a high silencer under the tail, and one slim
white body that runs from the bars to the tail and carries on as the rear mudguard (the old version had a hoop
of a rear fender on a stay, a header with no silencer and an unexplained grey box)."""
import sys, math; sys.path.insert(0,'..')
from trace import *
RED='#D6342A'
def SOL(d,c,sw=.8): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
# --- z0: frame, radiator, engine, skid plate ---
spar=SOL(smooth([(84,-71),(72,-62),(60,-49),(51,-33),(46.6,-18),(46,-11,1),(51.4,-11.6),(53,-20),(57,-33),(65,-47),(76,-58.6),(85.6,-65.6,1)]),RED,.9)
sparhi=stroke(smooth([(80,-66),(68,-55),(58,-41),(52,-26)],False),.9,'#FF8A7A',.7)
down=tube(smooth([(83,-66),(80.6,-48),(76,-30),(70,-17)],False),2.6,RED)
sub=tube(smooth([(60,-48),(40,-52.6),(16,-53.6)],False),2.0,RED)+tube(smooth([(50,-28),(34,-40),(18,-51)],False),1.8,RED)
radiator=SOL(smooth([(84.4,-53),(91.6,-54),(91,-35),(84,-34.6)]),'#2E363C')+circ(87.8,-44,4.6,'gMd',.7)+circ(87.8,-44,1.4,'gDk',.5)
cases=[(46,-25),(60,-27.6),(70,-22),(71,-11),(64,-5),(50,-5),(45,-11)]
barrel=[(58.6,-27),(68.4,-28.4),(71.6,-42.6),(61.6,-43.2)]
fins=''.join(stroke(line([(59.4+i*.8,-29.6-i*3.1),(69+i*.8,-31-i*3.1)]),.9,'#6A1010',.85) for i in range(4))
head=[(60.8,-42.6),(72.6,-43),(73.2,-47.4,1),(61.4,-47.8,1)]
skid=[(44,-4.4),(60,-3),(70,-4),(76.6,-9),(78,-14.6,1),(75.6,-14),(70,-8),(60,-6.6),(46,-7.6)]
z0=down+radiator+spar+sparhi+sub+panel(smooth(cases),'gDk')+panel(poly(barrel),'gMd')+fins+panel(smooth(head),'gDk',.8)+circ(55,-15,5.2,'gMe',.7)+circ(55,-15,2.2,'gDk',.5)+panel(smooth(skid),'gMe',.8)
# --- z1: exhaust, body + rear mudguard, seat pad, front mudguard ---
header=pipe(smooth([(70,-35),(76,-31),(79,-22),(76,-13.6),(68,-10),(58,-9.6),(48,-13),(39,-22),(31,-31)],False),2.8)
mA,mB=(32,-31),(6,-45.4)
dx,dy=mB[0]-mA[0],mB[1]-mA[1]; l=math.hypot(dx,dy); nx,ny=-dy/l,dx/l
can=[(mA[0]+nx*3.2,mA[1]+ny*3.2),(mB[0]+nx*2.8,mB[1]+ny*2.8),(mB[0]+dx/l*1.6,mB[1]+dy/l*1.6,1),(mB[0]-nx*2.8,mB[1]-ny*2.8),(mA[0]-nx*3.2,mA[1]-ny*3.2)]
silencer=panel(smooth(can),'gCh')+circ(mB[0]+dx/l*.6,mB[1]+dy/l*.6,1.5,'gDk',.5)
body=[(83,-76.6),(75,-71.6),(63,-65),(50,-61),(38,-59.6),(26,-58.6),(14,-57),(4,-54.6),(-6,-50.6),(-15,-44.6),(-22,-36.6),(-26,-27.6,1),(-23.4,-27),(-18.6,-35),(-11,-42),(-2,-47),(8,-50.4),(20,-52.6),(34,-53.8),(48,-55.2),(62,-58.6),(75,-65.6),(84.4,-71)]
graphic=stroke(smooth([(76,-68.4),(62,-61.6),(46,-58),(30,-56.6)],False),1.6,RED,.95)+stroke(smooth([(4,-52.4),(-8,-47),(-17,-39.6)],False),1.1,RED,.9)
pad=[(48,-60.6),(36,-61.4),(24,-60.4),(22.6,-58.4),(36,-58.8),(48,-58.4)]
ffender=arcband(108,29.6,31.8,48,126)
z1=header+silencer+panel(smooth(body),'gW')+graphic+panel(smooth(pad),'gSeat',.7)+panel(smooth(ffender),'gW')+stroke(smooth(arcband(108,30.7,30.7,58,118)[:13],False),.8,RED,.9)
for g,c in (('z0',z0),('z1',z1),('z2',''),('z3','')): set_group('../canvas/project/Trial.dc.html',g,c)
