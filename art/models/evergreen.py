"""Section 1 interior, Evergreen = solarpunk. Taken from Fluxy's references (2026-12-24) as ideas, not copied: timber and stone
instead of window walls, one giant tree, rock waterfalls, open rooms, a farm tower, bamboo, plant helix, ring lights.
Uses the second palette. Groups: Body = textured, Glow = warm light, Cyan / Pink / Water / Leafglow / Sky = see BuildModels."""
import math
from mathutils import Matrix
import kit
from kit import Asset
R, T = Matrix.Rotation, Matrix.Translation
rad, cos, sin, pi = math.radians, math.cos, math.sin, math.pi
G = ['leaf','lime','moss']; LUSH = ['leaf','moss','leaf','lime','deep']; ROCK = ['stone','stone2','stone3','stone']

# ---------------------------------------------------------------- helpers
def flat(a, poly, y, color='brass', bias=0):
    """Flat outline in X/Z that looks to the front (-Y), counter-clockwise."""
    a.faces([[(x,y,z) for x, z in poly]], color, None, bias)
def rect(x, z, w, h): return [(x-w/2,z-h/2),(x+w/2,z-h/2),(x+w/2,z+h/2),(x-w/2,z+h/2)]
def drop(a, p, an, s, color, bias=0):
    """One hanging heart-shaped leaf, 4 triangles, both sides."""
    d, q = (cos(an),sin(an)), (-sin(an),cos(an)); x, y, z = p
    t = (x,y,z); l = (x+q[0]*s*.46+d[0]*.3*s, y+q[1]*s*.46+d[1]*.3*s, z-.42*s); r = (x-q[0]*s*.46+d[0]*.3*s, y-q[1]*s*.46+d[1]*.3*s, z-.42*s); e = (x+d[0]*.36*s, y+d[1]*.36*s, z-1.15*s)
    a.faces([[t,l,e],[t,e,r]], color, None, [bias+.1,bias-.02]); a.faces([[t,e,l],[t,r,e]], color, None, bias-.1)
def garland(a, x, y, z, L, s=3.2, colors=None, front=None):
    """A hanging vine. front = angle it looks to when it hangs on a wall."""
    # a thin stem, then leaves that overlap: spacing shrinks together with the leaves, so none hangs in the air
    q = [(x-.14,y,z),(x+.14,y,z),(x+.05,y,z-L),(x-.05,y,z-L)]; a.faces([q,q[::-1]],'moss',None,-.1)
    zz, i = 0.0, 0
    while zz < L-s*.3:
        k = zz/L; size = s*(1-.38*k)*a.r.uniform(.92,1.12); an = a.r.uniform(0,2*pi) if front is None else front + a.r.uniform(-1.0,1.0)
        drop(a, (x+a.r.uniform(-.16,.16)*s, y+a.r.uniform(-.1,.1)*s, z-zz), an, size, a.r.choice(colors or G), a.r.uniform(-.05,.08)); zz += size*.86; i += 1
def ivy(a, r0, z0, z1, turns, n, s=3.2, start=0, colors=None):
    for i in range(n):
        k = i/(n-1); an = start+turns*2*pi*k; rr = r0(k) if callable(r0) else r0
        drop(a, (cos(an)*rr, sin(an)*rr, z0+(z1-z0)*k), an, s*a.r.uniform(.8,1.2), a.r.choice(colors or G), a.r.uniform(-.05,.08))
def rock(a, c, s, turn=None, color=None, ch=None):
    a.box(c, s, color or a.r.choice(ROCK), rot=(a.r.uniform(-.06,.06),a.r.uniform(-.06,.06),a.r.uniform(-.5,.5) if turn is None else turn), taper=(a.r.uniform(.78,.94),a.r.uniform(.78,.94)), ch=min(s)*.16 if ch is None else ch, hide='b')
def pebble(a, c, r, color=None): a.clump(c, r, color or ROCK, .16, 0, .7)
def monstera(a, p, n, L, W, tilt=.75, start=0, colors=G):
    for i in range(n):
        an = start+2*pi*i/n+a.r.uniform(-.2,.2); q = a.r.uniform(.8,1.15)
        a.leaf((p[0]+cos(an)*L*.08,p[1]+sin(an)*L*.08,p[2]), (cos(an),sin(an),tilt*a.r.uniform(.6,1.4)), L*q, W*q, colors[i%len(colors)], .4)
def beam(a, p, q, w, color, n=4): a.tube([p,q], w*.7071, color, n, caps=(0,0), smooth=False)
def ring(a, r0, r1, z0, z1, color, n=20):
    a.lathe([(r0,z0),(r1,z0),(r1,z1),(r0,z1),(r0,z0)], color, n, smooth=False)
def lantern(a, x, y, z, s=1):
    for u in (-1,1):
        for v in (-1,1): a.box((x+u*.95*s,y+v*.95*s,z+1.5*s),(.34*s,.34*s,2.4*s),'timber2',hide='tb')
    a.box((x,y,z+.18*s),(2.5*s,2.5*s,.36*s),'timber2',hide='b'); a.box((x,y,z+2.86*s),(2.7*s,2.7*s,.42*s),'timber2')
    g = a.g; a.group('Glow'); a.box((x,y,z+1.5*s),(1.4*s,1.4*s,2.2*s),'yellow',hide='tb'); a.group(g)
def icon(a, kind, x, z, y, s):
    """Round sign with a simple glowing symbol."""
    a.group('Body'); a.cyl((x,y+.9,z),(x,y,z),s,'dark',14); a.torus((x,y,z),s,s*.1,'timber2',14,4,rot=(pi/2,0,0),smooth=False)
    a.group('Glow'); y -= .12; k = s*.62
    P = lambda pts: flat(a, [(x+u*k,z+v*k) for u, v in pts], y)
    if kind == 'leaf': P([(-.08,-.95),(-.08,.95),(-.6,.35),(-.66,-.3)]); P([(.08,-.95),(.66,-.3),(.6,.35),(.08,.95)])
    elif kind == 'food':
        P([(-.62,-.9),(-.4,-.9),(-.4,.1),(-.62,.1)]); P([(-.85,.1),(-.17,.1),(-.17,.9),(-.35,.9),(-.35,.4),(-.67,.4),(-.67,.9),(-.85,.9)]); P([(.36,-.9),(.6,-.9),(.6,.0),(.36,.0)]); P([(.28,.0),(.68,.0),(.82,.45),(.62,.9),(.34,.9),(.14,.45)])
    elif kind == 'lab': P([(-.8,-.85),(.8,-.85),(.2,.15),(-.2,.15)]); P([(-.2,.25),(.2,.25),(.2,.75),(-.2,.75)]); P([(-.38,.8),(.38,.8),(.38,.98),(-.38,.98)])
    elif kind == 'bed': P([(-.95,-.55),(-.75,-.55),(-.75,.7),(-.95,.7)]); P([(-.68,-.3),(.95,-.3),(.95,.05),(-.68,.05)]); P([(-.62,.14),(-.1,.14),(-.1,.45),(-.62,.45)]); P([(.75,-.6),(.95,-.6),(.95,-.35),(.75,-.35)])
    elif kind == 'book': P([(-.95,-.6),(-.07,-.75),(-.07,.6),(-.95,.75)]); P([(.07,-.75),(.95,-.6),(.95,.75),(.07,.6)])
    elif kind == 'water': P([(0,-.9),(.55,-.6),(.62,-.1),(0,.95),(-.62,-.1),(-.55,-.6)])
    a.group('Body')

# ---------------------------------------------------------------- landmarks
def greattree():
    """168 high, crown 170 wide, round bench 60 wide."""
    a = Asset('GreatTree', 101); r = a.r
    a.lathe([(31,0),(31,4.2),(27,4.6),(27,7.6),(24.5,7.6),(24.5,6.4),(0,6.4)],['stone','timber3','stone3','stone','stone2','moss'],20,smooth=False)
    a.group('Glow'); a.lathe([(31.15,1.2),(31.15,2.0)],'yellow',20); a.group('Body')
    a.tube([(0,0,5),(.8,0,16),(-.6,.6,40),(1.2,-.4,68),(0,0,98)],[15,10.5,8.4,8.6,10.5],'bark',11,caps=(0,0),twist=.18)
    for k in range(8):
        an = rad(45*k+12); c, s = cos(an), sin(an); a.tube([(c*6,s*6,22),(c*11,s*11,11),(c*17,s*17,7.2),(c*23,s*23,5.8)],[4.2,3.8,2.6,.6],'bark2' if k%2 else 'bark',6,caps=(0,0))
    for k in range(7):
        an = rad(51.4*k+20); c, s = cos(an), sin(an); h = r.uniform(-8,10)
        a.tube([(c*3,s*3,80+h),(c*17,s*17,104+h),(c*42,s*42,122+h),(c*60,s*60,130+h)],[6.0,4.4,3.0,1.2],'bark',6,caps=(0,0))
    blobs = [(0,0,150,34,1)]+[(cos(rad(51.4*k+20))*50,sin(rad(51.4*k+20))*50,132+r.uniform(-6,8),r.uniform(25,30),1) for k in range(7)]
    blobs += [(cos(rad(51.4*k+46))*70,sin(rad(51.4*k+46))*70,124+r.uniform(-7,5),r.uniform(14,18),0) for k in range(7)]+[(cos(rad(72*k))*26,sin(rad(72*k))*26,112+r.uniform(-4,6),16,0) for k in range(5)]
    for x, y, z, q, sub in blobs: a.clump((x,y,z),q,LUSH,.13,sub,.62)
    for i in range(54): # leaves break up the outline of the crown
        x, y, z, q, _ = blobs[i%len(blobs)]; an, e = r.uniform(0,2*pi), r.uniform(-.35,.75); d = (cos(an)*cos(e),sin(an)*cos(e),sin(e))
        a.leaf((x+d[0]*q*.86,y+d[1]*q*.86,z+d[2]*q*.56),(d[0],d[1],d[2]*.6+.1),r.uniform(10,14),r.uniform(6,8),r.choice(G),.35)
    for i in range(9): an, q = rad(40*i+8), r.uniform(34,66); garland(a,cos(an)*q,sin(an)*q,118,r.uniform(20,40),5.4)
    for i in range(6): an, q = rad(60*i+30), r.uniform(28,52); garland(a,cos(an)*q,sin(an)*q,114,r.uniform(14,22),4.6,['violet','lilac','violet'])
    ivy(a,lambda k:11.5-3*k,12,78,1.6,22,5.0)
    for k in range(6): an = rad(60*k+30); monstera(a,(cos(an)*20,sin(an)*20,6.4),4,9,5.6,.9,an)
    for k in range(4): lantern(a,cos(rad(90*k+45))*28.8,sin(rad(90*k+45))*28.8,7.6 if False else 4.4,1.3)
    return a

def treehouse():
    """Round deck for the trunk of a great tree at 70 percent, floor 46 high, with a small hut and stairs."""
    a = Asset('TreeHouse', 102)
    ring(a,8,36,43.6,46,'timber',16); ring(a,35,37.4,42,47,'timber2',16)
    for k in range(8):
        an = rad(45*k+22.5); c, s = cos(an), sin(an); beam(a,(c*7.5,s*7.5,24),(c*31,s*31,43.6),2.2,'timber2'); a.box((c*36,s*36,49.4),(1.4,1.4,5.6),'timber2',rot=(0,0,an))
    ring(a,35.5,36.8,51.6,52.6,'timber3',16)
    a.group('Glow'); a.lathe([(33.6,43.4),(31.6,43.4)],'yellow',16,smooth=False); a.group('Body')
    for k in range(6): an = rad(60*k+10); a.clump((cos(an)*34,sin(an)*34,47.6),(3.6,3.0,2.4),G,.2,0); garland(a,cos(an)*37.6,sin(an)*37.6,46,a.r.uniform(10,20),3.6,None,an)
    a.push(T((0,-20,46))) # hut, looks to the front
    a.box((0,4,7),(20,13,14),'timber3',hide='tb'); a.box((0,-2.7,6.4),(12,.6,12),'timber2',hide='b'); a.box((0,-3.1,5.6),(8.4,.4,10.4),'dark',hide='b')
    a.group('Glow'); a.box((0,-3.4,9.8),(5.4,.2,.5),'yellow'); a.group('Body')
    for s in (-1,1): a.box((s*6.6,4,17.2),(15.4,17,1.0),'leaf' if s<0 else 'moss',rot=(0,rad(26*s),0)); a.box((s*7.2,3.4,18.0),(9,11,.5),'solar',rot=(0,rad(26*s),0))
    a.prism([(-10,14),(10,14),(0,19.4)],-2.4,10.4,'timber3'); lantern(a,-8.5,-6,0,1.1); a.pop(); return a

def falls():
    """Rock terraces 220 wide, 80 deep (y 0 to 80), 70 high, with three waterfalls into a pond in front (y -58 to 0)."""
    a = Asset('Falls', 103); r = a.r
    for z, h, y, d, w, n in ((0,20,16,30,216,8),(17,22,40,30,160,6),(36,30,64,30,104,4)):
        for i in range(n):
            x = ((i+.5)/n-.5)*w; hh = h*r.uniform(.86,1.14)
            rock(a,(x,y+r.uniform(-2,3),z+hh/2),(w/n*1.16,d*r.uniform(.95,1.2),hh),r.uniform(-.12,.12))
    a.box((0,56,9),(196,52,18),'stone2',hide='b'); a.box((0,66,28),(132,30,20),'stone2',hide='b') # solid from behind
    for x, y, z, q in ((-88,8,19,12),(-60,6,20,10),(62,7,20,11),(90,10,19,12),(-58,32,38,11),(-36,30,39,8),(58,32,38,11),(-36,56,64,10),(34,56,65,10),(0,70,66,13)): a.clump((x,y,z),(q,q*.7,q*.34),G,.18,0)
    a.group('Water')
    def sheet(x, w, y, z0, z1, bulge=2.5):
        p = [(y+2.5,z1+.5),(y-bulge*.6,z1-.6),(y-bulge,(z0+z1)/2),(y-bulge*1.25,z0)]
        a.faces([[(x-w/2,b[0],b[1]),(x+w/2,b[0],b[1]),(x+w/2,t[0],t[1]),(x-w/2,t[0],t[1])] for t, b in zip(p,p[1:])],'water')
    sheet(0,24,46,41,67); sheet(0,30,22,20,42); sheet(0,36,-2.5,1,21,3); sheet(-52,15,23,20,39); sheet(-74,17,-2,1,20); sheet(70,17,-2,1,20)
    for y, w, z in ((36,34,41.6),(14,42,21.2)): a.faces([[(-w/2,y-11,z),(w/2,y-11,z),(w/2,y+12,z),(-w/2,y+12,z)]],'water')
    n = 20; P = [(96*cos(pi+pi*i/n),58*sin(pi+pi*i/n)) for i in range(n+1)]
    a.faces([[(x,y,1.1) for x, y in P]],'water'); a.group('Body')
    for i in range(17):
        an = pi+pi*(i+.5)/17; rock(a,(99*cos(an),61*sin(an),1.5),(r.uniform(11,17),r.uniform(6,9),r.uniform(3.4,5.4)),an+pi/2+r.uniform(-.2,.2),ch=0)
    for x, y, q in ((-60,-20,5),(-48,-30,3.6),(30,-34,5.4),(44,-22,4),(-18,-42,4.4),(64,-14,3.4)): # lily pads
        a.faces([[(x+q*cos(rad(40*k+20)),y+q*sin(rad(40*k+20)),1.5) for k in range(9)]],'lime' if q>4 else 'leaf',None,.05)
    for x, y in ((-60,-20),(30,-34)):
        for k in range(6): a.leaf((x,y,1.6),(cos(rad(60*k)),sin(rad(60*k)),1.0),3.4,1.9,'pink',.3)
        a.clump((x,y,2.6),.7,'yellow',.1,0,1)
    for x, y, z, L in ((-104,-8,3,15),(104,-6,3,16),(-84,12,20,12),(86,14,20,13),(-30,24,40,12),(34,24,40,12),(-44,48,64,11),(46,48,64,12),(-98,-34,2,12),(94,-38,2,12)): monstera(a,(x,y,z),6,L,L*.56,.85)
    for x, y, z, L in ((-40,1,20,12),(36,2,20,13),(-22,23,41,12),(24,22,41,14),(-30,47,66,16),(30,47,66,14)): garland(a,x,y,z,L,4.2,None,-pi/2)
    for x, y, z in ((-66,2,18),(72,34,38)):
        for d, h in ((-1.6,6),(0,9),(1.9,5)): a.group('Cyan'); a.cyl((x+d,y,z),(x+d*1.9,y-1,z+h),1.2,'aqua',5,.0)
    a.group('Body'); return a

def farmtower():
    """Vertical farm, 48 wide, 116 high: grow lights, water pipes, solar crown."""
    a = Asset('FarmTower', 104); r = a.r
    a.lathe([(25,0),(25,2.4),(21,3.4),(19,17),(22,18.4),(22,20),(0,20)],['timber2','stone','stone3','stone','brass','stone2'],12,smooth=False)
    for k in range(4):
        an = rad(90*k-90); a.push(R(an+pi/2,4,'Z')); a.box((0,-20.4,10),(12,1.6,9.4),'dark',ch=.4,rot=(rad(-8),0,0)); a.group('Cyan'); a.box((0,-21.4,10),(9.4,.2,6.8),'aqua',rot=(rad(-8),0,0)); a.group('Body'); a.pop()
    a.cyl((0,0,20),(0,0,112),6,'stone3',8,caps=(0,0))
    for i in range(4):
        z = 34+20*i
        a.lathe([(6,z-1.6),(22,z-1.6),(23.6,z-.6),(23.6,z+2.4),(22,z+2.4),(22,z+1.2),(6,z+1.2)],['dark','brass','timber','timber3','dark','bark2'],14,smooth=False)
        for k in range(9): an = rad(40*k+13*i); a.clump((cos(an)*17.5,sin(an)*17.5,z+4.0),(6.4,5.6,4.0),['lime','leaf','lime'],.2,0)
        for k in range(5): an = rad(72*k+29*i); a.clump((cos(an)*22.6,sin(an)*22.6,z+4.4),1.3,['red','orange','red'][i%3],.08,0,1)
        for k in range(4): an = rad(90*k+22*i); garland(a,cos(an)*23.8,sin(an)*23.8,z+2,r.uniform(6,11),3.2,None,an)
        a.group('Pink'); a.lathe([(20.4,z+16.6),(9,z+16.6)],'pink',14,smooth=False); a.group('Body')
    for k in range(6): an = rad(60*k+30); beam(a,(cos(an)*22.6,sin(an)*22.6,19),(cos(an)*22.6,sin(an)*22.6,112),1.5,'dark')
    ring(a,6,23.6,111,114,'timber2',14)
    for k in range(8): an = rad(45*k); a.leaf((cos(an)*4,sin(an)*4,114),(cos(an),sin(an),.5),24,11,'solar2' if k%2 else 'solar',.2)
    a.group('Water')
    for s in (-1,1): a.tube([(s*8,-24,3),(s*17,-26,9),(s*28,-10,14),(s*28,-10,74),(s*24,-6,84),(s*12,-3,88)],1.7,'water',6,caps=(0,0))
    a.group('Body')
    for s in (-1,1):
        for z in (22,48,72): a.cyl((s*28,-10,z-1.4),(s*28,-10,z+1.4),2.4,'brass',6)
    for k in range(6): an = rad(60*k+10); monstera(a,(cos(an)*27,sin(an)*27,0),3,8,4.6,1.1,an)
    return a

# ---------------------------------------------------------------- columns
def bench(a, r=12.5, leaves=8):
    a.lathe([(r,0),(r,3.0),(r-1.9,3.4),(r-1.9,5.2),(r-3.2,5.2),(r-3.2,4.4),(3,4.4)],['stone','timber3','stone3','stone','stone2','moss'],12,smooth=False)
    a.group('Glow'); a.lathe([(r+.12,.9),(r+.12,1.6)],'yellow',12); a.group('Body')
def halo(a, z, r0, r1, n=16, strands=8, L=(9,17)):
    ring(a,r0,r1,z,z+3,'timber2',n); a.group('Glow'); a.lathe([(r1+.12,z+.9),(r1+.12,z+2.1)],'yellow',n); a.lathe([(r1-.8,z-.1),(r0+.8,z-.1)],'yellow',n,smooth=False); a.group('Body')
    for k in range(strands): an = 2*pi*k/strands+.2; garland(a,cos(an)*(r1+.5),sin(an)*(r1+.5),z+3,a.r.uniform(*L),3.3,None,an)
def grove(name='Grove', arms=(90,162,234,306,18)):
    """188 high timber column: round bench with big leaves, ring light, arms under the ceiling."""
    a = Asset(name, 105); bench(a); a.reach = 12
    a.tube([(0,0,4),(0,0,14),(0,0,70),(0,0,126)],[6.2,4.4,3.7,4.6],'timber2',8,caps=(0,0),smooth=False)
    for k in range(4): an = rad(90*k+45); beam(a,(cos(an)*5.6,sin(an)*5.6,4),(cos(an)*4.6,sin(an)*4.6,124),1.5,'timber')
    for deg in arms:
        c, s = cos(rad(deg)), sin(rad(deg)); a.tube([(c*2,s*2,112),(c*9,s*9,142),(c*28,s*28,168),(c*56,s*56,186.4)],[3.6,3.1,2.7,2.2],'timber',4,caps=(0,0),smooth=False)
        garland(a,c*20,s*20,158,a.r.uniform(14,24),4.0)
    halo(a,64,5,14)
    monstera(a,(0,0,4.4),9,11,7,.95,0,['leaf','moss','lime']); monstera(a,(0,0,9),5,9,5.6,1.6,.5,['lime','leaf'])
    ivy(a,lambda k:5.6-1.2*k,12,108,2.4,24,4.0); return a
def grove_edge(): return grove('GroveEdge',(90,150,30))
def helix():
    """Plant helix, 188 high: two living strands with rungs, flowers and glowing buds."""
    a = Asset('Helix', 106); bench(a,12.5); n, turns, H, Rr = 22, 2.4, 184, 8.4; a.reach = 10
    P = lambda k, o: (cos(turns*2*pi*k+o)*Rr, sin(turns*2*pi*k+o)*Rr, 4+H*k)
    for o in (0,pi): a.tube([P(i/n,o) for i in range(n+1)],1.9,'bark' if o else 'bark2',5,caps=(0,0))
    for i in range(1,22): k = i/22; beam(a,P(k,0),P(k,pi),1.1,'timber3',3)
    for i in range(26): k = (i+.5)/26; o = pi*(i%2); p = P(k,o); an = turns*2*pi*k+o; a.clump((p[0],p[1],p[2]+1.6),(3.4,3.4,2.4),G,.2,0) if i%2 else garland(a,p[0]+cos(an)*2,p[1]+sin(an)*2,p[2],a.r.uniform(7,13),3.4,None,an)
    for i in range(12):
        k = (i+.7)/12.6; o = pi*((i//2)%2); p = P(k,o); an = turns*2*pi*k+o
        for j in range(4): a.leaf((p[0]+cos(an)*1.8,p[1]+sin(an)*1.8,p[2]+2.2),(cos(an+rad(90*j))*.8+cos(an)*.7,sin(an+rad(90*j))*.8+sin(an)*.7,.55),3.6,2.4,'pink' if i%3 else 'violet',.3,two=False)
    a.group('Cyan')
    for i in range(8): k = (i+.35)/8; p = P(k,pi*(i%2)); a.ball((p[0]*1.24,p[1]*1.24,p[2]),1.1,'aqua',5,3)
    a.group('Body'); monstera(a,(0,0,4.4),7,9,5.4,.9); return a
def bamboo():
    a = Asset('Bamboo', 107); r = a.r; a.lathe([(13,0),(13,3),(11.4,3.4),(3,3.4)],['stone','stone3','moss'],12,smooth=False)
    for i in range(7):
        an, q = rad(51.4*i), 3.0+3.6*(i%2); x, y = cos(an)*q, sin(an)*q; lx, ly = cos(an+.8)*r.uniform(4,16), sin(an+.8)*r.uniform(4,16); H = 187-r.uniform(0,3); rr = r.uniform(1.9,2.6); c = 'bamboo2' if i%3 == 1 else 'bamboo'
        Q = lambda k: (x+lx*k*k,y+ly*k*k,3+H*k-3*k)
        a.tube([Q(0),Q(.35),Q(.7),Q(1)],[rr,rr*.95,rr*.88,rr*.8],c,6,caps=(0,0))
        for j in range(1,7): p, t = Q(j/7-.004), Q(j/7+.004); a.tube([p,t],rr*1.22,'timber' if c == 'bamboo' else 'moss',6,caps=(0,0))
        for j in range(2): k = r.uniform(.3,.9); p = Q(k); b = r.uniform(0,6.28); a.leaf(p,(cos(b),sin(b),.2),13,3.0,'lime',.4); a.leaf(p,(cos(b+.6),sin(b+.6),-.1),11,2.8,'leaf',.4)
    monstera(a,(0,0,3.4),8,9,3.2,1.2); return a

# ---------------------------------------------------------------- building pieces
def arch():
    """Curved timber rib: foot at the origin on the wall, bends to the front (-Y) under the ceiling at 187."""
    a = Asset('Arch', 108); a.reach = 10; rock(a,(0,-3,5),(13,13,10),0,'stone',1.2)
    a.tube([(0,-3,8),(0,-3,84),(0,-9,124),(0,-28,156),(0,-60,176),(0,-104,184.5)],[5.4,5.0,4.8,4.6,4.4,4.0],'timber2',4,caps=(0,0),smooth=False)
    a.group('Glow'); a.box((0,-7.6,46),(1.0,.4,60),'yellow',hide='tb'); a.group('Body')
    for y, z, L in ((-16,136,26),(-40,162,20),(-72,176,24)):
        for x in (-3.4,3.2): garland(a,x,y,z,L*a.r.uniform(.6,1.1),4.6)
    a.clump((0,-34,162),(7,9,4),G,.2,0); a.clump((0,-76,181),(7,9,4),G,.2,0); return a
def deckbay():
    """48 of a balcony: rail posts, planter, vines. Origin = edge of the deck, front = -Y. Beams and rails are long parts."""
    a = Asset('DeckBay', 109); a.floor = False
    for x in (-24,-8,8): a.box((x,.6,2.7),(1.5,1.5,5.4),'timber2',hide='b')
    a.box((0,3.6,1.5),(30,4.4,3.0),'timber3',hide='b')
    for x, q in ((-12,3.4),(-5,2.8),(3,3.6),(11,3.0)): a.clump((x,3.2,4.0),(q*1.2,q*.8,q*.8),G,.2,0)
    monstera(a,(-1,3,3),5,7.5,4.4,1.0)
    for x, L in ((-15,17),(-9.5,9),(1,13),(8,22),(14.5,11)): garland(a,x,-1.0,4.4,L,3.6,None,-pi/2)
    return a
def ypost():
    """Tree-like post under a balcony, 48 high."""
    a = Asset('YPost', 110); rock(a,(0,0,2.4),(7,7,4.8),0,'stone',.8); a.tube([(0,0,4),(0,0,28)],[2.5,2.1],'timber2',6,caps=(0,0),smooth=False)
    for d in ((-15,0),(15,0),(0,10)): a.tube([(0,0,25),(d[0]*.45,d[1]*.45,36),(d[0],d[1],48)],[1.9,1.6,1.4],'timber',4,caps=(0,0),smooth=False)
    a.box((0,-2.9,14.6),(1.0,1.4,.6),'timber2'); lantern(a,0,-4.0,10.6,1.25); garland(a,-8,0,40,12,3.2); garland(a,9,1,41,9,3.2); return a
def halo_light():
    """Hanging ring garden, 72 wide. Origin = ceiling, ring 62 below."""
    a = Asset('Halo', 111); a.floor = False; ring(a,29,36,-62,-57.6,'timber2',20)
    a.group('Glow'); a.lathe([(36.15,-60.8),(36.15,-58.8)],'yellow',20); a.lathe([(35,-62.1),(30.4,-62.1)],'yellow',20,smooth=False); a.group('Body')
    for k in range(4): c, s = cos(rad(90*k+45)), sin(rad(90*k+45)); beam(a,(c*32,s*32,-58),(c*10,s*10,0),1.0,'timber2',3)
    for k in range(10): an = rad(36*k); a.clump((cos(an)*32.5,sin(an)*32.5,-56.4),(5,4,2.8),G,.2,0); garland(a,cos(an+.2)*36.6,sin(an+.2)*36.6,-57.6,a.r.uniform(10,28),4.4,None,an)
    return a
def skyrose():
    """Round ceiling window, 120 wide, flat under the ceiling (origin), petals of amber and sky glass."""
    a = Asset('SkyRose', 112); a.floor = False; ring(a,55,60,-3.4,0,'timber2',24); ring(a,12,15,-3,0,'timber2',12)
    n = 8
    for k in range(n):
        an = 2*pi*k/n; P = lambda r, o: (cos(an+o)*r,sin(an+o)*r,-1.6); w = pi/n
        beam(a,P(14,0),P(33,w*.62),2.2,'timber'); beam(a,P(33,w*.62),P(56,0+w),2.2,'timber'); beam(a,P(14,0),P(33,-w*.62),2.2,'timber'); beam(a,P(33,-w*.62),P(56,-w),2.2,'timber')
        Z = lambda r, o: (cos(an+o)*r,sin(an+o)*r,-.7)
        a.group('Glow'); a.faces([[Z(14,0),Z(33,-w*.62),Z(56,-w*.98),Z(56,0),Z(56,w*.98),Z(33,w*.62)]],'yellow')
        a.group('Sky'); a.faces([[Z(14,0),Z(33,w*.62),Z(56,w),Z(33,w*1.38),Z(14,2*w)]],'aqua'); a.group('Body')
    a.group('Sky'); a.faces([[(cos(2*pi*k/12)*12.4,sin(2*pi*k/12)*12.4,-.7) for k in range(12)][::-1]],'aqua'); a.group('Body')
    for k in range(4): an = rad(90*k+20); garland(a,cos(an)*57,sin(an)*57,-3,a.r.uniform(14,26),4.6)
    return a
def solarrack():
    a = Asset('SolarRack', 113) # 30 wide, two tilted panels
    for x in (-7.8,7.8):
        a.push(T((x,0,7)) @ R(rad(38),4,'X')); a.box((0,0,0),(14.6,17,.7),'white'); a.faces([[(-6.6,-7.8,.42),(6.6,-7.8,.42),(6.6,7.8,.42),(-6.6,7.8,.42)]],'solar',None,.1)
        for u in (-2.2,2.2): a.faces([[(u-.16,-7.8,.5),(u+.16,-7.8,.5),(u+.16,7.8,.5),(u-.16,7.8,.5)]],'solar2',None,.3)
        for v in (-3.9,0,3.9): a.faces([[(-6.6,v-.16,.5),(6.6,v-.16,.5),(6.6,v+.16,.5),(-6.6,v+.16,.5)]],'solar2',None,.3)
        a.pop(); beam(a,(x,4,0),(x,4,10),1.2,'timber2'); beam(a,(x,-5,0),(x,-5,3),1.2,'timber2')
    return a
def banner():
    a = Asset('Banner', 114); a.floor = False # hangs from the origin, 12 wide, 30 long
    a.cyl((-7.4,0,0),(7.4,0,0),.5,'timber2',5); P = [(-6,-30),(0,-25),(6,-30),(6,-.4),(-6,-.4)]
    a.faces([[(x,-.15,z) for x, z in P]],'banner',None,.05); a.faces([[(x,.15,z) for x, z in P][::-1]],'banner')
    for u, q in ((-1,1),(1,-1)):
        half = [(u*.3,-19.5),(u*3.6,-15),(u*3.2,-11),(u*.3,-7)]; flat(a,half if u>0 else half[::-1],-.35,'yellow',.2)
    flat(a,rect(0,-21.6,.6,4),-.35,'yellow',.2); return a

# ---------------------------------------------------------------- open rooms, 48 wide, 44 high, back plane y = 0, front y = -15
def shell(name, seed, sign, wall='stone3', floor='timber'):
    a = Asset(name, seed); a.reach = 7
    a.box((0,-.5,20),(44,1,40),wall,hide='tb',bias=.3)
    for s in (-1,1): a.box((s*22.8,-7.6,21),(2.6,15,42),'timber2',hide='tb'); a.box((s*22.8,-15.6,21),(3.6,1.4,42),'timber',hide='tb')
    a.box((0,-7.6,42.2),(48.4,15.4,3.6),'timber2'); a.box((0,-15.9,41.6),(49.6,1.6,5.0),'timber3'); a.box((0,-7.6,.4),(44,14.8,.8),floor,hide='b')
    a.group('Glow'); a.box((0,-14.7,38.8),(42,.7,.5),'yellow'); a.box((0,-7,40.2),(26,3,.3),'yellow'); a.group('Body')
    if sign: icon(a,sign,0,40.4,-17.6,4.6)
    for x, L in ((-20,18),(-15,10),(16,13),(21,22)): garland(a,x,-17.2,42,L,3.6,None,-pi/2)
    return a
def goods(a, x0, x1, y, z, n, colors, h=(2,3.4)):
    for i in range(n): x = x0+(x1-x0)*(i+.5)/n; hh = a.r.uniform(*h); a.box((x,y,z+hh/2),(abs(x1-x0)/n*a.r.uniform(.5,.8),2.2,hh),a.r.choice(colors),hide='b')
def pot(a, x, y, z, s=1): a.box((x,y,z+1.3*s),(2.8*s,2.8*s,2.6*s),'clay',taper=(1.2,1.2),hide='b'); monstera(a,(x,y,z+2.4*s),6,6*s,2.9*s,1.3)
def bay_food():
    a = shell('BayFood',120,'food')
    a.box((0,-11.5,3.2),(32,5,5.4),'clay',hide='b'); a.box((0,-11.5,6.3),(34,6.4,.9),'timber3')
    for z in (13,20,27): a.box((0,-2.2,z),(36,3.4,.7),'timber'); goods(a,-17,17,-2.4,z+.35,7,['orange','leaf','red','cream','yellow','brass','clay'])
    goods(a,-14,14,-11,6.7,4,['white','brass','orange'],(1.2,2.2))
    for x in (-11,0,11): beam(a,(x,-11,27),(x,-11,40),.4,'dark',3); a.lathe([(2.6,24.4),(1.0,27),(0,27)],'brass',8,(x,-11,0)); a.group('Glow'); a.lathe([(0,24.3),(2.3,24.4)][::-1],'yellow',8,(x,-11,0)); a.group('Body')
    for x in (-12,-4,4,12): a.cyl((x,-17.6,0),(x,-17.6,3.4),.45,'dark',5); a.cyl((x,-17.6,3.4),(x,-17.6,4.2),1.7,'timber3',8)
    return a
def bay_lab():
    a = shell('BayLab',121,'lab','stone2','stone')
    for x, w in ((-13.5,14),(5.5,20)): a.box((x,-1.6,22),(w,1.2,13),'dark',ch=.3)
    a.group('Cyan'); a.box((-13.5,-2.4,22),(12,.2,11),'aqua')
    for z, w in ((26.4,15),(24,11),(21.6,13.4),(19.2,8)): flat(a,rect(5.5-(17-w)/2,z,w,.9),-2.35)
    a.group('Body'); a.box((0,-9,3.2),(34,6,.8),'white'); a.box((0,-9,6.4),(36,7,.8),'timber3')
    for x in (-15,15): a.box((x,-9,3.2),(2,5.6,6),'stone3',hide='tb')
    for x, c in ((-12,'Cyan'),(-7,'Pink'),(12,'Cyan')): a.group(c); a.lathe([(0,6.9),(1.7,6.9),(1.7,8),(.5,10.2),(.5,11.4),(0,11.4)],'aqua',7,(x,-9,0)); a.group('Body')
    a.box((4,-9,9.4),(8,.8,5),'dark'); a.group('Cyan'); a.box((4,-9.5,9.4),(6.8,.2,3.8),'aqua'); a.group('Body')
    a.cyl((19,-5,.8),(19,-5,3),2.6,'dark',8); a.cyl((19,-5,17),(19,-5,19),2.6,'dark',8); a.group('Water'); a.cyl((19,-5,3),(19,-5,17),2.2,'water',8,caps=(0,0)); a.group('Body'); pot(a,-19,-11,.8,1.1); return a
def bay_farm():
    a = shell('BayFarm',122,'leaf','stone3','stone')
    for x in (-10.6,10.6):
        for u in (-9.4,9.4): a.box((x+u,-6,17),(.9,7,33),'dark',hide='tb')
        for i in range(4):
            z = 3.4+8.6*i; a.box((x,-6,z),(18,7,1.8),'white')
            for u in (-4.6,4.6): a.clump((x+u,-6.4,z+2.3),(4.9,3.3,2.2),['lime','leaf','lime'],.2,0)
            a.group('Pink'); a.box((x,-6,z+7.0),(17,1.2,.35),'pink'); a.group('Body')
        for u in (-6,1,7): a.clump((x+u,-9.4,6.2 if u<0 else 14.8),.9,'red',.08,0,1)
    return a
def bay_rest():
    a = shell('BayRest',123,'bed','timber3')
    a.box((-5,-7,2.2),(30,11,3),'timber2'); a.box((-5,-7,4.4),(29,10.4,1.6),'white'); a.box((2,-7,5.5),(15,10.8,.7),'teal'); a.box((-16,-6,6),(5,7,1.6),'cream')
    a.box((-21,-7,6),(1.4,11.4,10),'timber2'); a.box((-4,-1.8,18),(24,3,.7),'timber2'); goods(a,-15,8,-1.8,18.35,6,['red','teal','brass','cream','moss']); lantern(a,16,-7,6.6,1.5); a.box((16,-7,3.7),(6,6,5.8),'timber',hide='b')
    a.box((-4,-1.2,27),(12,.5,8),'timber2'); a.box((-4,-1.6,27),(10.6,.4,6.8),'moss'); pot(a,12,-13,.8,.9); return a
def bay_library():
    a = shell('BayLibrary',124,'book','timber3')
    for i in range(4):
        z = 3+8.6*i; a.box((0,-3,z),(42,5,.8),'timber2')
        for s in (-1,1): goods(a,s*3,s*20,-3.4,z+.4,4,['red','teal','brass','moss','clay','violet','cream'],(4,6)) if (i+s)%3 else [a.clump((s*11,-3.6,z+2),(5,2.6,2.6),G,.2,0), garland(a,s*14,-6.2,z+2,7,2.6,None,-pi/2)]
    for s in (-1,1): beam(a,(s*21,-9,1),(s*7,-9,40),1.5,'cream'); beam(a,(s*7,-9.6,1),(s*21,-9.6,40),1.5,'cream')
    a.box((0,-10,5),(12,6,.8),'timber3'); a.box((0,-10,2.8),(3,3,4.4),'timber2',hide='b'); lantern(a,3,-10,5.4,1.0); goods(a,-5,-1,-10,5.4,1,['teal'],(1,1.4)); return a
def bay_spring():
    a = shell('BaySpring',125,'water','stone2','stone')
    for x, y, z, w, h in ((-15,-5,7,14,14),(14,-5,8,16,16),(-14,-4,20,15,14),(15,-4,22,14,14),(-9,-3,33,20,12),(10,-3,34,20,11)): rock(a,(x,y,z),(w,9,h),a.r.uniform(-.1,.1))
    rock(a,(0,-4,17),(13,8,33),0)
    a.group('Water'); a.faces([[(-5.4,-10.6,2.4),(5.4,-10.6,2.4),(5,-9.8,31),(-5,-9.8,31)],[(-5,-9.8,31),(5,-9.8,31),(4.6,-6,33.6),(-4.6,-6,33.6)]],'water')
    a.faces([[(cos(2*pi*k/12)*14,-10+sin(2*pi*k/12)*6.4,2.4) for k in range(12)]],'water'); a.group('Body')
    for k in range(9): an = pi+pi*k/8; rock(a,(cos(an)*15.4,-10+sin(an)*7.6,1.7),(5.6,3.6,3.4),an,ch=0)
    for x, y, z, L in ((-17,-11,1,10),(18,-11,1,10),(-15,-9,14,8),(15,-9,16,8),(-10,-7,27,8),(12,-7,29,7)): monstera(a,(x,y,z),5,L,L*.55,1.0)
    for x in (-8,8): garland(a,x,-7.6,31,14,3.2,None,-pi/2)
    return a

# ---------------------------------------------------------------- small pieces
def vine():
    a = Asset('Garland', 130); a.floor = False # curtain 24 wide, up to 24 long, both sides
    for i in range(7): garland(a,-10.5+3.5*i+a.r.uniform(-.8,.8),a.r.uniform(-.5,.5),.4,[20,9,15,24,8,18,12][i],3.8)
    return a
def bigplant():
    a = Asset('BigPlant', 131); monstera(a,(0,0,0),7,9,5.6,.8,0,['leaf','moss','leaf']); monstera(a,(0,0,1.2),5,8,4.8,1.9,.4,['lime','leaf']); return a
def giantflower():
    a = Asset('GiantFlower', 132) # 13 high, 16 wide, glowing heart
    a.tube([(0,0,0),(.6,0,5),(0,0,9)],[1.0,.7,1.2],'moss',6,caps=(0,0)); monstera(a,(0,0,.4),5,9,4.4,.6)
    for k in range(6): an = rad(60*k); a.leaf((cos(an)*.6,sin(an)*.6,8.8),(cos(an),sin(an),.62),9,5.4,'pink',.55); an += rad(30); a.leaf((cos(an)*.5,sin(an)*.5,9.2),(cos(an),sin(an),1.5),7,4,'lilac',.5)
    a.group('Glow')
    for k in range(5): an = rad(72*k); a.tube([(cos(an)*.4,sin(an)*.4,9),(cos(an)*1.7,sin(an)*1.7,14)],[.2,.42],'yellow',3)
    a.group('Body'); return a
def lamppost():
    a = Asset('LampPost', 133); rock(a,(0,0,1.8),(3.8,3.8,3.6),0,'stone',.5); a.box((0,0,3.8),(3.2,3.2,.5),'timber2'); lantern(a,0,0,4.0,1.25); return a
def rocks():
    a = Asset('Rocks', 134); rock(a,(0,0,2.6),(9,7,5.2),.3); rock(a,(6.4,-2,1.6),(5.4,5,3.2),-.4); rock(a,(-5.6,-2.6,1.2),(4,3.6,2.4),.8,ch=0); a.clump((-.5,.4,5.0),(3.8,3,1.2),G,.2,0); monstera(a,(4,3,0),5,7,3.6,1.1); monstera(a,(-5,2,0),4,6,3,1.2); return a
def crystals():
    a = Asset('Crystals', 135); rock(a,(0,0,1.2),(7,5,2.4),.2); a.group('Cyan')
    for x, y, h, q in ((0,0,8,1.3),(-2,.6,5,1.0),(2.1,-.5,5.8,1.0)): a.tube([(x*.7,y*.7,1),(x*1.3,y*1.3,h*.78),(x*1.5,y*1.5,h)],[q,q*.92,0],'aqua',5,smooth=False,caps=(0,0))
    a.group('Pink'); a.tube([(3.2,1,1),(4.4,1.4,3.6),(4.8,1.5,4.8)],[.9,.8,0],'pink',5,smooth=False,caps=(0,0)); a.group('Body'); return a
def pond():
    a = Asset('Pond', 136); r = a.r # about 64 x 46, flat, walk through
    P = [((30+4*sin(3*k*2*pi/18))*cos(2*pi*k/18),(20+3*cos(2*k*2*pi/18))*sin(2*pi*k/18)) for k in range(18)]
    a.group('Water'); a.faces([[(x,y,.7) for x, y in P]],'water'); a.group('Body')
    for i, (x,y) in enumerate(P):
        if i%6 == 5: continue
        rock(a,(x*1.05,y*1.05,1.0),(r.uniform(6,10),r.uniform(3.6,5),r.uniform(2,3.6)),math.atan2(y,x)+pi/2,ch=0)
    for x, y, q in ((-12,4,4),(-6,-5,3),(11,3,4.4),(16,-6,3)): a.faces([[(x+q*cos(rad(45*k)),y+q*sin(rad(45*k)),1.0) for k in range(8)]],'lime' if q>3.5 else 'leaf',None,.05)
    for k in range(6): a.leaf((11,3,1.1),(cos(rad(60*k)),sin(rad(60*k)),1.0),3,1.7,'pink',.3)
    for x, y, L in ((-31,10,10),(29,12,11),(-26,-15,9),(6,24,10)): monstera(a,(x,y,0),6,L,L*.5,1.0)
    return a
def lounge():
    a = Asset('Lounge', 137) # rug 40 wide, sofa at the back, sofa left, table
    n = 20; a.faces([[(20*cos(2*pi*k/n),20*sin(2*pi*k/n),.5) for k in range(n)]],'moss',None,.1); a.faces([[(14*cos(2*pi*k/n),14*sin(2*pi*k/n),.62) for k in range(n)]],'lime',None,-.05)
    def sofa(w, c):
        a.box((0,0,1.0),(w,6.4,1.6),'timber2'); a.box((0,2.9,4.0),(w,1.4,5.0),'timber2')
        for s in (-1,1): a.box((s*(w/2+.5),0,2.6),(1.2,6.8,4.6),'timber')
        m = round(w/6)
        for i in range(m): x = ((i+.5)/m-.5)*w; a.box((x,-.5,2.6),(w/m-.4,5.4,1.7),c); a.box((x,1.6,4.8),(w/m-.4,1.5,3.6),c,rot=(rad(-10),0,0))
        a.box((w/2-2,.6,4.4),(3,1.2,3),'yellow',rot=(rad(-16),0,.3))
    a.push(T((1,12,.4))); sofa(18,'cream'); a.pop(); a.push(T((-13,-1,.4)) @ R(pi/2,4,'Z')); sofa(12,'teal'); a.pop()
    a.box((1,0,2.9),(12,7,.8),'timber3'); 
    for s in (-1,1): a.box((1+s*4.6,0,1.6),(1.4,5.6,2.2),'timber2',hide='tb')
    lantern(a,-1.6,.4,3.3,1.0); a.box((3.8,.6,3.7),(3,2.2,.8),'clay'); a.box((3.9,.5,4.4),(2.8,2,.6),'teal',rot=(0,0,.3)); pot(a,14,11,.4,1.3); return a
def signframe():
    a = Asset('SignFrame', 138) # frame for a board of 60 x 26, centre at the origin, board plane y = 0
    a.floor = False
    for s in (-1,1): a.box((s*31.4,.4,-1.4),(3,2.4,33),'timber2'); a.box((0,.4,s*14.4),(64,2.2,2.8),'timber')
    a.box((0,.9,0),(60,.8,26),'timber2'); icon(a,'leaf',0,17.4,-1.2,4.2)
    for x, L in ((-31,20),(-26,9),(24,11),(29,17),(33,24)): garland(a,x,-1.4,16,L,3.4,None,-pi/2)
    for x, q in ((-28,3.2),(-20,2.4),(20,2.6),(28,3.4)): a.clump((x,.4,16.4),(q*1.2,q*.8,q*.7),G,.2,0)
    return a

# ---------------------------------------------------------------- light copies of what repeats most (one floor has dozens)
def bloom(a, x, y, z, r, color, lean=0):
    """Flower: a stem and a five-sided cup, 12 triangles."""
    a.faces([[(x-.12,y,0),(x+.12,y,0),(x+.08,y,z),(x-.08,y,z)],[(x+.12,y,0),(x-.12,y,0),(x-.08,y,z),(x+.08,y,z)]],'moss',None,-.1)
    P = [(x+cos(2*pi*k/5+lean)*r,y+sin(2*pi*k/5+lean)*r,z+.35*r) for k in range(5)]
    a.faces([P],color,None,.2); a.faces([[(x,y,z-.35*r),P[(k+1)%5],P[k]] for k in range(5)],color,None,-.05)
BLOOM = ['pink','yellow','white','orange','violet']
def flowers():
    a = Asset('Flowers', 201) # flower bed on a lawn, about 13 wide
    monstera(a,(0,0,.1),7,5.4,2.6,.55); monstera(a,(0,0,.2),3,3.8,2.2,1.5,.4,['lime','leaf','leaf'])
    for k in range(6): an, q = rad(60*k+a.r.uniform(-14,14)), a.r.uniform(2.0,5.2); bloom(a,cos(an)*q,sin(an)*q,a.r.uniform(2.3,3.4),a.r.uniform(.7,.95),BLOOM[k%5],k)
    return a
def moss():
    a = Asset('Moss', 202); a.floor = False # round patch, 100 wide, only a top. Coloured in Studio
    a.faces([[(50*cos(2*pi*i/18),50*sin(2*pi*i/18),0) for i in range(18)]],'moss'); return a
def deckvine():
    """Light DeckBay: the same 48 of a balcony edge."""
    a = Asset('DeckVine', 203); a.floor = False
    for x in (-24,-8,8): a.box((x,.6,2.7),(1.5,1.5,5.4),'timber2',hide='tb')
    a.box((0,3.6,1.5),(30,4.4,3.0),'timber3',hide='b')
    monstera(a,(-7,3.2,3),4,7.0,4.6,.9); monstera(a,(6,3.2,3),4,6.2,4.2,1.0,.5)
    for x, L in ((-13,16),(-4,10),(3,20),(12,12)): garland(a,x,-1.0,4.4,L,4.6,None,-pi/2)
    return a
def plantbox():
    a = Asset('PlantBox', 204) # planter 18 x 6, box 3.4 high
    a.box((0,0,1.5),(18,6,3.0),'cream',hide='tb',taper=(1.0,1.04)); a.box((0,0,3.2),(18.4,6.5,.7),'timber2',hide='b')
    for x in (-5.6,.2,5.8): monstera(a,(x,a.r.uniform(-.5,.5),3.3),5,4.6,2.7,.8,x)
    for k, x in enumerate((-7.6,-2.8,2.9,8.0)): a.push(T((0,0,2.6))); bloom(a,x,a.r.uniform(-1.6,1.6),a.r.uniform(2.6,3.4),.85,BLOOM[(k*2)%5],k); a.pop()
    return a
LIGHT = [flowers, moss, deckvine, plantbox]

HERO = [greattree, treehouse, falls, farmtower]
PILLARS = [grove, grove_edge, helix, bamboo, arch, ypost, halo_light, skyrose]
BAYS = [bay_food, bay_lab, bay_farm, bay_rest, bay_library, bay_spring]
SMALL = [deckbay, vine, solarrack, banner, bigplant, giantflower, lamppost, rocks, crystals, pond, lounge, signframe]
ALL = HERO+PILLARS+BAYS+SMALL+LIGHT
