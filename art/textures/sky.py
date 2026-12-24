"""Golden-hour sky for SGI FLOORS: python3 sky.py -> out/sky/{ft,bk,lf,rt,up,dn}.png (512). Gold in the west (-X, where the
sun stands), dark teal overhead and in the east. The colours are the same on both sides of the X axis and the clouds end before
the edges of a face, so no seam can show, however Studio turns the faces."""
import numpy as np, cv2
N = 512
def lat(r, n=24): return r.random((n, n, n)).astype(np.float32)
def noise3(g, p):              # smooth value noise that repeats every n cells
    n = g.shape[0]; i = np.floor(p).astype(int); f = p-i; f = f*f*(3-2*f); out = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1-f[..., 0])*(f[..., 1] if b else 1-f[..., 1])*(f[..., 2] if c else 1-f[..., 2])
                out = out+w*g[(i[..., 0]+a) % n, (i[..., 1]+b) % n, (i[..., 2]+c) % n]
    return out
r = np.random.default_rng(21); G = [lat(r) for _ in range(6)]
def fbm(p): return sum(noise3(G[k], p*2**k)*.5**k for k in range(6))/sum(.5**k for k in range(6))
def mix(a, b, k): return a*(1-k[..., None])+b*k[..., None]
def ramp(e, stops):
    out = np.zeros(e.shape+(3,), np.float32); xs = [s[0] for s in stops]
    for c in range(3): out[..., c] = np.interp(e, xs, [s[1][c] for s in stops])
    return out
WEST = [(-1, (46, 36, 30)), (-.12, (92, 62, 40)), (0, (255, 190, 104)), (.10, (255, 176, 92)), (.26, (222, 148, 88)), (.5, (118, 116, 100)), (1, (34, 62, 74))]
EAST = [(-1, (34, 32, 34)), (-.12, (48, 48, 50)), (0, (150, 122, 104)), (.10, (124, 110, 104)), (.26, (84, 96, 100)), (.5, (52, 78, 88)), (1, (34, 62, 74))]
def sky(d, side):
    x, y, z = d[..., 0], d[..., 1], d[..., 2]; w = np.clip(.5-.5*x/np.maximum(np.hypot(x, z), 1e-4), 0, 1)**1.5
    c = mix(ramp(y, EAST), ramp(y, WEST), w)
    q = np.stack([x*2.2, y*7.5+x*.6, z*2.2], -1)+7; f = fbm(q); band = np.clip((y+.02)/.10, 0, 1)*np.clip((.78-y)/.45, 0, 1)
    cloud = np.clip((f-.49)*5.2, 0, 1)*band*side; lit = np.clip((fbm(q+np.array((-.12, -.22, 0)))-f)*5+.55, 0, 1)      # bright on the sun side
    warm = mix(np.zeros_like(c)+np.array((96, 84, 86)), np.zeros_like(c)+np.array((255, 206, 138)), np.clip(lit*(.35+.9*w), 0, 1))
    c = mix(c, warm, cloud*.62); g = np.exp(-(1-np.clip(-x*.985+y*.17, -1, 1))/.030); return np.clip(c+g[..., None]*np.array((70, 58, 34)), 0, 255)
u = (np.arange(N)+.5)/N*2-1; X, Y = np.meshgrid(u, -u); O = np.ones_like(X)       # image right, image up
# Roblox: SkyboxLf looks to +X (takes rt.png) and SkyboxRt to -X (takes lf.png). Up: image top = +X, image right = -Z
F = dict(ft=(X, Y, -O), bk=(-X, Y, O), rt=(O, Y, X), lf=(-O, Y, -X), up=(Y, O, -X), dn=(X, -O, -Y))
if __name__ == '__main__':
    imgs = {}
    for k, v in F.items():
        d = np.stack(v, -1).astype(np.float32); d /= np.linalg.norm(d, axis=-1, keepdims=True); t = np.clip((1-np.abs(X))/.42, 0, 1); imgs[k] = sky(d, t*t*(3-2*t) if k not in ('up', 'dn') else 0).astype(np.uint8); cv2.imwrite(f'out/sky/{k}.png', imgs[k][..., ::-1])
    cv2.imwrite('out/sky/_strip.jpg', np.concatenate([imgs[k] for k in ('lf', 'ft', 'rt', 'bk', 'up')], 1)[::2, ::2, ::-1])
