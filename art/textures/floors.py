"""Polished hotel floors for SGI FLOORS: python3 floors.py -> out/tex/*.png
One picture is 32 x 32 studs (2 x 2 tiles of 16). Every tile is cut out of its own piece of marble and ends at a gold
seam, so the picture repeats without a visible edge. Maps: colour, roughness, metalness (gold only)."""
import numpy as np, cv2
N, S = 1024, 1024/32          # pixels, pixels per stud
def noise(r, n, cells):       # smooth noise 0..1, n x n
    return cv2.resize(r.random((cells+3, cells+3)).astype(np.float32), (n, n), interpolation=cv2.INTER_CUBIC)
def fbm(r, n, cells, oct=5):
    a, w = np.zeros((n, n), np.float32), 0
    for i in range(oct): a += noise(r, n, cells*2**i)*.5**i; w += .5**i
    return a/w
def veins(r, n, cells, width, warp=.55):
    """Thin wandering lines where a warped noise crosses its middle."""
    f = fbm(r, n, cells, 4); g = fbm(r, n, cells, 5)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    f = cv2.remap(f, x+(g-.5)*n*warp, y+(np.rot90(g).copy()-.5)*n*warp, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    d = np.abs(f-.5); return np.clip(1-d/width, 0, 1)**1.6
def marble(seed, base, cloud, vein, gold, dark):
    r = np.random.default_rng(seed); n = N//2; img = np.zeros((n, n, 3), np.float32)+np.array(base, np.float32)
    c = fbm(r, n, 3)[..., None]; img += (c-.5)*2*np.array(cloud, np.float32)
    big = veins(r, n, 2, .030)*np.clip(fbm(r, n, 3)*2.4-.6, 0, 1); fine = veins(r, n, 4, .016)*np.clip(fbm(r, n, 4)*2.2-.75, 0, 1)
    soft = cv2.GaussianBlur(big, (0, 0), 9)
    for m, k, a in ((soft, vein, .55), (big, vein, dark), (fine, gold, .6)): img = img*(1-(m*a)[..., None])+np.array(k, np.float32)*(m*a)[..., None]
    return img
def seam_maps(seam, diamond, rim):
    """Distances in studs: seam lines every 16 studs, a small diamond where they cross."""
    y, x = (np.mgrid[0:N, 0:N].astype(np.float32)+.5)/S
    dx, dy = np.abs((x+8) % 16-8), np.abs((y+8) % 16-8)
    line = np.clip((seam/2-np.minimum(dx, dy))*S+.5, 0, 1); q = dx+dy
    dia = np.clip((diamond-q)*S*.7071+.5, 0, 1); ring = np.clip((diamond+rim-q)*S*.7071+.5, 0, 1)
    edge = np.minimum(dx, dy)-seam/2
    return line, dia, ring, edge
def floor(name, tiles, inset, seam, diamond, rim, rough):
    img = np.zeros((N, N, 3), np.float32); h = N//2
    for i, t in enumerate(tiles):
        k = cv2.flip(np.rot90(t, i).copy(), 1) if i % 2 else np.rot90(t, i).copy(); img[(i//2)*h:(i//2)*h+h, (i % 2)*h:(i % 2)*h+h] = k*(1+(-.012, .014, .008, -.01)[i])
    line, dia, ring, edge = seam_maps(seam, diamond, rim)
    img *= (1-.10*np.exp(-np.clip(edge, 0, 9)/.22))[..., None]                       # a soft edge along every tile
    r = np.random.default_rng(5); brushed = 1+(fbm(r, N, 40, 3)-.5)*.16
    gold = np.array((214, 166, 78), np.float32)*brushed[..., None]; metal = np.maximum(line, ring)
    img = img*(1-metal[..., None])+gold*metal[..., None]; img = img*(1-dia[..., None])+inset*dia[..., None]; metal = metal*(1-dia)
    out = np.clip(img, 0, 255).astype(np.uint8); ro = np.clip(rough+(fbm(r, N, 6, 3)-.5)*.05+metal*.16, 0, 1)
    cv2.imwrite(f'out/tex/{name}.png', out[..., ::-1]); cv2.imwrite(f'out/tex/{name}_rough.png', cv2.resize((ro*255).astype(np.uint8), (512, 512), interpolation=cv2.INTER_AREA))
    cv2.imwrite(f'out/tex/{name}_metal.png', cv2.resize((metal*255).astype(np.uint8), (512, 512), interpolation=cv2.INTER_AREA))
    return out
if __name__ == '__main__':
    white = [marble(s, (238, 234, 226), (9, 9, 10), (168, 160, 150), (206, 168, 100), .55) for s in (11, 12, 13, 14)]
    black = [marble(s, (26, 26, 30), (9, 9, 10), (150, 146, 140), (206, 160, 84), .42) for s in (31, 32, 33, 34)]
    big = cv2.resize(black[0], (N, N)); bigw = cv2.resize(white[0], (N, N))
    a = floor('hotel_white', white, big, .34, 1.7, .34, .10)
    b = floor('hotel_black', black, bigw, .34, 1.35, .3, .08)
    sheet = np.concatenate([np.tile(cv2.resize(a, (400, 400), interpolation=cv2.INTER_AREA), (2, 2, 1)), np.tile(cv2.resize(b, (400, 400), interpolation=cv2.INTER_AREA), (2, 2, 1))], 1)
    cv2.imwrite('out/tex/_floors.jpg', sheet[..., ::-1], [cv2.IMWRITE_JPEG_QUALITY, 88])
