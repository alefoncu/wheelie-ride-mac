"""BMX, designed in game units (rear axle 0,0, y down; front axle 94,0; 20-inch wheels, radius 24).
Anchors from VehicleRig: head tube top / fork top (80,-50), crank (45,0), seat (29,-49), grip (77,-72).
A real freestyle BMX frame, every tube joined to the next: head tube on the steering axis, top and down tubes with
a gusset, seat tube up from the bottom bracket, chain and seat stays meeting at the rear dropouts, a short post
and a slim seat under the rider's hip. The rigid fork, stem, bars, cranks and pegs are drawn in Swift (the old
trace had a motorcycle fork with gaiters and a stem floating ahead of the bars)."""
import sys; sys.path.insert(0,'..')
from trace import *
P='#E9AD27'
def T(L,w,c=P): return tube(line(L),w,c)
BB=(45,0)
HT0,HT1=(79.4,-52),(83.8,-35.6)       # head tube top and bottom, on the line from (80,-50) to the front axle
ST=(32.6,-36.6)                        # seat tube top
# --- z0: stays (behind the cranks and the chain) ---
z0=T([(1.2,-1.4),(33.4,-34.4)],2.6)+T([(1.6,0.2),(BB[0]-2,0.2)],3.2)
z0+=panel(smooth([(-3,-3.6),(3.6,-4.4),(5.4,1.4),(0,3.8),(-3.4,1.6)]),'gMe',.7)   # rear dropout plate
# --- z1: main triangle, head tube, gusset, post and seat ---
z1=T([BB,ST],3.8)+T([(HT1[0]-1,HT1[1]+1.2),(BB[0]+1.4,BB[1]-1.6)],4.6)+T([(HT0[0]+.6,HT0[1]+3.6),(ST[0]+.4,ST[1]+.4)],4.0)
gus=[(73.4,-45.6),(79.6,-46.6),(81,-40.6,1)]   # small gusset under the top/down tube joint
z1+=f'<path d="{smooth(gus)}" fill="{P}" stroke="{INK}" stroke-width=".8" stroke-linejoin="round"/>'
z1+=tube(line([HT0,HT1]),5.6,P)+stroke(line([(HT0[0]-.9,HT0[1]+1.4),(HT1[0]-1.2,HT1[1]-1.6)]),.8,'#FFE7A0',.8)
z1+=panel(smooth([(HT1[0]-3,HT1[1]-.6),(HT1[0]+2.8,HT1[1]-1.6),(HT1[0]+3.4,HT1[1]+.8),(HT1[0]-2.4,HT1[1]+1.8)]),'gDk',.6)   # headset cup
# seat post continues the seat tube; seat clamp; slim pivotal seat level under the hip
z1+=tube(line([(ST[0]+.2,ST[1]+.6),(30.9,-42.4)]),2.4,'#C7CED1')+panel(smooth([(30.2,-38.6,1),(35.4,-37.4,1),(35.2,-35.2,1),(30,-36.4,1)]),'gDk',.6)
seat=[(16.6,-44.6),(25,-45.6),(34,-45.2),(38.6,-43.8,1),(37,-41.6),(28,-41.8),(19,-41.6),(15.4,-42.6,1)]
z1+=panel(smooth(seat),'gSeat')
# bottom bracket shell
z1+=circ(BB[0],BB[1],3.6,'gMd',.7)
for g,c in (('z0',z0),('z1',z1),('z2',''),('z3','')): set_group('../canvas/project/BMX.dc.html',g,c)
