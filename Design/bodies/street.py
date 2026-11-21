import sys; sys.path.insert(0,'..')
from trace import *
R=Ref((238,467),(800,490),106,lift=(15,45,5,13))
PH='/private/tmp/claude-501/refs/cb_3.png'
def S(L,closed=True): return smooth(R.pts(L),closed)
def Ln(L): return line(R.pts(L))
tank=[(437,322),(440,285),(465,255),(520,238),(580,232),(640,236),(670,252),(668,285),(645,312),(600,325),(540,326),(480,324)]
seat=[(158,236),(230,236),(290,250),(330,262),(442,266),(447,296),(420,312),(330,305),(250,296),(190,285),(158,262)]
tailp=[(105,240),(160,236),(160,282),(128,292),(105,285)]
lamp=[(92,252),(110,252),(118,290),(98,290)]
rfend=[(105,322),(135,332),(175,340),(160,352),(125,350),(100,345)]
side=[(335,322),(365,318),(465,325),(470,350),(448,385),(425,395),(375,380),(340,350)]
cases=[(440,430),(480,415),(540,430),(555,470),(540,505),(495,510),(455,495),(440,460)]
cyl=[(500,345),(595,345),(598,395),(595,432),(500,432)]
head=[(495,333),(602,330),(608,352),(500,358)]
back=[(350,330),(520,300),(620,330),(640,400),(560,520),(440,500),(400,420)]
muff=[(92,462),(150,460),(300,490),(455,508),(458,535),(300,526),(150,502),(92,492)]
header=[(615,372),(630,430),(612,482),(560,520),(470,524)]
lampb=[(700,200),(750,198),(768,225),(765,258),(740,268),(705,262),(690,230)]
fender=[(662,420),(670,390),(700,365),(750,348),(810,340),(850,348),(835,356),(770,362),(716,386),(686,416),(676,442)]
clust=[(665,165),(712,160),(718,188),(668,194)]
fins=[]
for t in (.2,.4,.6,.8):
    y=345+ (432-345)*t; fins.append(Ln([(500,y),(597,y)]))
# --- game units from here on (rear axle 0,0, y down, wheel radius 25) ---
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
# visible steel frame: downtube in front of the cylinder into a cradle under the engine, back to the swingarm pivot,
# and the seat rail that carries the tail (the tail used to hang in the air)
frame=tube(smooth([(81,-49),(78,-32),(74,-14),(68,2),(58,8.5),(46,8),(40,0),(43,-10)],False),2.4,'#2E383E')
rail=tube(smooth([(43,-10),(33,-24),(22,-33),(4,-36),(-12,-38)],False),2.0,'#2E383E')
# shorter tail: cowl and lamp end above the tyre instead of 4 units behind it
seat=[(-11.8,-47.5),(-3.3,-48.2),(8.1,-45.6),(15.7,-43.4),(36.9,-44.8),(38.0,-38.0),(33.1,-33.7),(16.1,-33.9),(0.9,-35.2),(-6.4,-36.6),(-11.6,-41.8)]
tailN=[(-21,-46.6),(-11.5,-48),(-10.8,-38.4),(-15.5,-35.8),(-20.4,-36.8)]
lampN=[(-23.6,-43.6),(-20.4,-43.8),(-18.8,-36),(-22.2,-35.8)]
# number-plate hanger with the plate and a turn signal, bolted under the tail
hanger=tube(smooth([(-14,-36.5),(-17,-31),(-20,-27)],False),1.6,'#2E383E')
plate=SOL(poly([(-26,-28.6),(-15.4,-29.6),(-15.2,-21.2),(-25.6,-20.2)]),'#EEEBDD')+stroke(poly([(-24.6,-27.2),(-16.6,-28),(-16.5,-22.6),(-24.3,-21.8)]),.5,'#2E383E',.8)
blinker=tube(line([(-12,-41),(-16.5,-41.6)]),.9,'#2E383E')+SOL(smooth([(-16,-43),(-19.6,-42.8),(-20.4,-41.4),(-19.4,-40),(-16,-40.2)]),'#F29A2E',.6)
# classic slim side cover (the old one was a second tank) with a badge stripe
sideN=[(20,-31.2),(37.6,-32),(36.6,-24.6),(31.4,-19.4),(23,-20.6),(19.2,-25.6)]
badge=stroke(line([(23,-27.6),(33.6,-28.4)]),1.2,'#FFFFFF',.75)
# exhaust as on a real 125 (YBR/CB125F): header down the front of the engine, under it, and a short silencer
# angled up beside the swingarm, ending at the rear axle (it was a long straight tube past the rear tyre)
A,B=(34,3.4),(-2.4,-8.6)
dx,dy=B[0]-A[0],B[1]-A[1]; import math; l=math.hypot(dx,dy); nx,ny=-dy/l,dx/l
def M(t,k): return (A[0]+dx*t+nx*k,A[1]+dy*t+ny*k)
exhaust=pipe(smooth([(66,-12),(70.6,-5),(68,2.6),(58,6.6),(46,6.4),(36,4)],False),3.2)
exhaust+=panel(smooth([M(-.04,-2),M(.14,-3.2),M(.94,-3.4),M(1,-2.8)+(1,),M(1,2.8)+(1,),M(.94,3.4),M(.14,3.2),M(-.04,2)]),'gCh',.9)
exhaust+=SOL(smooth([M(.66,-3.6),M(.9,-3.7),M(.9,-1),M(.66,-1)]),'#2E383E',.5)+stroke(line([M(.14,-1.6),M(.62,-1.6)]),.9,'#FFFFFF',.75)
exhaust+=panel(smooth([M(.97,-2.8)+(1,),M(1.03,-2.3)+(1,),M(1.03,2.3)+(1,),M(.97,2.8)+(1,)]),'gDk',.6)
# footpeg hanger plates: rider's peg on the frame plate, pillion peg on the plate behind it
hangers=SOL(smooth([(36,-8.4),(41,-17),(48,-17.6,1),(50.4,-12),(46.6,-5.4,1)]),'#B9C3C7',.7)+circ(46,-12.6,1.2,'gDk',.4)
hangers+=SOL(smooth([(20,-26),(26.4,-30,1),(30,-26.6),(24.4,-17.4),(20.4,-17.6,1)]),'#B9C3C7',.7)+tube(line([(22.6,-19.6),(15.8,-19.2)]),1.6,'#2E383E')
z0=panel(S(back),'gDk')+frame+rail+panel(S(cases),'gMe')+panel(S(cyl),'gMd')+''.join(stroke(d,.9,'#0E1316',.85) for d in fins)+panel(S(head),'gDk')+circ(*R.p((505,470)),6.2,'gCh')+circ(*R.p((505,470)),3.6,'gMe')
z1=exhaust+hanger+plate+hangers+panel(smooth(sideN),'gP')+badge+panel(smooth(tailN),'gP')+panel(smooth(lampN),'gRed',.5)+blinker+panel(smooth(seat),'gSeat')+panel(S(tank),'gP')+stroke(Ln([(460,290),(560,280),(660,275)]),1.4,'#FFFFFF',.7)
# front mudguard: concentric chrome band over the tyre, between the fork legs (it was a blade with a hook that
# ignored the wheel); in z1 so the near fork leg passes in front of it
z1+=panel(smooth(arcband(106,24.8,27.2,28,142)),'gCh')+stroke(smooth(arcband(106,26.2,26.2,40,128)[:13],False),.6,'#FFFFFF',.7)
z2=panel(S(lampb),'gDk')+'<ellipse cx="%s" cy="%s" rx="1.6" ry="5" fill="url(#gLamp)" stroke="#141B20" stroke-width=".5"/>'%tuple(f'{v:.2f}' for v in R.p((764,236)))
z3=panel(S(clust),'gDk',.7)
f='canvas/project/Main.dc.html'
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3',z3)): set_group('../'+f,g,c)
overlay(PH,R,[(tank,'lime'),(seat,'cyan'),(muff,'magenta'),(cases,'white'),(cyl,'orange'),(side,'yellow'),(fender,'red'),(lampb,'blue')],'/private/tmp/claude-501/refs/ov3.png')
