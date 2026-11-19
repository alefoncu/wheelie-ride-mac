"""Shared bodywork for the two supersports (Sport 600 and Hyper R 1000).
Tail, seat, tank, screen, fender, lamp and mirror keep the original trace (photo pixels through Ref).
Fairing, belly, engine and exhaust are drawn directly in game units (rear axle 0,0, y down, wheel radius 25)
so the engine shows below the fairing and each bike keeps its own exhaust:
  sport -> short side can above the swingarm; hyper -> underbelly exhaust, winglets and a lower nose."""
import sys; sys.path.insert(0,'..')
from trace import *

def build(kind):
    W=114 if kind=='hyper' else 110
    R=Ref((158,445),(806,480),W,lift=(15,45,9,12))
    def S(L,closed=True): return smooth(R.pts(L),closed)
    k=W/114
    def G(L,closed=True): return smooth([(x*k,y)+tuple(r) for x,y,*r in L],closed)
    def GL(L): return line([(x*k,y) for x,y in L])
    # tail unit drawn in game units: chunky seat cowl ending just behind the rear axle (the old trace was a thin
    # blade reaching past the tyre), rider pad, pillion cowl and a tail light
    tail=[(43,-36),(36,-42),(26,-46.5),(14,-50.5),(4,-55.5),(-6,-60.5),(-14,-63.5,1),(-15.5,-59.5),(-11,-55.5),(-3,-50.5),(7,-44.5),(17,-39.5),(27,-36),(37,-34),(43,-34.5,1)]
    seat=[(45,-41),(38,-45.5),(28,-48.8),(18,-51),(12,-52.5,1),(11,-49.2),(20,-46.8),(30,-44.2),(42,-39.5)]
    hump=[(13,-52),(7,-56.5),(-1,-60.5),(-9,-63.2),(-12,-63.3,1),(-9,-60.5),(-1,-57),(7,-53),(12,-49.8)]
    light=[(-14.2,-63.4),(-15.8,-62.5),(-15.6,-59.6),(-13.6,-60.2)]
    undertail=[(-12,-55.8),(-6,-52.2),(2,-47.5),(4,-46),(-4,-49.4),(-10,-52.8)]
    tank=[(388,225),(398,190),(430,160),(485,143),(555,145),(605,160),(635,185),(625,205),(560,215),(470,225)]
    screen=[(672,95),(705,85),(742,112),(790,150),(740,150),(700,140)]
    spar=[(400,262),(520,205),(560,208),(430,300),(400,330)]
    fender=[(680,395),(700,372),(745,355),(810,350),(865,362),(885,385),(850,378),(800,372),(750,380),(705,400)]
    lamp=[(805,215),(835,225),(840,248),(812,250)]
    mirror=[(712,28),(747,35),(748,68),(722,70)]
    stalk=[(735,100),(738,65)]

    # engine: inline four, cylinders tilted forward, crankcase and sump visible under the fairing
    crank=[(40,-27),(70,-29),(78,-21,1),(77,-7),(69,0),(47,0),(39,-8,1)]
    cyl=[(56,-27),(60,-47),(80,-52),(81,-29)]
    cover=[(46,-18),(52,-21),(58,-18),(58,-11),(52,-8),(46,-11)]
    fins=GL([(62,-32),(78,-35)])+GL([(61,-37),(79,-40)])+GL([(60,-42),(80,-45)])
    z0=panel(G(cyl),'gMd')+stroke(fins,.6,'#2A343A',.8)+panel(G(crank),'gMd')+panel(G(cover),'gMe',.7)+panel(S(spar),'gMe')

    if kind=='hyper':
        headers=GL([(80,-33),(85,-21),(83,-8),(74,2),(60,5)])
        box=[(41,-1),(64,-1),(70,3),(66,9),(44,9),(39,5)]
        tip=[(36,1),(42,0),(43,7),(37,7)]
        ex=pipe(headers,3.2)+panel(G(box),'gDk')+panel(G(tip),'gCh',.7)
    else:
        link=smooth([(66*k,1),(48*k,6),(30*k,4),(19*k,-4)],False)
        can=[(22,-3),(25,-9),(5,-23),(-1,-22),(-2,-16),(3,-12)]
        cap=[(5,-23),(0,-25),(-4,-21),(-1,-16),(-2,-16),(-1,-22)]
        ex=pipe(link,3)+panel(G(can),'gCh')+panel(G(cap),'gDk',.7)
    z1=ex+panel(G(tail),'gP')+panel(G(undertail),'gBk',.6)+panel(G(seat),'gSeat')+panel(G(hump),'gSeat')+panel(G(light),'gRed',.6)+panel(S(tank),'gP')

    # upper fairing: nose, side panel ending at the knee, open below so the engine shows
    nose_y=-45 if kind=='hyper' else -47
    fair=[(117,nose_y-1),(115,-56),(109,-66),(99,-72),(88,-69),(78,-58),(71,-50),(65,-42),(61,-34,1),
          (70,-32),(80,-30),(89,-28),(96,-31),(103,-37),(110,nose_y+3),(116,nose_y+2)]
    vent=[(72,-45),(84,-41),(93,-39),(87,-36),(74,-39)]
    stripe=GL([(66,-38),(80,-35),(96,-35),(108,nose_y)])
    # lower fairing: a narrow side panel down the front of the engine, then a flat belly pan under the sump
    lower=[(81,-31),(91,-30),(93,-22),(90,-11),(85,-3),(79,1),(75,-1,1),(80,-6),(84,-14),(83,-24)]
    pan=[(46,1),(60,2.5),(74,2.5),(84,-2.5),(86.5,-1),(80,4.5),(66,6.5),(52,6),(45,4)]
    lip=[(52,6),(66,6.5),(80,4.5),(79,6.6),(66,8.4),(53,7.8)]
    z2=panel(S(fender),'gBk' if kind=='hyper' else 'gP')+panel(S(screen),'gGlass',.8,.9)
    z2+=panel(G(lower),'gP',.95)
    # matte black belly pan: painted yellow it read as a loose board under the engine
    if kind!='hyper': z2+=panel(G(pan),'gDk',.9)+panel(G(lip),'gBk',.7)
    z2+=panel(G(fair),'gP',.95)+panel(G(vent),'gBk',.7)
    z2+=stroke(stripe,.8,'#FFFFFF',.55)
    if kind=='hyper':
        wing=[(97,-49),(110,-48),(113,-45),(99,-45)]
        wing2=[(95,-43),(106,-42),(108,-40),(96,-40)]
        # two-tone race livery: black lower edge on the fairing and the lower side panel, so it no longer reads as a recoloured Sport
        band=[(62,-37),(72,-35.5),(82,-33.5),(92,-34),(101,-38.5),(109,nose_y+1.5),(110,nose_y+3),(103,-37),(96,-31),(89,-28),(80,-30),(70,-32),(61,-34,1)]
        sidebk=[(83,-24),(84,-14),(80,-6),(75,-1,1),(79,1),(85,-3),(88,-8),(87,-16),(86,-24)]
        z2+=panel(G(band),'gBk',.6)+panel(G(sidebk),'gBk',.6)
        z2+=panel(G(wing),'gBk',.7)+panel(G(wing2),'gBk',.7)
    z2+=panel(S(lamp),'gDk',.8)+tube(line(R.pts(stalk)),1.6,'#39454D')+panel(S(mirror),'gDk',.8)
    return z0,z1,z2

def write(kind,board):
    z0,z1,z2=build(kind)
    for g,c in (('z0',z0),('z1',z1),('z2',z2)): set_group('../canvas/project/'+board,g,c)
