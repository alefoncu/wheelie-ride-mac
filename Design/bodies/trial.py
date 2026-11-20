"""Trial 200, designed in game units (rear axle 0,0, y down; front axle 108,0; wheel radius 27).
Anchors from VehicleRig: fork top (83,-76), swingarm pivot (43,-10), shock top (27,-47), seat (34,-61),
peg (44,-16). A modern trials bike: red aluminium twin-spar frame, small radiator with its fan behind the fork,
two-stroke single with a skid plate, header round the front and a high silencer under the tail, and one slim
white body that runs from the bars to the tail and carries on as a short, straight rear mudguard (it used to curl
down behind the wheel like a scorpion's tail); the silencer hangs under it on a bracket, fed by the header."""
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
# --- z1: exhaust, airbox side panel, tail, seat pad (after a GasGas TXT Pro: the header leaves the barrel forward,
# climbs and turns back over the cylinder head into a silver chamber that drops into a big alloy silencer slanting up
# under the tail; a black side panel hides the shock; the white tail is long, thin and rises a little to a small light) ---
BRONZE='#B9864A'
hdr=smooth([(70.6,-34.4),(75.6,-36),(78.6,-44),(76.6,-50.6),(70,-53.6),(62,-51.4)],False)
header=tube(hdr,2.8,BRONZE)+stroke(hdr,.8,'#F1C98E',.8)
chamber=pipe(smooth([(63,-51.8),(54,-46.6),(45.6,-39),(38.6,-28.6),(35.6,-22.6)],False),3.8)
side=[(47,-57.6),(30,-56.8),(26.6,-50),(31,-40),(37.6,-30),(44,-26.6,1)]
mA,mB=(35.6,-21.4),(3.6,-53)
dx,dy=mB[0]-mA[0],mB[1]-mA[1]; l=math.hypot(dx,dy); ux,uy=dx/l,dy/l; nx,ny=-uy,ux
def M(t,k): return (mA[0]+dx*t+nx*k,mA[1]+dy*t+ny*k)
can=[M(0,-3.6),M(.1,-5),M(1,-5),M(1.02,-3.6)+(1,),M(1.02,3.6)+(1,),M(1,5),M(.1,5),M(0,3.6)]
cap=[M(.9,-5.1),M(1.02,-3.6)+(1,),M(1.02,3.6)+(1,),M(.9,5.1)]
silencer=panel(smooth(can),'gCh',.9)+panel(smooth(cap),'gDk',.7)+stroke(line([M(.16,-3),M(.86,-3)]),1.0,'#FFFFFF',.7)
silencer+=SOL(smooth([M(1.04,-1.2),M(1.07,0),M(1.04,1.2),M(1.02,0)]),'#0B1014',.3)
silencer+=tube(line([M(.66,-4.8),(12.6,-58.6)]),1.4,'#39454D')   # strap to the subframe under the tail
body=[(83,-76.6),(75,-71.6),(63,-65),(50,-61),(38,-59.8),(26,-59.6),(14,-61),(2,-63.4),(-10,-66.6),(-19.6,-69.8,1),(-19.2,-67.4,1),(-10,-64.2),(2,-60.8),(14,-58),(26,-56.4),(38,-55.8),(48,-56.2),(62,-58.6),(75,-65.6),(84.4,-71)]
graphic=stroke(smooth([(76,-68.4),(62,-61.6),(46,-58),(30,-57.6)],False),1.6,RED,.95)+stroke(smooth([(14,-59.6),(0,-62.2),(-14,-66.6)],False),1.0,RED,.9)
pad=[(48,-60.8),(36,-61.6),(26,-61),(25,-59.4),(36,-59.6),(48,-59)]
light=SOL(smooth([(-19.6,-70.6,1),(-22.4,-70,1),(-22,-67.6,1),(-19.2,-67.4,1)]),'#E2543E',.5)
z1=header+chamber+SOL(smooth(side),'#1F282E',.8)+silencer+panel(smooth(body),'gW')+graphic+panel(smooth(pad),'gSeat',.7)+light
# --- z2: front number plate with its little headlight, in front of the fork top ---
fplate=[(87.6,-80),(93,-79.4),(95.4,-70),(93.6,-63.4),(89.4,-64.6),(87,-71)]
z2=panel(smooth(fplate),'gW',.8)+circ(91.6,-72.6,2.3,'gDk',.6)+circ(91.6,-72.6,1.4,'gLamp',.4)
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Trial.dc.html',g,c)
