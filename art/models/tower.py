"""The hotel tower as a few meshes instead of 880 parts. Same outline as before (BuildExterior, scale 8, built around
the middle of the building). New: solar panels between the bright diamonds, three belts of hanging gardens, a lotus crown.
Pieces stay below 2048 studs per side: rows 1-2 (clear glass in front of the floors) and three rings of four rows, each
split into east and west."""
import math
from kit import Asset
S, LEVELS, SEG, Y0, Y1 = 8, 14, 9, 23.5, 640
def size(t):
    s = 1 + .15*math.sin(math.pi*min(t/.9,1))
    if t > .5: s *= math.sqrt(max(0,1-((t-.5)/.52)**2.6))
    return 108*s
def outline(t, side):
    a = size(t); b = a-4; n = 4.4-2.2*min(max((t-.1)/.6,0),1)
    slit = (14+17*math.sin(math.pi*min(max(t,.05),1)))*min(1,a/70); fine = []
    for i in range(201):
        an = math.pi/2-math.pi*i/200; c, s = math.cos(an), math.sin(an); x = a*abs(c)**(2/n)
        if x >= slit: fine.append((side*x, b*math.copysign(1,s)*abs(s)**(2/n)))
    fine = [(side*slit, fine[0][1])]+fine+[(side*slit, fine[-1][1])]
    D = [math.dist(p,q) for p, q in zip(fine,fine[1:])]; tot = sum(D); pts, walked = [fine[0]], 0
    for (p,q), L in zip(zip(fine,fine[1:]), D):
        while len(pts) < SEG and walked+L >= tot/SEG*len(pts):
            k = (tot/SEG*len(pts)-walked)/L; pts.append((p[0]+(q[0]-p[0])*k, p[1]+(q[1]-p[1])*k))
        walked += L
    return pts+[fine[-1]]
def V(p, y): return (p[0]*S, -p[1]*S, y*S)          # Roblox z -> Blender -y ... see tower_piece
def lerp(p, q, k): return tuple(a+(b-a)*k for a, b in zip(p,q))
def sub(p,q): return tuple(a-b for a,b in zip(p,q))
def add(p,d,k=1): return tuple(a+b*k for a,b in zip(p,d))
def unit(v): L = math.sqrt(sum(a*a for a in v)); return tuple(a/L for a in v)
def cross(a,b): return (a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0])

def tower_piece(lo, hi, side, name):
    a = Asset(name, 40+lo); a.floor = False; a.reach = 60; r = a.r
    for level in range(lo, hi+1):
        t0, t1 = (level-1)/LEVELS, level/LEVELS; y0, y1 = Y0+(Y1-Y0)*t0, Y0+(Y1-Y0)*t1
        low, high = outline(t0,side), outline(t1,side); clear = level <= 2
        for k in range(SEG):
            A,B,C,D = V(low[k],y0),V(low[k+1],y0),V(high[k],y1),V(high[k+1],y1)
            q = [A,B,D,C]; mid = tuple(sum(p[i] for p in q)/4 for i in range(3)); n = unit(cross(sub(B,A),sub(C,A)))
            if n[0]*mid[0]+n[1]*mid[1] < 0: q.reverse(); n = tuple(-x for x in n)
            even = (k+level)%2 == 0
            if clear:
                a.group('Clear'); a.faces([q,q[::-1]],'aqua')
            else:
                a.group('Body'); a.faces([q],'glassa' if even else 'glassb',None,(-.04,.03,.09)[(k*5+level*3)%3])
            a.group('Body'); P, Q = (A,D) if even else (B,C)
            a.tube([add(P,n,7),add(Q,n,7)],7 if not clear else 5,'shell',3,caps=(0,0),smooth=False)
            if not clear:
                w = min(math.dist(A,B),math.dist(C,D),272)*.3; u = unit(sub(B,A)); v = unit(cross(n,u)); c0 = add(mid,n,18)
                d = [add(c0,u,-w),add(c0,v,-w),add(c0,u,w),add(c0,v,w)]
                nn = cross(sub(d[1],d[0]),sub(d[2],d[0])); d = d if sum(x*y for x,y in zip(nn,n)) > 0 else d[::-1]
                if even: a.group('Diamond'); a.faces([d],'aqua')
                else:
                    a.group('Body'); a.faces([d],'solar',None,-.05)
                    for f in (-.33,.33): 
                        e0, e1 = add(add(c0,n,3),u,w*f), add(add(c0,n,3),u,w*f); h = w*.62; tt = 3
                        s4 = [add(add(e0,v,-h),u,-tt),add(add(e0,v,-h),u,tt),add(add(e0,v,h),u,tt),add(add(e0,v,h),u,-tt)]
                        nn = cross(sub(s4[1],s4[0]),sub(s4[2],s4[0])); a.faces([s4 if sum(x*y for x,y in zip(nn,n))>0 else s4[::-1]],'sky')
        for k in (0,SEG):
            a.group('Edge'); a.tube([V(low[k],y0),V(high[k],y1)],4 if clear else 13,'aqua',4,caps=(0,0),smooth=False)
        if level in (4,7,10): # hanging garden belt at the foot of this row
            a.group('Body')
            for k in range(SEG):
                A, B = V(low[k],y0), V(low[k+1],y0); o = unit((A[0]+B[0],A[1]+B[1],0)); L = math.dist(A,B); u = unit(sub(B,A))
                p = [A,B,add(B,o,70),add(A,o,70)]; f = [(p[i][0],p[i][1],p[i][2]-14) for i in range(4)]
                top = p if cross(sub(p[1],p[0]),sub(p[2],p[0]))[2] > 0 else p[::-1]
                bot = [(x,y,z-28) for x,y,z in top][::-1]; a.faces([top],'moss'); a.faces([bot],'wood')
                fr = [add(A,o,70),add(B,o,70)]; ff = [fr[0],fr[1],(fr[1][0],fr[1][1],fr[1][2]-28),(fr[0][0],fr[0][1],fr[0][2]-28)]
                nn = cross(sub(ff[1],ff[0]),sub(ff[2],ff[0])); a.faces([ff if nn[0]*o[0]+nn[1]*o[1] > 0 else ff[::-1]],'cream')
                m = max(2,round(L/95))
                for i in range(m): c = add(add(A,u,L*(i+.5)/m),o,38); a.clump((c[0],c[1],c[2]+22),(r.uniform(44,62),r.uniform(30,38),r.uniform(34,58)),['leaf','moss','lime'],.18,0)
                for i in range(m): c = add(add(A,u,L*(i+.3)/m),o,73); w, L2 = r.uniform(12,22), r.uniform(50,130); g = [add(c,u,-w),add(c,u,w),(c[0],c[1],c[2]-L2)]; nn = cross(sub(g[1],g[0]),sub(g[2],g[0])); a.faces([g if nn[0]*o[0]+nn[1]*o[1]>0 else g[::-1]],['leaf','moss'][i%2])
        if hi == LEVELS and level == LEVELS: # lotus crown, one half per side
            a.group('Body')
            R = size(1)*S
            for k in range(7):
                an = -math.pi/2+math.pi*(k+.5)/7; c, s = math.cos(an)*side, math.sin(an)
                a.leaf((c*R*.7,s*R*.7,Y1*S-40),(c*.62,s*.62,1),440 if k%2 else 340,190,'solar2' if k%2 else 'solar',.3,up=(c,s,0),bias=.05)
                a.leaf((c*R*.45,s*R*.45,Y1*S-20),(c*.35,s*.35,1),330,120,'gold',.25,up=(c,s,0))
            a.group('Diamond'); a.lathe([(0,Y1*S-60),(R*.42,Y1*S-20),(R*.3,Y1*S+110),(0,Y1*S+190)],'aqua',8) if side == 1 else None
    return a
def atrium(lo, hi, name):
    """Golden glass behind the two slits, dark floors and sky gardens."""
    a = Asset(name, 60+lo); a.floor = False; a.reach = 40
    for level in range(lo, hi+1):
        t0, t1 = (level-1)/LEVELS, level/LEVELS; y0, y1 = Y0+(Y1-Y0)*t0, Y0+(Y1-Y0)*t1; l0, l1 = outline(t0,1), outline(t1,1)
        for k in (0,SEG):
            z0, z1 = l0[k][1], l1[k][1]; sg = math.copysign(1,z0); w0, w1 = l0[k][0]+4, l1[k][0]+4
            q = [V((-w0,z0-sg*9),y0),V((w0,z0-sg*9),y0),V((w1,z1-sg*9),y1),V((-w1,z1-sg*9),y1)]
            a.group('Atrium'); a.faces([q if sg>0 else q[::-1]],'gold')
            a.group('Body')
            for f in (0,1):
                k2 = (f+.5)/2; y = y0+(y1-y0)*k2; z = z0+(z1-z0)*k2-sg*5; w = (w0+(w1-w0)*k2)-3.5; c = V((0,z),y)
                a.box(c,(w*2*S,8*S,14),'wood')
                if 5 <= level <= 11:
                    x = (-1 if f==0 else 1)*w*.35*S
                    for d in (-.3,.05,.4): a.clump((x+d*w*S,c[1]-sg*12,c[2]+26),(w*S*.2,26,30),['leaf','moss','lime'],.18,0)
    return a
PIECES = []
for i, (lo, hi) in enumerate(((1,2),(3,6),(7,10),(11,14))):
    for s, n in ((-1,'W'),(1,'E')): PIECES.append((lambda lo=lo,hi=hi,s=s,nm=f'Tower{i}{n}': tower_piece(lo,hi,s,nm)))
    if i: PIECES.append((lambda lo=lo,hi=hi,nm=f'TowerCore{i}': atrium(lo,hi,nm)))
