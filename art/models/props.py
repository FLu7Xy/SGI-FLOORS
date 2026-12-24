"""Station props, fuse, weapons and puzzle bodies. Positions match the markers of BuildMap (docs in each function)."""
import math
from mathutils import Matrix
from kit import Asset
R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
GREENS = ['leaf','lime','moss']

def charger():
    """7 x 5 base, the ready fuse floats upright at height 4.4 in the middle. Front looks at the pool."""
    a = Asset('Charger', 11)
    a.lathe([(3.6,0),(3.6,.5),(3.1,1.0),(2.5,1.1),(2.2,1.9),(1.5,2.2),(0,2.2)],['dark','brass','cream','cream','dark','brass'],16)
    a.torus((0,0,2.3),1.25,.2,'brass',16,5)
    for s in (-1,1):
        a.tube([(s*2.1,.9,1.0),(s*2.9,.7,3.6),(s*2.2,.3,6.2),(s*.9,0,7.1)],[.55,.42,.34,.24],'cream',7)
        a.ball((s*.8,0,7.0),.36,'brass',8,4)
        a.tube([(s*2.0,.9,1.2),(s*3.3,1.0,3.0),(s*2.6,.8,5.4)],[.14,.14,.05],'leaf',5)
        for z, d in ((2.6,(.8,-.3,.6)),(4.2,(.9,-.2,.4))): a.leaf((s*3.0,.8,z),(s*d[0],d[1],d[2]),1.5,.8,'lime',.4)
    a.box((0,1.7,3.3),(3.4,.9,4.4),'dark',ch=.25,taper=(.8,1)); 
    for k in range(7): # solar flower crown
        an = rad(-6+192*k/6); c, s = math.cos(an), math.sin(an)
        a.leaf((c*.7,1.5,6.9+s*.7),(c,-.18,s),3.3,1.7,'solar2' if k%2 else 'solar',.12,up=(0,-1,0))
        a.leaf((c*.6,1.42,6.9+s*.6),(c,-.35,s),1.5,.8,'yellow',.15,up=(0,-1,0),two=False)
    a.cyl((0,1.7,6.9),(0,1.1,6.9),1.0,'brass',12); 
    a.group('Glow'); a.torus((0,0,1.5),2.36,.12,'yellow',16,4); a.cyl((0,1.12,6.9),(0,1.0,6.9),.68,'yellow',10); a.cyl((0,0,2.2),(0,0,2.28),.8,'yellow',10)
    a.box((0,1.22,3.6),(1.6,.06,.24),'yellow'); a.box((0,1.22,4.3),(1.6,.06,.24),'yellow'); a.box((0,1.22,5.0),(1.6,.06,.24),'yellow')
    return a

def liftpanel():
    """6 wide, 6.4 high, 2 deep, stands against the wall behind it (+Y). Three fuse sockets."""
    a = Asset('LiftPanel', 12)
    a.box((0,.2,3.2),(6.2,1.6,6.4),'dark',ch=.3,taper=(.94,1)); a.box((0,-.5,.5),(6.6,1.4,1.0),'brass',ch=.2)
    a.box((0,-.55,5.7),(5.4,.5,.9),'cream',ch=.12)
    for k in (-1,0,1):
        x = k*1.75; a.box((x,-.62,3.4),(1.45,.4,3.4),'cream',ch=.12); a.torus((x,-.85,4.5),.5,.12,'brass',10,4); a.torus((x,-.85,2.3),.5,.12,'brass',10,4)
    for s in (-1,1):
        a.tube([(s*2.9,-.2,.9),(s*3.3,-.3,3.0),(s*2.9,-.2,5.6),(s*3.2,-.2,6.7)],[.18,.16,.13,.04],'moss',5)
        for z in (2.2,3.8,5.4): a.leaf((s*3.15,-.4,z),(s*.8,-.5,.5),1.1,.65,'lime',.4)
    a.group('Glow')
    for k in (-1,0,1): a.box((k*1.75,-.84,3.4),(.46,.08,1.6),'yellow')
    a.box((0,-.82,5.7),(3.4,.06,.26),'yellow')
    return a

def medstation():
    """5 wide, 6 high, 2.6 deep. The red MedStation marker sits on its front at height 3.6."""
    a = Asset('MedStation', 13)
    a.box((0,.1,3.0),(4.8,2.2,6.0),'white',ch=.45,taper=(.9,.94)); a.box((0,-.2,.45),(5.2,2.5,.9),'teal',ch=.2)
    a.torus((0,-1.05,3.6),1.75,.2,'brass',16,5,rot=(rad(90),0,0)); a.box((0,-.1,6.15),(3.6,1.8,.5),'wood',ch=.12)
    for x, r in ((-1.0,.75),(.2,.9),(1.2,.7)): a.clump((x,-.1,6.6),r,GREENS,.18,0,.8)
    for k in range(5): a.leaf((0,-.1,6.6),(math.cos(rad(30+30*k)),-.2,math.sin(rad(30+30*k))),1.9,.5,'mint',.2)
    return a

def kiosk():
    """8 x 4 pedestal, 3 high, for a weapon floating at 4.4."""
    a = Asset('Kiosk', 14)
    a.box((0,0,.35),(8,4,.7),'dark',ch=.2); a.box((0,0,1.6),(6.4,2.7,1.9),'cream',ch=.35,taper=(.9,.85)); a.box((0,0,2.75),(7.4,3.6,.5),'wood',ch=.15)
    a.box((0,-1.35,1.6),(3.4,.3,1.1),'teal',ch=.1)
    for s in (-1,1):
        a.box((s*3.2,0,1.15),(1.1,2.6,1.0),'clay',ch=.15,taper=(1.15,1.05)); a.clump((s*3.2,-.5,1.9),.62,GREENS,.2,0,.85); a.clump((s*3.2,.6,1.95),.66,GREENS,.2,0,.85); a.clump((s*3.2,-.95,2.15),.25,'pink',.1,0,.8)
    a.group('Glow'); a.box((0,0,3.04),(6.2,.24,.1),'aqua'); a.box((0,-1.52,1.6),(2.4,.05,.2),'aqua')
    return a

def fuse():
    """Upright, 2.6 high, 1.1 thick, centred on the origin."""
    a = Asset('Fuse', 15); a.floor = False
    for s in (-1,1): a.lathe([(0,.72),(.55,.72),(.55,1.0),(.42,1.12),(.42,1.24),(.22,1.3),(0,1.3)] if s>0 else [(0,-1.3),(.22,-1.3),(.42,-1.24),(.42,-1.12),(.55,-1.0),(.55,-.72),(0,-.72)],'brass',10)
    for k in range(3): c, s = math.cos(rad(120*k)), math.sin(rad(120*k)); a.box((c*.46,s*.46,0),(.12,.12,1.5),'dark',rot=(0,0,rad(120*k)))
    a.group('Glow'); a.cyl((0,0,-.74),(0,0,.74),.38,'yellow',10)
    return a

def baton():
    """Held along -Y (Roblox -Z), 4 long, centre at the origin, grip at the back."""
    a = Asset('Baton', 16); a.floor = False
    a.cyl((0,2.0,0),(0,1.85,0),.26,'brass',8); a.cyl((0,1.85,0),(0,.75,0),.17,'wood',8); a.cyl((0,.75,0),(0,.5,0),.34,'brass',8)
    a.cyl((0,.5,0),(0,-1.7,0),.13,'dark',8)
    for s in (-1,1): a.box((s*.25,-.65,0),(.09,2.0,.2),'cream')
    a.box((0,-1.75,0),(.66,.24,.24),'brass',ch=.05)
    a.group('Glow'); a.cyl((0,.35,0),(0,-1.55,0),.17,'aqua',8); a.cyl((0,-1.86,0),(0,-2.05,0),.13,'aqua',6)
    return a

def blaster():
    """2.6 long, barrel along -Y, centre at the origin."""
    a = Asset('Blaster', 17); a.floor = False
    a.box((0,.15,.12),(.5,1.7,.52),'cream',ch=.1); a.box((0,.55,-.42),(.32,.44,.8),'wood',rot=(rad(-16),0,0),ch=.06)
    a.cyl((0,-.65,.14),(0,-1.15,.14),.2,'dark',8); a.cyl((0,-1.15,.14),(0,-1.36,.14),.28,'brass',8,.2)
    a.box((0,.2,.42),(.26,1.2,.16),'teal',ch=.04); a.box((0,1.0,.1),(.36,.4,.36),'brass',ch=.08)
    a.leaf((0,.9,.45),(0,.5,1),.5,.3,'lime',.3)
    a.group('Glow'); a.cyl((-.3,-.1,.1),(.3,-.1,.1),.18,'orange',8); a.cyl((0,-1.36,.14),(0,-1.38,.14),.15,'orange',8)
    return a

def breaker():
    """2.6 x 1.6, 4 high body. The game puts the lamp (2 x 1 x 1) on top."""
    a = Asset('Breaker', 18)
    a.box((0,0,.3),(2.9,1.9,.6),'brass',ch=.12); a.box((0,0,2.2),(2.4,1.4,3.4),'dark',ch=.2,taper=(.9,.9)); a.box((0,-.7,2.4),(1.5,.2,2.0),'cream',ch=.08)
    a.box((0,-.86,2.4),(.36,.2,1.3),'black'); a.cyl((0,-.85,2.4),(0,-1.45,2.75),.1,'steel',6); a.ball((0,-1.5,2.78),.24,'red',8,4)
    a.box((0,0,4.0),(2.3,1.3,.24),'brass',ch=.06); a.tube([(1.2,.1,.5),(1.45,-.2,1.7),(1.15,-.1,3.0)],[.12,.1,.03],'moss',5); a.leaf((1.35,-.2,1.9),(.7,-.5,.5),.8,.45,'lime',.4)
    return a

def pillar():
    """3 x 3 x 3 pedestal under the coloured top of the sequence puzzle."""
    a = Asset('Pillar', 19)
    a.lathe([(1.9,0),(1.9,.4),(1.5,.7),(1.2,1.2),(1.2,2.2),(1.6,2.7),(1.7,3.0),(0,3.0)],['dark','brass','cream','cream','cream','brass','dark'],12)
    for k in range(4): c, s = math.cos(rad(45+90*k)), math.sin(rad(45+90*k)); a.leaf((c*1.2,s*1.2,.7),(c,s,1.2),1.5,.8,'leaf' if k%2 else 'lime',.4)
    return a

ALL = [charger, liftpanel, medstation, kiosk, fuse, baton, blaster, breaker, pillar]
