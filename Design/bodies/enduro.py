"""Enduro 250, designed directly in game units (rear axle 0,0, y down; front axle 111,0; wheel radius 26).
Anchors from VehicleRig: fork top (86,-76), swingarm pivot (43,-10), shock top (27,-47), seat (29,-57),
peg (43,-17). Every part hangs off the frame or another part: the old photo trace left the side panel, the
radiator shrouds, the orange bars and the front fender floating."""
import sys, math; sys.path.insert(0,'..')
from trace import *
def SOL(d,c,sw=.7): return f'<path d="{d}" fill="{c}" stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round"/>'
def ribbon(C,W):
    L,Rr=[],[]
    for i,(x,y) in enumerate(C):
        a,b=C[max(0,i-1)],C[min(len(C)-1,i+1)]; dx,dy=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dy) or 1
        nx,ny=-dy/l,dx/l; L.append((x+nx*W[i],y+ny*W[i])); Rr.append((x-nx*W[i],y-ny*W[i]))
    return L+Rr[::-1]
ORANGE='#E8601C'
# --- z0: frame, engine, radiator (behind the swingarm and the plastics) ---
spine=tube(smooth([(84,-70),(70,-60),(58,-50),(49,-36),(45,-22),(44,-11)],False),3.2,ORANGE)
down=tube(smooth([(85,-66),(81,-48),(76,-28),(70,-10),(61,-2.5),(50,-2.5),(44,-9)],False),2.8,ORANGE)
subframe=tube(smooth([(52,-49),(30,-51),(8,-53),(-4,-55)],False),2.0,'#9AA6AB')+tube(smooth([(45,-22),(30,-36),(14,-48),(8,-52)],False),1.8,'#9AA6AB')
radiator=panel(smooth([(73,-63),(81,-65),(79.5,-38),(72,-36.5)]),'gDk')+''.join(stroke(line([(73.4,-60+i*4.4),(80.4,-61.4+i*4.4)]),.55,'#55626A',.8) for i in range(5))
cases=[(45,-24),(58,-27),(66,-22),(68,-11),(61,-2.8),(49,-2.8),(43.5,-10)]
barrel=[(57,-27.5),(67,-29),(71.5,-45),(61.5,-45.5)]
head=[(60.5,-45),(72.5,-45.5),(73.5,-50.5,1),(61,-51,1)]
fins=''.join(stroke(line([(57.6+i*1.05,-30.5-i*3.2),(67.6+i*1.0,-31.8-i*3.2)]),.8,'#2A343A',.8) for i in range(4))
z0=radiator+spine+down+subframe+panel(smooth(cases),'gMe')+panel(poly(barrel),'gMd')+fins+panel(smooth(head),'gDk',.8)+circ(56,-15,5.6,'gCh')+circ(56,-15,2.6,'gMe',.6)
# --- z1: exhaust, side panel, rear fender, seat, tank + shrouds ---
chC=[(72,-40),(78.5,-35),(82.5,-26),(81.5,-16),(76,-8.5),(68,-4.4),(59,-3.6),(51,-6)]
chW=[1.5,1.9,3.2,4.6,5.0,4.3,3.0,1.8]
chamber=panel(smooth(ribbon(chC,chW)),'gCh')+stroke(smooth([(82,-27),(80.6,-16),(75.6,-9.6),(67.6,-6.6)],False),.9,'#FFFFFF',.7)
stinger=pipe(smooth([(52,-6),(44,-12),(36,-22),(26,-35),(18,-43)],False),2.2)
mA,mB=(19,-42),(-7,-53.5)
dx,dy=mB[0]-mA[0],mB[1]-mA[1]; l=math.hypot(dx,dy); nx,ny=-dy/l,dx/l
muff=[(mA[0]+nx*3.4,mA[1]+ny*3.4),(mB[0]+nx*3,mB[1]+ny*3),(mB[0]+dx/l*1.4,mB[1]+dy/l*1.4,1),(mB[0]-nx*3,mB[1]-ny*3),(mA[0]-nx*3.4,mA[1]-ny*3.4)]
silencer=panel(smooth(muff),'gCh')+circ(mB[0]+dx/l*.6,mB[1]+dy/l*.6,1.6,'gDk',.5)+stroke(line([(mA[0]-dx/l*-3+nx*2.2,mA[1]+ny*2.2),(mB[0]-dx/l*3+nx*2,mB[1]-dy/l*3+ny*2)]),.8,'#FFFFFF',.7)
rfender=[(6,-55.4),(-6,-56.4),(-16,-58),(-25,-60.5,1),(-24.4,-57.4),(-14,-54.2),(-4,-52.4),(6,-51.6)]
side=[(42,-55.6),(16,-55.4),(11,-52),(15,-45),(24,-40.5),(36,-41),(42.5,-47)]
numplate=[(36.5,-52.4),(19.5,-52.4),(17.4,-49.6),(21.4,-44.4),(32,-44),(37.4,-47.6)]
seat=[(66,-70.2),(58,-66.5),(46,-60.5),(34,-58.2),(16,-58),(0,-58.4),(-12,-59.4),(-16.6,-58.6,1),(-13,-56.2),(0,-55.4),(16,-55),(34,-55.2),(46,-57.4),(58,-62.2),(64,-66)]
tank=[(84,-72.5),(77,-73.4),(68,-71),(60,-66.5),(56,-62),(60,-59),(70,-60.5),(80,-64),(85,-68)]
shroud=[(85,-69),(80,-66),(72,-62),(64,-58.5),(60,-54),(64,-49),(70,-44),(74,-37),(78.6,-36,1),(81.4,-46),(84,-57),(86.5,-65)]
graphic=[(83.6,-64),(77,-61),(69,-56),(66,-52.4),(71,-50),(78,-54),(83,-58.6)]
logo=stroke(smooth([(66,-55.4),(73,-58.6),(80,-62.6)],False),1.1,'#FFFFFF',.85)
z1=chamber+stinger+silencer+panel(smooth(rfender),'gW')+panel(smooth(side),'gW')+panel(smooth(numplate),'gP',.6)+panel(smooth(seat),'gSeat')+panel(smooth(tank),'gW')+panel(smooth(shroud),'gW')+panel(smooth(graphic),'gP',.7)+logo
# --- z2: front fender on the lower triple clamp with its bracket, front number plate ---
ffender=[(84.4,-57.4),(90,-61.6),(99,-63),(110,-62.2),(121,-59.6),(127,-56.8,1),(125.4,-54.8),(114,-57.2),(101,-58.6),(91.4,-57.6),(86.2,-54.6)]
# lower triple clamp across both fork legs: the fender hangs from it, as on a real MX bike
clamp=SOL(smooth([(84.6,-67.6),(96,-66.6),(97.2,-63.4),(85.6,-64.2)]),'#39454D',.8)+circ(90.6,-65.4,1.1,'gMe',.4)
bracket=SOL(poly([(88.4,-64.2),(93.6,-64),(93.4,-60.4),(88.8,-60.8)]),'#39454D')
fplate=[(83.6,-88),(94.6,-89.6),(97.6,-81),(95.6,-71),(90,-66.6),(85,-70),(82.4,-80)]
z2=clamp+bracket+panel(smooth(ffender),'gP')+stroke(smooth([(88,-60.4),(100,-61.4),(114,-60.2)],False),.9,'#FFFFFF',.7)+panel(smooth(fplate),'gW')+panel(smooth([(86.4,-84),(93.6,-85),(95,-79),(93.4,-74),(88,-74.4)]),'gP',.6)
for g,c in (('z0',z0),('z1',z1),('z2',z2),('z3','')): set_group('../canvas/project/Enduro.dc.html',g,c)
