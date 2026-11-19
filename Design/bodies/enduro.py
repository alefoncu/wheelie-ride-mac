import sys; sys.path.insert(0,'..')
from trace import *
R=Ref((775,495),(195,512),111,lift=(14,55,6,14))
PH='/private/tmp/claude-501/refs/ktm_0.png'
def S(L,closed=True): return smooth(R.pts(L),closed)
def Ln(L): return line(R.pts(L))
seat=[(440,215),(480,205),(600,225),(700,235),(790,215),(860,208),(872,216),(842,238),(700,258),(600,268),(480,248),(440,236)]
panelw=[(590,300),(700,268),(840,232),(852,262),(762,312),(652,352),(592,362)]
shroud=[(345,235),(400,222),(470,235),(560,250),(592,292),(572,362),(480,382),(400,372),(350,332),(335,272)]
orange=[(290,322),(322,266),(382,226),(422,232),(402,262),(372,332),(330,352)]
ffend=[(65,325),(100,285),(175,255),(280,250),(300,262),(250,282),(170,306),(100,346),(68,344)]
plate=[(260,125),(315,115),(346,150),(336,215),(290,242),(262,205)]
case=[(415,382),(470,372),(540,402),(562,452),(542,472),(470,470),(425,442)]
tubes=[[(502,312),(546,382),(552,458)],[(380,432),(470,472),(552,470)],[(600,300),(560,380),(552,440)]]
radiator=[(70,-58),(82,-62),(80,-38),(70,-33)]
cylE=[(56,-46),(70,-49),(74,-30),(60,-27)]
finsE=''.join(stroke(line([(58+i*.4,-43+i*4),(71+i*.6,-46+i*4)]),.8,'#2A343A',.8) for i in range(4))
z0=panel(smooth(radiator),'gDk')+''.join(stroke(line([(71,-55+i*5),(81,-58+i*5)]),.6,'#55626A',.8) for i in range(4))+panel(smooth(cylE),'gMd')+finsE+''.join(tube(smooth(R.pts(t),False),2.8,'#E8601C') for t in tubes)+panel(S(case),'gMe')+panel(S([(422,372),(520,360),(545,398),(430,416)]),'gMd')+circ(*R.p((488,425)),6,'gCh')
shroudN=[(88,-72),(84,-62),(78,-50),(71,-40),(65,-37),(61,-41),(62,-52),(68,-62),(78,-70)]
graph=[(86,-69),(82,-60),(76,-49),(72,-49),(78,-60),(82,-69)]
# rear: a slim upswept fender over the silencer and a compact number panel under the seat (was one tall white slab)
rfender=[(24,-49),(12,-50.5),(0,-52.5),(-12,-55),(-23,-57,1),(-22.5,-53.6),(-12,-51.2),(0,-48.4),(12,-45.6),(24,-44)]
numpanel=[(40,-52),(26,-52.5),(12,-51.5),(14,-46),(21,-39),(30,-35.5),(39,-37.5),(42,-45,1)]
numplate=[(33,-48),(21,-48.5),(19,-46),(23,-41),(30,-39),(35,-41.5)]
# two-stroke expansion chamber: thin header from the port, a fat belly in front of and under the engine, a cone
# tapering back and a thin stinger up to the silencer (it was one uniform silver tube round the whole bike)
import math
def ribbon(C,W):
    """closed outline round a centreline C with half-widths W (game units)"""
    L,Rr=[],[]
    for i,(x,y) in enumerate(C):
        a,b=C[max(0,i-1)],C[min(len(C)-1,i+1)]; dx,dy=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dy) or 1
        nx,ny=-dy/l,dx/l; L.append((x+nx*W[i],y+ny*W[i])); Rr.append((x-nx*W[i],y-ny*W[i]))
    return L+Rr[::-1]
chC=[(78,-36),(83,-30),(85,-22),(83,-13),(77,-6),(69,-2.5),(60,-1.8),(52,-3.5)]
chW=[1.6,2.0,3.2,4.6,5.0,4.4,3.0,1.8]
chamber=panel(smooth(ribbon(chC,chW)),'gCh')+stroke(smooth([(84.2,-25),(82.8,-14),(77.4,-7.6),(69,-4.4)],False),.9,'#FFFFFF',.7)
stinger=pipe(smooth([(53,-3.4),(42,-7),(33,-16),(24,-25),(14,-32),(7,-38)],False),2.2)
z1=chamber+stinger+panel('M6 -42 C-3 -48 -12 -51.6 -19 -54.4 C-21.4 -54.8 -22.6 -50.6 -20.2 -48.6 C-12 -44.8 -2 -40.8 5.4 -36.4 C7.6 -35.4 8 -40.6 6 -42 Z','gCh')+panel('M-19 -54.4 C-21.4 -54.8 -22.6 -50.6 -20.2 -48.6 C-18.8 -49.2 -17.6 -52.4 -19 -54.4 Z','gBk',.7)+panel(smooth(rfender),'gW')+panel(smooth(numpanel),'gW')+panel(smooth(numplate),'gP',.6)+panel(S(seat),'gSeat')+panel(smooth(shroudN),'gW')+panel(smooth(graph),'gP',.7)
# front fender bolted under the lower triple clamp (it floated mid-fork), with its mounting bracket
FF=[(x-1.5,y-9)+tuple(r) for x,y,*r in R.rad(ffend,(195,512),.95)]
bracket=[(90,-59),(97,-60),(98,-54),(91,-53)]
z2=panel(smooth(FF),'gP')+panel(smooth(bracket),'gDk',.7)+panel(S(plate),'gW')
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Enduro.dc.html',g,c)
overlay(PH,R,[(seat,'lime'),(panelw,'cyan'),(shroud,'orange'),(orange,'red'),(ffend,'blue'),(case,'white'),(plate,'yellow')],'/private/tmp/claude-501/refs/ov7.png')
