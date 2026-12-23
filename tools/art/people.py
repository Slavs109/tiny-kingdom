"""Miniature townsfolk: one parametric body, dressed per trade, posed per animation frame."""
import math, os, sys, json, cv2
import kit; from kit import *
PI = math.pi
# tunic, trousers, hat, hat colour, hair, beard, tool, extras
KIND = dict(
    villager=dict(top='green', leg='wood', hat=None, hair='hair', tool=None, skin='skin'),
    woman=dict(top='red', leg='red', skirt=1, hat='scarf', hatc='cream', hair='orange', tool='basket', skin='skin', apron='cream'),
    farmer=dict(top='cloth', leg='blue', hat='straw', hatc='hay', hair='hair', tool='scythe', skin='skin2', beard=None, braces='blue'),
    lumberjack=dict(top='red', leg='wood_d', hat='cap', hatc='leaf_d', hair='orange', beard='orange', tool='axe', skin='skin', wide=1.15),
    miner=dict(top='roof_b', leg='slate', hat='helm', hatc='gold', hair='stone_d', beard='stone_l', tool='pick', skin='skin'),
    smith=dict(top='cloth', leg='wood_d', hat=None, hair='dark', beard='dark', tool='hammer', skin='skin2', apron='leather', wide=1.2),
    builder=dict(top='orange', leg='wood', hat='cap', hatc='wood_l', hair='hair', tool='hammer', skin='skin', apron='leather'),
    trader=dict(top='purple', leg='wood_d', hat='turban', hatc='gold', hair='dark', beard='dark', tool=None, skin='skin2', cape='teal'),
    king=dict(top='purple', leg='wood_d', hat='crown', hatc='gold', hair='stone_l', beard='stone_l', tool='scepter', skin='skin', cape='red', trim='white', wide=1.12),
    soldier0=dict(top='leather', leg='wood', hat='cap', hatc='leather', hair='hair', tool='spear', shield='wood_l', skin='skin'),
    soldier1=dict(top='blue', leg='slate', hat='kettle', hatc='iron_l', hair='hair', tool='sword', shield='blue', skin='skin', arm='iron_l'),
    soldier2=dict(top='white', leg='iron_l', hat='great', hatc='gold', hair='hair', tool='sword', shield='red', skin='skin', arm='gold', cape='red', wide=1.1),
    raider=dict(top='wood_d', leg='slate', hat='horns', hatc='iron', hair='dark', beard='orange', tool='axe', shield='dark', skin='skin2', wide=1.15, cape='stone_d'),
)

def person(b, k, swing=0, lift=0, arm=None, off=None, bob=0, lean=0):
    d = KIND[k]; W = d.get('wide', 1); top = d['top']; skin = d['skin']; z0 = .02
    # legs (walk along -y, i.e. toward the viewer before yaw)
    for e in (-1, 1):
        a = swing*e; hip = (e*.075*W, 0, .27+bob); kn = (e*.08*W, -math.sin(a)*.13, .14+bob); ft = (e*.085*W, -math.sin(a)*.24, z0+max(0, math.sin(a)*0+lift*(1 if e*swing < 0 else 0)))
        b.cyl(*ft, .075, .06, .08, 'wood_d', 8); b.ball(ft[0], ft[1]-.045, ft[2]+.035, .062, 'wood_d', 8, 5, (.9, 1.3, .7))
        b.beam((ft[0], ft[1], ft[2]+.06), hip, .105, d['leg'])
    with b.push(0, 0, .25+bob, 0, 1, lean):
        # torso
        b.cyl(0, 0, 0, .165*W, .135*W, .27, top, 14); b.ball(0, 0, .27, .14*W, top, 14, 8, (1, .85, .55))
        if d.get('skirt'): b.cyl(0, 0, -.17, .235, .15, .2, top, 14)
        else: b.cyl(0, 0, -.045, .185*W, .165*W, .07, top, 14)
        b.cyl(0, 0, .035, .172*W, .168*W, .045, 'wood_d' if top != 'wood_d' else 'leather', 14); b.box(0, -.168*W, .035, .06, .03, .05, 'gold')
        if d.get('apron'): b.box(0, -.15*W, -.1, .2*W, .045, .3, d['apron'], top=.8)
        if d.get('trim'): b.box(0, -.155*W, -.06, .07, .04, .32, d['trim'])
        if d.get('braces'):
            for e in (-1, 1): b.beam((e*.08, -.165, .02), (e*.07, -.1, .33), .035, d['braces'])
        if d.get('arm'):
            for e in (-1, 1): b.ball(e*.17*W, 0, .27, .085, d['arm'], 10, 6, (1, 1, .8))
            b.box(0, -.15*W, .1, .14, .03, .15, d['arm'], top=.8)
        if d.get('cape'):
            b.mesh([(-.13, .12, .3), (.13, .12, .3), (.24, .2+.04*math.sin(swing), -.2), (-.24, .2+.04*math.sin(swing), -.2), (-.13, .15, .3), (.13, .15, .3), (.24, .24, -.2), (-.24, .24, -.2)], [(0,1,2,3), (7,6,5,4), (0,3,7,4), (1,5,6,2), (0,4,5,1), (3,2,6,7)], d['cape'], .5)
            if k == 'king': b.cyl(0, 0, .27, .19, .13, .07, 'white', 14)
        # arms: (forward swing, sideways)
        for e in (-1, 1):
            pose = (arm if e == 1 else off) or (-swing*e*.8, .18); fw, sd = pose
            sh = Vector((e*.165*W, 0, .265)); L = .23
            v = Vector((e*math.sin(sd)*math.cos(fw), -math.sin(fw), -math.cos(fw)*math.cos(sd))); hd = sh+v*L
            b.beam(sh, sh+v*L*.75, .085, top); b.beam(sh+v*L*.7, hd, .07, skin); b.ball(*hd, .05, skin, 8, 6)
            if e == 1 and d.get('tool'): tool(b, d['tool'], hd, fw)
            if e == -1 and d.get('shield'):
                with b.push(hd.x-.03, hd.y-.07, hd.z+.05, -.35):
                    b.cyl(0, 0, 0, .17, .17, .04, d['shield'], 16, rx=PI/2); b.cyl(0, .005, 0, .185, .185, .025, 'iron' if d['shield'] != 'red' else 'gold', 16, rx=PI/2); b.ball(0, -.05, 0, .05, 'gold', 8, 5)
        head(b, d, .375)

def head(b, d, z):
    s = d['skin']; b.ball(0, 0, z+.08, .185, s, 18, 12, (1, .94, .98))
    for e in (-1, 1):
        b.ball(e*.066, -.165, z+.095, .026, 'dark', 10, 6, (1, .5, 1.35), var=0); b.ball(e*.058, -.18, z+.108, .008, 'white', 6, 4)
        b.ball(e*.18, 0, z+.07, .04, s, 8, 5); b.beam((e*.035, -.178, z+.155), (e*.1, -.16, z+.162), .018, d['hair'])
        if d['hat'] != 'great': b.ball(e*.11, -.142, z+.045, .026, 'pink' if s == 'skin' else 'skin2', 8, 5, (1, .4, .7))
    if d['hat'] != 'great': b.ball(0, -.19, z+.055, .032, s, 8, 6, var=.75)
    hr = d['hair']
    if d.get('beard'):
        b.ball(0, -.105, z-.035, .135, d['beard'], 12, 8, (1, .72, .85), j=.05); b.beam((-.075, -.18, z+.018), (.075, -.18, z+.018), .035, d['beard'], var=.9)
        if hr == 'stone_l': b.ball(0, -.12, z-.12, .09, d['beard'], 10, 6, (1, .7, 1.3), j=.05)
    elif d['hat'] != 'great': b.beam((-.035, -.178, z+.008), (.035, -.178, z+.008), .014, 'red')
    if d['hat'] not in ('great', 'turban'):
        b.ball(0, .035, z+.115, .19, hr, 14, 8, (1.02, .95, .95), j=.03)
        for i in range(6): b.ball(-.125+.05*i, -.118-.036*math.sin(PI*i/5), z+.205+.01*math.sin(PI*i/5), .036, hr, 8, 5, (1.1, .8, .9))
    if d.get('skirt'): b.ball(0, .2, z+.0, .09, hr, 10, 6)
    h, c = d['hat'], d.get('hatc')
    if h == 'straw': b.cyl(0, 0, z+.18, .31, .3, .03, c, 18); b.cyl(0, 0, z+.2, .175, .14, .12, c, 16); b.cyl(0, 0, z+.205, .18, .178, .035, 'red', 16)
    if h == 'cap': b.ball(0, .01, z+.19, .185, c, 14, 7, (1.03, 1, .72)); b.cyl(0, 0, z+.15, .2, .2, .045, c, 16, var=.2)
    if h == 'scarf': b.ball(0, .03, z+.125, .2, c, 14, 8, (1.02, .95, 1)); b.ball(0, .18, z-.03, .07, c, 8, 5)
    if h == 'helm': b.ball(0, 0, z+.17, .2, c, 14, 7, (1.02, 1, .85)); b.cyl(0, 0, z+.13, .24, .22, .03, c, 16); b.cyl(0, -.18, z+.21, .05, .05, .06, 'iron', 10, rx=PI/2); b.ball(0, -.25, z+.21, .04, 'glow', 8, 5)
    if h == 'turban': [b.ball(.12*math.cos(a), .11*math.sin(a), z+.2, .1, c, 10, 6) for a in [PI*i/4 for i in range(8)]]; b.ball(0, 0, z+.25, .12, c); b.ball(0, -.2, z+.22, .035, 'red')
    if h == 'crown':
        b.cyl(0, 0, z+.18, .175, .19, .08, c, 16, cap=False); b.cyl(0, 0, z+.18, .165, .165, .06, 'red', 16)
        for i in range(8): a = PI*i/4+PI/8; b.cyl(.185*math.cos(a), .185*math.sin(a), z+.25, .035, .008, .1, c, 6); b.ball(.19*math.cos(a), .19*math.sin(a), z+.36, .02, 'red' if i % 2 else 'crystal', 6, 4)
    if h == 'kettle': b.ball(0, 0, z+.16, .2, c, 16, 8, (1, 1, .85)); b.cyl(0, 0, z+.13, .28, .22, .05, c, 18); b.box(0, -.2, z+.05, .03, .03, .12, c)
    if h == 'great':
        b.ball(0, .01, z+.1, .215, 'iron_l', 18, 10, (1, .98, 1.02)); b.box(0, -.19, z+.08, .24, .06, .035, 'dark', var=0); b.box(0, -.205, z-.06, .035, .04, .32, c); b.cyl(0, 0, z+.17, .218, .21, .03, c, 18)
        for i in range(5): b.ball(0, -.08+.055*i, z+.32-.012*i*i, .06, 'red', 8, 6, (.7, 1, 1.4))
    if h == 'horns':
        b.ball(0, 0, z+.165, .205, c, 14, 7, (1, 1, .85)); b.cyl(0, 0, z+.13, .215, .21, .04, 'wood_l', 16)
        for e in (-1, 1): b.cyl(e*.18, 0, z+.2, .05, .035, .12, 'cream', 8, ry=e*1.0); b.cyl(e*.275, 0, z+.265, .036, .004, .15, 'cream', 8, ry=e*.25)

def tool(b, t, h, fw):
    with b.push(h.x, h.y, h.z, 0, 1, -fw+.0):
        if t == 'axe': b.beam((0, .12, 0), (0, -.36, .0), .034, 'wood_l'); b.box(0, -.32, -.01, .03, .1, .17, 'iron_l', top=1, topy=1); b.box(0, -.33, .1, .028, .17, .06, 'iron_l')
        if t == 'pick': b.beam((0, .12, 0), (0, -.36, 0), .034, 'wood_l'); b.beam((0, -.35, -.17), (0, -.37, .03), .04, 'iron_l'); b.beam((0, -.37, .03), (0, -.33, .2), .04, 'iron_l')
        if t == 'hammer': b.beam((0, .08, 0), (0, -.24, 0), .034, 'wood_l'); b.box(0, -.24, -.09, .085, .09, .18, 'iron')
        if t == 'sword': b.beam((0, .05, 0), (0, -.06, 0), .035, 'wood_d'); b.box(0, -.06, -.07, .035, .03, .14, 'gold'); b.beam((0, -.07, 0), (0, -.44, 0), .055, 'iron_l', .018)
    if t == 'spear': b.beam((h.x, h.y, h.z-.35), (h.x, h.y-.06, h.z+.65), .03, 'wood_l'); b.cyl(h.x, h.y-.06, h.z+.65, .045, .004, .15, 'iron_l', 6)
    if t == 'scepter': b.beam((h.x, h.y, h.z-.2), (h.x, h.y-.02, h.z+.32), .035, 'gold'); b.ball(h.x, h.y-.02, h.z+.37, .06, 'crystal', 8, 6)
    if t == 'scythe': b.beam((h.x, h.y+.1, h.z-.3), (h.x, h.y-.1, h.z+.45), .03, 'wood_l'); b.mesh([(h.x, h.y-.1, h.z+.45), (h.x-.36, h.y-.18, h.z+.3), (h.x-.2, h.y-.12, h.z+.5), (h.x, h.y-.13, h.z+.47)], [(0,1,2,3), (3,2,1,0)], 'iron_l')
    if t == 'basket': b.cyl(h.x, h.y-.03, h.z-.16, .09, .13, .13, 'wood_l', 12); [b.ball(h.x+.06*math.cos(i*2.1), h.y-.03+.06*math.sin(i*2.1), h.z-.02, .05, 'red' if i % 2 else 'leaf_l', 8, 5) for i in range(3)]

YAW = dict(f=.75, b=2.35)     # front-right and back-right; the game mirrors for left
def frame(b, k, row, i):
    p = 2*PI*i/6
    if row in 'fb': person(b, k, swing=.75*math.sin(p), lift=.05*abs(math.cos(p)), bob=.02*abs(math.cos(p)))
    else:   # strike cycle: wind up, hit, recover
        up = [1.9, 2.5, 2.7, 1.2, .55, 1.1][i]; person(b, k, swing=.12, arm=(up, .1), off=(up*.55+.1, -.1) if not KIND[k].get('shield') else (.9, .15), lean=[-.05, -.1, -.12, .16, .26, .1][i])

if __name__ == '__main__':
    OUT = os.environ.get('ART_OUT', '/home/claude/art_out')
    os.makedirs(OUT+'/people', exist_ok=True); CW, CH = 1.5, 1.7; P = 96
    want = sys.argv[1:]
    for k in KIND:
        if (want and k not in want) or (not want and os.path.exists(f'{OUT}/people/{k}.png')): continue
        W, H = CW*6, CH*3; kit.EDGE = False; sc = scene(24); bpy.data.objects['sun'].rotation_euler = (math.radians(30), math.radians(-22), 0); camera(sc, W, H, 0, 0, P); catcher(sc)
        for r, row in enumerate('fbw'):
            for i in range(6):
                b = Build(7); sy = H/2-(r+1)*CH+.38
                with b.push(-W/2+CW*(i+.5), sy/SE, 0, YAW['b' if row == 'b' else 'f']): frame(b, k, row, i)
                b.finish(.006)
        f = f'{OUT}/people/{k}.png'; render(sc, f); im = ink(cv2.imread(f, -1), .6); cv2.imwrite(f, im); print('OK', k, flush=True)
    for k in KIND:   # portraits
        f = f'{OUT}/people/face_{k}.png'
        if (want and k not in want) or (not want and os.path.exists(f)): continue
        sc = scene(48); camera(sc, .92, .92, 0, .62, 280, math.radians(8)); b = Build(7)
        with b.push(0, 0, 0, .38): person(b, k, arm=(.5, .25) if KIND[k].get('tool') in ('scepter',) else None)
        b.finish(.005); render(sc, f); cv2.imwrite(f, ink(cv2.imread(f, -1), .4)); print('OK face', k, flush=True)
