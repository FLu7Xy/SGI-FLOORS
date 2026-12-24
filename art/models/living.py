"""Living extras of the Evergreen floors, after Fluxy's picture of 2026-12-24: glass, white organic shapes, roots, warm wood.
Second palette. Groups: Body = textured, Shell = glass ball (see BuildModels), Glow / Cyan = light."""
import math
from mathutils import Matrix, Vector
from kit import Asset
from evergreen import G, LUSH, T, R, rad, cos, sin, pi, flat, rect, garland, monstera, beam, ring, lantern, drop
W = ['white','cream','white']
def legs(a, n, r0, z0, r1, z1, w, bow=.0, col=W, start=0, twist=0):
    """Slim roots from a wide foot to a narrow neck (or back out)."""
    for i in range(n):
        t = start+2*pi*i/n; u = t+twist; m = (r0+r1)/2-bow
        a.tube([(cos(t)*r0,sin(t)*r0,z0),(cos((t+u)/2)*m,sin((t+u)/2)*m,(z0+z1)/2),(cos(u)*r1,sin(u)*r1,z1)],[w,w*.72,w*.9],col[i%len(col)],4,caps=(0,0),smooth=False)
def orb():
    a = Asset('Orb', 301) # star orb on a root stand, ball 8.4 wide with its centre 11.4 high
    a.lathe([(4.6,0),(4.3,.7),(3.2,1.0),(0,1.0)],['black','brass','cream'],14,smooth=False)
    legs(a,6,3.7,.8,3.1,6.6,.62,2.0,twist=.9)
    a.lathe([(0,6.0),(2.0,6.0),(3.7,6.5),(4.0,7.3),(3.5,7.6),(2.9,7.2),(0,7.0)],['white','white','white','brass','dark','dark'],14,smooth=False)
    a.group('Cyan'); a.lathe([(4.06,6.75),(4.12,7.05)],'aqua',14,smooth=False); a.lathe([(3.0,1.08),(2.4,1.08)],'aqua',14,smooth=False)
    a.group('Shell'); a.ball((0,0,11.4),4.2,'aqua',16,8); return a
def globe():
    a = Asset('Globe', 302) # terrarium, ball 13 wide
    a.lathe([(5.4,0),(5.4,.8),(4.7,1.5),(4.3,2.2),(3.9,2.4),(0,2.5)],['black','brass','white','white','dark'],16,smooth=False)
    a.group('Cyan'); a.lathe([(5.44,.25),(5.44,.55)],'aqua',16,smooth=False); a.group('Body')
    a.lathe([(3.4,2.4),(5.35,4.6),(5.2,5.3),(2.6,6.3),(0,6.6)],['dark','deep','moss','leaf'],12,smooth=False)
    monstera(a,(0,.3,6.2),5,4.4,2.2,1.2); monstera(a,(2.2,-1.2,5.6),4,3.2,1.7,1.0,.7,['lime','leaf']); monstera(a,(-2.4,.8,5.6),4,3.0,1.6,1.1,.2)
    a.box((-1.4,-2.4,6.0),(1.7,1.4,1.4),'stone',rot=(.1,.2,.5),hide='b',ch=.0); a.tube([(1.2,1.6,5.8),(1.6,1.8,9.4),(.6,1.4,11.6)],[.34,.26,.1],'bark',4,caps=(0,0),smooth=False)
    a.clump((.6,1.4,11.4),(1.9,1.7,1.1),G,.2,0); a.clump((1.9,1.9,9.6),(1.3,1.2,.8),G,.2,0)
    a.group('Shell'); a.ball((0,0,8.6),6.5,'aqua',16,8); return a
def drop_():
    a = Asset('Drop', 303); a.floor = False # glass drop on a cord, origin = its top, 15 long. The cord is a Part
    a.lathe([(0,0),(.55,0),(.7,-1.0),(.9,-1.6)][::-1],'brass',8,smooth=False)
    a.lathe([(0,-13.3),(2.4,-12.4),(3.3,-10.6),(1.6,-9.7),(0,-9.6)],['dark','deep','moss','leaf'],10,smooth=False)
    monstera(a,(0,0,-10),5,3.4,1.8,1.3); monstera(a,(.8,-.6,-9.8),3,2.6,1.3,2.0,.5,['lime'])
    a.group('Shell'); a.lathe([(0,-14.2),(2.3,-13.7),(3.8,-12.0),(4.1,-10.0),(3.4,-7.4),(2.0,-4.6),(1.0,-2.6),(.8,-1.4)],'aqua',12); return a
def basket():
    a = Asset('Basket', 304); a.floor = False # hanging root basket with long vines, origin = its top, ring 13 wide, vines to -44
    for i in range(3): t = 2*pi*i/3; beam(a,(0,0,0),(cos(t)*5.4,sin(t)*5.4,-9),.4,'brass',3)
    a.lathe([(1.6,-14.4),(4.4,-13.2),(6.0,-10.6),(6.4,-8.8),(5.6,-8.8)],['white','white','brass','dark'],14,smooth=False)
    a.group('Cyan'); a.lathe([(6.32,-10.2),(6.42,-9.7)],'aqua',14,smooth=False); a.group('Body')
    legs(a,5,1.2,-14.0,.25,-23,.42,-.5,['bark','bark2'],twist=.8)
    for i in range(4): t = pi/2*i+.4; a.clump((cos(t)*3.1,sin(t)*3.1,-7.8),(3.3,3.0,2.3),LUSH,.2,0)
    monstera(a,(0,0,-7.6),5,7,3.6,1.1)
    for i, L in enumerate((34,19,28,15,31,22,26)): t = 2*pi*i/7; garland(a,cos(t)*6.2,sin(t)*6.2,-9,L,4.6,LUSH,t)
    return a
def desk():
    a = Asset('Desk', 305) # work place, 19 wide, top 3.9 high, front = -Y (the chair stands there)
    P = [(-9.4,-1.4),(-7.6,-3.6),(-3.6,-3.2),(0,-2.4),(3.6,-3.2),(7.6,-3.6),(9.4,-1.4),(9.0,2.4),(6.0,3.8),(0,4.1),(-6.0,3.8),(-9.0,2.4)]
    a.faces([[(x,y,4.0) for x, y in P]],'timber3',None,.1); n = len(P)
    a.faces([[(*P[i],3.45),(*P[(i+1)%n],3.45),(*P[(i+1)%n],4.0),(*P[i],4.0)] for i in range(n)],'timber'); a.faces([[(x,y,3.45) for x, y in P][::-1]],'timber2')
    for s in (-1,1): a.push(T((s*6.0,.3,0))); legs(a,5,2.7,0,2.5,3.5,.46,1.5,twist=1.1); a.lathe([(2.9,0),(2.7,.3),(0,.34)],['brass','white'],10,smooth=False); a.pop()
    a.box((-1.6,1.2,4.1),(2.6,1.7,.2),'white',hide='b'); a.box((-1.6,1.5,4.9),(.5,.35,1.6),'white',hide='tb'); a.box((-1.6,1.15,6.9),(6.4,.34,3.8),'dark')   # monitor
    a.box((-1.6,-1.1,4.08),(4.6,1.5,.16),'white',hide='b'); a.box((2.0,-1.0,4.1),(.7,1.0,.2),'cream',hide='b')
    a.group('Cyan'); flat(a,rect(-1.6,6.95,5.9,3.3),.96); a.group('Body')
    for i, (w, z) in enumerate(((2.4,8.1),(1.8,7.6),(2.9,7.1),(1.5,6.6))): flat(a,rect(-3.0+w/2-.6,z,w,.22),.93,'solar')
    flat(a,[(cos(2*pi*k/8)*.95+.3,sin(2*pi*k/8)*.95+6.5) for k in range(8)],.93,'solar2')
    O = [(x*1.0+6.1,z+5.9) for x, z in ((-2.5,-1.0),(-2.0,-1.5),(2.0,-1.5),(2.5,-1.0),(2.5,1.0),(2.0,1.5),(-2.0,1.5),(-2.5,1.0))]                          # amber terrarium
    a.prism(O,.9,1.9,'white'); a.box((6.1,1.4,4.2),(2.4,1.2,.5),'white',hide='tb'); I = [(6.1+(x-6.1)*.86,5.9+(z-5.9)*.8) for x, z in O]
    a.group('Glow'); a.faces([[(x,.86,z) for x, z in I]],'yellow'); a.group('Body')
    for p in ([(4.1,5.0),(8.1,4.8),(8.1,5.3),(6.3,5.35),(4.1,5.5)],[(5.2,5.3),(5.6,5.3),(6.6,6.7),(6.4,6.8)],[(5.9,6.0),(6.1,5.8),(7.6,6.5),(7.5,6.6)]): flat(a,p,.82,'bark2')
    a.lathe([(1.0,4.0),(1.35,4.7),(1.0,5.5)],['white','white'],8,c=(-6.8,.6,0),smooth=False); monstera(a,(-6.8,.6,5.3),5,2.2,1.1,1.0)
    a.group('Cyan'); a.cyl((3.0,1.9,4.0),(3.0,1.9,6.6),.34,'aqua',6); a.group('Body')
    a.push(T((-1.2,-6.2,0)) @ R(rad(14),4,'Z'))                                        # chair, looks to the desk (+Y)
    for i in range(4): t = pi/2*i+.6; beam(a,(0,0,.9),(cos(t)*1.7,sin(t)*1.7,.2),.34,'white',3)
    beam(a,(0,0,.7),(0,0,2.3),.4,'dark'); a.box((0,0,2.5),(3.1,2.9,.5),'white'); a.box((0,0,2.8),(2.6,2.4,.16),'timber2',hide='b')
    a.box((0,-1.65,4.7),(2.9,.36,3.8),'white',rot=(rad(8),0,0),taper=(.78,1)); a.box((0,-1.44,4.7),(1.9,.16,3.0),'timber2',rot=(rad(8),0,0),taper=(.78,1),hide='b')
    for s in (-1,1): a.box((s*1.65,.1,3.9),(.36,2.0,.28),'white'); a.box((s*1.65,-.5,3.2),(.26,.4,1.3),'white',hide='tb')
    a.pop(); return a
def curb(name, seed, n, inner):
    a = Asset(name, seed) # ring round a grass island, 100 wide, 1.5 high: black foot, gold edge, white top
    k = 50-inner; a.lathe([(50,0),(50,1.0),(50-k*.16,1.4),(50-k*.36,1.4),(50-k*.36,1.5),(inner,1.5),(inner,.5)],['black','brass','brass','brass','white','cream'],n,smooth=False); return a
def curb_small(): return curb('Curb',306,18,45.6)
def curb_big(): return curb('CurbBig',307,40,48.4)
def medallion():
    a = Asset('Medallion', 308); a.floor = False; a.reach = .001 # inlaid floor rose, 100 wide, flat. White, black and two shades of gold
    def star(n, r0, r1, z, c0, c1, start=0, waist=.5, b0=0, b1=0):
        for i in range(n):
            t = start+2*pi*i/n; h = pi/n; P = lambda r, o: (cos(t+o)*r,sin(t+o)*r,z); m = r0+(r1-r0)*waist
            a.faces([[P(r0,0),P(m,-h*.62),P(r1,0)]],c0,None,b0); a.faces([[P(r0,0),P(r1,0),P(m,h*.62)]],c1,None,b1)
    def band(r0, r1, z, c, n=40): a.lathe([(r1,z),(r0,z)],c,n,smooth=False)
    a.faces([[(cos(2*pi*i/40)*50,sin(2*pi*i/40)*50,0) for i in range(40)]],'black'); band(47.2,48.6,.03,'brass')
    band(30,46.4,.03,'white'); band(28.6,30,.045,'brass'); star(16,29,46,.06,'black','stone2',pi/16,.42); star(8,8,47,.1,'brass','brass',0,.32,.12,-.42)
    a.faces([[(cos(2*pi*i/24)*12,sin(2*pi*i/24)*12,.12) for i in range(24)]],'brass'); a.faces([[(cos(2*pi*i/24)*10.6,sin(2*pi*i/24)*10.6,.15) for i in range(24)]],'black')
    star(8,1.0,9.6,.18,'white','cream',pi/8,.45,0,-.2); return a
ROSE = [medallion]
LIFE = [orb, globe, drop_, basket, desk, curb_small, curb_big, medallion]
