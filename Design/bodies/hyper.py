"""Hyper R 1000, designed on its own in game units (rear axle 0,0, y down; front axle 114,0; wheel radius 25).
Anchors from VehicleRig: fork top (89,-57), swingarm pivot (43,-10), shock top (27,-36), seat (31,-51),
peg (41,-12). A current hypersport, part by part:
- one angular fairing shell from the nose to under the engine: paint on top, carbon below, slit LED eyes,
  two winglets and a big intake (the old belly pan was a separate piece and read as floating);
- a short, high, sharp tail over a carbon undertray, with the plate on a hanger (it reused the Sport's long tail);
- a stubby exhaust angled up under the swingarm pivot, fed by a visible collector;
- carbon inner mudguard hiding the monoshock, and a rearset hanger plate carrying the peg."""
import sys, math; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
CARBON='#232B31'
# --- z0: inner mudguard, frame spar, engine ---
inner=[(47,-38),(32,-39.6),(18,-40.6),(11,-39.4,1),(16,-36),(26,-34.4),(36,-31.6),(46,-27,1)]   # clear of the tyre at full rear travel
spar=[(87,-55),(72,-50.6),(58,-38),(48,-22),(44.6,-12),(50,-10.6),(54,-21),(62,-35),(75,-45.6),(88,-50)]
crank=[(40,-27),(66,-30),(75,-22,1),(74,-6),(65,1),(46,1),(39,-8,1)]
cyl=[(54,-28),(58,-46),(78,-51),(79,-29)]
z0=panel(smooth(inner),'gBk',.8)+panel(poly(cyl),'gMd')+panel(smooth(crank),'gMd')+panel(smooth(spar),'gMe')
z0+=stroke(line([(53,-24),(65,-41),(80,-49)]),.7,'#FFFFFF',.5)
# --- z1: rearset hanger, exhaust, tail, seats, tank ---
hanger=[(35,-11,1),(40,-20),(48,-28),(55,-27,1),(56.6,-19),(52.6,-9),(45,-4.8,1)]
z1=panel(smooth(hanger),'gMe',.8)+circ(52,-21,1.5,'gDk',.5)+circ(43,-10,2.6,'gMd',.6)+circ(43,-10,1,'gDk',.4)
# stubby can, angled up, on a short collector from under the belly
z1+=pipe(smooth([(66,5.6),(58,6),(51,4.4)],False),3.4)
A,B=(52,4.4),(30,-6.4); dx,dy=B[0]-A[0],B[1]-A[1]; l=math.hypot(dx,dy); ux,uy=dx/l,dy/l; nx,ny=-uy,ux
def P(t,k): return (A[0]+dx*t+nx*k,A[1]+dy*t+ny*k)
can=[P(0,-3.4),P(.12,-4.4),P(1,-4.8)+(1,),P(1,4.8)+(1,),P(.12,4.4),P(0,3.4)]
cap=[P(.84,-4.9)+(1,),P(1.04,-4.2)+(1,),P(1.04,4.2)+(1,),P(.84,4.9)+(1,)]
shield=[P(.3,-5.0),P(.72,-5.4),P(.7,-2.2),P(.32,-2)]
z1+=panel(smooth(can),'gCh',.8)+SOL(smooth(shield),CARBON,.6)+panel(smooth(cap),'gBk',.7)
z1+=SOL(smooth([P(1.05,-2.6),P(1.07,0),P(1.05,2.6),P(1.02,0)]),'#0B1014',.3)
# short sharp tail: higher kick and ~6 units shorter than the Sport's
tail=[(51,-45.4),(40,-43),(28,-43.2),(16,-46),(6,-50.2),(-2,-54.6),(-8.4,-58.6,1),(-7.6,-55.2),(-3.4,-50.6),(4,-46),(14,-41.6),(26,-39.4),(39,-38.6),(50,-40)]
undertail=[(14,-41.6),(4,-46),(-3.4,-50.6),(-5.6,-47.8,1),(0,-43.4),(8,-39.6)]
pillion=[(16,-46.6),(7,-50),(-1,-54),(-7,-57.6,1),(-6.4,-55.4),(0,-51.6),(8,-47.4),(15,-45)]
seat=[(54,-51),(44,-47.8),(32,-45.8),(20,-46),(15,-47.6,1),(18.6,-43.8),(31,-42.6),(43,-43.6),(53,-47)]
light=[(-8.4,-58.6,1),(-10,-57.6,1),(-9,-55,1),(-7.6,-55.2,1)]
z1+=SOL(smooth(undertail),CARBON,.6)
z1+=tube(line([(-4,-48.6),(-10.4,-40.8)]),1.5,'#232C32')+SOL(poly([(-15.2,-41.4),(-9.4,-41.8),(-9.2,-36.6),(-14.8,-36.2)]),'#EEEBDD',.6)
z1+=panel(smooth(tail),'gP')+SOL(smooth(pillion),CARBON,.7)+panel(smooth(seat),'gSeat')+panel(smooth(light),'gRed',.6)
z1+=stroke(smooth([(48,-41.4),(30,-40),(16,-43),(4,-48.4),(-5,-54.2)],False),.9,'#FFFFFF',.6)
tank=[(85,-55),(79,-62,1),(67,-65),(57,-63,1),(51,-57,1),(55,-51.6),(68,-50.4),(81,-52)]
z1+=panel(smooth(tank),'gP')+SOL(smooth([(80,-60,1),(68,-63,1),(58,-61,1),(60,-58.6,1),(69,-60.4,1),(79,-57.6,1)]),'#141B20',.4)
# --- z2: carbon front mudguard, one-piece angular fairing (paint top, carbon bottom), intake, wings, eyes ---
z2=SOL(smooth(arcband(114,26.4,28.6,46,130)),CARBON,.8)
fair=[(92,-62),(102,-58.4),(110,-52.4),(121,-44.4,1),(117,-40.2),(110,-36.4,1),(102,-31),(96,-24),(92.6,-15),(90,-6.4,1),(83,1.6),(72,5.4),(60,6.2),(52,4.6,1),(56,-3),(61,-12.6),(65,-24),(66.4,-34),(67.4,-44),(70,-52,1),(80,-56),(88,-60.4)]
lower=[(118.6,-42.2),(110,-36.4,1),(102,-31),(96,-24),(92.6,-15),(90,-6.4,1),(83,1.6),(72,5.4),(60,6.2),(52,4.6,1),(56,-3),(61,-12.6),(64.6,-18.6,1),(78,-21.4),(92,-26.4),(104,-32.6),(112,-38.6)]
z2+=panel(smooth(fair),'gP',.95)+SOL(smooth(lower),CARBON,.7)
z2+=''.join(stroke(line([(72+i*5,-17),(76.4+i*5,-10.4)]),1.2,'#55626A',.9) for i in range(3))
z2+=stroke(smooth([(60,1.4),(72,1),(84,-3)],False),.8,'#55626A',.8)
z2+=panel(smooth([(72,-41.4,1),(89,-45,1),(98,-40.4,1),(80,-36.4,1)]),'gBk',.8)
z2+=stroke(smooth([(66,-46),(80,-50.6),(96,-54),(110,-51.6)],False),1.1,'#FFFFFF',.7)
z2+=SOL(smooth([(99,-48,1),(112,-49.4,1),(116.6,-46,1),(102,-44.4,1)]),CARBON,.7)+SOL(smooth([(98,-42.4,1),(109,-43,1),(112.4,-40.2,1),(100,-39.2,1)]),CARBON,.7)
z2+=panel(smooth([(106,-51.4,1),(116.6,-47,1),(118.4,-45.2,1),(108,-48.2,1)]),'gLamp',.6)+stroke(line([(103,-53.6),(116,-48.6)]),1.0,'#141B20',.9)
z2+=panel(smooth([(87.6,-60.8),(94,-68),(101.4,-69,1),(106.4,-59.6,1),(98,-61.6)]),'gGlass',.8,.9)
z2+=tube(line([(95.4,-65.6),(94.4,-61.6)]),1.4,'#39454D')+panel(smooth([(92,-70.4,1),(98.6,-70,1),(99,-66.4,1),(92.6,-66.4,1)]),'gDk',.8)
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Hyper.dc.html',g,c)
