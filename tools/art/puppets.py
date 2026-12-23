"""Paper townsfolk, soldiers and raiders, drawn as separate jointed pieces.

A figure stands on y=0, facing right. Joints are shared so any piece fits any body:
hip (0,-27), shoulders (0,-54), neck (0,-60).  Units are map pixels.
"""
import math
from paper import *
S = 2.4      # drawn larger than the map needs, because battles show figures close up
C = dict(red='#e2483d', blue='#3f7fd6', green='#4fae4d', yellow='#ffcc3e', orange='#f28a2e', purple='#8a55c4', brown='#9a623c', dbrown='#6b4230', cream='#fff1cf', white='#ffffff', grey='#9aa5b5', dgrey='#606b7e', teal='#2fa7a0',
         skin='#ffd2a6', skin2='#d99a6c', pink='#f58ba6', hair='#7a4a2e', dark='#443542', straw='#f2c95c', gold='#ffc83a', steel='#cfd8e4', lime='#9bd04b', navy='#2d4f8f', beige='#e8cf9e', foe='#b04a5f', night='#554a78')
K = dict(
 villager=dict(top='green', leg='brown', hat='tuft', hair='hair'), woman=dict(top='pink', leg='pink', skirt=1, hat='bun', hair='orange', apron='white', tool='basket'),
 farmer=dict(top='cream', leg='blue', hat='straw', skin='skin2', hair='dark', tool='scythe', strap='blue'), lumberjack=dict(top='red', leg='navy', hat='beanie', hatc='green', hair='orange', beard='orange', tool='axe', check=1, wide=1.12),
 miner=dict(top='yellow', leg='dgrey', hat='lamp', hatc='orange', hair='grey', beard='white', tool='pick'), smith=dict(top='beige', leg='dbrown', hat='band', hatc='red', skin='skin2', hair='dark', beard='dark', apron='brown', tool='hammer', wide=1.2),
 builder=dict(top='orange', leg='brown', hat='paperhat', hatc='cream', hair='hair', tool='hammer'), trader=dict(top='purple', leg='dark', hat='turban', hatc='teal', skin='skin2', hair='dark', beard='dark', cape='yellow', tool='satchel'),
 king=dict(top='red', leg='dbrown', hat='crown', hair='white', beard='white', cape='purple', trim=1, tool='scepter', wide=1.15),
 spear0=dict(top='brown', leg='beige', hat='pot', hatc='grey', hair='hair', tool='spear', shield='brown'), spear1=dict(top='blue', leg='dgrey', hat='kettle', hatc='steel', hair='hair', tool='spear', shield='blue', belt='gold'), spear2=dict(top='white', leg='steel', hat='great', hatc='gold', tool='spear', shield='red', belt='gold', cape='red'),
 archer=dict(top='green', leg='brown', hat='hood', hatc='green', hair='orange', tool='bow', quiver=1), knight=dict(top='steel', leg='steel', hat='great', hatc='red', tool='sword', shield='yellow', belt='red', mount='horse'),
 brigand=dict(top='foe', leg='dark', hat='mask', hatc='dark', skin='skin2', hair='dark', tool='club', shield='dgrey', foe=1), slinger=dict(top='night', leg='dgrey', hat='hood', hatc='night', skin='lime', hair='dark', tool='bow', quiver=1, foe=1), rider=dict(top='dbrown', leg='dark', hat='horns', hatc='grey', skin='skin2', beard='orange', tool='axe', shield='foe', mount='boar', foe=1),
 baron=dict(top='dark', leg='foe', hat='top', hatc='dark', skin='lime', hair='dark', beard='dark', cape='foe', tool='sword', trim=1, wide=1.25, foe=1), witch=dict(top='night', leg='night', skirt=1, hat='witch', hatc='purple', skin='lime', hair='white', cape='dark', tool='staff', foe=1),
)
def part(w, h, ox, oy, ink=2.0): return Cut(w, h, ox, oy, S, ink)
def col(d, k, f='skin'): return C[d.get(k, f)]

def leg(d):
    c = part(34, 40, 13, 7); c.round(-6, -5, 12, 26, 5).fill(col(d, 'leg')); c.blob([(-7, 18), (-7, 27), (13, 27), (13, 21), (5, 16)]).fill(C['dbrown'] if d['leg'] != 'dbrown' else C['dark']); return c
def body(d):
    w = d.get('wide', 1); c = part(76, 72, 38, 46); T = C[d['top']]      # origin at the hip
    if d.get('cape'): c.poly((-15*w, -30), (8, -32), (4, 10), (-27*w, 14), (-22*w, 4)).fill(C[d['cape']])
    if d.get('quiver'): c.c.save(); c.c.rotate(-.35); c.round(-19, -34, 10, 24, 3).fill(C['brown']); [c.bar(-17+4*i, -42, -17+4*i, -34, 1.5, C['cream']) for i in range(3)]; c.c.restore()
    if d.get('skirt'): c.blob([(-11*w, -32), (11*w, -32), (15*w, -10), (24*w, 18), (0, 21), (-24*w, 18), (-15*w, -10)], .35).fill(T)
    else: c.blob([(-11*w, -33), (11*w, -33), (16*w, -18), (15*w, 5), (0, 8), (-15*w, 5), (-16*w, -18)], .55).fill(T)
    if d.get('check'):
        for i in range(-2, 3): c.line(i*7, -30, i*7, 4, shade_hex(T, .74), 1.6)
        for y in (-24, -15, -6): c.line(-13*w, y, 13*w, y, shade_hex(T, .74), 1.6)
    if d.get('apron'): c.round(-8*w, -20, 20*w, 30 if d.get('skirt') else 24, 5).fill(C[d['apron']])
    if d.get('strap'): c.bar(-7, -32, -6, 0, 3, C[d['strap']]); c.bar(8, -32, 9, 0, 3, C[d['strap']])
    if d.get('trim'): c.round(-3+4, -32, 7, 38, 2).fill(C['white']); [c.oval(4.5, -24+9*i, 1.5).flat(INK) for i in range(3)]
    if not d.get('skirt') and not d.get('trim'): c.round(-15*w, -6, 30*w, 6.5, 2).fill(C['dbrown']); c.round(3, -7.5, 9, 9, 2).fill(C[d.get('belt', 'gold')])
    return c
def arm(d, near=True):
    c = part(30, 40, 14, 9); T = C[d['top']]; c.round(-5.5, -5, 11, 23, 5.5).fill(T if near else shade_hex(T, .85)); c.oval(0, 21, 5.6).fill(col(d, 'skin')); return c
def shade_hex(h, k): return '#%02x%02x%02x' % tuple(int(255*v) for v in shade(h, k))
def head(d, blink=False):
    c = part(100, 106, 46, 78); sk = col(d, 'skin'); hr = C[d.get('hair', 'hair')]; h, hc = d['hat'], C[d.get('hatc', 'gold')]; ox = 3
    if h == 'bun': c.oval(-21, -28, 9).fill(hr)
    if h in ('hood', 'witch'): c.blob([(-24, -20), (-20, -42), (2, -50), (22, -40), (24, -14), (12, 2), (-16, 3)]).fill(hc if h == 'hood' else hr)
    if h == 'great':
        c.blob([(-21, -20), (-18, -40), (2, -46), (21, -38), (23, -16), (20, 1), (-17, 2)], .7).fill(C['steel']); c.round(-3, -27, 27, 6.5, 2).fill(C['dark'], crease=1); c.bar(12, -44, 12, -1, 3.2, hc); c.bar(-18, -30, -4, -30, 3, hc); [c.oval(3+6*(i % 3), -14+6*(i//3), 1.5).flat(INK) for i in range(6)]
        c.blob([(2, -45), (-6, -60), (-26, -56), (-33, -36), (-22, -42), (-10, -44)]).fill(hc if hc != C['gold'] else C['red']); return c
    if h not in ('hood',): c.oval(-3, -21, 21, 20).fill(hr)
    if d.get('beard') and d['beard'] == 'white': c.blob([(-10, -10), (22, -12), (19, 6), (6, 15), (-7, 7)]).fill(C[d['beard']])
    c.oval(-15, -15, 5, 6).fill(sk); c.blob([(-14, -22), (-8, -36), (8, -38), (20, -28), (21, -13), (10, -1), (-8, -2)]).fill(sk)
    if d.get('beard') and d['beard'] != 'white': c.blob([(-13, -13), (-4, -9), (8, -11), (21, -14), (20, 0), (8, 9), (-6, 5)]).fill(C[d['beard']])
    # face, turned a little toward the viewer
    if h == 'mask': c.blob([(-14, -28), (4, -30), (22, -27), (22, -17), (4, -16), (-13, -18)], .6).fill(C['dark'])
    for x in (3, 15):
        if h == 'mask': c.oval(x, -22, 4, 4.4).flat('#ffffff')
        if blink: c.line(x-3, -21, x+3, -21, INK, 2.2)
        else: c.oval(x, -22, 2.5, 4.2).flat(INK); c.oval(x+.8, -24, .9, 1.2).flat('#ffffff')
        if d.get('foe'): c.line(x-4 if x < 9 else x+4, -31, x+3 if x < 9 else x-3, -28, INK, 2.6)
        elif h not in ('straw', 'lamp'): c.line(x-3, -30, x+3, -30.5, hr if hr != C['white'] else C['grey'], 2.2)
    c.oval(-4, -14, 3.4, 2.4).flat('#f2836b', .55); c.oval(20, -13, 2.4, 2.2).flat('#f2836b', .55)
    c.oval(13, -15.5, 5, 4).fill(shade_hex(sk, .97) if not d.get('foe') else sk, crease=.82)
    if d.get('beard'): c.blob([(0, -10), (9, -13), (20, -10), (15, -6), (9, -9), (4, -6)]).fill(C[d['beard']])
    else: c.c.new_path(); c.c.arc(9, -10, 5, .25, PI-.5); c.stroke(INK, 2)
    # hats
    if h == 'tuft': c.blob([(-20, -22), (-19, -42), (-4, -52), (2, -45), (12, -49), (21, -34), (12, -31), (4, -36), (-6, -30), (-13, -31)]).fill(hr)
    if h == 'bun': c.blob([(-19, -16), (-22, -36), (-4, -47), (16, -42), (20, -29), (6, -36), (-8, -32), (-12, -22)]).fill(hr); c.bar(-21, -36, -14, -40, 4, C['red'])
    if h == 'straw': c.oval(1, -34, 38, 9).fill(hc if d.get('hatc') else C['straw']); c.blob([(-16, -36), (-13, -52), (2, -57), (16, -52), (19, -36), (2, -32)], .6).fill(C['straw']); c.poly((-16.5, -42), (18.5, -42), (19, -36), (2, -33), (-16, -36)).fill(C['red'])
    if h == 'beanie': c.blob([(-21, -31), (-17, -49), (0, -56), (17, -49), (21, -31)], .7).fill(hc); c.round(-23, -37, 46, 9, 4).fill(shade_hex(hc, 1.35)); c.oval(0, -57, 6).fill(C['cream'])
    if h == 'lamp': c.blob([(-20, -32), (-17, -47), (0, -54), (17, -47), (20, -32)], .7).fill(hc); c.round(-24, -36, 50, 7, 3).fill(hc); c.oval(15, -43, 7.5).fill(C['grey']); c.oval(16, -43, 4.6).fill('#fff7b8', crease=1)
    if h == 'band': c.blob([(-18, -26), (-17, -41), (0, -47), (17, -40), (19, -33), (0, -37)], .6).fill(hr); c.poly((-19, -36), (20, -36), (20, -29), (-19, -30)).fill(hc); c.poly((-18, -35), (-31, -41), (-29, -31)).fill(hc)
    if h == 'paperhat': c.poly((-26, -32), (1, -62), (28, -32)).fill('#fdf6df'); c.poly((-28, -31), (30, -31), (24, -41), (-22, -41)).fill('#f3e3b4'); c.line(1, -60, 1, -42, '#c9b27c', 1.6)
    if h == 'turban': c.blob([(-24, -30), (-22, -46), (-4, -57), (17, -50), (23, -32), (0, -27)], .7).fill(hc); c.c.new_path(); c.c.move_to(-22, -34); c.c.curve_to(-6, -36, 8, -46, 12, -54); c.stroke(INK, 1.8); c.c.new_path(); c.c.move_to(-14, -29); c.c.curve_to(4, -31, 18, -38, 20, -46); c.stroke(INK, 1.8); c.oval(5, -38, 5).fill(C['red'])
    if h == 'crown': c.poly((-19, -31), (-23, -54), (-11, -44), (0, -60), (11, -44), (23, -54), (20, -31)).fill(C['gold']); [c.oval(x, y, 3).fill(q) for x, y, q in ((-23, -55, C['blue']), (0, -60, C['red']), (23, -55, C['blue']))]; c.oval(1, -38, 4).fill(C['red'])
    if h in ('pot', 'kettle'): c.blob([(-20, -32), (-17, -48), (0, -55), (17, -48), (20, -32)], .7).fill(hc); c.round(-26, -36, 53, 7, 3.5).fill(hc); h == 'pot' and c.bar(-24, -34, -38, -40, 3, C['dgrey'])
    if h == 'hood': c.blob([(-25, -14), (-23, -40), (0, -57), (21, -42), (22, -31), (8, -38), (-8, -35), (-14, -22), (-13, -6)], .6).fill(hc); c.blob([(-6, -52), (-30, -54), (-22, -40)], .5).fill(hc) if not d.get('foe') else None
    if not d.get('foe') and h == 'hood': c.blob([(-10, -46), (-28, -66), (-30, -50), (-20, -42)], .6).fill(C['red'])
    if h == 'mask': c.blob([(-20, -28), (-17, -46), (0, -52), (17, -45), (21, -31), (0, -35)], .6).fill(C['foe']); c.poly((-18, -34), (-34, -40), (-31, -27)).fill(C['foe'])
    if h == 'horns': c.blob([(-20, -31), (-17, -47), (0, -53), (17, -47), (20, -31)], .7).fill(hc); c.round(-22, -36, 45, 7, 3).fill(C['brown']); c.blob([(-18, -40), (-34, -45), (-34, -62), (-26, -52), (-14, -50)]).fill(C['cream']); c.blob([(17, -40), (33, -45), (33, -62), (26, -52), (13, -50)]).fill(C['cream'])
    if h == 'top': c.round(-15, -61, 31, 30, 3).fill(C['dark']); c.poly((-15, -42), (16, -42), (16, -35), (-15, -35)).fill(C['foe']); c.oval(1, -33, 28, 5).fill(C['dark'])
    if h == 'witch': c.blob([(-17, -34), (-12, -50), (-25, -61), (2, -58), (19, -34)], .5).fill(hc); c.oval(1, -33, 31, 6.5).fill(hc); c.star(2, -43, 6).fill(C['yellow'])
    return c
def tool(d):
    t = d.get('tool')
    if not t: return None
    c = part(100, 110, 40, 80); W, G = C['brown'], C['steel']      # held at the origin, pointing up
    if t == 'axe': c.bar(0, 12, 0, -34, 4, W); c.blob([(-2, -36), (16, -42), (21, -28), (16, -16), (-2, -22)], .6).fill(G)
    if t == 'pick': c.bar(0, 12, 0, -34, 4, W); c.blob([(-24, -24), (-10, -37), (10, -37), (24, -24), (8, -30), (-8, -30)], .5).fill(G)
    if t == 'hammer': c.bar(0, 10, 0, -26, 4, W); c.round(-13, -38, 27, 15, 3).fill(C['dgrey'])
    if t == 'scythe': c.bar(0, 24, 0, -44, 4, W); c.blob([(-2, -46), (24, -44), (36, -26), (20, -35), (-2, -38)], .6).fill(G)
    if t == 'basket': c.c.new_path(); c.c.arc(0, 8, 11, PI, 0); c.stroke(INK, 5); c.c.new_path(); c.c.arc(0, 8, 11, PI, 0); c.stroke(W, 2.5); [c.oval(x, 7, 6).fill(q) for x, q in ((-7, C['red']), (1, C['orange']), (8, C['red']))]; c.poly((-15, 8), (16, 8), (12, 24), (-11, 24)).fill('#c98a4f')
    if t == 'satchel': c.round(-11, 6, 24, 20, 4).fill(C['brown']); c.poly((-11, 7), (13, 7), (1, 18)).fill('#c98a4f'); c.oval(1, 17, 2.6).fill(C['gold'])
    if t == 'scepter': c.bar(0, 18, 0, -26, 4, C['gold']); c.oval(0, -31, 7.5).fill(C['red'])
    if t == 'spear': c.bar(0, 34, 0, -46, 4, W); c.poly((-6, -46), (0, -64), (6, -46)).fill(G)
    if t == 'sword': c.poly((-4.5, -6), (-4.5, -46), (0, -56), (4.5, -46), (4.5, -6)).fill(G); c.line(0, -10, 0, -44, '#a9b4c4', 1.5); c.round(-11, -9, 22, 6, 3).fill(C['gold']); c.bar(0, -3, 0, 8, 4, W); c.oval(0, 11, 3.6).fill(C['gold'])
    if t == 'club': c.blob([(-3, 12), (-8, -30), (0, -40), (9, -30), (3, 12)], .6).fill(W); [c.poly((x, y), (x+(8 if x > 0 else -8), y-3), (x, y-7)).fill(G) for x, y in ((6, -20), (-6, -26), (7, -30))]
    if t == 'bow': c.line(-6, -34, -6, 34, '#fff7e0', 1.8); c.c.new_path(); c.c.move_to(-6, -36); c.c.curve_to(22, -24, 22, 24, -6, 36); c.stroke(INK, 7.5); c.c.new_path(); c.c.move_to(-6, -36); c.c.curve_to(22, -24, 22, 24, -6, 36); c.stroke(W, 4)
    if t == 'staff': c.bar(0, 34, 0, -34, 4, C['dbrown']); c.blob([(-10, -36), (0, -52), (10, -36), (0, -27)], .8).fill('#7be0c8')
    return c
def shield(d):
    if not d.get('shield'): return None
    c = part(48, 52, 24, 24); q = C[d['shield']]; c.blob([(-16, -18), (0, -21), (16, -18), (15, 4), (0, 21), (-15, 4)], .5).fill(q); c.poly((-2.6, -19), (2.6, -19), (2.6, 17), (-2.6, 17)).fill('#ffffff', line=False, crease=1); c.poly((-15, -5), (15, -5), (15, 0), (-15, 0)).fill('#ffffff', line=False, crease=1); c.oval(0, -2.5, 5).fill(C['gold']); return c
def mount(kind):
    """Body and one leg; origin is the saddle."""
    b = part(150, 110, 68, 62)
    if kind == 'horse':
        Q = '#b9794a'; b.blob([(-44, -6), (-62, 4), (-66, 30), (-54, 22), (-46, 10)]).fill(C['dbrown']); b.blob([(-46, -8), (-20, -10), (14, -8), (38, -34), (48, -50), (54, -58), (58, -46), (76, -32), (77, -21), (62, -20), (50, -14), (44, 10), (30, 26), (-10, 28), (-40, 24), (-52, 8)], .55).fill(Q)
        b.blob([(20, -14), (30, -36), (44, -56), (50, -50), (42, -32), (32, -8)], .5).fill(C['dbrown']); b.oval(59, -38, 2.4, 3.4).flat(INK); b.oval(71, -26, 1.6).flat(INK); b.poly((-24, -12), (16, -12), (20, 14), (-28, 14)).fill(C['red']); b.poly((-28, 8), (20, 8), (20, 14), (-28, 14)).fill(C['gold'])
    else:
        Q = '#7d5a68'; b.blob([(-46, -6), (-24, -16), (18, -18), (44, -14), (66, 0), (72, 14), (56, 24), (30, 28), (-20, 28), (-46, 20)], .6).fill(Q); b.poly((-30, -14), (-20, -26), (-12, -15), (-2, -28), (6, -16), (16, -28), (22, -16)).fill(C['dark']); b.poly((38, -14), (36, -30), (52, -14)).fill(Q); b.oval(50, -1, 2.6, 3.4).flat(INK); b.line(44, -9, 55, -5, INK, 2.6); b.oval(69, 8, 6.5, 8).fill('#c98d99'); b.oval(70, 6, 1.4).flat(INK); b.blob([(56, 18), (66, 6), (64, 22)], .5).fill(C['cream']); b.poly((-24, -14), (10, -16), (12, 8), (-24, 8)).fill(C['foe'])
    l = part(36, 54, 16, 8); l.round(-7, -5, 14, 36, 6).fill(shade_hex(Q, .93)); l.round(-8, 26, 17, 11, 4).fill(C['dark']); return dict(mbody=b, mleg=l)
def pieces(k):
    d = K[k]; o = dict(leg=leg(d), body=body(d), arm=arm(d), arm2=arm(d, False), head=head(d), blink=head(d, True), tool=tool(d), shield=shield(d)); return {a: b for a, b in o.items() if b is not None}
def pose(k, swing=.5, a1=.6, a2=-.4, tilt=0, facing=1):
    """Assemble one still, for the preview sheet."""
    d = K[k]; Wd, Hd = 260, 260; P = pieces(k); L = []; m = d.get('mount'); by = -34 if m else 0
    if m: M = mount(m); L += [('mleg', M['mleg'], -28, -34, swing), ('mleg', M['mleg'], 24, -34, -swing), ('mbody', M['mbody'], 0, -52, 0), ('mleg', M['mleg'], -38, -34, -swing), ('mleg', M['mleg'], 32, -34, swing)]
    L += [('arm2', P['arm2'], 9, -52+by, a2)]+([('shield', P['shield'], 14, -36+by, 0)] if 'shield' in P else [])+([] if d.get('skirt') and 0 else [('leg', P['leg'], 6, -26+by, -swing), ('leg', P['leg'], -6, -26+by, swing)])+[('body', P['body'], 0, -27+by, 0), ('head', P['head'], 0, -58+by, tilt)]
    if 'tool' in P: L += [('tool', P['tool'], -9-math.sin(a1)*21*-1, -52+by+math.cos(a1)*21, .25)]
    L += [('arm', P['arm'], -9, -52+by, a1)]
    def comp(back):
        o = np.zeros((Hd*2, Wd*2, 4), np.uint8)
        for n, c, x, y, r in L:
            im = c.image(); im = pad(im, 14); im = backing(im, 7) if back else im; q = 2/S; ca, sa = math.cos(-r)*q, math.sin(-r)*q; cx, cy = c.ox*S+14, c.oy*S+14; X, Y = (Wd*.42+x)*2, (Hd-20+y)*2
            M = np.float32([[ca, -sa, X-ca*cx+sa*cy], [sa, ca, Y-sa*cx-ca*cy]]); o = over(o, cv2.warpAffine(im, M, (Wd*2, Hd*2), flags=cv2.INTER_AREA))
        return o
    return over(comp(True), comp(False))
if __name__ == '__main__':
    ks = list(K); R = [np.hstack([shadow(pose(k), 5, 6, 4) for k in ks[i:i+7]]) for i in range(0, 21, 7)]; w = max(r.shape[1] for r in R); R = [np.pad(r, ((0, 0), (0, w-r.shape[1]), (0, 0))) for r in R]; o = np.vstack(R).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite('/tmp/pup.jpg', cv2.resize((o[..., :3]*a+np.array([96, 205, 150])*(1-a)).astype(np.uint8), None, fx=.6, fy=.6, interpolation=cv2.INTER_AREA))
