"""Robots and bosses. Sizes follow EnemyConfig / BossConfig: the body block stays the hit box, models stand on the floor.
Groups: Body (textured), Eye + Glow (neon), and moving pieces (Blade, Drum, Rotor, Arm...) with their pivots in PIVOTS."""
import math
from mathutils import Matrix, Vector
from kit import Asset
R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
PIVOTS = {}
GREENS = ['leaf','lime','moss']

def blade(a, L, W, color='steel', teeth=6, thick=.12, side=1):
    """Toothed shear blade, pointing forward (-Y), teeth on the inner side (-side*X)."""
    a.push(R(rad(90),4,'X') @ Matrix.Diagonal((side,1,1,1)))
    pts = [(W*.55,0),(W*.6,L*.55),(W*.1,L)]
    for i in range(teeth, 0, -1):
        z = L*(.12+.8*i/teeth); pts += [(-W*.12 - W*.02*i, z), (-W*.5, z - L*.06)]
    pts += [(-W*.1, 0)]
    a.prism(pts, -thick/2, thick/2, color, .06)
    a.pop()

def trimmer():
    a = Asset('Trimmer', 3)
    for s in (-1,1):
        a.cyl((s*.82,0,.78),(s*1.28,0,.78),.78,'black',12); a.cyl((s*1.28,0,.78),(s*1.36,0,.78),.44,'brass',8)
        a.box((s*1.05,0,1.62),(.62,1.5,.22),'cream',taper=(1,.7))
    a.lathe([(0,.55),(.62,.6),(.98,1.15),(1.02,1.75),(.86,2.4),(.5,2.86),(0,3.0)],['dark','dark','leaf','leaf','lime','lime'],12)
    a.torus((0,0,1.5),1.02,.09,'brass',16,4)
    a.box((0,-.72,2.02),(1.35,.7,.62),'dark',ch=.12)
    a.box((0,-.93,2.42),(1.5,.55,.16),'cream',rot=(rad(-14),0,0))
    a.group('Eye'); a.box((0,-1.09,2.02),(.98,.06,.24),'red')
    a.group('Body')
    a.cyl((0,0,2.9),(0,.06,3.22),.06,'moss',5)
    for d in ((.9,.1,.75),(-.9,.1,.6),(.1,.8,.9)): a.leaf((0,.05,3.12),d,.72,.4,'lime',.4)
    for s, g in ((-1,'BladeL'),(1,'BladeR')):
        a.group('Body'); a.cyl((s*.5,-.6,1.2),(s*.5,-1.15,1.2),.17,'brass',8)
        a.group(g); PIVOTS['Trimmer.'+g] = (s*.5,-1.1,1.2)
        a.push(T((s*.5,-1.05,1.2+.05*s))); a.cyl((0,0,-.12),(0,0,.12),.24,'dark',8); blade(a,1.75,.62,'white',5,.1,s); a.pop()
    return a

def sprayer():
    a = Asset('Sprayer', 4)
    for k in range(3):
        an = rad(90+120*k); x, y = math.cos(an), math.sin(an)
        a.tube([(x*.35,y*.35,1.35),(x*.98,y*.98,1.0),(x*1.12,y*1.12,.12)],[.17,.15,.1],'dark',6)
        a.cyl((x*1.12,y*1.12,0),(x*1.12,y*1.12,.14),.27,'brass',8); a.ball((x*.98,y*.98,1.0),.2,'brass',6,4)
    a.lathe([(0,1.05),(.55,1.1),(.86,1.42),(.86,1.62),(.8,1.66),(.8,2.72),(.86,2.76),(.86,2.96),(.45,3.2),(0,3.2)],
            ['dark','dark','brass','brass','aqua','brass','brass','cream','cream'],12)
    for k in range(4):
        an = rad(45+90*k); a.box((math.cos(an)*.82,math.sin(an)*.82,2.2),(.16,.16,1.1),'cream',rot=(0,0,an))
    a.cyl((0,0,3.15),(0,0,3.42),.3,'dark',8)
    a.lathe([(0,3.36),(.62,3.4),(.78,3.72),(.62,4.1),(.24,4.28),(0,4.28)],['cream','cream','cream','teal','teal'],12)
    a.box((0,-.6,3.76),(.98,.42,.42),'dark',ch=.08)
    a.group('Eye'); a.box((0,-.83,3.76),(.68,.05,.2),'red'); a.group('Body')
    a.cyl((0,0,4.25),(0,0,4.5),.13,'brass',6)
    for k in range(6):
        an = rad(60*k); a.leaf((math.cos(an)*.12,math.sin(an)*.12,4.42),(math.cos(an),math.sin(an),.55),.78,.46,'yellow' if k%2 else 'orange',.35)
    a.ball((0,0,4.55),.2,'clay',6,4)
    a.group('Cannon'); PIVOTS['Sprayer.Cannon'] = (.98,0,2.5)
    a.ball((1.0,0,2.5),.3,'brass',8,4); a.cyl((1.05,.35,2.5),(1.05,-.75,2.5),.24,'teal',10); a.cyl((1.05,-.75,2.5),(1.05,-1.35,2.5),.13,'dark',8)
    a.cyl((1.05,-1.35,2.5),(1.05,-1.62,2.5),.16,'brass',8,.27)
    a.group('Body'); a.tube([(1.05,.35,2.5),(.95,.85,2.2),(.4,.95,1.7),(.1,.75,1.5)],.09,'leaf',5)
    a.group('Glow'); a.cyl((1.05,-1.63,2.5),(1.05,-1.66,2.5),.2,'aqua',8)
    return a

def mower():
    a = Asset('Mower', 5)
    for s in (-1,1):
        for y, r in ((-1.0,.82),(1.25,1.0)):
            a.cyl((s*1.45,y,r),(s*2.1,y,r),r,'black',12); a.cyl((s*2.1,y,r),(s*2.2,y,r),r*.52,'brass',8)
        a.box((s*1.74,.15,2.02),(.86,3.5,.2),'cream',ch=.07)
    a.box((0,.25,1.35),(2.7,3.8,.95),'dark',ch=.12)
    a.box((0,.35,2.2),(3.0,3.3,.95),'clay',ch=.2)
    a.box((0,-1.0,2.55),(2.5,1.1,.95),'orange',ch=.18,taper=(.86,.7))
    a.box((0,-1.5,2.5),(2.0,.3,.5),'black',ch=.08,rot=(rad(-8),0,0))
    a.group('Eye'); a.box((0,-1.67,2.5),(1.6,.05,.2),'red',rot=(rad(-8),0,0)); a.group('Body')
    a.box((0,.75,2.95),(2.4,2.0,.62),'wood',ch=.08); a.box((0,.75,3.24),(2.1,1.7,.1),'soil',hide='b')
    for x, y, r in ((-.6,.4,.5),(.55,1.1,.58),(.5,.3,.42),(-.5,1.2,.46)): a.clump((x,y,3.4),r,GREENS,.2,0,.9)
    for x, y, c in ((-.15,.75,'pink'),(.85,.65,'yellow'),(-.8,.85,'pink')):
        a.cyl((x,y,3.3),(x,y,3.95),.04,'moss',4,caps=(0,0)); a.clump((x,y,4.02),.2,c,.1,0,.7)
    for s in (-1,1): a.tube([(s*1.0,1.9,2.4),(s*1.0,2.25,2.6),(s*1.0,2.3,3.35)],[.14,.14,.18],'brass',7)
    for s in (-1,1): a.box((s*1.42,-2.1,1.0),(.2,1.5,.44),'cream',ch=.06)
    a.box((0,-1.95,1.62),(3.0,1.1,.16),'cream',rot=(rad(16),0,0),ch=.05)
    a.group('Drum'); PIVOTS['Mower.Drum'] = (0,-2.35,.78)
    a.cyl((-1.3,-2.35,.78),(1.3,-2.35,.78),.3,'dark',8)
    for k in range(5):
        an = 2*math.pi*k/5
        P = lambda x, r, t: (x,-2.35+r*math.cos(an+t),.78+r*math.sin(an+t))
        f = [[P(-1.25,.28,0),P(1.25,.28,.5),P(1.25,.72,.62),P(-1.25,.72,.12)]]
        a.faces(f+[f[0][::-1]],'white',None,.05)
    return a

def shears(a, s, L, W):
    """Boss secateurs at the origin, pointing forward."""
    for k in (-1,1):
        a.push(R(rad(9*k),4,'Z') @ T((k*W*.28,0,k*.12))); blade(a, L, W, 'white' if k==s else 'steel', 5, .42, k); a.pop()
    a.cyl((0,0,-.55),(0,0,.55),W*.46,'brass',10); a.cyl((0,0,.55),(0,0,.7),W*.22,'dark',8)

def pruner():
    a = Asset('Pruner', 6)
    for s in (-1,1): # legs
        a.box((s*2.7,-.4,.55),(3.0,4.4,1.1),'dark',ch=.25); a.box((s*2.7,-2.2,.6),(2.4,1.2,.9),'brass',ch=.2)
        a.box((s*2.7,.1,2.4),(1.7,1.9,2.9),'cream',ch=.25,taper=(1.15,1.1)); a.ball((s*2.6,.1,4.2),(1.25,1.35,1.25),'brass',10,5)
    a.box((0,.2,4.9),(5.2,3.8,2.0),'dark',ch=.4)
    a.box((0,.2,8.2),(8.2,6.0,5.2),'leaf',ch=.9,taper=(1.06,.9),shift=(0,-.5))         # chest
    a.box((0,-2.9,7.2),(5.2,1.1,3.6),'cream',ch=.4,taper=(1.15,1))
    a.box((0,.1,5.95),(7.4,5.5,.5),'brass',ch=.15)
    for s in (-1,1):
        a.box((s*3.0,-3.05,8.9),(1.5,.6,1.3),'moss',ch=.2)
        a.box((s*4.6,-.2,11.0),(3.2,4.4,1.3),'moss',ch=.4,rot=(0,rad(14*s),0))               # shoulder armour
        a.box((s*4.6,-.2,11.75),(2.5,3.6,.35),'soil',rot=(0,rad(14*s),0),hide='b')
        for x, y, r in ((4.0,-1.2,1.05),(5.2,-.4,1.1),(4.3,.9,1.15)): a.clump((s*x,y,12.2-.18*(x-4)),r,GREENS,.18,0,.85)
        a.clump((s*5.3,-1.6,12.3),.42,'pink',.1,0,.8); a.clump((s*4.0,.0,12.9),.42,'yellow',.1,0,.8)
    # reactor
    a.torus((0,-3.45,7.4),1.15,.24,'brass',14,5,rot=(rad(90),0,0))
    a.group('Glow'); a.cyl((0,-3.4,7.4),(0,-3.55,7.4),.98,'aqua',12); a.group('Body')
    for k in range(3): a.box((0,-3.62,7.4),(.16,.12,2.0),'dark',rot=(0,rad(60*k),0))
    # head
    a.cyl((0,-1.8,10.6),(0,-3.0,11.3),.95,'dark',8)
    a.box((0,-3.6,11.7),(3.6,2.9,2.2),'cream',ch=.45,taper=(.82,.8),shift=(0,.2)); a.box((0,-3.2,12.95),(3.0,2.4,.5),'leaf',ch=.15,taper=(.7,.7))
    a.box((0,-4.95,11.6),(3.0,.5,.95),'black',ch=.16)
    a.group('Eye'); a.box((0,-5.22,11.6),(2.3,.08,.42),'red'); a.group('Body')
    a.box((0,-4.6,10.65),(2.4,1.2,.5),'brass',ch=.12)
    for s in (-1,1): a.tube([(s*1.3,-2.9,12.9),(s*2.0,-2.6,14.0),(s*1.7,-2.9,15.0)],[.22,.16,.04],'brass',6)
    for d in ((.5,.4,1),(-.6,.3,1),(0,1,.8)): a.leaf((0,-2.8,13.1),d,1.7,.9,'lime',.4)
    # back planter with a small tree
    a.box((0,3.2,8.6),(5.4,1.7,3.4),'wood',ch=.25); a.tube([(0,3.0,10.2),(.4,2.9,12.6),(-.1,2.6,14.4)],[.5,.38,.25],'bark',6)
    for x, y, z, r in ((0,2.4,14.9,2.0),(1.5,2.9,13.6,1.4),(-1.5,2.6,13.7,1.4),(-1.9,3.4,10.8,1.0),(1.9,3.4,10.8,1.1)): a.clump((x,y,z),r,GREENS,.17,1 if r>1.9 else 0,.8)
    for s, g in ((-1,'ArmL'),(1,'ArmR')):
        a.group(g); PIVOTS['Pruner.'+g] = (s*5.0,-.2,9.6)
        a.ball((s*5.1,-.2,9.6),1.45,'brass',10,5)
        a.tube([(s*5.5,-.2,9.2),(s*6.5,-.3,6.9)],[.95,.8],'dark',8); a.ball((s*6.5,-.3,6.6),1.05,'brass',8,4)
        a.box((s*6.5,-2.1,6.1),(2.0,3.8,2.0),'leaf',ch=.35,rot=(rad(8),0,0)); a.box((s*6.5,-2.1,7.1),(1.5,3.0,.35),'cream',rot=(rad(8),0,0),ch=.1)
        a.push(T((s*6.5,-4.3,5.75)) @ R(rad(10),4,'X') @ R(rad(-18*s),4,'Y')); shears(a, s, 6.2, 2.1); a.pop()
    return a

def sprinkler():
    a = Asset('Sprinkler', 7)
    for k in range(4):
        an = rad(45+90*k); x, y = math.cos(an), math.sin(an)
        a.tube([(x*2.2,y*2.2,5.6),(x*5.0,y*5.0,7.0)],[.75,.6],'dark',8); a.ball((x*5.0,y*5.0,7.0),1.0,'brass',8,4)
        a.tube([(x*5.0,y*5.0,7.0),(x*6.1,y*6.1,.9)],[.62,.42],'cream',8); a.lathe([(0,0),(1.25,0),(1.1,.5),(.5,1.1),(0,1.1)],['black','dark','brass','brass'],10,(x*6.1,y*6.1,0))
        a.push(T((x*4.6,y*4.6,7.9)) @ R(an,4,'Z') @ R(rad(20),4,'Y')); a.box((0,0,0),(2.6,1.9,.4),'teal',ch=.12); a.pop()
    a.lathe([(0,3.6),(1.6,3.8),(3.2,5.2),(3.6,5.6),(3.6,6.3),(3.3,6.4),(3.7,9.2),(3.3,12.0),(3.6,12.1),(3.6,12.7),(2.4,13.4),(0,13.4)],
            ['black','dark','dark','brass','brass','aqua','aqua','brass','brass','cream','cream'],16)
    for k in range(8):
        an = rad(22.5+45*k); c, s = math.cos(an), math.sin(an)
        a.tube([(c*3.35,s*3.35,6.3),(c*3.78,s*3.78,9.2),(c*3.35,s*3.35,12.1)],.24,'cream',5,caps=(0,0))
    a.torus((0,0,9.2),3.75,.22,'brass',20,5)
    for x, y, z, r in ((2.6,2.2,12.9,1.0),(-2.7,2.0,12.9,1.1),(0,3.2,12.9,1.0),(-1.6,2.9,13.4,.8),(1.6,2.9,13.3,.8)): a.clump((x,y,z),r,GREENS,.18,0,.8)
    # head
    a.cyl((0,0,13.2),(0,0,14.0),1.2,'dark',10)
    a.lathe([(0,13.7),(2.0,13.8),(2.5,14.7),(2.3,15.6),(1.4,16.4),(0,16.5)],['cream','cream','cream','teal','teal'],14)
    a.box((0,-1.95,14.85),(3.4,1.4,1.25),'black',ch=.3); a.box((0,-2.2,15.65),(3.7,1.2,.3),'brass',ch=.1,rot=(rad(-10),0,0))
    a.group('Eye'); a.box((0,-2.68,14.85),(2.5,.08,.5),'red'); a.group('Body')
    a.group('Glow')
    for k in range(4):
        an = rad(90*k); a.push(T((math.cos(an)*3.62,math.sin(an)*3.62,9.2)) @ R(an,4,'Z')); a.box((0,0,0),(.12,1.0,2.6),'aqua',rot=(0,0,0)); a.pop()
    a.group('Rotor'); PIVOTS['Sprinkler.Rotor'] = (0,0,17.0)
    a.cyl((0,0,16.4),(0,0,17.3),.7,'brass',10)
    for k in range(6):
        an = rad(60*k); c, s = math.cos(an), math.sin(an)
        a.leaf((c*.5,s*.5,17.1),(c,s,.42),3.6,2.0,'solar2' if k%2 else 'solar',.28)
        an += rad(30); c, s = math.cos(an), math.sin(an)
        a.tube([(c*.5,s*.5,16.8),(c*3.1,s*3.1,16.9),(c*3.7,s*3.7,16.4)],[.2,.2,.32],'brass',6)
    a.ball((0,0,17.5),.75,'yellow',8,4)
    for s, g in ((-1,'ArmL'),(1,'ArmR')):
        a.group(g); PIVOTS['Sprinkler.'+g] = (s*3.9,0,11.2)
        a.ball((s*4.1,0,11.2),1.1,'brass',8,4); a.tube([(s*4.6,0,11),(s*6.3,-.6,9.8),(s*6.5,-2.4,9.0)],[.6,.55,.6],'moss',8)
        a.cyl((s*6.5,-2.2,9.05),(s*6.5,-4.6,8.6),.85,'teal',10); a.cyl((s*6.5,-4.6,8.6),(s*6.5,-5.9,8.35),.5,'dark',8); a.cyl((s*6.5,-5.9,8.35),(s*6.5,-6.7,8.2),.55,'brass',10,.95)
    return a

def overgrowth():
    a = Asset('Overgrowth', 8); r = a.r
    # root legs
    for k in range(7):
        an = rad(20+360*k/7); c, s = math.cos(an), math.sin(an)
        a.tube([(c*2.6,s*2.4,6.4),(c*5.6,s*5.0,5.0),(c*6.6,s*6.0,2.0),(c*8.6,s*7.6,.35),(c*10.0,s*8.6,.15)],[1.7,1.45,1.15,.75,.12],'bark' if k%2 else 'darkwood',7,squash=1,twist=.25)
    a.box((0,.4,7.4),(8.5,7.0,4.0),'black',ch=1.0)
    a.box((0,.4,12.2),(13.5,9.6,7.4),'plum',ch=1.7,taper=(1.05,.88),shift=(0,-.9))
    # broken cream armour
    a.box((-3.4,-4.75,13.6),(5.2,1.0,4.6),'cream',ch=.4,rot=(rad(-6),rad(7),0)); a.box((4.0,-4.8,12.2),(4.0,.9,3.4),'cream',ch=.4,rot=(rad(-6),rad(-12),0))
    a.box((3.4,-4.75,15.1),(3.8,.9,1.8),'shell',ch=.3,rot=(rad(-6),rad(9),0))
    for s in (-1,1): a.box((s*6.4,-.2,16.2),(5.4,7.4,1.6),'violet',ch=.5,rot=(0,rad(17*s),0))
    # heart
    a.torus((.3,-5.0,10.3),1.9,.4,'brass',14,5,rot=(rad(90),0,0))
    a.group('Glow'); a.cyl((.3,-4.8,10.3),(.3,-5.1,10.3),1.6,'pink',12)
    a.group('Body')
    for k in range(8):
        an = rad(45*k); c, q = math.cos(an), math.sin(an)
        a.tube([(.3+c*2.5,-4.9,10.3+q*2.5),(.3+c*1.2,-5.45,10.3+q*1.2)],[.34,.05],'moss' if k%2 else 'bark',5)
    # head
    a.tube([(0,-2.6,15.4),(0,-4.8,16.6)],[2.0,1.7],'black',8)
    a.box((0,-6.0,17.4),(5.6,4.2,3.6),'violet',ch=.8,taper=(.8,.8),shift=(0,.4)); a.box((0,-6.4,15.6),(4.4,3.0,1.0),'dark',ch=.25)
    for k in range(5): a.box((-1.6+.8*k,-7.85,15.95),(.42,.3,.9),'cream',taper=(1.0,1.0),rot=(rad(180),0,0),ch=0)
    a.box((0,-7.85,17.5),(4.4,.6,1.6),'black',ch=.3)
    a.group('Eye'); a.cyl((-.9,-8.1,17.5),(-.9,-8.25,17.5),.62,'red',10); a.cyl((.75,-8.1,17.7),(.75,-8.25,17.7),.4,'red',8); a.cyl((1.6,-8.1,17.2),(1.6,-8.25,17.2),.26,'red',8)
    a.group('Body')
    for s in (-1,1): # antlers
        a.tube([(s*1.6,-5.0,18.9),(s*3.2,-4.2,20.6),(s*3.0,-4.6,22.6),(s*4.2,-4.8,24.2)],[.55,.42,.3,.06],'bark',6)
        a.tube([(s*3.1,-4.3,20.8),(s*4.9,-4.8,21.8),(s*5.6,-5.2,23.0)],[.34,.24,.05],'bark',5)
        a.clump((s*4.2,-4.7,24.1),.6,'pink',.15,0,.8); a.clump((s*5.6,-5.2,22.9),.5,'pink',.15,0,.8)
    # tree on the back
    a.tube([(0,3.4,14.8),(.8,4.4,18.6),(-.2,3.4,21.4)],[1.5,1.1,.7],'bark',7)
    for x, y, z, q, c in ((0,2.6,22.4,3.9,1),(3.6,3.6,20.6,2.7,0),(-3.7,3.2,20.8,2.8,0),(.6,6.2,20.4,2.6,0),(-5.6,2.0,17.8,1.9,0),(5.8,2.0,17.8,1.9,0)):
        a.clump((x,y,z),q,['pink','violet','pink'] if q>2 else GREENS,.16,c,.72)
    for x, y, z, q in ((-7.0,-2.2,17.6,1.5),(7.2,-2.0,17.4,1.5),(-5.4,-4.4,8.8,1.2),(5.4,-4.0,8.4,1.3),(-2.8,-5.2,16.2,.9)): a.clump((x,y,z),q,GREENS,.2,0,.85)
    for x, y, z in ((-6.0,-4.6,15.4),(6.6,-4.4,14.6),(-4.8,-5.3,11.0),(5.2,-5.2,10.0)): # big flowers
        for k in range(5):
            an = rad(72*k); a.leaf((x,y-.1,z),(math.cos(an),-.45,math.sin(an)),1.35,.95,'pink',.25,up=(0,-1,0))
        a.clump((x,y-.35,z),.4,'yellow',.1,0,1)
    for s, g in ((-1,'ArmL'),(1,'ArmR')):
        a.group(g); PIVOTS['Overgrowth.'+g] = (s*7.6,-.4,14.4)
        a.ball((s*7.6,-.4,14.4),2.1,'brass',10,5)
        a.tube([(s*8.0,-.4,13.6),(s*10.6,-1.0,11.4),(s*11.0,-2.6,8.0)],[1.5,1.35,1.5],'bark',8,twist=.3)
        a.box((s*11.0,-3.6,6.6),(3.4,3.8,3.6),'plum',ch=.6,rot=(rad(20),0,0)); a.box((s*11.0,-4.2,8.4),(2.8,2.8,.6),'cream',ch=.2,rot=(rad(20),0,0))
        for k in range(4):
            x = s*11.0+(-1.35+.9*k); a.tube([(x,-4.6,5.4),(x*1.0+(-.45+.3*k),-6.6,4.6),(x+(-.3+.2*k),-7.6,2.6)],[.5,.42,.05],'white' if k%2 else 'cream',5)
        a.tube([(s*8.2,-1.6,14.2),(s*9.6,-2.4,12.0),(s*11.6,-1.2,10.4),(s*11.8,-3.4,8.6)],[.32,.32,.3,.1],'moss',5)
        a.clump((s*10.4,-.9,12.2),1.2,GREENS,.2,0,.8)
    return a

ALL = [trimmer, sprayer, mower, pruner, sprinkler, overgrowth]
