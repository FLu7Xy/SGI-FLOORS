"""SGI FLOORS model kit: low-poly pieces -> one mesh per group, all sharing one small colour texture.
1 unit = 1 stud, front = -Y, up = Z, origin = floor centre. Shading (ambient occlusion, height) is baked into the
UVs: every swatch of the palette is a dark-to-light ramp, so it costs no triangles and no extra texture."""
import bpy, math, random
import numpy as np
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

# ---------------------------------------------------------------- palette
PALETTE = dict(
    cream=(240,230,208), white=(246,244,236), glassb=(112,184,198), clay=(204,112,74), rust=(160,78,52),
    wood=(168,112,66), darkwood=(112,72,46), brass=(222,168,72), gold=(250,204,92), dark=(50,58,66),
    steel=(120,134,142), black=(32,36,44), leaf=(92,156,66), lime=(152,196,76), moss=(54,112,62),
    deep=(34,82,58), teal=(48,150,146), aqua=(112,206,204), solar=(36,64,128), solar2=(70,118,190),
    pink=(240,132,160), violet=(142,92,184), plum=(92,54,120), yellow=(252,214,88), red=(214,68,56),
    orange=(238,140,54), glassa=(92,166,184), soil=(86,62,48), sky=(150,208,232), mint=(176,220,180),
    bark=(124,90,64), shell=(222,226,214))
NAMES = list(PALETTE)
EVERGREEN = dict( # second texture: section 1 interior
    timber=(180,118,68), timber2=(140,88,52), timber3=(212,156,98), bark=(134,94,62), bark2=(100,70,48), bamboo=(214,190,96),
    bamboo2=(158,176,84), stone=(182,170,152), stone2=(146,138,126), stone3=(214,204,184), cream=(242,232,210), white=(248,246,238),
    dark=(54,56,60), black=(34,36,42), leaf=(98,176,58), lime=(164,212,76), moss=(60,132,58), deep=(38,96,54),
    aqua=(96,214,208), teal=(44,148,144), water=(76,176,214), solar=(36,58,120), solar2=(66,112,194), pink=(246,136,172),
    violet=(162,106,216), lilac=(208,172,242), orange=(242,144,62), yellow=(254,216,94), red=(222,74,58), clay=(208,118,80),
    brass=(226,172,78), banner=(58,118,64))
def use(palette):
    PALETTE.clear(); PALETTE.update(palette); NAMES[:] = list(palette); assert len(NAMES) == 32
COLS, ROWS, TILE_W, TILE_H = 8, 4, 32, 64

def palette_image(path):
    from PIL import Image
    img = np.zeros((ROWS*TILE_H, COLS*TILE_W, 3), np.float64)
    for i, n in enumerate(NAMES):
        c = np.array(PALETTE[n], float)
        cx, cy = i % COLS, i // COLS
        for y in range(TILE_H):
            v = 1 - (y+.5)/TILE_H           # 1 = top of tile = light
            if v < .62:                      # shade: darker and a little cooler
                k = v/.62; f = .36 + .64*k**.9
                col = c*f*np.array([1-.10*(1-k), 1-.03*(1-k), 1+.10*(1-k)])
            else:                            # light: toward warm white
                k = (v-.62)/.38; col = c + (np.array([255,252,238])-c)*.42*k
            img[cy*TILE_H+y, cx*TILE_W:(cx+1)*TILE_W] = col
    Image.fromarray(np.clip(img,0,255).astype('uint8')).save(path)

def swatch_uv(color, v):
    i = NAMES.index(color); cx, cy = i % COLS, i // COLS
    v = min(max(v, .03), .97)
    return ((cx+.5)/COLS, 1-(cy + (1-v))/ROWS)

# ---------------------------------------------------------------- pieces
class Asset:
    """Faces per group: (points, colour, smooth, bias). Everything is convex or closed."""
    def __init__(self, name, seed=1):
        self.name, self.groups, self.r = name, {}, random.Random(seed)
        self.M = Matrix.Identity(4); self.g = 'Body'; self.stack = []
        self.floor = True
    def group(self, g): self.g = g; return self
    def push(self, m): self.stack.append(self.M.copy()); self.M = self.M @ m
    def pop(self): self.M = self.stack.pop()
    def faces(self, polys, color, smooth=None, bias=0.0):
        out = self.groups.setdefault(self.g, [])
        for k, p in enumerate(polys):
            pts = [self.M @ Vector(q) for q in p]
            col = color[k % len(color)] if isinstance(color, list) else color
            b = bias[k] if isinstance(bias, list) else bias
            if self.M.determinant() < 0: pts.reverse()
            out.append((pts, col, smooth, b))

    def box(self, c, s, color, rot=(0,0,0), taper=(1,1), ch=0, shift=(0,0), hide='', bias=0):
        """taper = size of the top against the bottom. ch = chamfer. hide: letters of faces not built (bt)."""
        hx, hy, hz = s[0]/2, s[1]/2, s[2]/2
        T = Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4()
        self.push(T)
        def ring(z, inset, tx, ty, sx, sy):
            return [(sx+x*(hx*tx-inset), sy+y*(hy*ty-inset), z) for x, y in ((-1,-1),(1,-1),(1,1),(-1,1))]
        if ch <= 0:
            a, b = ring(-hz,0,1,1,0,0), ring(hz,0,*taper,*shift)
            f = [[a[i], a[(i+1)%4], b[(i+1)%4], b[i]] for i in range(4)]
            if 't' not in hide: f.append(b)
            if 'b' not in hide: f.append(a[::-1])
            self.faces(f, color, None, bias)
        else:
            # rounded in plan (8 sides) with a sloped lighter edge at the top and bottom
            def oct_(z, tx, ty, sx, sy, inset):
                X, Y = hx*tx-inset, hy*ty-inset; k = ch
                return [(sx+x, sy+y, z) for x, y in ((-X+k,-Y),(X-k,-Y),(X,-Y+k),(X,Y-k),(X-k,Y),(-X+k,Y),(-X,Y-k),(-X,-Y+k))]
            a0, a1 = oct_(-hz,1,1,0,0,ch*.8), oct_(-hz+ch*.8,1,1,0,0,0)
            b1, b0 = oct_(hz-ch*.8,*taper,*shift,0), oct_(hz,*taper,*shift,ch*.8)
            f, bi = [], []
            for lo, hi, e in ((a0,a1,-.05),(a1,b1,0),(b1,b0,.22)):
                for i in range(8):
                    j = (i+1)%8; f.append([lo[i],lo[j],hi[j],hi[i]]); bi.append(e if e else (.14 if i%2 else 0))
            if 't' not in hide: f.append(b0); bi.append(.04)
            if 'b' not in hide: f.append(a0[::-1]); bi.append(0)
            self.faces(f, color, None, bi)
        self.pop()

    def tube(self, pts, radii, color, n=8, caps=(1,1), smooth=True, squash=1, bias=0, twist=0):
        pts = [Vector(p) for p in pts]
        if not isinstance(radii, (list, tuple)): radii = [radii]*len(pts)
        rings = []; ref = None
        for i, p in enumerate(pts):
            d = (pts[min(i+1,len(pts)-1)]-pts[max(i-1,0)]).normalized()
            if ref is None: ref = Vector((0,0,1)) if abs(d.z) < .9 else Vector((0,-1,0))
            u = (ref - d*ref.dot(d)).normalized(); w = d.cross(u); ref = u
            rings.append([p + (u*math.cos(a)*squash + w*math.sin(a))*radii[i]
                          for a in [2*math.pi*(k+.5)/n + twist*i for k in range(n)]])
        f = []
        for a, b in zip(rings, rings[1:]):
            for k in range(n):
                j = (k+1)%n
                if (b[k]-b[j]).length < 1e-5: f.append([a[k],a[j],b[j]])
                elif (a[k]-a[j]).length < 1e-5: f.append([a[k],b[j],b[k]])
                else: f.append([a[k],a[j],b[j],b[k]])
        self.faces(f, color, 40 if smooth else None, bias)
        if caps[0] and radii[0] > 1e-4: self.faces([rings[0][::-1]], color, None, bias)
        if caps[1] and radii[-1] > 1e-4: self.faces([rings[-1]], color, None, bias)
    def cyl(self, a, b, r, color, n=12, r2=None, **k): self.tube([a,b],[r, r if r2 is None else r2], color, n, **k)

    def lathe(self, prof, color, n=12, c=(0,0,0), rot=(0,0,0), smooth=True, bias=0, arc=None):
        """prof: (radius, height) from the bottom up; closed when it starts and ends at radius 0."""
        self.push(Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4())
        R = [[(r*math.cos(2*math.pi*(k+.5)/n), r*math.sin(2*math.pi*(k+.5)/n), z) for k in range(n)] for r, z in prof]
        for i in range(len(prof)-1):
            f = []
            for k in range(n):
                j = (k+1)%n
                if prof[i+1][0] < 1e-5 and prof[i][0] < 1e-5: continue
                if prof[i+1][0] < 1e-5: f.append([R[i][k],R[i][j],R[i+1][0]])
                elif prof[i][0] < 1e-5: f.append([R[i][0],R[i+1][j],R[i+1][k]])
                else: f.append([R[i][k],R[i][j],R[i+1][j],R[i+1][k]])
            self.faces(f, color[i % len(color)] if isinstance(color, list) else color, 40 if smooth else None, bias)
        self.pop()
    def ball(self, c, r, color, n=10, m=5, rot=(0,0,0), **k):
        r = (r,r,r) if not isinstance(r, (tuple,list)) else r
        self.push(Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Diagonal((*r,1)))
        self.lathe([(max(math.sin(math.pi*i/m),0) if 0<i<m else 0, -math.cos(math.pi*i/m)) for i in range(m+1)], color, n, **k)
        self.pop()
    def torus(self, c, R, r, color, n=16, m=6, rot=(0,0,0), smooth=True):
        self.push(Matrix.Translation(c) @ Euler(rot).to_matrix().to_4x4())
        P = [[((R+r*math.cos(b))*math.cos(a),(R+r*math.cos(b))*math.sin(a),r*math.sin(b))
              for b in [2*math.pi*(j+.5)/m for j in range(m)]] for a in [2*math.pi*i/n for i in range(n)]]
        self.faces([[P[i][j],P[(i+1)%n][j],P[(i+1)%n][(j+1)%m],P[i][(j+1)%m]] for i in range(n) for j in range(m)],
                   color, 40 if smooth else None)
        self.pop()

    def clump(self, c, r, color, jitter=.16, sub=1, squash=.8, bias=0):
        """Faceted bush: icosphere, 20 or 80 faces."""
        t = (1+5**.5)/2
        v = [Vector(p).normalized() for p in ((-1,t,0),(1,t,0),(-1,-t,0),(1,-t,0),(0,-1,t),(0,1,t),(0,-1,-t),(0,1,-t),(t,0,-1),(t,0,1),(-t,0,-1),(-t,0,1))]
        F = [(0,11,5),(0,5,1),(0,1,7),(0,7,10),(0,10,11),(1,5,9),(5,11,4),(11,10,2),(10,7,6),(7,1,8),(3,9,4),(3,4,2),(3,2,6),(3,6,8),(3,8,9),(4,9,5),(2,4,11),(6,2,10),(8,6,7),(9,8,1)]
        for _ in range(sub):
            cache, G = {}, []
            def mid(a, b):
                k = (min(a,b),max(a,b))
                if k not in cache: v.append(((v[a]+v[b])/2).normalized()); cache[k] = len(v)-1
                return cache[k]
            for a, b, d in F:
                x, y, z = mid(a,b), mid(b,d), mid(d,a); G += [(a,x,z),(b,y,x),(d,z,y),(x,y,z)]
            F = G
        r = (r,r,r*squash) if not isinstance(r,(tuple,list)) else r
        q = [Vector((p.x*r[0],p.y*r[1],p.z*r[2]))*(1+self.r.uniform(-jitter,jitter))+Vector(c) for p in v]
        cols = color if isinstance(color, list) else [color]
        self.faces([[q[i] for i in f] for f in F], [self.r.choice(cols) for _ in F], None,
                   [bias+self.r.uniform(-.06,.08) for _ in F])

    def leaf(self, p, d, L, W, color, bend=.25, thick=.0, up=(0,0,1), bias=0, two=True):
        """Folded leaf from p along d. Two-sided (8 tris) because Roblox draws one side only."""
        p, d = Vector(p), Vector(d).normalized(); up = Vector(up)
        s = d.cross(up); s = (s if s.length > .05 else Vector((1,0,0))).normalized(); n = s.cross(d).normalized()
        a = p; m = p + d*L*.45 + n*L*bend*.5; t = p + d*L - n*L*bend*.35
        l, r = m - s*W/2 - n*W*.18, m + s*W/2 - n*W*.18
        f = [[a,r,m],[a,m,l],[m,r,t],[m,t,l]]
        self.faces(f, color, None, [bias+.05,bias-.05,bias+.12,bias+.02])
        if two: self.faces([q[::-1] for q in f], color, None, bias-.12)

    def prism(self, poly, y0, y1, color, bias=0, back=True):
        """Outline in X/Z (counter-clockwise seen from the front), extruded from y0 (front) to y1."""
        f = [[(x,y0,z) for x, z in poly]]
        if back: f.append([(x,y1,z) for x, z in poly][::-1])
        for i in range(len(poly)):
            (x,z),(u,w) = poly[i], poly[(i+1)%len(poly)]
            f.append([(x,y0,z),(x,y1,z),(u,y1,w),(u,y0,w)])
        self.faces(f, color, None, bias)
    def arch(self, x, z, w, h, n=6):
        """Outline of an arched opening: bottom left, bottom right, then the round top."""
        r = w/2; k = min(r, h*.6)
        return [(x-r,z),(x+r,z)] + [(x+r*math.cos(a), z+h-k+k*math.sin(a)) for a in [math.pi*i/n for i in range(n+1)]]
    def arch_frame(self, x, z, w, h, t, y0, y1, color, n=6):
        o, i = self.arch(x, z, w+2*t, h+t, n), self.arch(x, z, w, h, n)
        o, i = o[1:]+o[:1], i[1:]+i[:1]          # start at the bottom right, end at the bottom left
        f = []
        for a in range(len(o)-1):
            A,B,Cc,D = o[a],o[a+1],i[a+1],i[a]
            P = lambda q,y: (q[0],y,q[1])
            f += [[P(A,y0),P(B,y0),P(Cc,y0),P(D,y0)],[P(B,y0),P(A,y0),P(A,y1),P(B,y1)],[P(D,y0),P(Cc,y0),P(Cc,y1),P(D,y1)]]
        self.faces(f, color)

# ---------------------------------------------------------------- mesh building
def tris(asset, g=None):
    return sum(len(f[0])-2 for k, fs in asset.groups.items() if g in (None,k) for f in fs)

def _dirs(n):
    out = []
    for i in range(n):
        z = 1-(i+.5)/n; a = i*2.399963; r = math.sqrt(1-z*z)
        out.append((r*math.cos(a), r*math.sin(a), z))
    return out

def build(asset, glow=('Glow',), rays=40, collection=None):
    """Creates one object per group. Returns {group: object}."""
    allv, allf = [], []
    for g, fs in asset.groups.items():
        for pts, *_ in fs:
            allf.append(list(range(len(allv), len(allv)+len(pts)))); allv += pts
    zs = [v.z for v in allv]; z0, z1 = min(zs), max(zs)
    ext = max((max(v[i] for v in allv)-min(v[i] for v in allv)) for i in range(3))
    if asset.floor:
        k = len(allv); allv += [Vector(p) for p in ((-999,-999,z0-.02),(999,-999,z0-.02),(999,999,z0-.02),(-999,999,z0-.02))]; allf.append([k,k+1,k+2,k+3])
    tree = BVHTree.FromPolygons(allv, allf)
    dirs, reach = _dirs(rays), min(ext*.35, getattr(asset,'reach',9))
    objs = {}
    for g, fs in asset.groups.items():
        verts, polys, uvs, smooth, index = [], [], [], [], {}
        seen = set()
        def vid(p, side=0):
            k = (round(p.x,4),round(p.y,4),round(p.z,4),side)
            if k not in index: index[k] = len(verts); verts.append(p)
            return index[k]
        for pts, col, sm, bias in fs:
            ids = [vid(p) for p in pts]
            if len(set(ids)) < 3: continue
            # the back of a leaf needs its own corners, or validate() throws it away as a double
            if frozenset(ids) in seen: ids = [vid(p,1) for p in pts]
            seen.add(frozenset(ids))
            n = Vector((0,0,0))
            for i in range(len(pts)):
                a, b = pts[i], pts[(i+1)%len(pts)]
                n += Vector(((a.y-b.y)*(a.z+b.z),(a.z-b.z)*(a.x+b.x),(a.x-b.x)*(a.y+b.y)))
            if n.length < 1e-9: continue
            n.normalize(); mid = sum(pts, Vector())/len(pts)
            polys.append(ids); smooth.append(sm)
            if g in glow: uvs += [(.5,.5)]*len(ids); continue
            t = n.cross(Vector((0,0,1)) if abs(n.z) < .9 else Vector((1,0,0))).normalized(); w = n.cross(t)
            def open_(o):
                hit = 0
                for dx, dy, dz in dirs:
                    h = tree.ray_cast(o, t*dx + w*dy + n*dz, reach)
                    if h[0] is not None: hit += 1 - h[3]/reach*.7
                return 1 - hit/rays
            lift = n*.012*max(1,min(ext,200)/20); big = max((p-mid).length for p in pts) > reach*.4
            centre = open_(mid + lift) if big else 0
            for p in pts:
                ao = open_(p.lerp(mid, .1) + lift)
                if big: ao = .35*ao + .65*centre     # a big wall must not go dark because its corners are
                h = (p.z-z0)/max(z1-z0,.01)
                v = .62*(.22 + .78*ao) * (.86+.14*h) + .10*max(n.z,0) - .07*max(-n.z,0) + bias*.55
                uvs.append(swatch_uv(col, v))
        me = bpy.data.meshes.new(f"{asset.name}_{g}"); me.from_pydata(verts, [], polys)
        uv = me.uv_layers.new(name='UVMap'); uv.data.foreach_set('uv', np.array(uvs, np.float32).ravel())
        me.polygons.foreach_set('use_smooth', [s is not None for s in smooth])
        me.validate(); me.update()
        ob = bpy.data.objects.new(f"{asset.name}_{g}", me)
        (collection or bpy.context.scene.collection).objects.link(ob)
        if any(s is not None for s in smooth):
            bpy.context.view_layer.objects.active = ob; ob.select_set(True)
            try: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(42))
            except Exception as e: print('smooth', e)
            for s, poly in zip(smooth, me.polygons):
                if s is None: poly.use_smooth = False
            ob.select_set(False)
        ob['glow'] = g in glow
        objs[g] = ob
    return objs

# ---------------------------------------------------------------- materials and render
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def materials(tex, glow_rgb=(90,240,200), hole=False):
    def make(name):
        m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear()
        return m, nt, nt.nodes.new('ShaderNodeOutputMaterial')
    m, nt, out = make('Palette')
    im = nt.nodes.new('ShaderNodeTexImage'); im.image = bpy.data.images.load(tex); im.interpolation = 'Linear'
    b = nt.nodes.new('ShaderNodeBsdfPrincipled'); b.inputs['Roughness'].default_value = .75
    nt.links.new(im.outputs['Color'], b.inputs['Base Color'])
    if hole:
        e = nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = (1,0,1,1); e.inputs[1].default_value = 3
        geo = nt.nodes.new('ShaderNodeNewGeometry'); mix = nt.nodes.new('ShaderNodeMixShader')
        nt.links.new(geo.outputs['Backfacing'], mix.inputs[0]); nt.links.new(b.outputs[0], mix.inputs[1]); nt.links.new(e.outputs[0], mix.inputs[2]); nt.links.new(mix.outputs[0], out.inputs[0])
    else: nt.links.new(b.outputs[0], out.inputs[0])
    g, nt, out = make('Neon'); e = nt.nodes.new('ShaderNodeEmission')
    e.inputs[0].default_value = (*[(c/255)**2.2 for c in glow_rgb],1); e.inputs[1].default_value = 1.6; nt.links.new(e.outputs[0], out.inputs[0])
    return m, g

def scene(w, h, samples=24):
    s = bpy.context.scene
    import addon_utils; addon_utils.enable('cycles')
    s.render.engine = 'CYCLES'; s.cycles.device = 'CPU'; s.cycles.samples = samples; s.cycles.use_denoising = True
    s.cycles.max_bounces = 3; s.render.resolution_x, s.render.resolution_y = w, h
    s.view_settings.view_transform = 'Standard'; s.render.film_transparent = False
    s.render.image_settings.file_format = 'PNG'
    wd = bpy.data.worlds.new('w'); s.world = wd; wd.use_nodes = True
    wd.node_tree.nodes['Background'].inputs[0].default_value = (.62,.76,.86,1); wd.node_tree.nodes['Background'].inputs[1].default_value = .75
    sun = bpy.data.lights.new('sun','SUN'); sun.energy = 2.6; sun.angle = .1; sun.color = (1,.93,.8)
    o = bpy.data.objects.new('sun', sun); o.rotation_euler = (math.radians(48),0,math.radians(-38)); s.collection.objects.link(o)
def camera(eye, look, ortho=None, lens=50):
    s = bpy.context.scene
    cam = bpy.data.cameras.new('cam'); o = bpy.data.objects.new('cam', cam); s.collection.objects.link(o); s.camera = o
    o.location = eye; o.rotation_euler = (Vector(look)-Vector(eye)).to_track_quat('-Z','Y').to_euler()
    cam.clip_end = 20000
    if ortho: cam.type = 'ORTHO'; cam.ortho_scale = ortho
    else: cam.lens = lens
def ground(size=400, rgb=(.32,.38,.36)):
    me = bpy.data.meshes.new('gr'); k = size; me.from_pydata([(-k,-k,-.03),(k,-k,-.03),(k,k,-.03),(-k,k,-.03)],[],[(0,1,2,3)])
    o = bpy.data.objects.new('gr', me); bpy.context.scene.collection.objects.link(o)
    m = bpy.data.materials.new('gr'); m.use_nodes = True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (*rgb,1); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = 1
    me.materials.append(m); return o
def dummy(x, y=0):
    d = Asset('dummy'); 
    for c, s in (((-.5,0,1),(1,1,2)),((.5,0,1),(1,1,2)),((0,0,3),(2,1,2)),((-1.5,0,3),(1,1,2)),((1.5,0,3),(1,1,2)),((0,0,4.6),(1.2,1.2,1.2))): d.box((c[0]+x,c[1]+y,c[2]), s, 'steel' if 'steel' in NAMES else 'stone2')
    return d
def render(path):
    bpy.context.scene.render.filepath = path; bpy.ops.render.render(write_still=True)
