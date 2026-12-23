"""Draws every cut-out, packs WebP pages and writes sprites.txt and layout.txt.   usage: pack.py <assets dir> [res dir]"""
import os, sys, random, math
from PIL import Image
from paper import *; import layout; from layout import *; import scenery, cards, puppets, kitui, land, biomes, myth
OUT = sys.argv[1]; IMG = OUT+'/img'; os.makedirs(IMG, exist_ok=True); [os.remove(f'{IMG}/{f}') for f in os.listdir(IMG)]; lines = []
def webp(im, name, q=90): Image.fromarray(cv2.cvtColor(im, cv2.COLOR_BGRA2RGBA if im.shape[2] == 4 else cv2.COLOR_BGR2RGB)).save(f'{IMG}/{name}.webp', quality=q, method=5, alpha_quality=95)
def crop(im, px, py): ys, xs = np.where(im[..., 3] > 4); y0, y1, x0, x1 = ys.min(), ys.max()+1, xs.min(), xs.max()+1; return im[y0:y1, x0:x1], px-x0, py-y0
def bleed(im):
    """Carry edge colour under transparent pixels so filtering never pulls in dark fringes."""
    a = (im[..., 3] > 8).astype(np.uint8); c = im[..., :3].copy()
    if a.all(): return im
    b = cv2.blur((c*a[..., None]).astype(np.float32), (7, 7)); w = cv2.blur(a.astype(np.float32), (7, 7))[..., None]; return np.dstack([np.where(a[..., None] == 1, c, np.where(w > 0, b/np.maximum(w, 1e-4), 0)).astype(np.uint8), im[..., 3]])
def row(n, page, x, y, im, px, py, unit, an=()): lines.append(f'{n} {page} {x} {y} {im.shape[1]} {im.shape[0]} {px:.1f} {py:.1f} {unit:.4f}'+''.join(f' {k}:{a:.1f}:{b:.1f}' for k, a, b in an))
def page(name, items, W=2048, q=90):
    items.sort(key=lambda t: -t[1].shape[0]); x = y = 3; h = 0; pos = []
    for n, im, *_ in items:
        H, w = im.shape[:2]
        if x+w+3 > W: x = 3; y += h+4; h = 0
        pos.append((x, y)); x += w+4; h = max(h, H)
    P = np.zeros((y+h+3, W, 4), np.uint8)
    for (n, im, px, py, u), (x, y) in zip(items, pos): P[y:y+im.shape[0], x:x+im.shape[1]] = im; row(n, name, x, y, im, px, py, u)
    webp(bleed(P), name, q); print(name, P.shape, len(items), flush=True)
castle2 = None
for n in [k+str(t) for k in cards.SIX for t in range(5)]+list(cards.LAND):
    im, px, py, an = cards.make(n); im, px, py = crop(im, px, py); webp(bleed(im), n); row(n, n, 0, 0, im, px, py, 1/cards.K, [(k, a/cards.K, b/cards.K) for k, a, b in an]); castle2 = im if n == 'castle2' else castle2
page('props', [(n, *crop(*scenery.make(n)), 1/scenery.K) for n in list(scenery.A)+list(scenery.FREE)])
for pg, group in (('yard', scenery.YARD), ('sets', scenery.SET)): page(pg, [(n, *crop(*scenery.make(n)), 1/scenery.K) for n in group])
folk = []; done = set()
for k, d in puppets.K.items():
    P = puppets.pieces(k); own = {f'{k}.{a}': b for a, b in P.items()}
    if d.get('mount') and d['mount'] not in done: done.add(d['mount']); own.update({f"{d['mount']}.{a}": b for a, b in puppets.mount(d['mount']).items()})
    for n, c in own.items():
        im = pad(c.image(), 9); px, py = c.ox*puppets.S+9, c.oy*puppets.S+9; folk.append((n, *crop(im, px, py), 1/puppets.S))
        if not n.endswith('.blink'): folk.append((n+'.b', *crop(backing(im, 6), px, py), 1/puppets.S))
for n, c in puppets.wear().items(): im = pad(c.image(), 9); px, py = c.ox*puppets.S+9, c.oy*puppets.S+9; folk.append((n, *crop(im, px, py), 1/puppets.S)); folk.append((n+'.b', *crop(backing(im, 6), px, py), 1/puppets.S))
for k in puppets.BEASTS:
    for a, c in puppets.beast(k)[0].items(): im = pad(c.image(), 9); px, py = c.ox*puppets.S+9, c.oy*puppets.S+9; folk.append((f'{k}.{a}', *crop(im, px, py), 1/puppets.S)); folk.append((f'{k}.{a}.b', *crop(backing(im, 6), px, py), 1/puppets.S))
page('magic', [(n, *crop(*myth.fx(n)), 1/2.0) for n in myth.FX]); mp = []
for k in myth.MYTH:
    for a, c in myth.MYTH[k]().items():
        if c.W < 30: continue
        im = pad(c.image(), 9); px, py = c.ox*myth.Z+9, c.oy*myth.Z+9; mp.append((f'{k}.{a}', *crop(im, px, py), 1/myth.Z)); mp.append((f'{k}.{a}.b', *crop(backing(im, 6), px, py), 1/myth.Z))
    mp.append(('egg_'+k, *crop(*myth.eggs(k)), 1/2.0))
page('myth', mp)
VILL = tuple(f'{a}{b}{i}' for a in ('folk', 'old') for b in 'mf' for i in range(4)); PALS = ('dog', 'cat', 'fox', 'rabbit', 'hedgehog', 'owl')
page('people', [f for f in folk if f[0].split('.')[0] in VILL]); folk = [f for f in folk if f[0].split('.')[0] not in VILL]
COURT = tuple(f'lord{i}{q}' for i in range(6) for q in 'mf')+('liege', 'liegebow', 'liegehorse'); page('realm', [f for f in folk if f[0].split('.')[0] in COURT]); folk = [f for f in folk if f[0].split('.')[0] not in COURT]
cast = ('wolf', 'boarling', 'pheasant', 'captain0', 'captain1', 'captain2')+tuple('w_'+q for q in ('bandage', 'arrow', 'soot', 'icicle', 'plaster', 'stars'))+('fox', 'rabbit', 'hedgehog', 'owl', 'rowan', 'steed', 'iris', 'pip', 'lark', 'quill', 'wren', 'vesper', 'snip', 'smudge', 'moth', 'blot', 'baron', 'witch', 'brigand', 'slinger', 'rider', 'boar'); page('folk', [f for f in folk if f[0].split('.')[0] not in cast]); page('cast', [f for f in folk if f[0].split('.')[0] in cast])
ui = [('i_'+k, *crop(kitui.I(f), 61, 61), 1) for k, f in kitui.ICONS.items()]+[(k, im, im.shape[1]/2, im.shape[0]/2, .5) for k, im in ((k, kitui.F(*v)) for k, v in kitui.FRAMES.items())]
for k in puppets.K:
    im = puppets.pose(k, 0, .4, -.3); m = puppets.K[k].get('mount'); y0 = 520-40-(68 if m else 0)-196; im = im[y0-12:y0+148, 218-80:218+80].copy(); q = np.zeros((160, 160), np.uint8); cv2.rectangle(q, (12, 12), (147, 147), 255, -1); cv2.rectangle(q, (0, 0), (159, 159), 255, 24); im[..., 3] = np.minimum(im[..., 3], cv2.GaussianBlur(q, (0, 0), 1)); ui.append(('face_'+k, im, 80, 80, .5))
for k in PALS:
    q, h = puppets.beast(k); mb, lg = q['mbody'], q['mleg']; o = np.zeros((420, 420, 4), np.uint8); X, Y = 200, 330
    J = {'dog': (-15, 9), 'cat': (-10, 7), 'fox': (-14, 8), 'rabbit': (-10, 6), 'hedgehog': (-12, 8), 'owl': (-6, 6)}[k]
    for back in (1, 0):
        for c, x, y in ((lg, J[0], -h), (lg, J[1], -h), (mb, 0, 0)):
            im = pad(c.image(), 9); im = backing(im, 6) if back else im; px, py = int(X+x*puppets.S-c.ox*puppets.S-9), int(Y+y*puppets.S-c.oy*puppets.S-9); H, W = im.shape[:2]; o[py:py+H, px:px+W] = over(o[py:py+H, px:px+W], im)
    ys, xs = np.where(o[..., 3] > 0); z = max(np.ptp(xs), np.ptp(ys))+16; cx, cy = (xs.min()+xs.max())//2, (ys.min()+ys.max())//2; o = pad(o, 60); im = cv2.resize(o[cy+60-z//2:cy+60+z//2, cx+60-z//2:cx+60+z//2], (160, 160), interpolation=cv2.INTER_AREA); ui.append(('face_'+k, im.copy(), 80, 80, .5))
for k in myth.MYTH:
    im = myth.still(k); ys, xs = np.where(im[..., 3] > 0); x1 = xs.max(); y0 = ys.min(); im = im[max(0, y0-6):y0+184, x1-184:x1+6]; im = cv2.resize(pad(im, 1)[:190, :190], (160, 160), interpolation=cv2.INTER_AREA).copy(); q = np.zeros((160, 160), np.uint8); cv2.rectangle(q, (12, 12), (147, 147), 255, -1); cv2.rectangle(q, (0, 0), (159, 159), 255, 24); im[..., 3] = np.minimum(im[..., 3], cv2.GaussianBlur(q, (0, 0), 1)); ui.append(('face_'+k, im, 80, 80, .5))
lg, a, b = crop(kitui.logo(), 500, 320); ui.append(('logo', cv2.resize(lg, None, fx=.9, fy=.9, interpolation=cv2.INTER_AREA), lg.shape[1]*.45, lg.shape[0]*.45, 1)); ui.append(('sun', *crop(kitui.sun(), 165, 165), 1)); page('ui', ui, q=92)
st = []
for n in ('hills1', 'hills2', 'hills3'): im = kitui.strip(n); st.append((n, im, 0, im.shape[0], 1))
im = kitui.curtain(); st.append(('curtain', im, 10, 10, 1)); im = kitui.valance(); st.append(('valance', im, 10, 10, 1)); im = kitui.boards(); st.append(('boards', im, 0, 0, 1)); page('stage', st)
for b in ('forest', 'marsh', 'snow', 'coast', 'ink', 'town'): page('bio_'+b, [(b+i, im, 0, im.shape[0], 1) for i in '123' for im in [biomes.OUT[b+i]()]])
for n in biomes.ROOM: im = biomes.room(n); page('bio_'+n, [(n, im, 0, im.shape[0], 1)], q=88)
SRC = '/home/claude/art_out/land.png'
im = cv2.imread(SRC) if '--keep-land' in sys.argv else land.valley(); cv2.imwrite(SRC, im); im = np.pad(im, ((0, 2), (0, 2), (0, 0)), 'edge')
for r in range(4):
    for c in range(4): webp(im[r*1200:r*1200+1202, c*1200:c*1200+1202], f't{r}{c}', 84); lines.append(f't{r}{c} t{r}{c} 0 0 1202 1202 0 0 .66667')
open(OUT+'/sprites.txt', 'w').write('\n'.join(lines)+'\n')

L = []; P = lambda x, y: '%.0f %.0f' % layout.px(x, y)
for k, (x, y) in SITES.items(): L.append(f'site {k} {P(x, y)}')
for k, (x, y) in NODE.items(): L.append(f'node {k} {P(x, y)}')
for e in EDGE: a, b = e.split('-'); L.append(f'edge {a} {b} '+' '.join(P(x, y) for x, y in path(a, b)))
L.append('river '+' '.join(P(x, y) for x, y in spline(RIVER, 5) if y < 15.6)); L.append('fall 720 330 %.0f' % (1600-17*PPU*SQ+18))
for (cx, cy, w, h) in FIELDS:
    nx, ny = max(1, round(w/1.45)), max(1, round(h/.62))
    for j in range(ny):
        for i in range(nx): L.append('crop '+P(cx-w/2+w*(i+.5)/nx, cy+h/2-h*(j+.75)/ny))
for x, y in LAND_FOG: L.append('fog '+P(x, y))
for x in [-4.2, -2.6]+[3.6+2.5*i for i in range(7)]: L.append('wall '+P(x, WALL_Y))
for q in YARD.split('|'): n, x, y = q.split(); L.append(f'yard {n} {P(float(x), float(y))}')
for q in BEAST.split('|'): n, x, y, w = q.split(); L.append(f'beast {n} {P(float(x), float(y))} {float(w)*PPU:.0f}')
r = random.Random(21); RR = spline(RIVER, 6); RD = [path(*e.split('-'), 7) for e in EDGE]; pts = []
near = lambda Q, x, y: float(dist(Q, np.array([[x]], np.float32), np.array([[y]], np.float32))[0, 0])
def free(x, y, m, road=.55): return near(RR, x, y) > 1.8+m*.5 and min(near(p, x, y) for p in RD) > road+m*.6 and not any(abs(x-c[0]) < c[2]/2+.3+m and abs(y-c[1]) < c[3]/2+.3+m for c in FIELDS) and all(math.hypot((x-a)/(4.0 if k == 'castle' else 2.7), (y-c-.6)/(3.9 if k == 'castle' else 2.7)) > 1+m*.3 for k, (a, c) in SITES.items() if k not in ('bridge', 'wheel')) and all(math.hypot(x-float(q.split()[1]), y-float(q.split()[2])) > .9+m for q in YARD.split('|')) and abs(y-WALL_Y) > 1.4 and math.hypot((x-.6)/5.2, (y+23.5)/3.6) > 1 and all(math.hypot(x-a, y-c) > m*2.4 for a, c in pts)
n = 0
for _ in range(6000):
    x, y = r.uniform(-9, 17), r.uniform(-15.4, 15.2)
    if n < 40 and free(x, y, .6): n += 1; pts.append((x, y)); L.append(f"tree {r.choice(['oak1', 'oak1', 'oak2', 'oak3', 'apple', 'blossom', 'pine1', 'pine2'] if y < 9 else ['pine1', 'pine2', 'pine3', 'oak2'])} {P(x, y)} {r.uniform(.85, 1.12):.2f}")
cx, cy = SITES['lumber']
for dx, dy in ((-2.6, 2.4), (-3.2, -1.2), (2.0, 2.9), (-1.6, 3.8), (-3.6, .8), (.3, 4.1), (1.3, -3.5), (-1.4, -3.7)): L.append(f"tree {r.choice(['pine1', 'pine3', 'pine2'])} {P(cx+dx, cy+dy)} {r.uniform(.95, 1.12):.2f}")
for dx, dy in ((-2.3, -1.9), (1.9, 1.9), (2.2, -2.4)): L.append(f'tree stump {P(cx+dx, cy+dy)} 1')
for x, y in ((-3.3, -2.9), (4.2, -2.6), (-1.0, -8.0), (1.9, -10.4), (-.9, -14.4), (1.9, -14.9), (-1.0, 5.0), (2.2, 5.4), (-7.9, -1.7)): L.append(f'tree lamp {P(x, y)} 1')
n = 0
for _ in range(4000):
    x, y = r.uniform(-9, 18), r.uniform(-16, 15)
    if n < 46 and free(x, y, .1, .6): n += 1; L.append(f"tree {r.choice(['grass']*3+['flowers1', 'flowers2', 'flowers3', 'rocks'])} {P(x, y)} {r.uniform(.75, 1.05):.2f}")
open(OUT+'/layout.txt', 'w').write('\n'.join(L)+'\n')
if len(sys.argv) > 2 and sys.argv[2][0] != '-':     # launcher icon: the paper castle on a sunburst
    R = sys.argv[2]; N = 432; y, x = np.mgrid[0:N, 0:N].astype(np.float32); a = np.arctan2(y-290, x-216); sun = (np.sin(a*12) > 0)[..., None]; bg = np.where(sun, np.array([238, 205, 127.]), np.array([246, 224, 170.])); hill = (y > 292+26*((x-216)/216)**2)[..., None]; bg = np.where(hill, np.array([88, 207, 134.]), bg); edge = (np.abs(y-(290+26*((x-216)/216)**2)) < 4)[..., None]; bg = np.where(edge, 255, bg); bg = grain(np.dstack([bg, np.full((N, N), 255.)]).astype(np.uint8))[..., :3]
    c = castle2; k = 262/max(c.shape[:2]); t = cv2.resize(c, None, fx=k, fy=k, interpolation=cv2.INTER_AREA); fg = np.zeros((N, N, 4), np.uint8); h, w = t.shape[:2]; oy, ox = (N-h)//2, (N-w)//2+8; fg[oy:oy+h, ox:ox+w] = t
    def out(d, n, im): os.makedirs(f'{R}/{d}', exist_ok=True); Image.fromarray(cv2.cvtColor(im, cv2.COLOR_BGRA2RGBA if im.shape[2] == 4 else cv2.COLOR_BGR2RGB)).save(f'{R}/{d}/{n}.webp', quality=95)
    for d, s in (('mdpi', 108), ('hdpi', 162), ('xhdpi', 216), ('xxhdpi', 324), ('xxxhdpi', 432)):
        q = lambda im: cv2.resize(im, (s, s), interpolation=cv2.INTER_AREA); out('mipmap-'+d, 'ic_launcher_foreground', q(fg)); out('mipmap-'+d, 'ic_launcher_background', q(bg)); al = fg[..., 3:]/255.; full = np.dstack([fg[..., :3]*al+bg*(1-al), np.full((N, N), 255.)]).astype(np.uint8)[60:372, 60:372]; m = np.zeros(full.shape[:2], np.uint8); cv2.circle(m, (156, 156), 154, 255, -1, cv2.LINE_AA); full[..., 3] = m; z = s*48//108; out('mipmap-'+d, 'ic_launcher', cv2.resize(full, (z, z), interpolation=cv2.INTER_AREA))
