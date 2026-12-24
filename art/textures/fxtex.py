"""Effect textures of SGI FLOORS: python3 fxtex.py -> out/fx/*.png. Drawn with cairo and numpy.
orb = star cloud inside a glass ball, holo = blueprint panel (upright on a Beam: top = Attachment0),
leaf and butterfly = 2 x 2 flipbooks. Saving as in SFA's sfa_itemfx_tex.py: clear texels keep a light colour."""
import cairocffi as cairo, numpy as np, cv2, math
OUT = 'out/fx/'
def surf(w, h): s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h); return s, cairo.Context(s)
def arr(s): return np.frombuffer(bytes(s.get_data()), np.uint8).reshape(s.get_height(), s.get_width(), 4).astype(np.float32)/255
def save(name, a, clear=(1, 1, 1)):      # premultiplied BGRA -> straight
    al = np.clip(a[..., 3:], 0, 1); rgb = np.where(al > 1e-3, a[..., :3]/np.maximum(al, 1e-3), np.array(clear, np.float32))
    cv2.imwrite(OUT+name+'.png', (np.clip(np.concatenate([rgb, al], 2), 0, 1)*255+.5).astype(np.uint8))
def halo(a, r, k): return a + cv2.GaussianBlur(a, (0, 0), r)*k*(1-a[..., 3:])
def noise(r, n, c): return cv2.resize(r.random((c+3, c+3)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC)
def fbm(r, n, c, o=5): return sum(noise(r, n, c*2**i)*.5**i for i in range(o))/sum(.5**i for i in range(o))
def orb():
    n = 512; r = np.random.default_rng(8); y, x = (np.mgrid[0:n, 0:n].astype(np.float32)-n/2+.5)/(n/2); q = np.hypot(x, y); th = np.arctan2(y, x)
    f, g = fbm(r, n, 4), fbm(r, n, 3); sw = th+1.3*q       # a very slow swirl, clouds and no arms
    f = cv2.remap(f, (n/2+np.cos(sw)*q*n/2*.95).astype(np.float32), (n/2+np.sin(sw)*q*n/2*.95).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    cloud = np.clip((f-.42)*3.4, 0, 1)**1.2; body = np.clip(1-(q/.93)**5, 0, 1); rim = np.exp(-((q-.84)/.055)**2)
    al = np.clip(.20+.62*cloud+.35*np.exp(-(q/.34)**2), 0, 1)*body+rim*.38; col = np.zeros((n, n, 3), np.float32)
    a, b, c = np.array((255, 128, 34))/255, np.array((255, 214, 96))/255, np.array((255, 246, 226))/255       # BGR: deep blue, cyan, near white
    k = np.clip(cloud*1.1+.25*np.exp(-(q/.4)**2), 0, 1)[..., None]; col = a*(1-k)+b*k; col = col*(1-rim[..., None]*.6)+b*rim[..., None]*.6
    s, cx = surf(n, n)
    for i in range(90):
        t, d = r.uniform(0, 2*math.pi), math.sqrt(r.random())*.80; R = r.choice([1.3, 1.8, 2.6, 4.2], p=[.45, .3, .18, .07])
        cx.arc(n/2*(1+math.cos(t)*d), n/2*(1+math.sin(t)*d), R, 0, 7); cx.set_source_rgba(1, 1, 1, r.uniform(.6, 1)); cx.fill()
    st = halo(arr(s), 4, 1.5)[..., 3:]; col = col*(1-st)+c*st; al = np.maximum(np.clip(al, 0, 1), st[..., 0])
    save('orb', np.concatenate([col*al[..., None], al[..., None]], 2).astype(np.float32), (1, .7, .3))
def holo():
    w, h = 512, 384; s, c = surf(w, h); B = lambda a: c.set_source_rgba(.62, .97, 1, a); r = np.random.default_rng(4)
    def rr(x, y, W, H, R): c.new_sub_path(); [c.arc(*p) for p in ((x+W-R, y+R, R, -math.pi/2, 0), (x+W-R, y+H-R, R, 0, math.pi/2), (x+R, y+H-R, R, math.pi/2, math.pi), (x+R, y+R, R, math.pi, 1.5*math.pi))]; c.close_path()
    rr(14, 14, w-28, h-28, 16); c.set_source_rgba(.30, .82, .95, .17); c.fill_preserve(); B(.75); c.set_line_width(3); c.stroke()
    for x, y, a in ((14, 14, 1), (w-14, 14, 1), (14, h-14, 1), (w-14, h-14, 1)):
        c.set_line_width(7); B(1); u, v = (1 if x < w/2 else -1), (1 if y < h/2 else -1); c.move_to(x+u*46, y); c.line_to(x+u*14, y); c.move_to(x, y+v*14); c.line_to(x, y+v*46); c.stroke()
    X, Y = 154, 200                                        # a gauge like a flower
    for R, W, a0, a1, al in ((92, 4, 0, 6.3, .8), (80, 11, .3, 3.6, .9), (80, 11, 4.0, 5.6, .5), (60, 2.5, 0, 6.3, .7), (30, 6, 0, 6.3, .95)): c.new_sub_path(); c.arc(X, Y, R, a0, a1); c.set_line_width(W); B(al); c.stroke()
    for i in range(12):
        t = i*math.pi/6; c.move_to(X+math.cos(t)*34, Y+math.sin(t)*34); c.curve_to(X+math.cos(t-.28)*48, Y+math.sin(t-.28)*48, X+math.cos(t-.1)*56, Y+math.sin(t-.1)*56, X+math.cos(t)*58, Y+math.sin(t)*58)
        c.curve_to(X+math.cos(t+.1)*56, Y+math.sin(t+.1)*56, X+math.cos(t+.28)*48, Y+math.sin(t+.28)*48, X+math.cos(t)*34, Y+math.sin(t)*34); B(.55 if i % 2 else .85); c.fill()
    c.arc(X, Y, 11, 0, 7); B(1); c.fill()
    for i, L in enumerate((190, 150, 176, 96)): c.rectangle(280, 62+i*20, L, 8); B(.9 if not i else .55); c.fill()
    for i in range(9): H = r.uniform(18, 74); c.rectangle(280+i*21, 236-H, 13, H); B(.8 if i % 3 else 1); c.fill()
    c.move_to(280, 318); [c.line_to(280+i*19, 318-r.uniform(4, 46)) for i in range(1, 11)]; c.set_line_width(4); B(1); c.stroke()
    c.rectangle(280, 246, 190, 2); B(.8); c.fill(); c.rectangle(280, 324, 190, 2); c.fill()
    for i in range(3): c.arc(60+i*26, 326, 7, 0, 7); B(1 if i == 0 else .5); c.fill()
    a = halo(arr(s), 6, .7); a[1::4] *= .80; save('holo', a, (1, .95, .7))   # fine scan lines
def leaf():
    s, c = surf(512, 512); r = np.random.default_rng(2)
    for n, (rot, sx, col) in enumerate(((.3, 1, (.66, .86, .30)), (1.5, .62, (.52, .78, .26)), (2.6, .9, (.92, .76, .30)), (-.7, .4, (.60, .84, .34)))):
        c.save(); c.translate(128+256*(n % 2), 128+256*(n//2)); c.rotate(rot); c.scale(sx, 1)
        for side, k in ((-1, .82), (1, 1.08)):
            c.move_to(0, -92); c.curve_to(side*62, -50, side*58, 36, 0, 88); c.close_path(); c.set_source_rgba(*[min(v*k, 1) for v in col], 1); c.fill()
        c.set_source_rgba(1, 1, .8, .75); c.set_line_width(5); c.move_to(0, -80); c.line_to(0, 112); c.stroke(); c.set_line_width(3)
        for i in range(4):
            for q in (-1, 1): c.move_to(0, -48+i*30); c.line_to(q*34, -66+i*30); c.stroke()
        c.restore()
    save('leaf', arr(s), (.35, .8, .6))
def butterfly():
    s, c = surf(512, 512)
    for n, open_ in enumerate((1, .62, .20, .62)):
        c.save(); c.translate(128+256*(n % 2), 128+256*(n//2)); c.rotate(-.18)
        for q in (-1, 1):
            c.save(); c.scale(q*open_, 1)
            def wing(k, col):
                c.move_to(3, -6); c.curve_to(26*k, -96*k, 104*k, -92*k, 96*k, -34*k); c.curve_to(92*k, -6*k, 48*k, 4*k, 3, 6); c.close_path(); c.set_source_rgba(*col); c.fill()
                c.move_to(3, 2); c.curve_to(58*k, 4*k, 82*k, 34*k, 60*k, 70*k); c.curve_to(42*k, 92*k, 14*k, 60*k, 3, 14); c.close_path(); c.set_source_rgba(*col); c.fill()
            wing(1, (.10, .26, .62, 1)); wing(.84, (.22, .66, 1, 1)); wing(.52, (.70, .96, 1, 1))
            for x, y in ((74, -58), (84, -40), (52, 58)): c.arc(x, y, 5, 0, 7); c.set_source_rgba(1, 1, 1, .95); c.fill()
            c.restore()
        c.set_source_rgba(.06, .10, .22, 1); c.set_line_width(9); c.set_line_cap(1); c.move_to(0, -24); c.line_to(0, 40); c.stroke(); c.set_line_width(3); c.move_to(0, -24); c.curve_to(-4, -44, -12, -52, -20, -56); c.move_to(0, -24); c.curve_to(4, -44, 12, -52, 20, -56); c.stroke(); c.restore()
    save('butterfly', halo(arr(s), 9, .55), (1, .75, .4))
def mist():
    """2 x 2 wide soft wisps. Every cell is really empty at its border, or big sprites show straight edges."""
    n = 256; out = np.zeros((2*n, 2*n, 4), np.float32); y, x = (np.mgrid[0:n, 0:n].astype(np.float32)-n/2+.5)/(n/2)
    for k in range(4):
        r = np.random.default_rng(60+k); f = fbm(r, n, 3); g = cv2.resize(r.random((8, 4)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC)
        q = np.clip(1-np.hypot(x/.94, y/.94), 0, 1); fade = q*q*(3-2*q); al = np.clip((f*.75+g*.25-.28)*1.9, 0, 1)*fade
        al *= np.clip((1-np.maximum(np.abs(x), np.abs(y)))/.12, 0, 1); al = cv2.GaussianBlur(al, (0, 0), 3); al[[0, 1, -2, -1]] = 0; al[:, [0, 1, -2, -1]] = 0
        out[(k//2)*n:(k//2)*n+n, (k%2)*n:(k%2)*n+n] = al[..., None]
    save('mist', out)
if __name__ == '__main__':
    orb(); holo(); leaf(); butterfly(); mist(); tiles = []
    for bg in ((38, 30, 26), (214, 224, 232)):
        for f in ('orb', 'holo', 'leaf', 'butterfly'):
            a = cv2.imread(OUT+f+'.png', -1).astype(np.float32); a = cv2.resize(a, (400, 400*a.shape[0]//a.shape[1]), interpolation=cv2.INTER_AREA); t = np.zeros((400, 400, 3), np.float32)+np.array(bg); o = (400-a.shape[0])//2
            k = a[..., 3:]/255; t[o:o+a.shape[0]] = t[o:o+a.shape[0]]*(1-k)+a[..., :3]*k; tiles.append(t)
    cv2.imwrite(OUT+'_sheet.jpg', np.concatenate([np.concatenate(tiles[:4], 1), np.concatenate(tiles[4:], 1)], 0))
