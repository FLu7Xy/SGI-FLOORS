"""Solarpunk kit for section 1 (Evergreen). Instanced by BuildHall, so every triangle here counts many times."""
import math
from mathutils import Matrix
from kit import Asset
R, T = Matrix.Rotation, Matrix.Translation
rad = math.radians
GREENS = ['leaf','lime','moss']; LUSH = ['leaf','moss','leaf','lime']

def tree_a():
    a = Asset('TreeA', 21) # 20 high, round
    a.tube([(0,0,0),(.3,.1,5.5),(-.2,0,11)],[1.15,.72,.5],'bark',6,caps=(0,0))
    a.tube([(.2,.1,6),(3.0,.6,10.5)],[.45,.25],'bark',5,caps=(0,0)); a.tube([(0,0,7),(-2.8,-.6,11.5)],[.42,.22],'bark',5,caps=(0,0))
    a.clump((0,0,14.6),5.2,LUSH,.13,1,.88)
    for c, r in (((4.2,.6,11.6),3.0),((-4.0,-.8,12.2),3.1),((.6,-3.6,12.2),2.8),((-.4,3.8,11.9),2.7)): a.clump(c,r,LUSH,.16,0,.82)
    return a
def tree_b():
    a = Asset('TreeB', 22) # 24 high, layered like an umbrella tree
    a.tube([(0,0,0),(-.5,.2,7),(.5,-.1,13),(0,0,20)],[1.1,.75,.55,.3],'darkwood',6,caps=(0,0))
    for z, r, q in ((11.5,6.0,.3),(16.2,5.0,.34),(20.8,3.6,.5)): a.clump((0,0,z),r,['moss','leaf','moss'] if z<16 else LUSH,.12,1 if r>4 else 0,q)
    return a
def tree_c():
    a = Asset('TreeC', 23) # 18 high, blossom accent tree
    a.tube([(0,0,0),(.8,0,4.5),(-.3,.3,9.5)],[.9,.62,.4],'bark',6,caps=(0,0)); a.tube([(.6,0,5),(3.2,-.6,9)],[.4,.2],'bark',5,caps=(0,0))
    B = ['pink','pink','violet']
    a.clump((-.4,.3,12.6),4.4,B,.14,1,.78); a.clump((3.6,-.7,10.4),2.7,B,.16,0,.8); a.clump((-3.4,1.4,10.2),2.4,B,.16,0,.8)
    return a

def plantrow(a, L, W, z, n, tall=1.0, flowers=True):
    for i in range(n):
        x = (i+.5)/n*L - L/2 + a.r.uniform(-.4,.4); y = a.r.uniform(-.15,.15)*W; k = i % 4
        if k == 1:
            for j in range(5): an = rad(72*j+a.r.uniform(-15,15)); a.leaf((x,y,z),(math.cos(an),math.sin(an)*.8,1.0),3.0*tall,.95,'lime' if j%2 else 'leaf',.35)
        elif k == 3 and flowers:
            a.clump((x,y,z+.5*tall),1.15*tall,GREENS,.2,0,.8)
            for j in range(3): px, py = x+a.r.uniform(-1,1), y+a.r.uniform(-.6,.6); a.clump((px,py,z+1.55*tall),.36,['pink','yellow','orange','white'][(i+j)%4],.1,0,.7)
        else: a.clump((x,y,z+.5*tall),a.r.uniform(1.3,1.75)*tall,GREENS,.2,0,.8)
def planter():
    a = Asset('Planter', 24) # 18 x 6, box 3.4 high
    a.box((0,0,1.6),(18,6,3.2),'cream',ch=.5,hide='tb',taper=(1.0,1.04)); a.box((0,0,3.2),(18.2,6.3,.6),'wood',ch=.18,hide='b'); a.box((0,0,3.44),(16.8,5.0,.16),'soil',hide='b')
    a.box((0,0,.25),(17,5.2,.5),'brass',hide='tb'); plantrow(a,16.4,3.4,3.4,8,1.35); return a
def ledge():
    a = Asset('Ledge', 25); a.floor = False # 24 long, plants on an edge with leaves hanging over the front (-Y)
    plantrow(a,24,2,0,7,.85)
    for i in range(9):
        x = -11+i*2.75+a.r.uniform(-.5,.5); L = a.r.uniform(2.5,7.5); w = a.r.uniform(.9,1.5)
        c = a.r.choice(GREENS); p = [(x-w/2,-1.3,.3),(x+w/2,-1.3,.3),(x+w*.6,-1.75,-L*.45),(x,-1.6,-L),(x-w*.6,-1.75,-L*.5)]
        a.faces([p[::-1] if False else p], c, None, .04)
    return a
def vines():
    a = Asset('Vines', 26); a.floor = False # curtain 24 wide, up to 30 deep, seen from both sides
    for i in range(10):
        x = -10.8+i*2.4+a.r.uniform(-.6,.6); L = a.r.uniform(10,30); y = a.r.uniform(-.35,.35); c = a.r.choice(GREENS); w = a.r.uniform(.8,1.5); n = 3
        for k in range(n):
            z0, z1 = -L*k/n, -L*(k+1)/n; w0, w1 = w*(1-.18*k), w*(1-.18*(k+1)) if k<n-1 else .06; b = .35*(-1)**k
            q = [(x-w0,y,z0),(x+w0,y,z0),(x+w1,y+b,z1),(x-w1,y+b,z1)]
            a.faces([q[::-1],q], c, None, [.08-.05*k,-.05-.05*k])
    return a

def column(name='Column', arms=(90,162,234,306,18)):
    """188 high. Tree-shaped: wide foot with a planter, twisted ribs, five arms under the ceiling."""
    a = Asset(name, 27)
    a.lathe([(12,0),(12,3.2),(11.2,3.8),(10.4,3.4),(6.6,3.4)],['cream','wood','wood','soil'],10,smooth=False)
    for k in range(7):
        an = rad(51.4*k); a.clump((math.cos(an)*8.6,math.sin(an)*8.6,4.6),2.7,GREENS,.2,0,.85)
    a.tube([(0,0,3),(0,0,14),(0,0,60),(0,0,118),(0,0,134)],[7.4,5.0,3.9,4.4,6.0],'cream',8,caps=(0,0),twist=.12)
    for z, r in ((42,4.6),(50,4.5)): a.lathe([(r,z-1),(r+1.4,z-.5),(r+1.4,z+.5),(r,z+1)],'brass',10)
    for k, deg in enumerate(arms):
        an = rad(deg); c, s = math.cos(an), math.sin(an)
        a.tube([(c*2,s*2,120),(c*9,s*9,146),(c*30,s*30,172),(c*58,s*58,187.4)],[4.2,3.3,2.5,1.8],'cream',5,caps=(0,0))
        a.tube([(c*4.6,s*4.6,12),(math.cos(an+.7)*4.3,math.sin(an+.7)*4.3,40),(math.cos(an+1.4)*4.6,math.sin(an+1.4)*4.6,78)],[.7,.5,.1],'leaf' if k%2 else 'moss',4,caps=(0,0))
    a.group('Glow'); a.lathe([(4.6,44.6),(6.3,45),(6.3,47),(4.6,47.4)],'yellow',10)
    return a

def homefront():
    """Front of one storey: 100 wide, 13.6 high, 5 deep, back plane at y=0. Scaled sideways to fit. Arched windows."""
    a = Asset('HomeFront', 28)
    a.box((0,-.6,6.8),(100,1.2,13.6),'cream',hide='b',bias=.55)
    for x in (-34,0,34):
        a.arch_frame(x,1.2,19,10,1.1,-2.0,-1.2,'wood',5)
        a.box((x,-1.7,6.0),(.6,.6,9.4),'brass'); a.box((x,-2.4,.7),(23,2.6,1.4),'clay',hide='b')
        for d in (-6,5): a.clump((x+d,-2.6,2.0),(3.0,1.5,1.5),GREENS,.2,0)
        a.clump((x-.5,-3.0,2.3),.8,'pink' if x else 'yellow',.1,0,.8)
    for x in (-50,-17,17,50): a.box((x,-1.5,6.8),(2.2,2.0,13.6),'wood',hide='b',ch=0)
    a.box((0,-2.2,13.2),(103,4.6,1.4),'wood')
    a.group('Glow')
    for x in (-34,0,34): a.faces([[(p[0],-1.3,p[1]) for p in a.arch(x,1.2,19,10,5)]],'yellow')
    return a
def galleryfront():
    a = Asset('GalleryFront', 29) # 46 wide, 28 high home wall on the galleries
    a.box((0,-.4,14),(46,.8,28),'cream',hide='tb',bias=.55); a.arch_frame(0,1,26,20,1.4,-1.8,-.8,'wood',8)
    a.box((0,-1.2,9),(27,.7,.9),'brass'); a.box((0,-1.2,10.5),(.9,.7,19),'brass'); a.box((23,-1.2,14),(2.6,1.8,28),'clay',hide='tb')
    a.group('Glow'); a.faces([[(p[0],-.9,p[1]) for p in a.arch(0,1,26,20,8)]],'yellow'); return a
def shop():
    a = Asset('Shop', 30) # 44 wide, 24 high, back plane y=0
    a.box((0,-.6,12),(44,1.2,24),'cream',hide='tb',bias=.55); a.arch_frame(-7,.6,22,14.5,1.2,-2.2,-1.2,'wood',7); a.arch_frame(14,.2,9,12,1.0,-2.2,-1.2,'brass',5)
    a.box((-7,-2.0,1.6),(23,1.6,3.0),'clay',ch=.25)
    for k in range(6): x = -21+7*k; a.box((x+3.5,-4.2,17.9),(7,6.6,.5),'teal' if k%2 else 'white',rot=(rad(24),0,0))
    a.box((0,-1.6,21.4),(24,1.2,3.4),'dark',ch=.3)
    for d in (-16,-9,-2): a.clump((d+2,-2.6,3.4),1.6,GREENS,.2,0,.75)
    a.box((22,-1.4,12),(2.4,2.2,24),'wood',hide='tb')
    a.group('Glow'); a.faces([[(p[0],-1.3,p[1]) for p in a.arch(-7,.6,22,14.5,7)],[(p[0],-1.3,p[1]) for p in a.arch(14,.2,9,12,5)]],'yellow'); a.box((0,-2.24,21.4),(18,.08,1.1),'yellow'); return a

def solarflower():
    """The landmark at every station: 78 high."""
    a = Asset('SolarFlower', 31)
    a.lathe([(5.5,0),(5.5,1.6),(4.2,2.4),(2.4,5),(0,5)],['dark','brass','cream','cream'],10)
    a.tube([(0,0,3),(0,.6,24),(0,-.4,48),(0,0,66)],[2.3,1.5,1.3,1.5],'leaf',8,caps=(0,0))
    for z, an in ((14,20),(24,150),(35,275),(45,60)): c, s = math.cos(rad(an)), math.sin(rad(an)); a.leaf((c,s,z),(c,s,.55),13,5.5,'lime' if z<30 else 'leaf',.35)
    a.push(T((0,0,68)) @ R(rad(62),4,'X'))
    for k in range(10):
        an = rad(36*k); c, s = math.cos(an), math.sin(an)
        a.leaf((c*3,s*3,0),(c,s,.28),15,6.4,'solar' if k%2 else 'solar2',.16); a.leaf((c*2.6,s*2.6,.9),(c,s,.55),7,3.2,'yellow',.2)
    a.lathe([(0,-1.5),(3.6,-1),(4.2,.6),(3.4,1.6),(0,1.6)],['dark','brass','brass','dark'],12); a.pop()
    a.group('Glow'); a.push(T((0,0,68)) @ R(rad(62),4,'X')); a.lathe([(2.9,1.7),(2.2,2.7),(0,3.1)],'yellow',12); a.pop()
    for z in (12,30,48): a.lathe([(1.7,z-.6),(2.3,z-.4),(2.3,z+.4),(1.7,z+.6)],'yellow',8)
    return a
def solartree():
    a = Asset('SolarTree', 32) # 24 high, 26 wide leaf-shaped solar shade
    a.lathe([(2.2,0),(2.2,.8),(1.2,1.6),(0,1.6)],['brass','cream','cream'],8); a.tube([(0,0,1),(.5,0,10),(-.3,0,19)],[.95,.62,.7],'cream',7,caps=(0,0))
    for k in range(5):
        an = rad(72*k); c, s = math.cos(an), math.sin(an); a.tube([(0,0,17.5),(c*4.5,s*4.5,21)],[.45,.2],'brass',4,caps=(0,0)); a.leaf((c*1.2,s*1.2,20.2),(c,s,.22),12.5,8.2,'solar2' if k%2 else 'solar',.12)
    a.group('Glow'); a.lathe([(0,18.2),(1.0,18.9),(0,19.8)],'yellow',8); return a
def pavilion():
    a = Asset('Pavilion', 33) # 40 x 26, 17 high pergola
    for x in (-17,17):
        for y in (-10,10): a.box((x,y,7),(1.8,1.8,14),'wood',hide='tb'); a.box((x,y,.6),(3,3,1.2),'brass',ch=.2)
    for y in (-10,10): a.box((0,y,14.4),(42,1.6,1.4),'darkwood')
    for i in range(6): x = -17+6.8*i; a.box((x,0,15.6),(1.2,27,1.0),'wood')
    for i in range(5): a.box((-13.6+6.8*i,0,16.5),(5.8,22,.4),'solar' if i%2 else 'solar2')
    for x, y in ((-17,-10),(17,-10),(-17,10),(17,10)): a.clump((x,y,15.6),2.3,GREENS,.2,0,.7); a.clump((x*.86,y,14.4),1.5,GREENS,.2,0,.7)
    a.box((0,4,2),(22,4,4),'cream',ch=.4); a.box((0,4,4.2),(23,4.8,.6),'wood',ch=.15); return a
def dome():
    a = Asset('Dome', 34) # greenhouse, 34 wide, 20 high: frame + glass + plants
    n, m, Rr = 10, 3, 17; P = [[(Rr*math.cos(rad(90*j/m*.94))*math.cos(2*math.pi*i/n), Rr*math.cos(rad(90*j/m*.94))*math.sin(2*math.pi*i/n), 1.5+Rr*1.05*math.sin(rad(90*j/m*.94))) for i in range(n)] for j in range(m+1)]
    a.lathe([(18.4,0),(18.4,1.6),(16.4,1.6)],['brass','cream'],20,smooth=False); 
    for j in range(m+1):
        for i in range(n):
            if j < m: a.tube([P[j][i],P[j+1][i]],.34,'brass',4,caps=(0,0)); a.tube([P[j][i],P[j+1][(i+1)%n]],.26,'brass',3,caps=(0,0)) if j<m-1 else None
            a.tube([P[j][i],P[j][(i+1)%n]],.34,'brass',4,caps=(0,0))
    a.tube([(0,0,1),(.4,0,9)],[.9,.5],'bark',6); a.clump((0,0,11.5),4.4,LUSH,.15,1,.75)
    for k in range(7): an = rad(51*k); a.clump((math.cos(an)*10.5,math.sin(an)*10.5,2.6),2.6,GREENS,.2,0,.8)
    a.group('Glass'); a.faces([[P[j][i],P[j][(i+1)%n],P[j+1][(i+1)%n],P[j+1][i]] for j in range(m) for i in range(n)]+[[P[m][i] for i in range(n)]],'aqua'); return a
def bench():
    a = Asset('Bench', 35) # 14 wide, table in front
    a.box((0,0,1.9),(14,4,.6),'wood',ch=.15); a.box((0,2.2,3.7),(14,.6,2.6),'wood',rot=(rad(-10),0,0),ch=.15)
    for x in (-5,5): a.box((x,0,.8),(1.2,3.4,1.6),'cream')
    a.box((0,-5,3),(8,4,.5),'cream',ch=.15); a.cyl((0,-5,0),(0,-5,2.8),.7,'brass',8,.5); a.box((9.4,.6,1.6),(3,3,3.2),'clay',ch=.3,taper=(1.15,1.15)); a.clump((9.4,.6,4.2),1.9,GREENS,.2,0,1); return a
def turbine():
    a = Asset('Turbine', 36) # vertical wind turbine for the roofs, 16 high
    a.cyl((0,0,0),(0,0,15.6),.4,'white',6)
    for k in range(3):
        an = rad(120*k); P = [(math.cos(an+t*1.5)*3,math.sin(an+t*1.5)*3,5+t*9) for t in (0,.33,.67,1)]
        for p, q in zip(P,P[1:]): 
            w = lambda v, d: (v[0]*(1+d),v[1]*(1+d),v[2]); f = [w(p,-.14),w(q,-.14),w(q,.14),w(p,.14)]; a.faces([f,f[::-1]],'mint',None,.05)
        for z, p in ((5,P[0]),(14,P[3])): a.tube([(0,0,z),p],.14,'brass',3,caps=(0,0))
    return a
def column_edge(): return column('ColumnEdge', (90,150,30)) # at the pool: arms only to the back (+Y)
def lantern():
    a = Asset('Lantern', 37); a.floor = False # hangs from the origin, 12 long
    a.cyl((0,0,-6),(0,0,0),.12,'brass',4,caps=(0,0)); a.lathe([(0,-6),(1.7,-6.5),(2.4,-7.3)],'wood',8); a.lathe([(1.5,-10.9),(0,-11.4)][::-1],'wood',8)
    for k in range(4): c, s = math.cos(rad(90*k)), math.sin(rad(90*k)); a.tube([(c*2.3,s*2.3,-7.3),(c*2.5,s*2.5,-9),(c*1.5,s*1.5,-10.9)],.14,'brass',3,caps=(0,0))
    a.leaf((0,0,-11.2),(.3,0,-1),2.4,.9,'lime',.2); a.leaf((0,0,-11.2),(-.4,.2,-1),1.9,.8,'leaf',.2)
    a.group('Glow'); a.lathe([(0,-10.9),(1.4,-10.8),(2.2,-9),(2.1,-7.4),(0,-7.2)],'yellow',8); return a
def patch():
    a = Asset('Patch', 38) # flower bed on a lawn, about 13 wide
    for k in range(4): an = rad(90*k+20); a.clump((math.cos(an)*3.4,math.sin(an)*3.0,.7),a.r.uniform(1.5,2.2),GREENS,.2,0,.75)
    for k in range(5): an = rad(72*k); a.leaf((math.cos(an)*.6,math.sin(an)*.6,0),(math.cos(an),math.sin(an),1.1),4.2,1.3,'lime' if k%2 else 'leaf',.3)
    for k in range(9):
        an, q = rad(40*k+a.r.uniform(-12,12)), a.r.uniform(1.8,5.4); x, y, z = math.cos(an)*q, math.sin(an)*q, a.r.uniform(1.9,2.9)
        a.tube([(x*.92,y*.92,0),(x,y,z)],.1,'moss',3,caps=(0,0)); a.clump((x,y,z),a.r.uniform(.5,.72),['pink','yellow','white','orange','violet'][k%5],.12,0,.7)
    return a
def tuft():
    a = Asset('Tuft', 39)
    for k in range(6): an = rad(60*k+a.r.uniform(-15,15)); a.leaf((0,0,0),(math.cos(an),math.sin(an),a.r.uniform(1.2,2.4)),a.r.uniform(2.2,3.6),.7,'lime' if k%2 else 'leaf',.3)
    return a
EXTRA = [column_edge, lantern]
def disc():
    a = Asset('Disc', 40); a.floor = False # round plate, 100 wide, top at 0, no underside. Coloured and paved in Studio
    n = 48; P = [(50*math.cos(2*math.pi*i/n), 50*math.sin(2*math.pi*i/n)) for i in range(n)]
    a.faces([[(x,y,0) for x, y in P]]+[[(*P[i],-.3),(*P[(i+1)%n],-.3),(*P[(i+1)%n],0),(*P[i],0)] for i in range(n)],'cream'); return a
EXTRA3 = [patch]
EXTRA4 = [disc]
EXTRA2 = [homefront, galleryfront, shop, patch, tuft]
FIXED = [planter, solarflower, solartree, pavilion, dome, bench, turbine, patch, tuft] # with the backs of their leaves
ALL = [tree_a, tree_b, tree_c, planter, ledge, vines, column, homefront, galleryfront, shop, solarflower, solartree, pavilion, dome, bench, turbine]
