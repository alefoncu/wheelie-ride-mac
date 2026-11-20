import sys; sys.path.insert(0,'..')
from trace import *
R=Ref((190,440),(770,452),112,lift=(12,50,9,12))
PH='/private/tmp/claude-501/refs/cru2_2.png'
def S(L,closed=True): return smooth(R.pts(L),closed)
def Ln(L): return line(R.pts(L))
tank=[(402,318),(415,285),(445,252),(490,230),(545,222),(580,235),(592,262),(585,290),(550,300),(480,305),(430,312)]
seat=[(265,285),(330,295),(400,318),(404,335),(340,335),(290,325),(262,310)]
pad=[(165,268),(270,262),(282,292),(250,306),(170,298)]
back=[(150,200),(192,200),(196,262),(155,262),(150,225)]
side=[(325,350),(410,332),(414,372),(340,392),(325,375)]
case=[(410,425),(440,408),(520,406),(560,422),(555,470),(530,492),(450,492),(410,470)]
rcyl=[(430,315),(485,306),(498,372),(445,380)]
fcyl=[(500,318),(580,340),(572,396),(510,392)]
up=[(585,348),(520,365),(430,388),(340,405),(250,418),(85,418)]
lo=[(575,420),(520,455),(440,462),(300,468),(140,464)]
rfend=[(82,312),(130,318),(200,330),(250,358),(222,350),(150,342),(100,350),(80,335)]
ffend=[(640,420),(650,385),(690,350),(740,330),(800,325),(780,345),(730,355),(690,385),(660,430)]
lamp=[(645,205),(690,205),(694,238),(666,248),(646,236)]
screen=[(535,45),(570,90),(620,150),(642,205),(610,172),(572,120),(540,80)]
frame=tube(smooth([(84,-56),(80,-30),(76,-10),(64,-2),(44,-2)],False),2.6,'#20292F')+tube(smooth([(84,-58),(62,-46),(42,-34),(20,-30),(-4,-28)],False),2.6,'#20292F')+tube(line([(43,-10),(14,-28)]),2.2,'#20292F')
# 45-degree V-twin drawn in game units: two finned barrels leaning out of the crankcase, each with a chrome
# rocker box (the old trace read as two grey blobs), pushrod tubes and a spark plug lead
import math
crank=(57,-3.5)
def along(ang,t,k):
    dx,dy=math.sin(ang),-math.cos(ang)
    return (crank[0]+dx*t-dy*k,crank[1]+dy*t+dx*k)
def cylinder(ang):
    barrel=[along(ang,6,-6.4),along(ang,19.5,-6.6),along(ang,19.5,6.6),along(ang,6,6.4)]
    fins=''.join(stroke(line([along(ang,t,-7.4),along(ang,t,7.4)]),.9,'#0E1316',.8) for t in (8.5,11,13.5,16,18.5))
    head=[along(ang,19,-7.6),along(ang,24,-8.2,),along(ang,27.6,-6,),along(ang,28.4,0),along(ang,27.6,6),along(ang,24,8.2),along(ang,19,7.6)]
    rocker=[along(ang,23,-6.6),along(ang,27,-4.8),along(ang,27.6,0),along(ang,27,4.8),along(ang,23,6.6)]
    return panel(poly(barrel),'gMd')+fins+panel(smooth(head),'gDk',.8)+panel(smooth(rocker),'gCh',.7)
vtwin=cylinder(-0.40)+cylinder(0.40)
pushrods=tube(line([along(-0.40,6,-7.2),along(-0.40,20,-8.2)]),1.2,'#C9D1D4')+tube(line([along(0.40,6,-7.2),along(0.40,20,-8.2)]),1.2,'#C9D1D4')
z0=frame+panel(S(case),'gMe')+vtwin+pushrods+circ(*R.p((460,438)),5.2,'gCh')+circ(*R.p((510,432)),5.2,'gCh')
# deep solo seat right under the rider's hip (the thin wedge left the hip over the shock and a chrome cover),
# and a smaller oil-tank cover lower down
seatN=[(46,-29.4),(41,-33),(30,-34),(20,-35),(13.4,-36.8,1),(11.6,-31.4),(17,-26.4),(30,-24.6),(41,-25.2),(46.4,-27)]
sideN=[(30,-21.4),(41.6,-22.6),(42.6,-14.6),(33,-11.6),(29.4,-14.6)]
z1=pipe(smooth(R.pts(lo),False),4.2)+pipe(smooth(R.pts(up),False),4.2)+panel(smooth(arcband(0,27,30.2,52,176)),'gP')+panel(S(pad),'gSeat')+panel(smooth(seatN),'gSeat')+stroke(smooth([(40,-31.6),(28,-31.6),(16,-33.4)],False),.7,'#66737B',.8)+panel(smooth(sideN),'gCh')+circ(57,-20,6.2,'gCh',.8)+circ(57,-20,2.8,'gMe',.6)+tube(line([(-2,-27),(6,-14)]),1.6,'#B9C2C6')+panel(S(tank),'gP')+stroke(Ln([(440,285),(520,255),(570,262)]),1.2,'#FFFFFF',.6)
# deep valanced fenders that follow the tyres (the traced ones cut into the front wheel and lay flat over the rear)
z1+=panel(smooth(arcband(112,26.8,30,22,158)),'gP')+stroke(smooth(arcband(112,28.4,28.4,34,146)[:13],False),.7,'#FFFFFF',.55)
z2=panel(S(lamp),'gCh')+'<ellipse cx="%s" cy="%s" rx="1.8" ry="5.4" fill="url(#gLamp)" stroke="#141B20" stroke-width=".5"/>'%tuple(f'{v:.2f}' for v in R.p((692,222)))
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Cruiser.dc.html',g,c)
overlay(PH,R,[(tank,'lime'),(seat,'cyan'),(case,'white'),(fcyl,'orange'),(ffend,'red'),(lamp,'blue'),(rfend,'magenta')],'/private/tmp/claude-501/refs/ov6.png')
