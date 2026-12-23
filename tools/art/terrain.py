"""Renders the whole valley as one lit landscape, with the wilderness baked in."""
import sys, os, math, cv2
import kit; from kit import *; from layout import *; import props
Q = float(sys.argv[1]) if len(sys.argv) > 1 else 1; OUT = os.environ.get('ART_OUT', '/home/claude/art_out')
T = 44; bx0, bx1, by0, by1 = -23, 23, -36, 40
W, H = int((bx1-bx0)*T), int((by1-by0)*T); xs = np.linspace(bx0, bx1, W, dtype=np.float32); ys = np.linspace(by1, by0, H, dtype=np.float32); X, Y = np.meshgrid(xs, ys)
col = lambda h: np.array([int(h[i:i+2], 16)/255 for i in (1, 3, 5)], np.float32)
def paint():
    n1, n2, n3, n4 = noise((H, W), 9, 1), noise((H, W), 60, 2), noise((H, W), 190, 5, 3), noise((H, W), 22, 9)
    def mix(a, b, t): return a*(1-t[..., None])+b*t[..., None]
    img = mix(col('#6f9d3d'), col('#93b84c'), sm(n1+.35*(n2-.5), .38, .62)); img = mix(img, col('#577f35'), .75*sm(n4, .56, .74)); img = mix(img, col('#b3c65c'), .5*sm(n3*.6+n2*.4, .57, .7))
    img *= (.93+.14*n3)[..., None]
    Z = height(X, Y); gy, gx = np.gradient(Z, 1/T); slope = cv2.GaussianBlur(np.hypot(gx, gy).astype(np.float32), (0, 0), 3)
    rock = mix(col('#7e7672'), col('#a89c8f'), sm(n2, .35, .65)); rock = mix(rock, col('#5e5860'), .7*sm(n4, .55, .7)); strat = .5+.5*np.sin(Z*9+n4*7); rock *= (.95+.08*strat)[..., None]
    snow = sm(Z+(n2-.5)*2.6, 7.6, 8.6)*sm(-slope, -2.6, -1.4)
    img = mix(img, rock, np.maximum(sm(slope+(n2-.5)*.7, .75, 1.25), .75*sm(Z+(n4-.5)*3, 5.2, 7)*sm(Y, 18, 20))); img = mix(img, col('#eef3fb'), snow)
    rd = river_d(X, Y); img = mix(img, col('#d8c08a'), sm(-(rd+(n2-.5)*.7), -1.62, -1.32)*sm(-Z, -2, -1)); img = mix(img, col('#7d8a78'), sm(-rd, -.95, -.6))
    road = np.full(X.shape, 1e9, np.float32)
    for e in EDGE: road = np.minimum(road, dist(path(*e.split('-')), X, Y)-(.62 if e in ('camp-gate', 'gate-south', 'south-pl_s', 'out-camp') else .46))
    edge = road+(n2-.5)*.55+(n3-.5)*.25; dirt = mix(col('#b48a58'), col('#d0a970'), sm(n2, .35, .65)); dirt = mix(dirt, col('#8d6640'), .6*sm(-np.abs(edge+.12), -.13, 0))
    keep = sm(rd, .9, 1.3); r = sm(-edge, -.05, .09)*keep; img = mix(img, col('#5d7a34'), .55*sm(-edge, -.3, 0)*keep*(1-r)); img = mix(img, dirt, r)
    rng = np.random.default_rng(4)   # cobbles in the plaza and up to the castle; loose pebbles on the tracks
    pl = np.minimum(np.hypot((X-.6)/3.7, (Y+5)/3.0)*3-3, dist(np.array([(.5, 6.6), (.5, 4.8)]), X, Y)-.9); pl = np.minimum(pl, dist(path('cr', 'cg'), X, Y)-.55)
    cob = sm(-(pl+(n2-.5)*.5), -.02, .08); cs = .24; stones = np.zeros((H, W), np.float32); tone = np.zeros((H, W), np.float32)
    for j in range(int((by1-by0)/cs)):
        for i in range(int((bx1-bx0)/cs)):
            x, y = bx0+(i+.5*(j % 2))*cs, by0+j*cs
            if not (-6 < x < 7 and -10 < y < 8): continue
            c = (int((x+rng.uniform(-.03, .03)-bx0)*T), int((by1-y+rng.uniform(-.03, .03))*T)); ax = (int(cs*T*.47), int(cs*T*.42)); an = rng.uniform(-20, 20)
            cv2.ellipse(stones, c, ax, an, 0, 360, 1, -1, cv2.LINE_AA); cv2.ellipse(tone, c, ax, an, 0, 360, float(rng.random()), -1)
    cobc = mix(col('#8d8478'), mix(col('#a89d8d'), col('#cfc3ad'), tone), stones); img = mix(img, cobc, cob)
    peb = np.zeros((H, W), np.float32)
    for _ in range(9000): cv2.ellipse(peb, (int(rng.integers(W)), int(rng.integers(H))), (int(rng.integers(2, 5)), int(rng.integers(2, 4))), 0, 0, 360, float(rng.uniform(.4, 1)), -1, cv2.LINE_AA)
    img = mix(img, col('#c6b79e'), peb*r*(1-cob)*.8)
    soil = np.zeros((H, W), np.float32)
    for (cx, cy, w, h) in FIELDS:
        d = np.maximum(np.abs(X-cx)-w/2, np.abs(Y-cy)-h/2)+(n2-.5)*.3; f = sm(-d, -.02, .12); fur = .5+.5*np.sin((Y-cy)*2*math.pi/.3+(n2-.5)*2); img = mix(img, mix(col('#6b4528'), col('#9c6b3e'), fur), f); soil = np.maximum(soil, f*(fur-.5)*.12)
    d = np.hypot((X-.6)/4.2, (Y+23.5)/2.8)+(n2-.5)*.6; img = mix(img, dirt, .7*sm(-d, -1.05, -.6))
    # worn ground under each building
    for k, (x, y) in SITES.items():
        if k in ('bridge', 'wheel'): continue
        d = np.hypot((X-x)/(3.6 if k == 'castle' else 2.1), (Y-y+.2)/(2.9 if k == 'castle' else 1.7))+(n2-.5)*.5; img = mix(img, dirt, .55*sm(-d, -1.05, -.75)*(1-cob)*keep)
    return img.clip(0, 1), Z+soil+cob*stones*.035
def ground(img, Z):
    gy_, gx_ = np.gradient(Z, 1/T); SL = sm(np.hypot(gx_, gy_), .4, 1.2)
    st = 4; Zs = cv2.GaussianBlur(Z.astype(np.float32), (0, 0), 1.2)[::st, ::st]; h, w = Zs.shape; gx = xs[::st]; gy = ys[::st]
    v = np.stack([np.tile(gx, h), np.repeat(gy, w), Zs.ravel()], 1); i = np.arange((h-1)*(w-1)); r = i//(w-1); c = i % (w-1); a = r*w+c; F = np.stack([a, a+w, a+w+1, a+1], 1)
    me = bpy.data.meshes.new('ground'); me.vertices.add(len(v)); me.vertices.foreach_set('co', v.ravel()); me.loops.add(len(F)*4); me.loops.foreach_set('vertex_index', F.ravel()); me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(len(F))*4); me.polygons.foreach_set('use_smooth', np.ones(len(F), bool)); me.update()
    uv = me.uv_layers.new(name='uv'); u = np.stack([(v[:, 0]-bx0)/(bx1-bx0), (v[:, 1]-by0)/(by1-by0)], 1); uv.data.foreach_set('uv', u[F.ravel()].ravel().astype(np.float32))
    cv2.imwrite('/tmp/ground.png', (img[..., ::-1]*255).astype(np.uint8)); cv2.imwrite('/tmp/bump.png', (cv2.normalize(Z.astype(np.float32)-cv2.GaussianBlur(Z.astype(np.float32), (0, 0), 6)+.06*(noise((H, W), 230, 7, 3)-.5)*(1-SL), None, 0, 1, cv2.NORM_MINMAX)*65535).astype(np.uint16))
    m = bpy.data.materials.new('ground'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; t = N.new('ShaderNodeTexImage'); t.image = bpy.data.images.load('/tmp/ground.png'); b = N.new('ShaderNodeTexImage'); b.image = bpy.data.images.load('/tmp/bump.png'); b.image.colorspace_settings.name = 'Non-Color'
    bp = N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = .5; bp.inputs['Distance'].default_value = .5; L.new(b.outputs[0], bp.inputs['Height']); s = N['Principled BSDF']; s.inputs['Roughness'].default_value = .95; s.inputs['Specular IOR Level'].default_value = .05; L.new(t.outputs[0], s.inputs['Base Color']); L.new(bp.outputs[0], s.inputs['Normal'])
    o = bpy.data.objects.new('ground', me); me.materials.append(m); bpy.context.collection.objects.link(o)
def water():
    R = spline(RIVER, 14); vs, fs, cs = [], [], []; w = [-1.35, -1.0, -.72, -.4, 0, .4, .72, 1.0, 1.35]
    for i, p in enumerate(R):
        d = R[min(i+1, len(R)-1)]-R[max(i-1, 0)]; d /= np.hypot(*d); n = np.array([-d[1], d[0]])
        if p[1] > 15.9: n = np.array([1.0, 0])
        up = 4.0 if p[1] > 17.3 else 0.0; 
        for q in w: vs.append((p[0]+n[0]*q, p[1]+n[1]*q, -.30+up)); cs.append(abs(q))
    k = len(w)
    for i in range(len(R)-1):
        if abs(vs[i*k][2]-vs[i*k+k][2]) > 1: continue
        for j in range(k-1): fs.append((i*k+j, i*k+j+1, i*k+k+j+1, i*k+k+j))
    me = bpy.data.meshes.new('water'); me.from_pydata(vs, [], fs); at = me.attributes.new('e', 'FLOAT', 'POINT'); at.data.foreach_set('value', cs); me.polygons.foreach_set('use_smooth', [True]*len(fs))
    m = bpy.data.materials.new('water'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; a = N.new('ShaderNodeAttribute'); a.attribute_name = 'e'; geo = N.new('ShaderNodeNewGeometry'); no = N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 2.2; no.inputs['Detail'].default_value = 4; no.inputs['Distortion'].default_value = 1.5; L.new(geo.outputs['Position'], no.inputs['Vector'])
    ad = N.new('ShaderNodeMath'); ad.operation = 'MULTIPLY_ADD'; ad.inputs[1].default_value = .55; L.new(no.outputs['Fac'], ad.inputs[0]); L.new(a.outputs['Fac'], ad.inputs[2]); r = N.new('ShaderNodeValToRGB'); e = r.color_ramp.elements
    e[0].position = .15; e[0].color = (*lin('#2c86a8'), 1); e[1].position = 1.0; e[1].color = (*lin('#58aebb'), 1); x = e.new(1.16 if 0 else .995); e[0].color = (*lin('#23718f'), 1)
    L.new(ad.outputs[0], r.inputs[0]); s = N['Principled BSDF']; s.inputs['Roughness'].default_value = .18; L.new(r.outputs[0], s.inputs['Base Color']); bp = N.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = .25; L.new(no.outputs['Fac'], bp.inputs['Height']); L.new(bp.outputs[0], s.inputs['Normal'])
    me.materials.append(m); bpy.context.collection.objects.link(bpy.data.objects.new('water', me))
    b = Build(2)   # the fall itself, a stack of pale ribbons
    prof = [(19.6, 3.70), (17.75, 3.71), (17.3, 3.62), (17.0, 3.2), (16.82, 2.2), (16.72, 1.0), (16.66, -.35)]; q = -11.95
    while q < -10.05:
        w = b.r.uniform(.05, .13); d = b.r.uniform(-.05, .05); v = b.r.uniform(.45, 1); c = 'white' if b.r.random() < .5 else 'water'
        b.mesh([(xx, y-(d if k > 1 else 0), z) for k, (y, z) in enumerate(prof) for xx in (q, q+w+.01)], [(2*k, 2*k+1, 2*k+3, 2*k+2)[::-1] for k in range(6)], c, v, True); q += w
    for i in range(22): b.ball(-11+b.r.uniform(-1.1, 1.1), 16.3-b.r.uniform(0, .7), -.25, b.r.uniform(.12, .3), 'white', 10, 6, var=.9)
    b.finish(0)
def scatter(img, Z):
    r = random.Random(11); kinds = {}
    def variant(name, fn, n):
        L = []
        for i in range(n): b = Build(20+i); fn(b); o = b.finish(0, name); o.location = (0, 0, -90); L.append(o.data)
        kinds[name] = L
    variant('pine', lambda b: props.pine(b), 3); variant('pinel', lambda b: props.pine(b, 'pine_l'), 2); variant('oak', lambda b: props.oak(b), 3); variant('oakd', lambda b: props.oak(b, 'leaf_d'), 2)
    variant('rock', lambda b: b.rock(0, 0, 0, .4), 4); variant('grass', props.grass, 4); variant('fl1', lambda b: props.flowers(b, 'pink'), 2); variant('fl2', lambda b: props.flowers(b, 'gold'), 2); variant('fl3', lambda b: props.flowers(b, 'blue'), 1); variant('bush', lambda b: b.bush(0, 0, 0, .34, 'leaf'), 2); variant('boul', lambda b: b.rock(0, 0, 0, 1, 'stone_d'), 3)
    def z(x, y): return float(Z[min(H-1, max(0, int((by1-y)*T))), min(W-1, max(0, int((x-bx0)*T)))])
    def put(k, x, y, s): 
        o = bpy.data.objects.new('i', r.choice(kinds[k])); o.location = (x, y, z(x, y)-.03); o.rotation_euler = (0, 0, r.uniform(0, 6.28)); o.scale = (s, s, s*r.uniform(.9, 1.15)); bpy.context.collection.objects.link(o)
    RR = spline(RIVER, 5); RD = [path(*e.split('-'), 5) for e in EDGE]
    near = lambda P, x, y: float(dist(P, np.array([[x]], np.float32), np.array([[y]], np.float32))[0, 0])
    def free(x, y, m): 
        if near(RR, x, y) < 1.35+m*.4: return False
        if min(near(p, x, y) for p in RD) < .75+m or math.hypot((x-.6)/5.2, (y+23.5)/3.6) < 1 or math.hypot((x-.5)/21, (y+17)/1.5) < 1 and x > -4: return False
        if any(abs(x-c[0]) < c[2]/2+.3+m and abs(y-c[1]) < c[3]/2+.3+m for c in FIELDS): return False
        return all(math.hypot((x-a)/(4.6 if k == 'castle' else 2.5), (y-c-.3)/(4 if k == 'castle' else 2.2)) > 1+m*.35 for k, (a, c) in SITES.items())
    def wild(x, y): return x < -13.2 and not (-19 < x and -4.5 < y < 5) or x > 17.4 or y < -18.6 or (y > 15.6 and abs(x-9.4) > 2.6) or (x < -12.8 and y > 5) or (14.5 < x and 12 < y)
    pts = []; tries = 0
    while len(pts) < 520 and tries < 40000:
        tries += 1; x, y = r.uniform(-22.5, 22.5), r.uniform(-35, 23)
        if not wild(x, y) or not free(x, y, .35) or any((x-a)**2+(y-c)**2 < .82 for a, c in pts): continue
        if y > 16.5 and (abs(z(x+.3, y)-z(x-.3, y)) > .55 or abs(z(x, y+.3)-z(x, y-.3)) > .7 or z(x, y) > 6.6): continue
        pts.append((x, y)); put(r.choice(['pine', 'pine', 'pinel']) if (y > 9 or x < -12 or r.random() < .45) else r.choice(['oak', 'oakd', 'pine']), x, y, r.uniform(.85, 1.4))
    print('trees', len(pts))
    for _ in range(1500):
        x, y = r.uniform(-20, 20), r.uniform(-32, 17)
        if free(x, y, -.28): put(r.choice(['grass']*9+['fl1', 'fl2', 'fl3', 'rock', 'bush']), x, y, r.uniform(.6, 1.1))
    for p in spline(RIVER, 7):
        for e in (-1, 1):
            x, y = p[0]+e*r.uniform(1.2, 1.55), p[1]+r.uniform(-.4, .4)
            if r.random() < .75 and y < 16 and abs(y+2.6) > 1.3: put('rock', x, y, r.uniform(.35, .95))
    for i in range(46):
        x = r.uniform(-20, 20); y = 16.6+.7*math.sin(x*.7)+r.uniform(-.6, .4)
        if abs(x+11) > 1.7 and abs(x-9.4) > 2.4: put('boul', x, y, r.uniform(.35, 1.0))
    b = Build(6)
    for (cx, cy, w, h) in FIELDS:
        a, c, d, e = cx-w/2-.25, cx+w/2+.25, cy-h/2-.25, cy+h/2+.25; b.fence((a, e), (c, e)); b.fence((a, d), (a, e)); b.fence((c, d), (c, e)); b.fence((a, d), (cx-.5, d)); b.fence((cx+.5, d), (c, d))
    b.finish(.012)
if __name__ == '__main__':
    kit.EDGE = False; img, Z = paint(); sc = scene(26 if Q < 1 else 40, False); camera(sc, 40, 40, 0, 0, PPU*Q); ground(img, Z); water(); scatter(img, Z); f = f'{OUT}/terrain{"" if Q == 1 else "_p"}.png'; render(sc, f); print('OK terrain')
