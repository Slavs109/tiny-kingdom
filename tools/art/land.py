"""The valley as a paper collage: sheets of coloured card with holes, folds and printed marks."""
import sys
from paper import *; from layout import *; import scenery
L_ = 3200; S_ = 1.5; N = int(L_*S_)      # laid out on a 3200 grid, painted half as large again
def grid(): py, px_ = np.mgrid[0:N, 0:N].astype(np.float32); return px_/S_/PPU+X0, (N/2-py)/S_/(PPU*SQ)
def bgr(h): r, g, b = rgb(h); return np.array([b, g, r], np.float32)*255
def aa(d, w=.015): return np.clip(.5-d/w, 0, 1)          # signed distance (units) to coverage
def slices(): return [slice(i, min(N, i+300)) for i in range(0, N, 300)]
def put(im, a, m):
    """im = im*(1-m)+a, in slices so the big map fits in memory. a is premultiplied bytes, m is byte alpha."""
    for q in slices(): im[q] = im[q]*(1-m[q].astype(np.float32)/255)+a[q]
def mix(im, m, col):
    for q in slices(): w = m[q][..., None]; im[q] = im[q]*(1-w)+(col[q] if isinstance(col, np.ndarray) and col.ndim == 3 else col)*w
class Sheet:
    def __init__(s, col): s.im = np.empty((N, N, 3), np.float32); s.im[:] = bgr(col)
    def blend(s, m, col): mix(s.im, m, col if isinstance(col, np.ndarray) else bgr(col))
    def lay(s, m, col, edge=3, dx=4, dy=6, blur=3, k=.30):
        """Glue a card shape on top: soft shadow, white cut edge, then the card."""
        edge = round(edge*S_); dx, dy, blur = dx*S_, dy*S_, blur*S_; q = cv2.GaussianBlur(cv2.warpAffine(m, np.float32([[1, 0, dx], [0, 1, dy]]), (N, N)), (0, 0), blur)*k; mix(s.im, q, bgr('#0d1a40'))
        if edge: s.blend(cv2.GaussianBlur(cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*edge+1,)*2)), (0, 0), .7), '#fffdf4')
        s.blend(m, col)
def marks(draw):
    sf = cairo.ImageSurface(cairo.FORMAT_ARGB32, N, N); c = cairo.Context(sf); c.scale(S_, S_); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_line_join(cairo.LINE_JOIN_ROUND); draw(c); sf.flush(); a = np.frombuffer(sf.get_data(), np.uint8).reshape(N, N, 4).copy(); return a[..., :3], a[..., 3:]
def peak(c, x, y, w, h, col, snow, seed):
    """Folded mountain: light left face, dark right face, zig-zag snow."""
    r = random.Random(seed); t = (x+r.uniform(-.08, .08)*w, y-h); m = (x+r.uniform(.02, .16)*w, y); L, Rr = (x-w/2, y), (x+w/2, y); k = [(t[0]+(m[0]-t[0])*q+(-1)**i*w*.035, t[1]+(m[1]-t[1])*q) for i, q in enumerate((.18, .36, .56, .78))]
    def poly(p, q): c.new_path(); [c.line_to(*a) for a in p]; c.close_path(); c.set_source_rgb(*shade(col, q)); c.fill()
    poly([L, t, Rr], 1); poly([t]+k+[m, Rr], .78); f = (x-w*.24, y-h*.40); poly([L, f, (x-w*.12, y)], 1.16); poly([f, t, k[1]], 1.08)
    if snow:
        z = lambda a, q: (t[0]+(a[0]-t[0])*q, t[1]+(a[1]-t[1])*q); q = .34; pts = [t, z(L, q), z(L, q-.05+.0)]; a, b = z(L, q), z(Rr, q); n = 5; pts = [t, a]+[(a[0]+(b[0]-a[0])*(i+.5)/n, a[1]+(h*.075 if i % 2 == 0 else -h*.03)) for i in range(n)]+[b]; c.new_path(); [c.line_to(*p) for p in pts]; c.close_path(); c.set_source_rgb(1, 1, 1); c.fill_preserve(); c.save(); c.clip(); c.new_path(); [c.line_to(*p) for p in [t]+k+[Rr]]; c.close_path(); c.set_source_rgb(*rgb('#cfd6ee')); c.fill(); c.restore()
    c.new_path(); [c.line_to(*a) for a in (L, t, Rr)]; c.set_source_rgb(*rgb(INK)); c.set_line_width(4); c.stroke()
def layer(im, draw, edge=5, sh=(6, 9, 6), k=.3):
    a, m = marks(draw); al = m[..., 0].astype(np.float32)/255; edge = round(edge*S_); sh = [v*S_ for v in sh]; s = Sheet.__new__(Sheet); s.im = im; q = cv2.GaussianBlur(cv2.warpAffine(al, np.float32([[1, 0, sh[0]], [0, 1, sh[1]]]), (N, N)), (0, 0), sh[2])*k; mix(im, q, bgr('#000000'))
    w = cv2.GaussianBlur(cv2.dilate(al, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*edge+1,)*2)), (0, 0), .7); mix(im, w, bgr('#fffdf4')); put(im, a, m); return im
def valley():
    X, Y = grid(); sq = SQ; n1, n2 = noise((N, N), 7, 1), noise((N, N), 26, 2); RV = spline(RIVER, 10); rd = dist(RV, X, Y)+(n2-.5)*.22
    s = Sheet('#49b6e6'); s.blend(aa(rd-.62), '#3aa3da'); 
    def waves(c):
        c.set_source_rgba(1, 1, 1, .75); c.set_line_width(4)
        for i in range(6, len(RV)-3, 3):
            x, y = px(*RV[i]); o = 26*math.sin(i*2.1); c.new_path(); [c.arc(x+o+q, y, 9, .25, PI-.25) if 0 else (c.move_to(x+o-22+q, y), c.curve_to(x+o-14+q, y-8, x+o-8+q, y-8, x+o+q, y)) for q in (0, 22)]; c.stroke()
    a, m = marks(waves); put(s.im, a, m)
    # the grass sheet lies over the water, so the river is a hole with a cut edge
    land = aa(1.22-rd); inv = 1-land; g = np.empty((N, N, 3), np.float32); g[:] = bgr('#86cf58')
    sh_ = cv2.GaussianBlur(cv2.warpAffine(land, np.float32([[1, 0, 9*S_], [0, 1, 13*S_]]), (N, N), borderValue=1), (0, 0), 5*S_)*inv; mix(s.im, .34*sh_, bgr('#000000'))
    G = Sheet('#86cf58'); G.lay(aa(.60-n1), '#7ac64f', 0, 3, 4, 2, .16); G.lay(aa(.665-n1), '#6cbb47', 0, 3, 4, 2, .16); G.lay(aa(n1-.36), '#97d866', 0, 3, 4, 2, .14)
    sand = aa(rd-1.62); G.lay(sand, '#ffe7ae', 3, 3, 4, 2, .2)
    road = np.full(X.shape, 1e9, np.float32)
    for e in EDGE: road = np.minimum(road, dist(path(*e.split('-')), X, Y)-(.60 if e in ('camp-gate', 'gate-south', 'south-pl_s', 'out-camp') else .46))
    clear = np.hypot((X-.6)/4.3, (Y+23.6)/2.7)-1; road = np.minimum(road, clear*2.6)
    for k, (x, y) in SITES.items():
        if k in ('bridge', 'wheel', 'windmill', 'gatehouse', 'monument', 'fountain', 'well', 'garden', 'goldenoak'): continue
        a, b = (5.2, 2.5) if k == 'castle' else (2.7, 1.5); road = np.minimum(road, (np.hypot((X-x)/a, (Y-y+.35)/b)-1)*b)
    r = aa(road+(n2-.5)*.30)*aa(1.45-rd); G.lay(r, '#f4d694', 4, 4, 6, 3, .28); G.blend(aa(road+.26+(n2-.5)*.30)*r, '#eec981')
    pl = (np.hypot((X-.6)/3.7, (Y+5)/2.9)-1)*2.9; pm = aa(pl); G.lay(pm, '#d9dce6', 4, 4, 6, 3, .3)
    def cobble(c):
        rr = random.Random(5); c.set_line_width(2.4); u = .46
        for j in range(60):
            for i in range(40):
                x, y = -6+(i+.5*(j % 2))*u, -10+j*u*.95; 
                if x > 7 or y > 8: continue
                qx, qy = px(x, y); d = min((math.hypot((x-.6)/3.7, (y+5)/2.9)-1)*2.9, 9)
                if d > -.26: continue
                w, h = 32, 20; c.new_path(); c.save(); c.translate(qx, qy); c.rotate(rr.uniform(-.06, .06)); c.arc(-w/2+6, -h/2+6, 6, PI, 1.5*PI); c.arc(w/2-6, -h/2+6, 6, 1.5*PI, 0); c.arc(w/2-6, h/2-6, 6, 0, PI/2); c.arc(-w/2+6, h/2-6, 6, PI/2, PI); c.close_path(); c.restore(); c.set_source_rgb(*shade(rr.choice(['#eceef4', '#e3e6ee', '#cdd2de', '#dfe3f0']), 1)); c.fill_preserve(); c.set_source_rgb(*rgb('#a9afc0')); c.stroke()
    a, m = marks(cobble); put(G.im, a, m)
    for (cx, cy, w, h) in FIELDS:     # corrugated card
        d = np.maximum(np.abs(X-cx)-w/2, np.abs(Y-cy)-h/2); f = aa(d); G.lay(f, '#b97b4b', 4, 4, 6, 3, .3); c = np.sin((Y-cy)*2*PI/.36); G.blend(f*np.clip(c*3, 0, 1)*.55, '#9a6038'); G.blend(f*np.clip(-c*3-1.6, 0, 1)*.5, '#d59b66')
    def print_(c):
        rr = random.Random(8); c.set_line_width(3); on = lambda M, x, y: M[min(N-1, int(y*S_)), min(N-1, int(x*S_))]; field = lambda x, y, m: any(abs(on(X, x, y)-f[0]) < f[2]/2+m and abs(on(Y, x, y)-f[1]) < f[3]/2+m for f in FIELDS)
        for _ in range(4200):
            x, y = rr.randrange(L_), rr.randrange(L_)
            if on(r, x, y) > 0 or on(sand, x, y) > 0 or on(land, x, y) < 1 or on(pm, x, y) > 0 or field(x, y, .2): continue
            q = rr.random()
            if q > .90: [c.new_path() or c.arc(x+4.5*math.cos(k*PI*.4), y+3.4*math.sin(k*PI*.4), 2.7, 0, 2*PI) or c.set_source_rgb(*rgb('#ffffff' if q > .95 else '#ffe27a')) or c.fill() for k in range(5)]; c.new_path(); c.arc(x, y, 2.2, 0, 2*PI); c.set_source_rgb(*rgb('#f5a52e')); c.fill(); continue
            if q > .86: [c.new_path() or c.arc(x+dx, y+dy, 3.4, 0, 2*PI) or c.set_source_rgba(*rgb('#3f8f38'), .8) or c.fill() for dx, dy in ((-3.4, 0), (3.4, 0), (0, -4.6))]; continue
            c.set_source_rgba(*rgb('#4f9f3c' if q < .68 else '#c5ee8f'), .75); c.new_path(); c.move_to(x-7, y-7); c.line_to(x-2, y); c.move_to(x+1, y-10); c.line_to(x+1, y); c.move_to(x+9, y-7); c.line_to(x+4, y); c.stroke()
        for _ in range(1500):
            x, y = rr.randrange(L_), rr.randrange(L_)
            if on(r, x, y) < 1 or on(pm, x, y) > 0: continue
            c.new_path(); c.save(); c.translate(x, y); c.scale(1, .65); c.arc(0, 0, rr.uniform(3, 7), 0, 2*PI); c.restore(); c.set_source_rgba(*rgb('#d6ab63' if rr.random() < .6 else '#fff1cd'), .9); c.fill()
        for e in EDGE:      # wheel ruts and stitching along the roads
            P = np.array([px(*p) for p in path(*e.split('-'), 24)]); c.set_dash([13, 10]); c.set_line_width(2.6)
            for o in (-13, 13): c.new_path(); [c.line_to(x, y+o*.8) for x, y in P if on(pm, x, y) == 0 and on(land, x, y) == 1]; c.set_source_rgba(*rgb('#cf9f57'), .75); c.stroke()
            c.set_dash([])
    a, m = marks(print_); put(G.im, a, m)
    ed = cv2.GaussianBlur(cv2.dilate(land, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13))), (0, 0), .7); im = s.im; mix(im, ed, bgr('#fffdf4')); mix(im, land, G.im); del G, X, Y, road, r, pm, sand, n1, n2, rd, land, inv, sh_, ed, clear, pl
    # mountains stand along the back in three rows; the river comes down as a paper strip
    rr = random.Random(12); top = 1600-17*PPU*SQ
    im = layer(im, lambda c: (c.set_source_rgb(*rgb('#bfe8f7')), c.rectangle(0, 0, L_, 720), c.fill()), 0)
    def row(y, w, h, col, n, snow, sd, gap=None):
        def f(c):
            for i in range(n):
                x = L_*(i+.5)/n+rr.uniform(-60, 60)
                if gap and abs(x-720) < w*.40: continue
                peak(c, x, y+rr.uniform(-14, 14), w*rr.uniform(.9, 1.15), h*rr.uniform(.85, 1.15), col, snow, sd+i)
        return f
    im = layer(im, row(520, 620, 430, '#b9b3e0', 8, True, 1)); im = layer(im, row(650, 520, 360, '#9d94cf', 9, True, 40))
    def cliff(c):
        c.new_path(); c.move_to(-20, top+10); c.line_to(-20, 560); [c.line_to(x, 560+26*math.sin(x*.013)+(14 if i % 2 else -10)) for i, x in enumerate(range(0, L_+80, 74))]; c.line_to(L_+20, top+10); c.close_path(); c.set_source_rgb(*rgb('#8a80bd')); c.fill_preserve(); c.set_source_rgb(*rgb(INK)); c.set_line_width(4); c.stroke()
        for i in range(44): x = i*74; c.new_path(); c.move_to(x, 566+26*math.sin(x*.013)); c.line_to(x+38, 566); c.line_to(x+30+rr.uniform(-10, 10), top+8); c.line_to(x-6, top+8); c.close_path(); c.set_source_rgb(*shade('#8a80bd', 1.12 if i % 3 else .86)); c.fill()
    im = layer(im, cliff)
    def fall(c):
        W = 92; c.new_path(); c.move_to(720-W, 300); c.line_to(720+W, 300); c.line_to(720+W, top+18)
        for i in range(6): c.arc(720+W-W/6-i*W/3, top+18, W/6, 0, PI)
        c.close_path(); c.set_source_rgb(*rgb('#5fc6ef')); c.fill_preserve(); c.save(); c.clip()
        for i, x in enumerate(range(-80, 90, 32)): c.new_path(); c.move_to(720+x, 280); c.line_to(720+x+4, top+30); c.set_source_rgba(1, 1, 1, .75 if i % 2 else .4); c.set_line_width(9 if i % 2 else 5); c.stroke()
        c.restore(); c.new_path()
    im = layer(im, fall)
    # wild wood round the edges, one cut-out at a time, back to front
    names = ['pine1', 'pine2', 'pine3', 'oak1', 'oak2', 'oak3', 'bush2', 'rocks', 'grass', 'flowers1', 'flowers2', 'flowers3']; bank = {}
    for n in names:
        i, a, b = scenery.make(n); f = S_/scenery.K; i = cv2.resize(i, None, fx=f, fy=f, interpolation=cv2.INTER_AREA); bank[n] = (i, a*f, b*f)
    rr = random.Random(31); RD = [path(*e.split('-'), 5) for e in EDGE]; P = []
    near = lambda Q, x, y: float(dist(Q, np.array([[x]], np.float32), np.array([[y]], np.float32))[0, 0])
    def ok(x, y, m): return near(RV, x, y) > 1.75+m*.3 and min(near(p, x, y) for p in RD) > .8+m and not any(abs(x-c[0]) < c[2]/2+.5+m and abs(y-c[1]) < c[3]/2+.5+m for c in FIELDS) and all(math.hypot((x-a)/(5 if k == 'castle' else 2.7), (y-c-.5)/(4.4 if k == 'castle' else 2.6)) > 1+m*.35 for k, (a, c) in SITES.items()) and math.hypot((x-.6)/5.4, (y+23.5)/3.8) > 1 and all(math.hypot((x-a)/(b+.4), (y-c)/(d+.4)) > 1 for a, c, b, d in PASTURE) and not (abs(y+17) < 1.7 and x > -5.2)
    wild = lambda x, y: x < -13.2 and not (-19 < x and -4.5 < y < 5) or x > 17.4 or y < -18.7 or (y > 15.3 and abs(x-9.4) > 3) or (x < -12.8 and y > 5) or (14.8 < x and 12 < y)
    t = 0
    while len(P) < 330 and t < 40000:
        t += 1; x, y = rr.uniform(-20.6, 20.6), rr.uniform(-32.6, 16.6)
        if wild(x, y) and ok(x, y, .3) and all((x-a)**2+((y-b)*.85)**2 > 1.15 for a, b, _, _ in P): P.append((x, y, rr.choice(['pine1', 'pine1', 'pine2', 'pine3'] if y > 8 or x < -12 or rr.random() < .45 else ['oak1', 'oak2', 'oak3']), rr.uniform(.85, 1.12)))
    print('trees', len(P)); t = 0
    while t < 900: t += 1; x, y = rr.uniform(-20, 20), rr.uniform(-32, 16); (ok(x, y, .1) and all((x-a)**2+(y-b)**2 > .7 for a, b, _, _ in P) and P.append((x, y, rr.choice(['grass']*6+['flowers1', 'flowers2', 'flowers3', 'rocks', 'bush2']), rr.uniform(.7, 1))))
    for x, y, n, q in sorted(P, key=lambda p: -p[1]):
        i, a, b = bank[n]; i = cv2.resize(i, None, fx=q, fy=q, interpolation=cv2.INTER_AREA); X_, Y_ = [v*S_ for v in px(x, y)]; x0, y0 = int(X_-a*q), int(Y_-b*q); h, w = i.shape[:2]; l, u, rt, d = max(0, x0), max(0, y0), min(N, x0+w), min(N, y0+h)
        if l >= rt or u >= d: continue
        c = i[u-y0:d-y0, l-x0:rt-x0].astype(np.float32); al = c[..., 3:]/255; im[u:d, l:rt] = im[u:d, l:rt]*(1-al)+c[..., :3]*al
    o = im.clip(0, 255).astype(np.uint8); del im
    for q in slices(): o[q] = grain(np.dstack([o[q], np.full(o[q].shape[:2], 255, np.uint8)]), .05)[..., :3]
    return o
if __name__ == '__main__': im = valley(); cv2.imwrite('/home/claude/art_out/land.png', im); cv2.imwrite('/tmp/t.jpg', cv2.resize(im, (1300, 1300), interpolation=cv2.INTER_AREA)); cv2.imwrite('/tmp/t2.jpg', im[2000:3400, 1650:3450])
