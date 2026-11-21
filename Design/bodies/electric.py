import sys; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
R=Ref((830,493),(190,490),104,lift=(14,50,3,3))
PH='/private/tmp/claude-501/refs/zero_11.png'
def S(L,closed=True): return smooth(R.pts(L),closed)
def Ln(L): return line(R.pts(L))
tank=[(300,260),(330,205),(375,185),(440,178),(490,198),(530,230),(560,260),(540,285),(480,290),(400,282),(330,284)]
seat=[(500,290),(545,265),(640,226),(720,192),(782,184),(806,196),(752,226),(690,256),(630,290),(570,326),(530,342)]
batt=[(335,375),(440,345),(560,330),(588,370),(582,440),(562,502),(520,522),(380,516),(336,470)]
brk=[(568,340),(610,335),(616,420),(600,520),(565,516),(575,420)]
tailp=[(840,205),(912,210),(952,285),(902,302),(852,262)]
ffend=[(85,330),(120,296),(190,285),(262,292),(242,312),(186,317),(120,338)]
cowl=[(175,235),(200,145),(260,70),(292,60),(322,140),(302,232),(240,282),(190,286)]
screen=[(202,152),(256,72),(286,56),(302,96),(242,152),(206,190)]
mesh=[(432,230),(500,222),(542,252),(480,292),(432,268)]
# axial-flux motor at the swingarm pivot driving the belt (it was a loose grey slab under the battery)
import math
motorC=(49,-9)
fins=''.join(stroke(line([(motorC[0]+math.cos(a)*6.6,motorC[1]+math.sin(a)*6.6),(motorC[0]+math.cos(a)*9.6,motorC[1]+math.sin(a)*9.6)]),.8,'#141B20',.75) for a in [i*math.pi/9 for i in range(18)])
motor=circ(*motorC,10.2,'gDk',.9)+fins+circ(*motorC,6.4,'gMe',.8)+circ(*motorC,3.2,'gDk',.6)
# battery pack as on a Zero SR/F: one big finned box filling the frame where an engine would be, from under the
# tank down to just above the belly (it was a low slab that left the frame empty)
pack=[(47,-41),(62,-43.4),(77,-45.6),(81.4,-41,1),(80.4,-26),(77,-10),(72,-2.6,1),(54,-2,1),(47.4,-12)]
packfins=''.join(stroke(line([(52+i*4.6,-38.6-i*.35),(50.6+i*4.6,-5.4)]),.8,'#8798A3',.55) for i in range(6))
z0=panel(smooth(pack),'gPack')+packfins+SOL(smooth([(49,-30),(79.6,-33.8),(79.2,-30.4),(49,-26.6)]),'#5FD38A',.5)+stroke(line([(54,-20),(76,-22)]),.8,'#FFFFFF',.35)+motor
seatN=[(54,-46),(40,-48),(20,-50),(4,-53),(-1,-51),(3,-47),(22,-45),(40,-43),(52,-41)]
tailN=[(50,-42),(30,-44),(10,-47),(-4,-50),(-9,-47),(-3,-42),(12,-39),(30,-37),(46,-34)]
lightN=[(-9,-48),(-4,-50),(-3,-46),(-8,-45)]
subf=tube(smooth([(44,-26),(28,-34),(10,-40)],False),2,'#2A343A')
frameE=[(80,-52),(66,-40),(52,-30),(44,-16),(38,-12),(40,-22),(48,-34),(62,-46),(76,-56)]
subE=[(50,-38),(44,-28),(34,-30),(18,-38),(4,-44),(6,-47),(22,-42),(36,-36)]
z1=panel(smooth(frameE),'gMe',.8)+panel(smooth(subE),'gMe',.8)+panel(smooth(tailN),'gP')+panel(smooth(lightN),'gRed',.6)+panel(smooth(seatN),'gSeat')+panel(S(tank),'gP')+panel(S(mesh),'gDk',.7)+stroke(Ln([(340,262),(420,225),(500,238)]),1.3,'#9BFFB5')
lampb=[(205,190),(262,170),(302,215),(262,258),(215,248)]
# compact LED headlight: angular housing, lens and a light-green daytime strip (was a black balloon)
lampH=[(89.5,-57.5),(97,-59.5),(102.6,-56,1),(103.4,-48),(99,-44.2,1),(91.5,-45.5)]
lens=[(97.2,-56.6),(101.4,-54.8),(101.8,-48.6),(98.6,-46.4),(96.4,-50)]
drl=stroke(smooth([(96,-57.4),(100.6,-56),(102.2,-51.8)],False),1.1,'#9BFFB5')
# round LED headlight with a light-green daytime ring (the D-shaped lens read oddly), a front mudguard outside
# the tyre and a number-plate hanger so the tail no longer ends in the air
def arcband(cx,r0,r1,a0,a1,n=11):
    out=[]
    for i in range(n):
        a=math.radians(a0+(a1-a0)*i/(n-1)); out.append((cx+r1*math.cos(a),-r1*math.sin(a)))
    for i in range(n):
        a=math.radians(a1-(a1-a0)*i/(n-1)); out.append((cx+r0*math.cos(a),-r0*math.sin(a)))
    return out
lampC=(97.6,-51.6)
headlight=circ(*lampC,6.8,'gDk',.9)+circ(lampC[0]+.8,lampC[1],5.0,'gLamp',.6)+'<circle cx="%.2f" cy="%.2f" r="4.0" fill="none" stroke="#9BFFB5" stroke-width="1.2"/>'%(lampC[0]+.8,lampC[1])+circ(lampC[0]+1.2,lampC[1],1.6,'gMe',.4)
mount=tube(line([(91.6,-53.6),(88.6,-56.6)]),1.6,'#39454D')
hanger=tube(smooth([(-3,-43),(-7,-38.6),(-9.6,-34.6)],False),1.5,'#2E383E')
plate='<path d="%s" fill="#EEEBDD" stroke="#141B20" stroke-width=".6"/>'%poly([(-16,-36.8),(-6.6,-37.6),(-6.4,-30.2),(-15.6,-29.4)])
z2=panel(smooth(arcband(104,25.2,27.4,38,126)),'gP')+mount+headlight+hanger+plate
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Electric.dc.html',g,c)
overlay(PH,R,[(tank,'lime'),(seat,'cyan'),(batt,'orange'),(tailp,'red'),(ffend,'blue'),(cowl,'yellow')],'/private/tmp/claude-501/refs/ov8.png')
