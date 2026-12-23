"""Packs rendered art into WebP pages and writes sprites.txt and layout.txt for the game."""
import os, sys, glob, json, math, random, cv2, numpy as np
from PIL import Image
import layout; from layout import *; from people import KIND, YAW
SRC = os.environ.get('ART_OUT', '/home/claude/art_out'); OUT = sys.argv[1]; IMG = OUT+'/img'; os.makedirs(IMG, exist_ok=True); lines = []; miss = []
def rd(f): return cv2.imread(f, -1)
def tidy(im):
    """Drop the faint sky-shadow haze so a sprite's shadow fades out before its frame does."""
    a = im[..., 3].astype(np.float32); t = 26.; lo = a < 215; a = np.where(lo, np.maximum(0, a-t)*215/(215-t), a); im = im.copy(); im[..., 3] = a.astype(np.uint8); return im
def feather(im, n=70):
    """Where a cast shadow ran into the render frame, let it fade instead of ending in a line."""
    a = im[..., 3].astype(np.float32); soft = a < 150; h, w = a.shape; k = np.ones((h, w), np.float32); m = min(n, w//4)
    if (a[:, -2:] > 12).mean() > .02: k *= np.concatenate([np.ones(w-m), np.linspace(1, 0, m)**1.3])[None].astype(np.float32)
    if (a[:2] > 12).mean() > .02: k *= np.concatenate([np.linspace(0, 1, min(m, h//4)), np.ones(h-min(m, h//4))])[:, None].astype(np.float32)
    im = im.copy(); im[..., 3] = np.where(soft, a*k, a).astype(np.uint8); return im
def waterfall(im):
    """Hand-paint the falls over the render: silky streaks, a bright lip and a soft plunge pool."""
    im = im.astype(np.float32); x0, x1, y0, y1 = 632, 812, 362, 842; im[y0:480, x0+8:x1-10] = cv2.GaussianBlur(im[y0-112:y0+6, x0+8:x1-10], (0, 0), 3)
    m = np.zeros((90, 90, 1), np.float32); cv2.circle(m, (45, 45), 27, 1, -1); m = cv2.GaussianBlur(m, (0, 0), 7)[..., None]; im[415:505, 772:862] = im[415:505, 772:862]*(1-m)+im[415:505, 842:932]*m; h, w = y1-y0, x1-x0; r = np.random.default_rng(8)
    def streak(n, sy, sx): return cv2.normalize(cv2.GaussianBlur(cv2.resize(r.random((max(2, h//sy), n)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC), (0, 0), sigmaX=sx, sigmaY=16), None, 0, 1, cv2.NORM_MINMAX)
    y = np.linspace(0, 1, h)[:, None]; x = np.linspace(-1, 1, w)[None]; v = .5*streak(26, 170, 1.2)+.35*streak(60, 90, .8)+.15*streak(9, 200, 5)
    t = np.clip((v-.36)*2.3+.35*np.clip(y-.55, 0, 1)*2-.25*np.abs(x)**3, 0, 1)[..., None]; c = np.array([176, 140, 60.])*(1-t)+np.array([252, 246, 232.])*t
    lip = np.exp(-((y-.235-.02*x**2)/.028)**2)[..., None]; c = c*(1-.7*lip)+np.array([255, 253, 246.])*.7*lip; c *= (1-.22*np.abs(x)**4)[..., None]
    edge = .965+.03*np.sin(y*19)+.02*np.sin(y*47+1); a = np.clip((edge-np.abs(x))/.05, 0, 1)*np.clip((y-.08)/.17, 0, 1)*np.clip((.95-y)/.05, 0, 1); a = a[..., None]; im[y0:y1, x0:x1] = im[y0:y1, x0:x1]*(1-a)+c*a
    foam = np.zeros((190, 330), np.float32)
    for _ in range(95): q = r.normal(0, .55); cv2.circle(foam, (int(165+q*105), int(74+r.uniform(-20, 34)*(1.1-abs(q)))), int(r.uniform(9, 24)*(1-.45*min(1, abs(q)))), float(r.uniform(.5, 1)), -1, cv2.LINE_AA)
    foam = cv2.GaussianBlur(foam, (0, 0), 4.5)[..., None]; ys = np.linspace(0, 1, 190)[:, None, None]; fc = np.array([255, 252, 244.])*(1-ys*.25)+np.array([225, 200, 150.])*ys*.25; im[748:938, 555:885] = im[748:938, 555:885]*(1-foam*.96)+fc*foam*.96
    return im.clip(0, 255).astype(np.uint8)
def webp(im, name, q=88): Image.fromarray(cv2.cvtColor(im, cv2.COLOR_BGRA2RGBA if im.shape[2] == 4 else cv2.COLOR_BGR2RGB)).save(f'{IMG}/{name}.webp', quality=q, method=5, alpha_quality=92)
def crop(im, px, py):
    ys, xs = np.where(im[..., 3] > 5); y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1; return im[y0:y1, x0:x1], px-x0, py-y0
def bleed(im):
    """Carry edge colour under transparent pixels so filtering never pulls in dark fringes."""
    a = (im[..., 3] > 8).astype(np.uint8); c = im[..., :3].copy()
    if a.all(): return im
    b = cv2.blur((c*a[..., None]).astype(np.float32), (7, 7)); w = cv2.blur(a.astype(np.float32), (7, 7))[..., None]; c = np.where(a[..., None] == 1, c, np.where(w > 0, b/np.maximum(w, 1e-4), 0)).astype(np.uint8); return np.dstack([c, im[..., 3]])
def page(name, items, W=2048, q=88):
    items.sort(key=lambda t: -t[1].shape[0]); x = y = 2; h = 0; pos = []
    for n, im, px, py, an in items:
        H, w = im.shape[:2]
        if x+w+2 > W: x = 2; y += h+3; h = 0
        pos.append((x, y)); x += w+3; h = max(h, H)
    P = np.zeros((y+h+2, W, 4), np.uint8)
    for (n, im, px, py, an), (x, y) in zip(items, pos):
        H, w = im.shape[:2]; P[y:y+H, x:x+w] = im; lines.append(f'{n} {name} {x} {y} {w} {H} {px:.1f} {py:.1f}'+''.join(f' {k}:{a:.1f}:{b:.1f}' for k, a, b in an))
    webp(bleed(P), name, q); print(name, P.shape, len(items))
def sprite(n):
    f = f'{SRC}/sprites/{n}.png'
    if not os.path.exists(f) or not os.path.exists(f[:-4]+'.json'): miss.append(n); return np.full((60, 60, 4), (200, 80, 200, 255), np.uint8), 30, 50, []
    j = json.load(open(f[:-4]+'.json')); return feather(tidy(rd(f))), j['px'], j['py'], [(k[0], a, b) for k, a, b in j['anchors']]
big = [k+str(t) for k in ('farm', 'lumber', 'quarry', 'mine', 'house', 'castle') for t in range(5)]+'townhall barracks blacksmith market watchtower gatehouse palisade wall monument fountain well garden goldenoak windmill bridge scaffold'.split()
for n in big:
    im, px, py, an = sprite(n); webp(bleed(im), n, 90); lines.append(f'{n} {n} 0 0 {im.shape[1]} {im.shape[0]} {px} {py}'+''.join(f' {k}:{a}:{b}' for k, a, b in an))
small = 'oak1 oak2 oak3 apple blossom pine1 pine2 pine3 stump rocks crop0 crop1 crop2 cart clutter barrels hay lamp flowers1 flowers2 flowers3 grass sign boat tent bush1 bush2 fence'.split()+[f'flag{c}{i}' for c in 'rbp' for i in range(6)]+[f'{k}{i}' for k in ('sail', 'wheel') for i in range(8)]
page('props', [(n, *sprite(n)) for n in small])
folk = []
for k in KIND:
    f = f'{SRC}/people/{k}.png'
    if not os.path.exists(f): miss.append(k); continue
    im = tidy(rd(f)); cw, ch = 144, im.shape[0]//3
    for r, row in enumerate('fbw'):
        for i in range(6): c = im[r*ch:(r+1)*ch, i*cw:(i+1)*cw].copy(); c[:, -10:, 3] = (c[:, -10:, 3]*np.linspace(1, 0, 10)).astype(np.uint8); a, px, py = crop(c, 72, 126.7); folk.append((f'{k}_{row}{i}', a, px, py, []))
page('folk', folk)
ui = []
for f in sorted(glob.glob(f'{SRC}/ui/*.png')):
    n = os.path.basename(f)[:-4]
    if n == 'vista': continue
    im = rd(f)
    if n == 'panel': im[..., :3] = np.clip(im[..., :3].astype(np.float32)*np.array([.84, .93, .97]), 0, 255).astype(np.uint8)
    if n == 'logo': im = cv2.resize(im, None, fx=.85, fy=.85, interpolation=cv2.INTER_AREA)
    if n.startswith('cloud'): im[..., :3] = cv2.addWeighted(cv2.GaussianBlur(im[..., :3], (0, 0), 7), .55, np.full_like(im[..., :3], 250), .45, 0); im[..., 3] = cv2.GaussianBlur(im[..., 3], (0, 0), 4)
    if n == 'logo' or n.startswith('cloud'): im, px, py = crop(im, im.shape[1]/2, im.shape[0]/2)
    else: px, py = im.shape[1]/2, im.shape[0]/2
    ui.append((n, im, px, py, []))
for f in sorted(glob.glob(f'{SRC}/icons/*.png')): im, px, py = crop(rd(f), 96, 96); ui.append(('i_'+os.path.basename(f)[:-4], im, px, py, []))
for f in sorted(glob.glob(f'{SRC}/people/face_*.png')):
    im = cv2.resize(rd(f), (200, 200), interpolation=cv2.INTER_AREA); m = np.zeros((200, 200), np.uint8); cv2.rectangle(m, (12, 12), (187, 187), 255, -1); cv2.rectangle(m, (0, 0), (199, 199), 255, 24); im[..., 3] = np.minimum(im[..., 3], cv2.GaussianBlur(m, (0, 0), 1)); ui.append((os.path.basename(f)[:-4], im, 100, 100, []))
page('ui', ui, q=92)
v = f'{SRC}/ui/vista.png'
if os.path.exists(v):
    im = rd(v); webp(bleed(im), 'vista', 88); an = json.load(open(v[:-4]+'.json')) if os.path.exists(v[:-4]+'.json') else []; lines.append(f'vista vista 0 0 {im.shape[1]} {im.shape[0]} 0 0'+''.join(f' {k[0]}:{a}:{b}' for k, a, b in an))
else: miss.append('vista')
t = f'{SRC}/terrain.png'; t = t if os.path.exists(t) else f'{SRC}/terrain_p.png'; im = rd(t)[..., :3]; im = cv2.resize(im, (3200, 3200), interpolation=cv2.INTER_CUBIC) if im.shape[0] != 3200 else im
im = waterfall(im)
im = np.pad(im, ((0, 2), (0, 2), (0, 0)), 'edge')
for r in range(4):
    for c in range(4): webp(im[r*800:r*800+802, c*800:c*800+802], f't{r}{c}', 86); lines.append(f't{r}{c} t{r}{c} 0 0 802 802 0 0')
open(OUT+'/sprites.txt', 'w').write('\n'.join(lines)+'\n')

L = []; P = lambda x, y, z=None: '%.0f %.0f' % layout.px(x, y, z)
for k, (x, y) in SITES.items(): L.append(f'site {k} {P(x, y)}')
for k, (x, y) in NODE.items(): L.append(f'node {k} {P(x, y)}')
for e in EDGE: a, b = e.split('-'); L.append(f'edge {a} {b} '+' '.join(P(x, y, 0 if "br_" in a and "br_" in b else None) for x, y in path(a, b)))
L.append('river '+' '.join(P(x, y, -.3) for x, y in spline(RIVER, 5) if y < 15.6)); L.append('fall %.0f %.0f %.0f' % (9*80, layout.px(-11, 17.3, 3.6)[1], layout.px(-11, 16.66, -.3)[1]))
for (cx, cy, w, h) in FIELDS:
    nx, ny = max(1, round(w/1.5)), max(1, round(h/.95))
    for j in range(ny):
        for i in range(nx): L.append('crop '+P(cx-w/2+w*(i+.5)/nx, cy-h/2+h*(j+.5)/ny-.15))
for x, y in LAND_FOG: L.append('fog '+P(x, y, 0))
for x in [-4.3, -2.45]+[3.45+2.5*i for i in range(7)]: L.append('wall '+P(x, WALL_Y, 0))
r = random.Random(21); RR = spline(RIVER, 6); RD = [path(*e.split('-'), 7) for e in EDGE]; pts = []
near = lambda Q, x, y: float(dist(Q, np.array([[x]], np.float32), np.array([[y]], np.float32))[0, 0])
def free(x, y, m, road=.5): return near(RR, x, y) > 1.5+m*.5 and min(near(p, x, y) for p in RD) > road+m*.5 and not any(abs(x-c[0]) < c[2]/2+.3+m and abs(y-c[1]) < c[3]/2+.3+m for c in FIELDS) and all(math.hypot((x-a)/(3.6 if k == 'castle' else 2.6), (y-c-.2)/(3.1 if k == 'castle' else 2.4)) > 1+m*.3 for k, (a, c) in SITES.items() if k not in ('bridge', 'wheel')) and abs(y-WALL_Y) > 1.1 and math.hypot((x-.6)/5.2, (y+23.5)/3.6) > 1 and all(math.hypot(x-a, y-c) > m*2.2 for a, c, _ in pts)
n = 0
for _ in range(6000):
    x, y = r.uniform(-9, 17), r.uniform(-15.6, 15.4)
    if n < 46 and free(x, y, .55): n += 1; pts.append((x, y, 1)); L.append(f"tree {r.choice(['oak1', 'oak1', 'oak2', 'oak3', 'apple', 'blossom', 'pine1', 'pine2'] if y < 9 else ['pine1', 'pine2', 'pine3', 'oak2'])} {P(x, y)} {r.uniform(.85, 1.15):.2f}")
cx, cy = SITES['lumber']
for dx, dy in ((-2.6, 2.1), (-3.2, -1.2), (2.0, 2.7), (-1.6, 3.6), (-3.6, .6), (.3, 3.9), (1.3, -3.3), (-1.4, -3.5)): L.append(f"tree {r.choice(['pine1', 'pine3', 'pine2'])} {P(cx+dx, cy+dy)} {r.uniform(.95, 1.15):.2f}")
for dx, dy in ((-2.3, -1.9), (1.9, 1.7), (2.2, -2.4)): L.append(f'tree stump {P(cx+dx, cy+dy)} 1')
for x, y in ((-3.3, -2.9), (4.2, -2.6), (-1.0, -8.0), (1.8, -10.4), (-.9, -14.6), (1.9, -15.6), (-1.0, 5.4), (2.2, 6.1), (-7.9, -1.7)): L.append(f'tree lamp {P(x, y)} 1')
n = 0
for _ in range(4000):
    x, y = r.uniform(-9, 18), r.uniform(-16, 15)
    if n < 60 and free(x, y, .1, .55): n += 1; L.append(f"tree {r.choice(['grass']*4+['flowers1', 'flowers2', 'flowers3', 'rocks'])} {P(x, y)} {r.uniform(.7, 1.05):.2f}")
open(OUT+'/layout.txt', 'w').write('\n'.join(L)+'\n'); print('missing', miss); 
