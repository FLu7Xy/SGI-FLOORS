import sys, math, importlib; sys.path.insert(0,'/home/claude/art')
import kit
from mathutils import Vector
NEON = {'Glow':(255,206,110),'Cyan':(110,232,226),'Pink':(255,150,215),'Water':(110,205,232),'Sky':(150,214,236),'Shell':(150,220,240)}
def sheet(assets, path, cols=3, cell=520, views=((-35,18),), hole=False, glow=(255,70,60), samples=16, dummies=True, pad=1.25, tex='/home/claude/art/palette.png'):
    """One tile per asset and view: rendered separately, then put on a sheet."""
    from PIL import Image, ImageDraw
    tiles = []
    for mk in assets:
        for az, el in (views(mk) if callable(views) else views):
            kit.reset(); kit.scene(cell, cell, samples)
            a = mk() if callable(mk) else mk
            obs = kit.build(a, glow=('Glow','Eye','Glass','Cyan','Pink','Water','Sky','Shell'), rays=24); m, g = kit.materials(tex, glow, hole)
            neon = {k: kit.materials(tex, c)[1] for k, c in NEON.items() if k in obs}
            pts = []
            for gn, ob in obs.items():
                ob.data.materials.append(neon.get(gn, g) if ob['glow'] else m); pts += [v.co.copy() for v in ob.data.vertices]
            lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
            if dummies:
                d = kit.dummy(hi.x+2.2, lo.y); 
                for ob in kit.build(d, rays=4).values(): ob.data.materials.append(m)
            kit.ground()
            c = (lo+hi)/2; size = (hi-lo).length*pad
            A, E = math.radians(az), math.radians(el); d = Vector((math.sin(A)*math.cos(E), -math.cos(A)*math.cos(E), math.sin(E)))
            kit.camera(c+d*size*4, c, ortho=size)
            kit.render('/tmp/_t.png'); im = Image.open('/tmp/_t.png').convert('RGB')
            ImageDraw.Draw(im).text((8,8), f"{a.name}  {kit.tris(a)} tris  {(hi-lo).x:.1f}x{(hi-lo).y:.1f}x{(hi-lo).z:.1f}", fill=(0,0,0)); tiles.append(im)
    rows = math.ceil(len(tiles)/cols); W = Image.new('RGB',(cols*cell, rows*cell))
    for i, t in enumerate(tiles): W.paste(t,((i%cols)*cell,(i//cols)*cell))
    W.save(path, quality=88)
if __name__ == '__main__':
    import robots; sheet(robots.ALL, 'out/robots1.jpg')
    print({f.__name__: {g: kit.tris(a,g) for g in a.groups} for f in robots.ALL for a in [f()]})
