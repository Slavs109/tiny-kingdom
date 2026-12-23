"""Blender modelling kit for Tiny Kingdom's original art.

Every sprite in the game is modelled and rendered from these primitives, so
proportions, light, palette and edge treatment stay consistent.
Needs: pip install bpy opencv-python-headless numpy
"""
import bpy, math, random, os
import numpy as np
from mathutils import Matrix, Vector

PPU = 80                      # pixels per world unit
ELEV = math.radians(40)       # camera elevation
SE, CE = math.sin(ELEV), math.cos(ELEV)

# ------------------------------------------------------------------ palette
PAL = dict(
    stone='#a99f92', stone_d='#7d7670', stone_l='#c9bfae', plaster='#ead9b4', plaster2='#dcc194',
    wood='#8a5a34', wood_d='#5b3a25', wood_l='#b98350', thatch='#d8a94a', thatch_d='#b98834',
    roof_r='#b8492f', roof_b='#3f6d9b', roof_g='#4e7f5a', roof_p='#6f4f8f', slate='#5b6675',
    gold='#f0b93a', iron='#5c6068', iron_l='#8d939c', leaf='#6f9f3c', leaf_d='#3f7340', leaf_l='#9cc04a',
    pine='#33684a', pine_l='#4c8757', bark='#6b4630', grass='#7fae48', dirt='#a97c4c', soil='#7a4f30',
    red='#c33a2c', blue='#2f62a8', cream='#f4e6c0', skin='#f0b98c', skin2='#c98a5e', cloth='#d9c7a0',
    hay='#e6bd55', wheat='#e9b93f', dark='#2a211d', glow='#f7b64a', water='#4aa3b8', purple='#73479a',
    crystal='#6fd0dd', ore='#d08a3e', pink='#e58aa0', white='#f6f1e4', leather='#94603a', hair='#5a3520',
    orange='#e08a35', green='#4f8a46', teal='#2f8f8a',
)

def lin(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return [x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in c]

_mats = {}
EDGE = True      # worn-edge highlight; skipped on tiny figures
def mat(name):
    """Painterly material: brushy colour variation, cool creases and a light worn edge."""
    if name in _mats: return _mats[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links
    bsdf = N['Principled BSDF']; base = lin(PAL[name])
    if name in ('glow',):
        bsdf.inputs['Emission Color'].default_value = (*base, 1); bsdf.inputs['Emission Strength'].default_value = .85
        bsdf.inputs['Base Color'].default_value = (*base, 1); _mats[name] = m; return m
    metal = name in ('gold', 'iron', 'iron_l')
    bsdf.inputs['Roughness'].default_value = .38 if metal else .82
    bsdf.inputs['Metallic'].default_value = .35 if metal else 0
    bsdf.inputs['Specular IOR Level'].default_value = .5 if metal else .15
    geo = N.new('ShaderNodeNewGeometry')
    mp = N.new('ShaderNodeMapping'); L.new(geo.outputs['Position'], mp.inputs[0])
    mp.inputs['Scale'].default_value = (1, 1, .45) if 'wood' in name or name == 'bark' else (1, 1, 1)
    no = N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value = 5.5 if 'wood' in name else 3.2
    no.inputs['Detail'].default_value = 5; no.inputs['Distortion'].default_value = 1.4
    L.new(mp.outputs[0], no.inputs['Vector'])
    ramp = N.new('ShaderNodeValToRGB'); e = ramp.color_ramp.elements
    dk = [c*k for c, k in zip(base, (.56, .52, .62))]; lt = [min(1, c*k+.015) for c, k in zip(base, (1.42, 1.34, 1.16))]
    e[0].position = .34; e[0].color = (*dk, 1); e[1].position = .68; e[1].color = (*lt, 1)
    mid = ramp.color_ramp.elements.new(.5); mid.color = (*base, 1)
    L.new(no.outputs['Fac'], ramp.inputs[0])
    at = N.new('ShaderNodeAttribute'); at.attribute_name = 'var'
    hsv = N.new('ShaderNodeHueSaturation'); L.new(ramp.outputs[0], hsv.inputs['Color'])
    mr = N.new('ShaderNodeMapRange'); mr.inputs['To Min'].default_value = .74; mr.inputs['To Max'].default_value = 1.26
    L.new(at.outputs['Fac'], mr.inputs['Value']); L.new(mr.outputs[0], hsv.inputs['Value'])
    ao = N.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value = .45; ao.samples = 4
    mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'; mx.inputs[0].default_value = 1
    ar = N.new('ShaderNodeValToRGB'); ar.color_ramp.elements[0].color = (.30, .22, .34, 1); ar.color_ramp.elements[0].position = .25
    ar.color_ramp.elements[1].position = .85
    L.new(ao.outputs['AO'], ar.inputs[0]); L.new(hsv.outputs[0], mx.inputs[6]); L.new(ar.outputs[0], mx.inputs[7])
    if not EDGE: L.new(mx.outputs[2], bsdf.inputs['Base Color']); _mats[name] = m; return m
    # worn, sun-caught edges
    bv = N.new('ShaderNodeBevel'); bv.inputs['Radius'].default_value = .035; bv.samples = 4
    dot = N.new('ShaderNodeVectorMath'); dot.operation = 'DOT_PRODUCT'
    L.new(bv.outputs[0], dot.inputs[0]); L.new(geo.outputs['True Normal'], dot.inputs[1])
    em = N.new('ShaderNodeMapRange'); em.inputs['From Min'].default_value = .985; em.inputs['From Max'].default_value = .86
    em.inputs['To Max'].default_value = .5
    L.new(dot.outputs['Value'], em.inputs['Value'])
    mx2 = N.new('ShaderNodeMix'); mx2.data_type = 'RGBA'; mx2.blend_type = 'SCREEN'
    L.new(em.outputs[0], mx2.inputs[0]); L.new(mx.outputs[2], mx2.inputs[6])
    mx2.inputs[7].default_value = (*[min(1, c*.9+.06) for c in base], 1)
    L.new(mx2.outputs[2], bsdf.inputs['Base Color'])
    _mats[name] = m
    return m


class Build:
    """Accumulates chunky primitives into one mesh. Transforms use a matrix stack."""
    def __init__(s, seed=1):
        s.v = []; s.f = []; s.m = []; s.c = []; s.sm = []; s.slots = []; s.M = [Matrix.Identity(4)]
        s.r = random.Random(seed); s.anchors = []
    def anchor(s, kind, x, y, z): s.anchors.append((kind, *(s.M[-1] @ Vector((x, y, z)))))
    def push(s, x=0, y=0, z=0, rz=0, sc=1, rx=0, ry=0):
        t = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rz, 4, 'Z') @ Matrix.Rotation(rx, 4, 'X') @ Matrix.Rotation(ry, 4, 'Y')
        t = t @ (Matrix.Diagonal((*sc, 1)) if isinstance(sc, tuple) else Matrix.Scale(sc, 4)); s.M.append(s.M[-1] @ t); return s
    def pop(s): s.M.pop(); return s
    def __enter__(s): return s
    def __exit__(s, *a): s.pop()
    def slot(s, m):
        if m not in s.slots: s.slots.append(m)
        return s.slots.index(m)
    def mesh(s, vs, fs, m, var=None, smooth=False):
        o = len(s.v); M = s.M[-1]; var = s.r.random() if var is None else var; k = s.slot(m)
        s.v += [tuple(M @ Vector(p)) for p in vs]
        flip = M.determinant() < 0
        for f in fs:
            f = [i+o for i in f]; s.f.append(f[::-1] if flip else f); s.m.append(k); s.c.append(var); s.sm.append(smooth)
    def box(s, x, y, z, sx, sy, sz, m, rz=0, rx=0, ry=0, top=1.0, topy=None, var=None, j=0):
        """Box standing on z, optionally tapered to `top` at the top and jittered."""
        topy = top if topy is None else topy; a, b = sx/2, sy/2; r = s.r
        vs = [(-a,-b,0),(a,-b,0),(a,b,0),(-a,b,0),(-a*top,-b*topy,sz),(a*top,-b*topy,sz),(a*top,b*topy,sz),(-a*top,b*topy,sz)]
        if j: vs = [(p[0]+r.uniform(-j,j), p[1]+r.uniform(-j,j), p[2]+r.uniform(-j,j)) for p in vs]
        with s.push(x, y, z, rz, 1, rx, ry):
            s.mesh(vs, [(0,3,2,1),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)], m, var)
    def cyl(s, x, y, z, r1, r2, h, m, n=14, var=None, smooth=True, rx=0, ry=0, rz=0, cap=True):
        vs = []; fs = []
        for k, (rr, zz) in enumerate(((r1, 0), (r2, h))):
            vs += [(rr*math.cos(2*math.pi*i/n), rr*math.sin(2*math.pi*i/n), zz) for i in range(n)]
        side = [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)]
        with s.push(x, y, z, rz, 1, rx, ry):
            v = s.r.random() if var is None else var
            s.mesh(vs, side, m, v, smooth)
            if cap: s.mesh(vs, [tuple(range(n))[::-1], tuple(range(n, 2*n))], m, v)
    def ball(s, x, y, z, r, m, n=12, k=8, sq=(1,1,1), j=0, var=None, smooth=True):
        vs = [(0,0,-r)]; fs = []
        for a in range(1, k):
            t = math.pi*a/k
            for i in range(n):
                rr = r*(1+s.r.uniform(-j, j)); p = 2*math.pi*i/n
                vs.append((rr*math.sin(t)*math.cos(p), rr*math.sin(t)*math.sin(p), -rr*math.cos(t)))
        vs.append((0,0,r)); q = lambda a,i: 1+(a-1)*n+i % n
        for i in range(n): fs.append((0, q(1,i+1), q(1,i)))
        for a in range(1, k-1):
            for i in range(n): fs.append((q(a,i), q(a,i+1), q(a+1,i+1), q(a+1,i)))
        for i in range(n): fs.append((q(k-1,i), q(k-1,i+1), len(vs)-1))
        with s.push(x, y, z, 0, sq): s.mesh(vs, fs, m, var, smooth)
    def beam(s, a, b, w, m, d=None, var=None):
        """Square timber from point a to point b."""
        a, b = Vector(a), Vector(b); q = (b-a).to_track_quat('Z', 'Y').to_matrix().to_4x4()
        s.M.append(s.M[-1] @ Matrix.Translation(a) @ q); s.box(0, 0, 0, w, d or w, (b-a).length, m, var=var); s.M.pop()

    # ---- architecture
    def stones(s, x, y, z, w, d, h, m='stone', size=.34, fill=.5, core=None, bumps=.05):
        """Masonry block: solid core with irregular protruding stones on the faces."""
        s.box(x, y, z, w, d, h, core or m, var=.42)
        rows = max(1, round(h/size/.62)); rh = h/rows
        for face in range(4):
            L = w if face % 2 == 0 else d; D = d if face % 2 == 0 else w; rz = (0, math.pi/2, math.pi, -math.pi/2)[face]
            with s.push(x, y, z, rz):
                for i in range(rows):
                    p = -L/2; k = 0
                    while p < L/2-.05:
                        l = min(s.r.uniform(.7, 1.35)*size, L/2-p)
                        if s.r.random() < fill:
                            s.box(p+l/2, -D/2, rh*i+.012, max(.04, l-.035), bumps*2*s.r.uniform(.5, 1.1), rh-.03, m, j=.008)
                        p += l
    def tower(s, x, y, z, r, h, m='stone', size=.34, fill=.5, taper=.94):
        s.cyl(x, y, z, r, r*taper, h, m, 26, var=.42)
        rows = max(1, round(h/size/.62)); rh = h/rows; n = max(8, round(2*math.pi*r/size))
        for i in range(rows):
            rr = r*(1-(1-taper)*(i+.5)/rows)
            for k in range(n):
                if s.r.random() < fill:
                    a = 2*math.pi*(k+.5*(i % 2))/n
                    s.box(x+rr*math.cos(a), y+rr*math.sin(a), z+rh*i+.012, .1*s.r.uniform(.6, 1.1), 2*math.pi*rr/n*.9, rh-.03, m, rz=a, j=.008)
    def crenel(s, x, y, z, r, m='stone', n=10, sz=.2):
        s.cyl(x, y, z, r*1.08, r*1.16, .16, m, 26, var=.6); s.cyl(x, y, z+.16, r*1.16, r*1.16, .1, m, 26, var=.4)
        for k in range(n):
            a = 2*math.pi*k/n; s.box(x+r*1.05*math.cos(a), y+r*1.05*math.sin(a), z+.24, sz*.7, sz*1.25, sz*1.2, m, rz=a, j=.01)
    def gable(s, x, y, z, w, d, h, m, over=.18, rz=0, tile=.26, sag=.06, ridge='wood_d', thick=.07):
        """Pitched roof whose ridge runs along local x, laid course by course."""
        with s.push(x, y, z, rz):
            W, hd = w/2+over, d/2+over; H = h*(hd/(d/2)); z0 = h-H; slope = math.atan2(H, hd); L = math.hypot(H, hd)
            s.mesh([(-w/2,-d/2,0),(w/2,-d/2,0),(w/2,d/2,0),(-w/2,d/2,0),(-w/2,0,h*.97),(w/2,0,h*.97)],
                   [(0,1,5,4),(2,3,4,5),(1,2,5),(3,0,4),(0,3,2,1)], 'wood_d', .3)
            rows = max(3, round(L/tile)); cols = max(3, round(2*W/tile/1.05)); straw = m in ('thatch', 'thatch_d', 'hay')
            for side in (1, -1):
                for i in range(rows):
                    t = i/rows; rowv = s.r.random()
                    # staggered joints whose first and last tile always reach the verge
                    st = .5 if i % 2 else 0; cuts = [-W]+[-W+(c+st)*2*W/cols+s.r.uniform(-.02, .02) for c in range(1, cols)]+[W]
                    for x0, x1 in zip(cuts, cuts[1:]):
                        px = (x0+x1)/2; dz = -sag*math.sin(math.pi*(px+W)/(2*W))
                        ln = L/rows*1.35*(s.r.uniform(.95, 1.2) if straw else 1); tj = s.r.uniform(-.018, .018)
                        yy = -(hd-(t*L)*math.cos(slope)); zz = z0+t*L*math.sin(slope)+dz+tj+.02
                        with s.push(px, side*yy, zz, 0, 1, side*slope):
                            s.box(0, side*ln/2, 0, (x1-x0)*(1.04 if straw else .985), ln, thick*(1.5 if straw else 1), m,
                                  var=.5*rowv+.5*s.r.random(), j=.02 if straw else .006, rx=-side*.09)
            for c in range(cols):
                px = -W+(c+.5)*2*W/cols; s.box(px, 0, h-.01-sag*math.sin(math.pi*(c+.5)/cols), 2*W/cols*1.04, .17, .13, ridge if not straw else 'thatch_d', j=.01)
            for e in (-1, 1):
                for sd in (-1, 1): s.beam((e*(W+.01), sd*hd, z0+.02), (e*(W+.01), 0, h+.06), .1, 'wood_l' if ridge == 'wood_d' else ridge)
    def cone_roof(s, x, y, z, r, h, m, rows=None, flare=.12):
        rows = rows or max(4, round(h/.24)); n = max(10, round(2*math.pi*r/.24)); s.cyl(x, y, z, r*.96, .03, h*.98, m, 20, var=.3)
        for i in range(rows):
            t = i/rows; rr = r*(1-t)+(flare*(1-t)**6); k = max(5, round(n*(1-t*.8)))
            rn = r*(1-(i+1)/rows); a0 = s.r.random(); lean = math.atan2(h/rows, rr-rn+.001)
            for c in range(k):
                a = 2*math.pi*(c+a0)/k
                with s.push(x+rr*math.cos(a), y+rr*math.sin(a), z+h*t, a, 1, 0, 0):
                    s.box(-.5*(rr-rn), 0, 0, math.hypot(h/rows, rr-rn)*1.3, 2*math.pi*rr/k*.98, .055, m, ry=lean, j=.006)
        s.ball(x, y, z+h, .07, 'gold')
    def frame(s, x, y, z, w, d, h, wall='plaster', beam='wood', t=.1, braces=True, bays=2):
        """Half-timbered storey."""
        s.box(x, y, z, w, d, h, wall, var=.5)
        for f in range(4):
            L = w if f % 2 == 0 else d; D = d if f % 2 == 0 else w
            with s.push(x, y, z, f*math.pi/2):
                Y = -D/2-.01
                for zz in (t/2, h-t/2): s.beam((-L/2-.03, Y, zz), (L/2+.03, Y, zz), t, beam)
                for i in range(bays+1): s.beam((-L/2+L*i/bays, Y, 0), (-L/2+L*i/bays, Y, h), t, beam)
                if braces:
                    for i in range(bays):
                        a = -L/2+L*i/bays; b = a+L/bays
                        if (i+f) % 2: a, b = b, a
                        s.beam((a, Y, t), (b, Y, h-t), t*.75, beam)
    def window(s, x, y, z, w=.28, h=.38, rz=0, lit=True, shutters=True, m='wood_d'):
        with s.push(x, y, z, rz):
            if lit: s.anchor('window', 0, -.12, .05+h/2)
            s.box(0, -.02, 0, w+.12, .1, h+.12, m, var=.4); s.box(0, -.06, .05, w, .06, h, 'glow' if lit else 'dark')
            s.box(0, -.09, .05, .035, .04, h, m); s.box(0, -.09, .05+h/2, w, .04, .035, m); s.box(0, -.09, -.05, w+.2, .16, .06, 'wood_l')
            if shutters:
                for e in (-1, 1): s.box(e*(w/2+.13), -.07, .02, .14, .05, h+.06, 'wood_l' if shutters is True else shutters)
    def door(s, x, y, z, w=.42, h=.72, rz=0, m='wood', arch='stone_l'):
        with s.push(x, y, z, rz):
            for e in (-1, 1):
                for k in range(3): s.box(e*(w/2+.06), -.03, h*k/3.2, .13, .16, h/3.2-.02, arch, j=.008)
            for k in range(5):
                a = math.pi*(k+.5)/5; s.box((w/2+.06)*math.cos(a), -.03, h*.93+(w/2+.06)*math.sin(a)*.7, .14, .16, .16, arch, ry=math.pi/2-a, j=.006)
            for k in range(4): s.box(-w/2+w*(k+.5)/4, -.03, 0, w/4-.01, .06, h+(.12 if k in (1, 2) else 0), m)
            for zz in (.2, .7): s.box(0, -.075, h*zz, w*.92, .03, .05, 'iron')
            s.ball(w*.3, -.09, h*.48, .035, 'gold')
    def chimney(s, x, y, z, h=.9, w=.3): s.anchor('smoke', x, y, z+h+.1); s.stones(x, y, z, w, w, h, 'stone_d', .2, .6); s.box(x, y, z+h, w+.1, w+.1, .1, 'stone')
    def barrel(s, x, y, z=0, r=.17, h=.42):
        s.cyl(x, y, z, r*.86, r, h/2, 'wood', 12); s.cyl(x, y, z+h/2, r, r*.86, h/2, 'wood', 12); 
        for k in (.18, .72): s.cyl(x, y, z+h*k, r*1.03, r*1.05, .05, 'iron', 12)
        s.cyl(x, y, z+h, r*.72, r*.72, .015, 'wood_l', 12)
    def crate(s, x, y, z=0, a=.38, rz=.3, m='wood_l'):
        s.box(x, y, z, a, a, a, m, rz=rz, var=.4)
        with s.push(x, y, z, rz):
            for u in (-1, 1):
                for v in (-1, 1): s.box(u*a/2, v*a/2, -.005, .07, .07, a+.02, 'wood')
            for zz in (0, a-.06):
                for f in range(4):
                    with s.push(0, 0, zz, f*math.pi/2): s.box(0, -a/2-.005, 0, a, .05, .07, 'wood')
    def sack(s, x, y, z=0, r=.17, m='cloth'):
        s.ball(x, y, z+r*.85, r, m, sq=(1, .9, 1.05), j=.04); s.cyl(x, y, z+r*1.75, r*.3, r*.45, .1, m, 8)
    def flagpole(s, x, y, z, h=1.2): s.anchor('flag', x, y, z+h-.02); s.cyl(x, y, z, .035, .025, h, 'wood_d', 8); s.ball(x, y, z+h+.03, .06, 'gold')
    def banner(s, x, y, z, w=.34, h=.8, m='red', rz=0):
        with s.push(x, y, z, rz):
            s.mesh([(-w/2,0,0),(w/2,0,0),(w/2,-.03,-h),(0,-.03,-h*.8),(-w/2,-.03,-h),(-w/2,.03,0),(w/2,.03,0),(w/2,0,-h),(0,0,-h*.8),(-w/2,0,-h)],
                   [(0,4,3,2,1),(5,6,7,8,9),(0,1,6,5),(1,2,7,6),(4,0,5,9),(2,3,8,7),(3,4,9,8)], m, .5)
            s.beam((-w/2-.06, 0, .02), (w/2+.06, 0, .02), .05, 'wood_d'); s.cyl(0, -.03, -h*.42, .085, .085, .02, 'gold', 10, rx=math.pi/2)
    def torch(s, x, y, z=0, h=.9): s.anchor('torch', x, y, z+h+.18); s.cyl(x, y, z, .04, .05, h, 'wood_d', 8); s.cyl(x, y, z+h, .06, .1, .12, 'iron', 8); s.ball(x, y, z+h+.16, .08, 'glow', 8, 6, (1, 1, 1.4))
    def fence(s, a, b, n=None, h=.42, m='wood_l'):
        a, b = Vector((*a, 0)), Vector((*b, 0)); L = (b-a).length; n = n or max(1, round(L/.55)); an = math.atan2(b.y-a.y, b.x-a.x)
        for i in range(n+1):
            p = a.lerp(b, i/n); s.box(p.x, p.y, 0, .1, .1, h*s.r.uniform(.95, 1.15), m, rz=an, top=.8, j=.012)
        for zz in (.16, .32): s.beam((a.x, a.y, zz*h/.42), (b.x, b.y, zz*h/.42), .055, m)
    def rock(s, x, y, z=0, r=.3, m='stone', sq=.75):
        s.ball(x, y, z+r*.3, r, m, 7, 5, (s.r.uniform(.9, 1.3), s.r.uniform(.8, 1.1), sq), j=.16, smooth=False)
    def bush(s, x, y, z=0, r=.3, m='leaf', n=5, dots=None):
        for i in range(n):
            a = 6.283*i/n; s.tuft(x+math.cos(a)*r*.6, y+math.sin(a)*r*.5, z+r*.5, r*.62, m)
        s.tuft(x, y, z+r*.8, r*.7, m)
        if dots:
            for i in range(9):
                a = s.r.uniform(0, 6.283); s.ball(x+math.cos(a)*r*.9, y-abs(math.sin(a))*r*.8, z+r*s.r.uniform(.4, 1.3), .05, dots, 6, 4)
    def tuft(s, x, y, z, r, m):
        """Leafy cluster: a lumpy core wearing chunky leaf cards."""
        s.ball(x, y, z, r*.86, m, 9, 6, j=.09, smooth=False, var=.25)
        n = int(34*(r/.4)**1.2)+12
        for i in range(n):
            u = s.r.uniform(-.55, 1); a = s.r.uniform(0, 6.283); q = math.sqrt(1-u*u); d = Vector((q*math.cos(a), q*math.sin(a), u))
            p = Vector((x, y, z))+d*r*.86; k = r*.24+.05; t = d.to_track_quat('Z', 'Y').to_matrix().to_4x4()
            s.M.append(s.M[-1] @ Matrix.Translation(p) @ t @ Matrix.Rotation(s.r.uniform(0, 6.28), 4, 'Z') @ Matrix.Rotation(.5, 4, 'X'))
            s.mesh([(-k*.6,0,0),(0,-k*.8,.03),(k*.6,0,0),(0,k,.05),(0,0,k*.35)], [(0,1,4),(1,2,4),(2,3,4),(3,0,4),(0,3,2,1)], m, .35+.65*max(0, u)*s.r.uniform(.6, 1)); s.M.pop()

    def finish(s, bevel=.022, name='b'):
        if not s.v: return None
        me = bpy.data.meshes.new(name); me.from_pydata(s.v, [], s.f); 
        for m in s.slots: me.materials.append(mat(m))
        me.polygons.foreach_set('material_index', s.m); me.polygons.foreach_set('use_smooth', s.sm)
        at = me.attributes.new('var', 'FLOAT', 'FACE'); at.data.foreach_set('value', s.c); me.update()
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        if bevel:
            b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = 1; b.limit_method = 'ANGLE'; b.angle_limit = .7; b.use_clamp_overlap = True
        return o


# ------------------------------------------------------------------ rendering
def scene(samples=40, transparent=True, sun=4.2, sky=(.62, .74, 1.0), sky_k=.75):
    bpy.ops.wm.read_factory_settings(use_empty=True); _mats.clear()
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; c = sc.cycles; c.device = 'CPU'; c.samples = samples
    c.use_denoising = True; c.denoiser = 'OPENIMAGEDENOISE'; c.max_bounces = 3; c.diffuse_bounces = 2; c.use_adaptive_sampling = True
    c.caustics_reflective = c.caustics_refractive = False; sc.render.use_persistent_data = True; sc.render.threads_mode = 'AUTO'
    sc.render.film_transparent = transparent; sc.view_settings.view_transform = 'Standard'; sc.view_settings.look = 'None'
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_mode = 'RGBA'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground')
    bg.inputs[0].default_value = (*sky, 1); bg.inputs[1].default_value = sky_k
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = sun; l.angle = .10; l.color = (1, .88, .70)
    o = bpy.data.objects.new('sun', l); o.rotation_euler = (math.radians(42), math.radians(-32), math.radians(-12)); sc.collection.objects.link(o)
    return sc

def camera(sc, w_units, h_units, cx=0, cy_up=0, ppu=PPU, elev=ELEV):
    """Orthographic game camera. The world origin lands at (w/2-cx, h/2+cy_up) from the top left."""
    cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cd.ortho_scale = max(w_units, h_units); cd.clip_end = 500
    o = bpy.data.objects.new('c', cd); sc.collection.objects.link(o); sc.camera = o
    up = Vector((0, math.sin(elev), math.cos(elev))); fwd = Vector((0, math.cos(elev), -math.sin(elev)))
    o.location = Vector((cx, 0, 0))+up*cy_up-fwd*120; o.rotation_euler = (math.pi/2-elev, 0, 0)
    sc.render.resolution_x = round(w_units*ppu); sc.render.resolution_y = round(h_units*ppu); sc.render.resolution_percentage = 100
    return o

def catcher(sc, size=60):
    me = bpy.data.meshes.new('g'); a = size; me.from_pydata([(-a,-a,0),(a,-a,0),(a,a,0),(-a,a,0)], [], [(0,1,2,3)])
    o = bpy.data.objects.new('g', me); sc.collection.objects.link(o); o.is_shadow_catcher = True; return o

def render(sc, path):
    os.makedirs(os.path.dirname(path) or '.', exist_ok=True); sc.render.filepath = path; bpy.ops.render.render(write_still=True)

def clear(keep=('sun', 'c', 'g')):
    for o in list(bpy.data.objects):
        if o.name not in keep: 
            d = o.data; bpy.data.objects.remove(o)
            if isinstance(d, bpy.types.Mesh): bpy.data.meshes.remove(d)

def ink(img, strength=.55, w=1):
    """Tint a thin dark outline just inside the opaque silhouette and tidy the shadow."""
    import cv2
    im = img.astype(np.float32)/255; a = im[..., 3]
    solid = (a > .86).astype(np.uint8); er = cv2.erode(solid, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*w+1, 2*w+1)))
    edge = cv2.GaussianBlur((solid-er).astype(np.float32), (0, 0), .6)
    k = (1-strength*np.clip(edge*1.3, 0, 1))[..., None]
    im[..., :3] = im[..., :3]*k+np.array([.10, .12, .20])*(1-k)*.55
    lum = im[..., :3].mean(-1, keepdims=True); im[..., :3] = np.clip(lum+(im[..., :3]-lum)*1.04, 0, 1)
    return (im*255+.5).clip(0, 255).astype(np.uint8)
