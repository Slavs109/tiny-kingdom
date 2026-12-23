"""Renders building sprites plus the anchor points (windows, chimneys, flags, torches) the game animates."""
import sys, json, os, math, cv2
from kit import *; import buildings as B
OUT = os.environ.get('ART_OUT', '/home/claude/art_out')+'/sprites'
def proj(p, W, H, up): x, y, z = p; return (W/2+x)*PPU, (H/2+up)*PPU-(y*SE+z*CE)*PPU
def shoot(name, fill, W=6.6, H=6.8, up=1.3, spp=32, seed=3, shadow=True, bevel=.022, outline=True):
    f = f'{OUT}/{name}.png'
    if os.path.exists(f) and '-f' not in sys.argv: return
    sc = scene(spp); camera(sc, W, H, 0, up)
    if shadow: catcher(sc)
    b = Build(seed); fill(b); b.finish(bevel); render(sc, f)
    im = cv2.imread(f, -1); im = ink(im) if outline else im
    ys, xs = np.where(im[..., 3] > 6); x0, x1, y0, y1 = xs.min(), xs.max()+1, ys.min(), ys.max()+1
    px, py = proj((0, 0, 0), W, H, up); an = []
    for k, *p in b.anchors:
        ax, ay = proj(p, W, H, up); ix, iy = int(ax), int(ay)
        if k in ('window', 'torch'):   # keep a light only if it is really visible
            if not (0 < ix < im.shape[1]-2 and 0 < iy < im.shape[0]-2): continue
            q = im[max(0, iy-3):iy+4, max(0, ix-4):ix+5].reshape(-1, 4).astype(int); hot = (q[:, 2] > 200) & (q[:, 1] > 130) & (q[:, 0] < 150)
            if hot.mean() < .25: continue
        an.append([k, round(ax-px, 1), round(ay-py, 1)])
    cv2.imwrite(f, im[y0:y1, x0:x1]); json.dump(dict(px=round(px-x0, 1), py=round(py-y0, 1), anchors=an), open(f[:-4]+'.json', 'w')); print('OK', name, flush=True)
if __name__ == '__main__':
    want = [a for a in sys.argv[1:] if a != '-f']; ok = lambda n: not want or any(n.startswith(w) for w in want)
    for k, fn in B.SIX.items():
        for t in range(5):
            big = k == 'castle'
            if ok(k): shoot(f'{k}{t}', lambda b: fn(b, t), 9.4 if big else 6.8, 11.6 if big else 6.6, 3.3 if big else 1.1)
    for k, fn in B.LAND.items():
        if ok(k): shoot(k, fn, 6.4, 7.2, 1.6)
    for i in range(8):
        if ok('sail'): shoot(f'sail{i}', lambda b: B.windmill_sail(b, i*math.pi/16), 5, 6.5, 1.8, shadow=False)
        if ok('wheel'): shoot(f'wheel{i}', lambda b: B.waterwheel(b, i*math.pi/48), 3, 3, .5, shadow=False)
