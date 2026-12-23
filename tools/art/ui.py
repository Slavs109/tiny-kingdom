"""Interface frames, clouds, logo and the main-menu vista."""
import os, sys, math, cv2
import kit; from kit import *; from layout import noise, sm
import buildings as B, props, people
PI = math.pi; O = os.environ.get('ART_OUT', '/home/claude/art_out'); D = O+'/ui'; os.makedirs(D, exist_ok=True)
PAL.update(parch='#ecd9ae', parch_d='#d9bd86', bronze='#b0753a', btn_g='#5f9a3a', btn_r='#b8432f', btn_b='#3f74a8', btn_y='#e0a02e', btn_x='#8d8478', panelw='#6a4327', inset='#4a2f1f', knob='#f4d27a')
def flat(name, W, H, fn, P=2, spp=40, sun=3.4, ol=.5):
    """Top-down render of a W x H dp piece with 6 dp of margin for its shadow."""
    f = f'{D}/{name}.png'
    if os.path.exists(f): return
    u = 1/40; M = 6; sc = scene(spp, sun=sun, sky_k=1.05); camera(sc, (W+2*M)*u, (H+2*M)*u, 0, 0, 40*P, PI/2)
    bpy.data.objects['sun'].rotation_euler = (math.radians(-28), math.radians(-24), 0); catcher(sc); b = Build(5); fn(b, W*u, H*u); b.finish(.018); render(sc, f)
    cv2.imwrite(f, ink(cv2.imread(f, -1), ol)); print('OK ui', name, flush=True)
def rim(b, w, h, t, m, z0, hh, inset=0):
    w -= 2*inset; h -= 2*inset
    for s in (-1, 1): b.box(0, s*(h/2-t/2), z0, w, t, hh, m, topy=.6, var=.5); b.box(s*(w/2-t/2), 0, z0, t, h, hh, m, top=.6, topy=1, var=.5)
def panel(b, w, h):
    b.box(0, 0, 0, w, h, .06, 'bronze', var=.4); b.box(0, 0, .06, w-.1, h-.1, .02, 'parch', var=.5); rim(b, w, h, .13, 'bronze', .05, .07); rim(b, w, h, .055, 'gold', .1, .05, .035)
    for x in (-1, 1):
        for y in (-1, 1): X, Y = x*(w/2-.13), y*(h/2-.13); b.cyl(X, Y, .05, .20, .17, .1, 'gold', 8, smooth=False); b.ball(X, Y, .15, .09, 'red', 14, 8, (1, 1, .7))
def woodp(b, w, h):
    n = 4
    for i in range(n): b.box(0, -h/2+h*(i+.5)/n, 0, w, h/n-.012, .07, 'panelw', var=.35+.2*(i % 2))
    rim(b, w, h, .09, 'bronze', .05, .07); rim(b, w, h, .035, 'gold', .1, .04, .028)
    for x in (-1, 1):
        for y in (-1, 1): b.ball(x*(w/2-.075), y*(h/2-.075), .1, .07, 'gold', 12, 6, (1, 1, .7))
def button(c):
    def f(b, w, h): b.box(0, 0, 0, w, h, .08, 'bronze', var=.35); b.box(0, 0, .06, w-.07, h-.07, .07, 'gold', top=.975, topy=.93, var=.5); b.box(0, 0, .1, w-.15, h-.15, .12, c, top=.965, topy=.86, var=.5)
    return f
def chip(b, w, h): b.box(0, 0, 0, w, h, .06, 'bronze', var=.4); rim(b, w, h, .05, 'gold', .04, .06); b.box(0, 0, .05, w-.09, h-.09, .015, 'inset', var=.4)
def disc(c):
    def f(b, w, h): r = w/2; b.cyl(0, 0, 0, r, r*.97, .08, 'bronze', 40); b.cyl(0, 0, .07, r*.95, r*.9, .06, 'gold', 40); b.cyl(0, 0, .1, r*.82, r*.76, .1, c, 40)
    return f
def ribbon(b, w, h):
    for s in (-1, 1): b.mesh([(s*(w/2-.55), -h/2, .02), (s*w/2, -h/2-.02, .0), (s*(w/2-.17), -.06, .0), (s*w/2, h/2-.15, .0), (s*(w/2-.55), h/2-.13, .02)], [(0,1,2,3,4) if s > 0 else (4,3,2,1,0)], 'red', .1)
    b.box(0, .05, .02, w-.7, h-.1, .09, 'red', var=.5); 
    for s in (-1, 1): b.box(0, .05+s*(h/2-.12), .1, w-.7, .03, .03, 'gold')
def fill(b, w, h): b.box(0, 0, 0, w, h, .1, 'btn_y', topy=.7, var=.6)
def frames():
    flat('panel', 132, 132, panel); flat('wood', 120, 64, woodp); flat('chip', 72, 30, chip); flat('ribbon', 230, 46, ribbon); flat('fill', 40, 12, fill); flat('knob', 26, 26, disc('knob'))
    for k, c in dict(green='btn_g', red='btn_r', blue='btn_b', gray='btn_x', amber='btn_y').items(): flat('btn_'+k, 96, 44, button(c))
    for k, c in dict(round='panelw', roundg='btn_g', roundr='btn_r').items(): flat(k, 58, 58, disc(c))
    flat('slot', 74, 74, lambda b, w, h: (b.box(0, 0, 0, w, h, .06, 'bronze'), rim(b, w, h, .07, 'gold', .04, .07), b.box(0, 0, .05, w-.12, h-.12, .015, 'teal', var=.35)))
def clouds():
    for k in range(3):
        f = f'{D}/cloud{k}.png'
        if os.path.exists(f): continue
        kit.EDGE = False; sc = scene(28, sky_k=1.3, sun=3); camera(sc, 6, 3.4, 0, .3, 70); b = Build(30+k)
        for i in range(17): x = b.r.gauss(0, 1.05); b.ball(x, b.r.uniform(-.5, .5), b.r.uniform(-.1, .5)*(1-abs(x)/3), b.r.uniform(.4, .8)*(1-abs(x)/3.6), 'white', 18, 12, (1.25, 1, .72), var=.9)
        b.finish(0); render(sc, f); im = cv2.imread(f, -1).astype(np.float32); im = cv2.GaussianBlur(im, (0, 0), 2.2); a = im[..., 3:]/255; im[..., :3] = np.clip(im[..., :3]/np.maximum(a, .05)*.55+np.array([255, 250, 246])*.45, 0, 255); im[..., 3] *= .92
        cv2.imwrite(f, im.astype(np.uint8)); print('OK cloud', k, flush=True); kit.EDGE = True
def text(body, size, m, z=0, ex=.09, bev=.03, y=0):
    c = bpy.data.curves.new('t', 'FONT'); c.font = bpy.data.fonts.load(O+'/fonts/title.ttf'); c.body = body; c.size = size; c.extrude = ex; c.bevel_depth = bev; c.bevel_resolution = 2; c.align_x = 'CENTER'; c.materials.append(mat(m))
    o = bpy.data.objects.new('t', c); o.location = (0, y, z); bpy.context.collection.objects.link(o); return o
def logo():
    f = f'{D}/logo.png'
    if os.path.exists(f): return
    sc = scene(64, sun=3.6, sky_k=1.0); camera(sc, 9, 6.2, 0, .3, 110, PI/2); bpy.data.objects['sun'].rotation_euler = (math.radians(-30), math.radians(-24), 0); catcher(sc)
    for t, s, y in (('Tiny', 2.1, .35), ('Kingdom', 2.55, -1.72)):
        text(t, s, 'dark', 0, .05, .16, y); text(t, s, 'wood_d', .1, .08, .10, y); text(t, s, 'gold', .3, .1, .035, y)
    b = Build(3)
    with b.push(0, 2.15, .15):   # crown lying flat above the name
        v = [(-.75, -.35), (.75, -.35), (.95, .42), (.42, .05), (0, .6), (-.42, .05), (-.95, .42)]; n = len(v)
        b.mesh([(x, y, 0) for x, y in v]+[(x*.95, y*.95, .25) for x, y in v], [tuple(range(n, 2*n))]+[(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], 'gold', .6)
        for x, y, c in ((-.95, .45, 'crystal'), (0, .64, 'red'), (.95, .45, 'crystal')): b.ball(x, y, .2, .12, c, 14, 8)
        for x in (-.45, 0, .45): b.ball(x, -.18, .25, .1, 'red' if x == 0 else 'purple', 12, 6)
    for s in (-1, 1):   # crossed laurel
        for k in range(9): a = k*.13; b.ball(s*(1.35+.27*k), 1.95-.55*math.sin(k*.17)*1.2, .12, .15, 'leaf' if k % 2 else 'leaf_d', 10, 6, (1.5, .7, .5))
    b.finish(.03); render(sc, f); cv2.imwrite(f, ink(cv2.imread(f, -1), .55, 2)); print('OK logo', flush=True)
def vista():
    """Golden-hour view of the finished kingdom; the sky stays transparent so clouds can drift behind it."""
    f = f'{D}/vista.png'
    if os.path.exists(f): return
    kit.EDGE = False; W, H = 1440, 1920; sc = scene(36, sun=5.2, sky=(.72, .74, .95), sky_k=.62); s = bpy.data.objects['sun']; s.data.color = (1, .76, .50); s.data.angle = .06; s.rotation_euler = (math.radians(57), math.radians(-38), math.radians(-10))
    cd = bpy.data.cameras.new('c'); cd.lens = 25; cd.sensor_fit = 'VERTICAL'; cd.clip_end = 900; o = bpy.data.objects.new('c', cd); sc.collection.objects.link(o); sc.camera = o; o.location = (0, -31, 8.2); o.rotation_euler = (math.radians(88.5), 0, 0); sc.render.resolution_x = W; sc.render.resolution_y = H
    n = 520; xs = np.linspace(-60, 60, n); ys = np.linspace(-34, 95, n); X, Y = np.meshgrid(xs, ys); path = 1.6*np.sin(Y*.23+.6)*sm(-Y, -4, 22); nz = noise((n, n), 40, 3)
    Z = 2.2*np.exp(-((X/8.5)**2+((Y-6)/6.5)**2)**2)+(nz-.5)*.35+1.6*sm(np.abs(X), 8, 26)*(.4+nz)+sm(Y, 20, 34)*(noise((n, n), 5, 8)*7-1)+sm(Y, 46, 74)*(3+np.abs(noise((n, n), 9, 5)-.5)*44+noise((n, n), 6, 6)*8)
    me = bpy.data.meshes.new('g2'); me.from_pydata(np.stack([X.ravel(), Y.ravel(), Z.ravel()], 1).tolist(), [], [(i*n+j, i*n+j+1, i*n+n+j+1, i*n+n+j) for i in range(n-1) for j in range(n-1)]); me.polygons.foreach_set('use_smooth', [True]*len(me.polygons))
    h = lambda a: np.array(lin(a)); g = h('#6f9d3d')[None, None]*(1-nz[..., None])+h('#a3bf52')*nz[..., None]; g *= .9; pd = np.abs(X-path); t = sm(-(pd+(nz-.5)*.8), -1.0, -.65)[..., None]*(Y < 2.4)[..., None]; g = g*(1-t)+h('#c79f69')*t
    far = sm(Y, 24, 80)[..., None]; g = g*(1-far)+h('#7f86a8')*far; sn = (sm(Z, 17, 21)*sm(Y, 40, 50))[..., None]; g = g*(1-sn)+h('#f3e3dc')*sn
    ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); ca.data.foreach_set('color', np.concatenate([g, np.ones_like(g[..., :1])], -1).ravel().astype(np.float32)); m = bpy.data.materials.new('g2'); m.use_nodes = True; a = m.node_tree.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'Col'; p = m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(a.outputs[0], p.inputs[0]); p.inputs['Roughness'].default_value = 1; p.inputs['Specular IOR Level'].default_value = 0; me.materials.append(m); bpy.context.collection.objects.link(bpy.data.objects.new('g2', me))
    zz = lambda x, y: float(Z[int(np.clip((y+34)/129*(n-1), 0, n-1)), int(np.clip((x+60)/120*(n-1), 0, n-1))]); anchors = []
    def put(fn, x, y, s, seed=3, rz=0, bevel=.02):
        b = Build(seed)
        with b.push(x, y, zz(x, y)-.08, rz, s): fn(b)
        b.finish(bevel); anchors.extend(b.anchors)
    put(lambda b: B.castle(b, 4), 0, 6, 1.75)
    for fn, x, y, s, rz in ((lambda b: B.house(b, 4), -6.6, -2.4, 1.05, .1), (B.townhall, 6.6, -1.4, 1.05, .1), (lambda b: B.house(b, 2), 8.8, -8.2, 1.0, 1.0), (B.blacksmith, -8.6, -9.2, 1.0, .15), (B.watchtower, 10.5, 5, 1.3, 0), (B.watchtower, -11, 6, 1.3, 0), (lambda b: B.farm(b, 2), 12.5, -1, 1.0, 0), (B.market, 4.6, -11.5, .8, .2)): put(fn, x, y, s, 3, rz)
    b = Build(2); 
    with b.push(-11.5, -.5, zz(-11.5, -.5), .3, 1.3): B.windmill_base(b); B.windmill_sail(b, .4)
    b.finish()
    for k, x, y, r in (('king', .9, -14.5, .5), ('soldier2', -1.0, -15.4, .7), ('woman', 3.3, -14.2, -.5), ('farmer', -3.5, -13.0, .6), ('trader', 2.6, -9.5, -.8), ('villager', -1.8, -8.3, 2.5)): put(lambda b: people.person(b, k, .5, .03), x, y, 1.45, 7, r, .008)
    lib = {k: [] for k in ('p', 'o', 'f', 'g')}
    for i in range(3):
        for k, fn in (('p', props.pine), ('o', props.oak), ('f', props.flowers), ('g', props.grass)): b = Build(40+i); fn(b); q = b.finish(0); q.location = (0, -400, 0); lib[k].append(q.data)
    r = random.Random(5)
    for _ in range(620):
        x, y = r.uniform(-34, 34), r.uniform(-26, 44); 
        if (abs(x) < 9.5 and y < 13) or (abs(x) < 14 and -12 < y < 8) or (y < -14 and abs(x) < 5.5): continue
        ob = bpy.data.objects.new('i', r.choice(lib['p' if r.random() < .6 or y > 14 else 'o'])); s = r.uniform(1.1, 1.9); ob.location = (x, y, zz(x, y)-.1); ob.scale = (s, s, s*r.uniform(.95, 1.25)); ob.rotation_euler = (0, 0, r.uniform(0, 6)); bpy.context.collection.objects.link(ob)
    for q in range(1500):
        x, y = r.uniform(-17, 17), r.uniform(-25, 0)
        if abs(x-1.6*math.sin(y*.23+.6)) < 1.5: continue
        ob = bpy.data.objects.new('i', r.choice(lib['f' if q < 260 else 'g'])); ob.location = (x, y, zz(x, y)-.02); ob.scale = (r.uniform(.8, 1.3),)*3; ob.rotation_euler = (0, 0, r.uniform(0, 6)); bpy.context.collection.objects.link(ob)
    render(sc, f); from bpy_extras.object_utils import world_to_camera_view as wc
    import json; L = []
    for k, *p in anchors:
        q = wc(sc, o, Vector(p)); 
        if k != 'window' and 0 < q.x < 1 and 0 < q.y < 1: L.append([k, round(q.x*W), round((1-q.y)*H)])
    json.dump(L, open(D+'/vista.json', 'w')); print('OK vista', flush=True); kit.EDGE = True
if __name__ == '__main__': frames(); clouds(); logo(); vista()
