"""Trees, crops, clutter, icons, UI frames and flags."""
import math, os, sys, json, cv2
import kit; from kit import *; from render_buildings import shoot, OUT
PI = math.pi
def oak(b, m='leaf', s=1, dots=None):
    with b.push(0, 0, 0, 0, s):
        b.cyl(0, 0, 0, .17, .1, 1.0, 'bark', 9, smooth=False)
        for (x, y, z, r) in ((0, 0, 1.5, .5), (-.4, .05, 1.2, .37), (.42, 0, 1.25, .38), (.05, -.3, 1.12, .34), (0, .05, 1.9, .34)): b.tuft(x, y, z, r, m)
        if dots:
            for i in range(11): a = b.r.uniform(0, 6.28); u = b.r.uniform(0, 1); b.ball(.5*math.cos(a)*u, -.5-.1*b.r.random(), 1.1+.8*b.r.random(), .06, dots, 8, 5)
def pine(b, m='pine', s=1):
    with b.push(0, 0, 0, 0, s):
        b.cyl(0, 0, 0, .12, .09, .5, 'bark', 8)
        for i, (r, z, h) in enumerate(((.62, .3, .75), (.5, .75, .7), (.38, 1.2, .62), (.24, 1.62, .55))):
            n = 11-i; b.cyl(0, 0, z, r*.8, .03, h, m, 14, var=.2)
            for k in range(n):
                a = 2*PI*(k+.5*(i % 2))/n+b.r.uniform(-.08, .08); c, s_ = math.cos(a), math.sin(a); q = PI/n*1.15
                b.mesh([(r*.98*c, r*.98*s_, z-.08), (r*.72*math.cos(a-q), r*.72*math.sin(a-q), z+.1), (r*.72*math.cos(a+q), r*.72*math.sin(a+q), z+.1), (.03*c, .03*s_, z+h)], [(0,2,3), (0,3,1), (0,1,2)], m, b.r.uniform(.3, .95))
def stump(b): b.cyl(0, 0, 0, .24, .19, .26, 'bark', 11); b.cyl(0, 0, .26, .185, .185, .02, 'wood_l', 11)
def rocks(b): b.rock(0, 0, 0, .38); b.rock(.42, -.12, 0, .22); b.rock(-.35, -.2, 0, .17)
def crop(b, stage):
    for x in range(5):
        for y in range(3):
            X = -.72+.36*x+b.r.uniform(-.04, .04); Y = -.3+.3*y; h = [.14, .3, .46][stage]; m = ['leaf_l', 'leaf_l', 'wheat'][stage]
            for k in range(5): a = b.r.uniform(-.13, .13); c = b.r.uniform(-.09, .09); b.beam((X+a*.4, Y+c, 0), (X+a, Y+c, h), .035, m)
            if stage == 2:
                for k in range(4): b.ball(X+b.r.uniform(-.13, .13), Y+b.r.uniform(-.08, .08), h+.03, .05, 'wheat', 6, 4, (.8, .8, 1.7))
def cart(b):
    with b.push(0, 0, 0, -.5):
        b.box(0, 0, .28, 1.0, .62, .08, 'wood'); 
        for f in (-1, 1): b.box(0, f*.31, .3, 1.05, .05, .26, 'wood_l'); b.cyl(.1, f*.36+.03, .26, .26, .26, .06, 'wood_d', 16, rx=PI/2); b.cyl(.1, f*.4+.02, .26, .07, .07, .08, 'iron', 8, rx=PI/2); b.beam((-.5, f*.2, .32), (-1.1, f*.2, .14), .05, 'wood_l')
        for (x, y, c) in ((-.25, 0, 'cloth'), (.1, .08, 'cloth'), (.35, -.08, 'cloth')): b.sack(x, y, .32, .17, c)
def clutter(b): b.crate(-.25, .1, 0, .4); b.crate(.2, .18, 0, .34, .8); b.crate(-.1, .15, .4, .3, .1); b.barrel(.45, -.18); b.sack(-.05, -.3, 0, .16)
def barrels(b): b.barrel(-.2, 0); b.barrel(.22, .1); b.barrel(.05, -.28)
def hay(b): b.cyl(0, 0, 0, .4, .36, .4, 'hay', 14); b.ball(0, 0, .4, .37, 'hay', sq=(1, 1, .8), j=.05); b.beam((.1, -.3, .2), (.45, -.55, .95), .035, 'wood')
def lamp(b): b.anchor('torch', 0, 0, 1.25); b.cyl(0, 0, 0, .13, .1, .12, 'stone', 10); b.cyl(0, 0, .1, .045, .04, .95, 'wood_d', 8); b.box(0, 0, 1.05, .2, .2, .04, 'iron'); b.box(0, 0, 1.09, .15, .15, .24, 'glow'); b.cyl(0, 0, 1.33, .17, .02, .16, 'iron', 4, smooth=False, rz=PI/4)
def flowers(b, c='pink'):
    for i in range(9): x, y = b.r.uniform(-.4, .4), b.r.uniform(-.25, .25); b.beam((x, y, 0), (x, y, .17), .02, 'leaf'); b.ball(x, y, .19, .055, c, 8, 5, (1, 1, .6)); b.ball(x, y, .215, .022, 'gold', 6, 4)
    for i in range(10): x, y = b.r.uniform(-.45, .45), b.r.uniform(-.3, .3); b.cyl(x, y, 0, .035, .002, .16, 'leaf_l', 4)
def grass(b):
    for i in range(16): x, y = b.r.uniform(-.28, .28), b.r.uniform(-.16, .16); b.cyl(x, y, 0, .032, .002, b.r.uniform(.14, .3), 'leaf_l' if i % 3 else 'leaf', 4, rx=b.r.uniform(-.2, .2), ry=b.r.uniform(-.3, .3))
def sign(b): b.box(0, 0, 0, .09, .09, .8, 'wood_d'); b.box(.04, -.05, .52, .55, .06, .2, 'wood_l', ry=.06); b.box(-.05, -.05, .28, .45, .06, .16, 'wood_l', ry=-.06)
def pond_boat(b):
    b.ball(0, 0, .2, .55, 'wood', 14, 8, (1.35, .55, .42)); b.box(0, 0, .16, 1.2, .42, .18, 'wood_l', top=1.05); b.box(-.2, 0, .3, .1, .5, .05, 'wood_d'); b.beam((.1, -.5, .12), (.15, .5, .5), .035, 'wood_l')
def tent(b): b.cone_roof(0, 0, .5, .8, .9, 'cream', 4); b.cyl(0, 0, 0, .7, .75, .52, 'red', 16); b.box(.15, -.7, 0, .3, .1, .5, 'dark'); b.flagpole(0, 0, 1.35, .3)
def flagf(b, i, m='red'):
    n = 9; vs = []
    for k in range(n+1):
        x = k/n*.62; y = -.09*math.sin(2*PI*(k/n*1.1-i/6))*k/n; d = .05*math.sin(2*PI*(k/n-i/6))*k/n
        vs += [(x, y, .2+d), (x, y, -.2+d+.05*k/n)]
    b.mesh(vs, [(2*k, 2*k+1, 2*k+3, 2*k+2) for k in range(n)], m, .6, True)
PROPS = dict(oak1=lambda b: oak(b), oak2=lambda b: oak(b, 'leaf_d', 1.15), oak3=lambda b: oak(b, 'leaf_l', .9), apple=lambda b: oak(b, 'leaf', 1, 'red'), blossom=lambda b: oak(b, 'pink', .95),
    pine1=lambda b: pine(b), pine2=lambda b: pine(b, 'pine_l', .85), pine3=lambda b: pine(b, 'pine', 1.25), stump=stump, rocks=rocks, crop0=lambda b: crop(b, 0), crop1=lambda b: crop(b, 1), crop2=lambda b: crop(b, 2),
    cart=cart, clutter=clutter, barrels=barrels, hay=hay, lamp=lamp, flowers1=lambda b: flowers(b), flowers2=lambda b: flowers(b, 'gold'), flowers3=lambda b: flowers(b, 'blue'), grass=grass, sign=sign, boat=pond_boat, tent=tent,
    bush1=lambda b: b.bush(0, 0, 0, .34, 'leaf', dots='pink'), bush2=lambda b: b.bush(0, 0, 0, .3, 'leaf_d', dots='red'), fence=lambda b: b.fence((-.8, 0), (.8, 0)))

# ---- interface icons, seen three-quarter from the front
def coin(b, x, y, z, r=.4, rx=0, rz=0):
    with b.push(x, y, z, rz, 1, rx): b.cyl(0, 0, 0, r, r, .13, 'gold', 28); b.cyl(0, 0, .12, r*.98, r*.8, .035, 'gold', 28, var=.9); b.cyl(0, 0, .13, r*.72, r*.72, .035, 'gold', 28, var=.15); b.box(0, 0, .15, r*.55, r*.55, .06, 'gold', rz=PI/4, var=1)
def i_gold(b): [coin(b, -.25+.03*(-1)**k, .1, k*.14, .42) for k in range(4)]; [coin(b, .42, -.12, k*.14, .36) for k in range(2)]; coin(b, -.05, -.42, .1, .4, 1.1)
def i_wood(b):
    for (x, z) in ((-.3, .22), (.3, .22), (0, .72)): b.cyl(x, .5, z, .27, .27, 1.0, 'bark', 14, rx=PI/2); b.cyl(x, -.49, z, .22, .22, .03, 'wood_l', 14, rx=PI/2); b.cyl(x, -.51, z, .11, .11, .03, 'wood', 12, rx=PI/2)
def i_stone(b): b.box(-.32, 0, 0, .62, .7, .46, 'stone_l', j=.03); b.box(.36, .05, 0, .6, .66, .42, 'stone', j=.03); b.box(0, .02, .45, .64, .64, .42, 'stone_l', rz=.25, j=.03)
def i_food(b):
    b.ball(-.1, 0, .28, .42, 'orange', 18, 10, (1.25, .85, .7)); [b.box(-.42+.32*k, -.18, .52-.05*abs(k-1), .07, .34, .05, 'cream', rz=.5) for k in range(3)]
    for k in range(5): x = .35+.09*k; b.beam((x-.1, .1, 0), (x+.03*k, 0, .75), .035, 'wheat'); [b.ball(x+.03*k+(-1)**q*.045, -.02, .72+.075*q, .06, 'wheat', 8, 5, (.8, .8, 1.5)) for q in range(4)]
def i_army(b):
    b.cyl(0, 0, .55, .55, .55, .12, 'iron_l', 28, rx=PI/2); b.cyl(0, -.1, .55, .47, .47, .06, 'blue', 28, rx=PI/2); b.box(0, -.17, .12, .13, .05, .86, 'cream'); b.box(0, -.17, .49, .86, .05, .13, 'cream'); b.ball(0, -.18, .55, .13, 'gold')
def i_land(b): b.cyl(-.35, 0, 0, .05, .04, 1.3, 'wood_d', 8); b.ball(-.35, 0, 1.33, .08, 'gold'); b.mesh([(-.3,0,1.22),(.6,-.06,1.12),(.36,-.03,.9),(.62,-.06,.62),(-.3,0,.56),(-.3,.05,1.22),(.6,0,1.12),(.36,.03,.9),(.62,0,.62),(-.3,.05,.56)], [(0,4,3,2,1),(5,6,7,8,9),(0,1,6,5),(3,4,9,8),(1,2,7,6),(2,3,8,7)], 'red', .55); b.ball(-.05, 0, 0, .5, 'leaf', 16, 8, (1.2, .8, .35))
def i_gear(b):
    b.cyl(0, 0, .5, .4, .4, .2, 'iron_l', 24, rx=PI/2); [b.box(.46*math.cos(PI*k/4), -.1, .5+.46*math.sin(PI*k/4)-.1, .2, .2, .2, 'iron_l', ry=-PI*k/4) if 0 else b.beam((.3*math.cos(PI*k/4), -.1, .5+.3*math.sin(PI*k/4)), (.57*math.cos(PI*k/4), -.1, .5+.57*math.sin(PI*k/4)), .2, 'iron_l') for k in range(8)]; b.cyl(0, -.2, .5, .22, .22, .03, 'gold', 20, rx=PI/2); b.cyl(0, -.22, .5, .13, .13, .03, 'dark', 16, rx=PI/2)
def i_trophy(b): b.box(0, 0, 0, .5, .4, .16, 'wood_d', top=.85); b.cyl(0, 0, .16, .16, .06, .3, 'gold', 16); b.cyl(0, 0, .44, .16, .4, .55, 'gold', 24); b.cyl(0, 0, .98, .42, .42, .06, 'gold', 24, var=1); [b.beam(p, q, .07, 'gold') for e in (-1, 1) for p, q in (((e*.36, 0, .9), (e*.6, 0, .85)), ((e*.6, 0, .88), (e*.52, 0, .6)), ((e*.52, 0, .62), (e*.26, 0, .55)))]; b.ball(0, -.36, .78, .1, 'red')
def i_scroll(b): b.box(0, 0, .12, .85, .07, .85, 'cream'); [b.cyl(-.55, 0, z, .11, .11, 1.1, 'cloth', 14, ry=PI/2) for z in (.12, .98)]; [b.ball(e*.58, 0, z, .1, 'gold') for e in (-1, 1) for z in (.12, .98)]; [b.box(0, -.05, .32+.15*k, .55-.12*(k == 0), .03, .045, 'wood_d') for k in range(4)]; b.cyl(.22, -.06, .28, .11, .11, .05, 'red', 14, rx=PI/2)
def i_hammer(b): b.beam((-.4, 0, 0), (.22, 0, .82), .13, 'wood_l'); 
def i_build(b): i_hammer(b); b.beam((-.12, 0, 1.08), (.52, 0, .6), .36, 'iron_l')
def i_sword(b): [(b.beam((-e*.42, .02*e, .15), (e*.34, .02*e, 1.12), .13, 'iron_l', .05), b.beam((-e*.56, .02*e-.03, .33), (-e*.3, .02*e-.03, .12), .09, 'gold'), b.beam((-e*.42, .02*e, .2), (-e*.56, .02*e, .02), .09, 'wood_d')) for e in (-1, 1)]
def i_music(b): b.ball(-.3, 0, .2, .2, 'gold', sq=(1.2, .7, .9)); b.ball(.35, 0, .32, .2, 'gold', sq=(1.2, .7, .9)); b.beam((-.14, 0, .2), (-.14, 0, 1.05), .07, 'gold'); b.beam((.51, 0, .32), (.51, 0, 1.18), .07, 'gold'); b.beam((-.17, 0, 1.0), (.54, 0, 1.14), .17, 'gold', .08)
def i_leaf(b): b.tuft(0, 0, .75, .45, 'leaf'); b.cyl(0, 0, 0, .13, .09, .5, 'bark', 9)
def i_sfx(b): b.cyl(-.45, 0, .5, .13, .13, .25, 'wood_l', 14, ry=PI/2); b.cyl(-.2, 0, .5, .14, .46, .5, 'gold', 24, ry=PI/2); b.cyl(.29, 0, .5, .4, .4, .02, 'dark', 24, ry=PI/2, var=0)
def i_haptic(b): b.box(0, 0, .05, .5, .1, .95, 'iron', var=.3); b.box(0, -.07, .16, .4, .03, .72, 'crystal'); [b.beam((e*(.4+.15*k), 0, .35-.08*k), (e*(.4+.15*k), 0, .75+.08*k), .06, 'gold') for e in (-1, 1) for k in range(2)]
def i_star(b):
    v = [((.6 if k % 2 == 0 else .27)*math.sin(PI*k/5), 0, .58+(.6 if k % 2 == 0 else .27)*math.cos(PI*k/5)) for k in range(10)]
    b.mesh([(0, -.2, .58), (0, .1, .58)]+v, [(0, 2+(k+1) % 10, 2+k) for k in range(10)]+[(1, 2+k, 2+(k+1) % 10) for k in range(10)], 'gold', .7)
def i_lock(b): b.box(0, 0, 0, .75, .35, .6, 'gold', top=.96); [b.beam(p, q, .12, 'iron_l') for p, q in (((-.25, 0, .55), (-.25, 0, .9)), ((.25, 0, .55), (.25, 0, .9)), ((-.27, 0, .9), (0, 0, 1.08)), ((.27, 0, .9), (0, 0, 1.08)))]; b.cyl(0, -.17, .35, .08, .08, .03, 'dark', 12, rx=PI/2); b.box(0, -.19, .14, .07, .03, .18, 'dark')
def i_home(b): b.frame(0, 0, 0, .9, .7, .5, 'cream'); b.gable(0, 0, .5, .9, .7, .5, 'roof_r', .12); b.door(0, -.37, 0, .24, .3)
def i_gem(b): b.cyl(0, 0, .1, .05, .5, .5, 'crystal', 8, smooth=False); b.cyl(0, 0, .6, .5, .3, .22, 'crystal', 8, smooth=False, var=.95)
def i_chest(b): b.box(0, 0, 0, 1.1, .7, .5, 'wood'); b.cyl(-.55, 0, .5, .35, .35, 1.1, 'wood_l', 16, ry=PI/2); [b.box(x, 0, 0, .1, .74, .52, 'gold') for x in (-.45, .45)]; [b.cyl(x-.05, 0, .5, .37, .37, .1, 'gold', 16, ry=PI/2) for x in (-.45, .45)]; b.box(0, -.37, .36, .2, .06, .26, 'gold')
ICONS = {k[2:]: v for k, v in globals().items() if k.startswith('i_') and k != 'i_hammer'}
def icons():
    d = os.path.dirname(OUT)+'/icons'; os.makedirs(d, exist_ok=True)
    for k, fn in ICONS.items():
        f = f'{d}/{k}.png'
        if os.path.exists(f): continue
        sc = scene(40, sun=4.6, sky_k=1.0); camera(sc, 1.7, 1.7, 0, .52, 113, math.radians(20)); b = Build(4)
        with b.push(0, 0, 0, -.38 if k not in ('land', 'star', 'scroll', 'music', 'sfx', 'haptic', 'sword', 'gear', 'lock') else -.12): fn(b)
        b.finish(.03); render(sc, f); cv2.imwrite(f, ink(cv2.imread(f, -1), .75, 2)); print('OK', k, flush=True)
def flags():
    for m, n in (('red', 'flagr'), ('blue', 'flagb'), ('purple', 'flagp')):
        for i in range(6): shoot(f'{n}{i}', lambda b: flagf(b, i, m), 2, 1.6, 0, 20, shadow=False, bevel=0)
if __name__ == '__main__':
    kit.EDGE = False
    for k, fn in PROPS.items(): shoot(k, fn, 4.4, 4.6, 1.1, 32, seed=sum(map(ord, k)))
    flags(); kit.EDGE = True; icons()
