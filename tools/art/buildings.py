"""Original building models. Each returns after filling a Build; tier runs 0..4."""
import math
from kit import *
PI = math.pi
R = -.62      # shared yaw, so every house shows a lit front and a shaded side

def cottage(b, x, y, rz, w=1.7, d=1.35, h=.85, roof='thatch', rh=.95, stone=True, storey=False, chim=True, wall='plaster', shutters=True):
    with b.push(x, y, 0, rz):
        z = 0
        if stone: b.stones(0, 0, 0, w+.08, d+.08, .28, 'stone', .26, .75); z = .28
        b.frame(0, 0, z, w, d, h, wall)
        b.door(-w*.22, -d/2-.03, 0 if stone else 0, .34, .62 if stone else .42); b.window(w*.24, -d/2-.03, z+.26, .26, .34, shutters=shutters)
        b.window(w/2+.03, 0, z+.26, .26, .34, rz=PI/2, shutters=shutters)
        z += h
        if storey:
            b.box(0, 0, z, w+.26, d+.26, .1, 'wood_d'); b.frame(0, 0, z+.1, w+.2, d+.2, h*.9, wall)
            for q in (-.26, .26): b.window(w*q, -d/2-.13, z+.36, .26, .34, shutters=shutters)
            b.window(w/2+.13, 0, z+.36, .26, .34, rz=PI/2, shutters=shutters)
            z += .1+h*.9; w += .2; d += .2
        b.gable(0, 0, z, w, d, rh, roof)
        if chim: b.chimney(-w*.28, d*.2, z+rh*.35, rh*.95, .26)
    return z

# ------------------------------------------------------------------ the six upgradeable buildings
def farm(b, t):
    if t == 0:
        cottage(b, -.5, .3, R, 1.6, 1.25, .75, 'thatch', .85, stone=False, chim=False)
        b.fence((.7, -1.2), (2.0, -.35)); 
        for i in range(3): b.sack(-1.6+i*.3, -.9-i*.12, r=.15)
        b.cyl(1.3, .5, 0, .42, .36, .5, 'hay', 14); b.ball(1.3, .5, .5, .37, 'hay', sq=(1, 1, .7), j=.05); return
    barn = [None, 'roof_r', 'roof_r', 'roof_r', 'roof_b'][t]; s = [0, 1, 1.12, 1.25, 1.36][t]
    with b.push(-.55, .5, 0, R, s):
        b.stones(0, 0, 0, 2.2, 1.7, .3, 'stone', .3, .7); b.box(0, 0, .3, 2.1, 1.6, 1.0, 'red' if t < 4 else 'plaster', var=.35)
        for i in range(9): b.box(-1.05+2.1*(i+.5)/9, -.81, .3, .2, .04, 1.0, 'red' if t < 4 else 'cream')
        for i in range(7): b.box(1.06, -.8+1.6*(i+.5)/7, .3, .04, .2, 1.0, 'red' if t < 4 else 'cream')
        for e in (-1, 1):
            b.box(e*.28, -.86, .06, .54, .06, 1.02, 'wood_l'); b.beam((e*.03, -.91, .12), (e*.52, -.91, 1.0), .07, 'cream')
            b.beam((e*.52, -.91, .12), (e*.03, -.91, 1.0), .07, 'cream')
        for q in ((-1.07, -.82), (1.07, -.82), (1.07, .82)): b.box(q[0], q[1], .3, .13, .13, 1.02, 'cream')
        b.gable(0, 0, 1.3, 2.1, 1.6, .55, barn, .16); b.gable(0, 0, 1.72, 1.7, .95, .5, barn, .1)
        b.window(1.08, 0, .72, .34, .34, rz=PI/2, shutters='cream')
        if t >= 3:
            b.box(-.55, 0, 2.05, .42, .42, .4, 'cream'); b.cone_roof(-.55, 0, 2.42, .42, .5, barn, 3); b.flagpole(-.55, 0, 2.9, .3)
    b.cyl(1.65, .95, 0, .4, .34, .55, 'hay', 14); b.ball(1.65, .95, .55, .35, 'hay', sq=(1, 1, .8), j=.05)
    for i in range(min(4, t+1)): b.sack(.75+i*.34, -1.25+i*.16, r=.17)
    if t >= 2:
        with b.push(1.75, 0, 0):
            b.tower(0, 0, 0, .46, 1.9+.2*t, 'wood_l', .3, .8, .97); b.cone_roof(0, 0, 1.9+.2*t, .6, .7, barn)
            for z in (.5, 1.1, 1.7): b.cyl(0, 0, z, .5, .5, .06, 'iron', 20)
    if t >= 3:
        b.crate(1.15, -1.35, a=.36); b.crate(1.55, -1.2, a=.32, rz=.7); b.barrel(-2.15, -.7); b.barrel(-1.85, -.95)
    if t >= 4: b.fence((-2.5, -1.2), (-1.2, -2.0)); b.bush(-2.35, -.2, 0, .3, 'leaf', dots='red'); b.box(1.15, -1.35, .36, .3, .3, .08, 'orange')

def lumber(b, t):
    def logs(x, y, n, rz=.5, L=1.3, r=.13):
        with b.push(x, y, 0, rz):
            k = 0
            for row in range(n):
                for i in range(n-row):
                    X = (i-(n-row-1)/2)*r*2.05
                    b.cyl(X, L/2, r+row*r*1.75, r, r*.94, L, 'bark', 10, rx=PI/2)
                    b.cyl(X, -L/2-.012, r+row*r*1.75, r*.86, r*.86, .02, 'wood_l', 10, rx=PI/2)
    if t == 0:
        with b.push(-.3, .4, 0, R):
            for e in (-1, 1):
                for f in (-1, 1): b.box(e*.8, f*.55, 0, .13, .13, 1.0, 'wood')
            b.box(0, .5, 0, 1.6, .08, .9, 'wood_l'); b.gable(0, 0, 1.0, 1.7, 1.2, .55, 'thatch', .14)
        logs(1.1, -.3, 3); b.cyl(-.7, -1.0, 0, .24, .2, .3, 'bark', 12); b.cyl(-.7, -1.0, .3, .19, .19, .02, 'wood_l', 12)
        b.beam((-.7, -1.0, .32), (-.35, -1.15, .8), .05, 'wood_l'); b.box(-.62, -1.03, .3, .2, .06, .14, 'iron_l', ry=.6); return
    roof = ['', 'wood_l', 'roof_g', 'roof_g', 'roof_g'][t]; s = [0, 1, 1.1, 1.2, 1.3][t]
    with b.push(-.4, .55, 0, R, s):
        b.stones(0, 0, 0, 2.4, 1.6, .35, 'stone', .3, .75)
        if t >= 3: b.frame(0, 0, .35, 2.2, 1.45, .95, 'plaster2', 'wood_d', bays=3)
        else:
            b.box(0, 0, .35, 2.2, 1.45, .95, 'wood', var=.4)
            for k in range(6):
                b.cyl(-1.18, -.74, .43+k*.155, .085, .085, 2.36, 'wood_l', 8, ry=PI/2); b.cyl(1.12, .8, .43+k*.155, .085, .085, 1.6, 'wood', 8, rx=PI/2)
        b.box(-.35, -.8, .1, 1.0, .1, 1.05, 'dark'); b.box(-.35, -.86, 1.12, 1.2, .14, .14, 'wood_d')
        for e in (-1, 1): b.box(-.35+e*.55, -.86, .05, .13, .14, 1.08, 'wood_d')
        b.window(.72, -.79, .62, .3, .36); b.gable(0, 0, 1.3, 2.3, 1.5, .85, roof, .18)
        if t >= 2:
            b.box(.55, -.1, 1.75, .7, .55, .5, 'wood_l'); 
            with b.push(.55, -.12, 2.2, PI/2): b.gable(0, 0, 0, .7, .75, .4, roof, .08)
        b.box(-.35, -1.5, 0, .8, 1.2, .34, 'wood'); b.cyl(-.35, -1.18, .36, .36, .36, .04, 'iron_l', 18, ry=PI/2)
        for k in range(12):
            a = 2*PI*k/12; b.box(-.33, -1.18+.36*math.cos(a), .36+.36*math.sin(a), .04, .08, .08, 'iron_l', rx=a)
        b.cyl(-.6, -1.0, .47, .13, .13, 1.1, 'bark', 10, rx=PI/2)
        if t >= 4: b.chimney(-.8, .3, 1.6, .8)
    logs(1.55, -.75, 2+min(2, t//2), .55, 1.35)
    if t >= 2:
        for i in range(5): b.box(-1.95, -.75, .05+i*.09, 1.1, .5, .07, 'wood_l', rz=R, j=.01)
    if t >= 3: logs(2.1, .55, 3, .55, 1.2); b.torch(.55, -1.75)
    if t >= 4:
        b.box(1.0, 1.6, 0, .2, .2, 2.6, 'wood_d'); b.beam((1.0, 1.6, 2.5), (2.3, .9, 2.75), .14, 'wood'); b.beam((1.0, 1.6, 1.6), (1.75, 1.2, 2.6), .1, 'wood')
        b.beam((2.25, .92, 1.6), (2.25, .92, 2.7), .03, 'cloth'); b.cyl(1.75, 1.2, 1.5, .13, .13, 1.0, 'bark', 10, ry=PI/2, rz=.4)

def quarry(b, t):
    b.r.seed(5)
    for (x, y, r, z) in ((-1.6, 1.2, .85, 0), (-.6, 1.7, 1.05, 0), (.6, 1.7, .9, 0), (1.55, 1.15, .7, 0), (-2.1, .3, .5, 0), (-.1, 1.75, .8, .7)):
        b.ball(x, y, z+r*.45, r, 'stone', 8, 6, (1.1, .9, 1.0), j=.13, smooth=False)
    for i in range(3+t): 
        with b.push(-1.3+.55*(i % 5)+.2*(i//5), -.75-.42*(i//5)-.1*(i % 2), 0, .3*(i % 3)): b.box(0, 0, 0, .44, .34, .3, 'stone_l', j=.012)
    b.rock(1.9, .1, 0, .3); b.rock(2.05, -.35, 0, .2)
    if t >= 1:
        with b.push(.95, -.25, 0, R):
            for e in (-1, 1):
                for f in (-1, 1): b.box(e*.62, f*.45, 0, .12, .12, 1.0, 'wood')
            b.gable(0, 0, 1.0, 1.4, 1.05, .5, ['', 'thatch', 'slate', 'slate', 'roof_b'][t], .14); b.box(0, 0, 0, .95, .5, .42, 'wood_l'); b.box(.05, 0, .42, .4, .3, .22, 'stone_l')
    if t >= 2:   # treadwheel crane
        with b.push(-1.35, -.05, 0, -.4):
            for e in (-1, 1): b.beam((e*.45, .4, 0), (0, 0, 2.3), .13, 'wood'); b.beam((e*.45, -.4, 0), (0, 0, 2.3), .13, 'wood')
            b.beam((-.3, 0, 1.7), (1.7, -.25, 2.9), .15, 'wood_l'); b.beam((1.62, -.24, 1.35), (1.62, -.24, 2.85), .035, 'cloth')
            b.box(1.62, -.24, 1.0, .42, .34, .34, 'stone_l'); b.cyl(-.25, .32, 1.1, .42, .42, .1, 'wood', 16, rx=PI/2)
    if t >= 3:
        with b.push(-.35, 1.0, 1.5, 0, 1): b.frame(0, 0, -.6, 1.1, .8, .9, 'plaster2', bays=2); b.gable(0, 0, .3, 1.1, .8, .5, 'slate', .12); b.window(0, -.42, -.25, .28, .32)
        for i in range(7): b.box(.55+i*.13, .75-i*.13, 1.0-i*.15, .5, .2, .1, 'wood_l', rz=-.78)
    if t >= 4:
        b.box(2.0, -1.0, 0, .75, .75, .22, 'stone_l'); b.box(2.0, -1.0, .22, .5, .5, .16, 'stone'); b.cyl(2.0, -1.0, .38, .16, .13, .55, 'stone_l', 12); b.ball(2.0, -1.0, 1.05, .15, 'stone_l'); b.box(2.0, -1.0, .75, .5, .16, .13, 'stone_l', top=.8)
        b.torch(-2.2, -.9); b.torch(.1, -1.7)

def mine(b, t):
    b.r.seed(9)
    rock = 'stone_d'
    for (x, y, r, z) in ((-1.5, .8, .95, 0), (1.5, .8, .95, 0), (-.8, 1.4, 1.15, .1), (.8, 1.4, 1.15, .1), (0, 1.3, 1.1, .9), (-.95, .6, .7, .9), (1.0, .65, .65, .85), (0, 1.5, .8, 1.7)):
        b.ball(x, y, z+r*.4, r, rock, 9, 7, (1.05, .85, 1.0), j=.12, smooth=False)
    b.box(0, .35, 0, 1.15, .7, 1.25, 'dark', var=0)
    fr = 'wood' if t < 3 else 'stone_l'; wd = .2 if t < 3 else .3
    for e in (-1, 1): b.box(e*.64, -.05, 0, wd, wd, 1.3, fr); b.beam((e*.6, -.08, .95), (e*.2, -.08, 1.3), .12, fr)
    b.box(0, -.05, 1.3, 1.75, wd+.06, .24, fr); 
    if t >= 1: b.box(0, -.14, 1.36, .5, .06, .3, 'wood_l'); b.beam((-.14, -.2, 1.4), (.14, -.2, 1.62), .045, 'iron_l'); b.beam((.14, -.2, 1.4), (-.14, -.2, 1.62), .045, 'iron_l')
    for i in range(6): b.box(0, -.3-i*.3, 0, .75, .1, .05, 'wood_d')
    for e in (-1, 1): b.beam((e*.24, 0, .08), (e*.24, -2.05, .08), .05, 'iron_l')
    def cart(x, y, fill):
        with b.push(x, y, 0, 0): 
            for e in (-1, 1):
                for f in (-1, 1): b.cyl(e*.28-.03, f*.2, .13, .13, .13, .06, 'iron', 12, ry=PI/2)
            b.box(0, 0, .18, .5, .6, .38, 'wood_l', top=1.18); b.box(0, 0, .46, .64, .74, .07, 'iron')
            for i in range(9): b.rock(b.r.uniform(-.2, .2), b.r.uniform(-.24, .24), .5, .13, fill)
    if t >= 1: cart(0, -1.35, 'ore' if t < 3 else 'gold')
    b.rock(-1.35, -.55, 0, .3, 'ore'); b.rock(-1.05, -.85, 0, .2, 'ore'); b.rock(1.5, -.4, 0, .28, rock)
    if t >= 2:
        with b.push(1.55, -.95, 0, R): b.box(0, 0, 0, .95, .7, .75, 'wood_l'); b.gable(0, 0, .75, .95, .75, .42, 'slate', .1); b.door(-.05, -.37, 0, .3, .5)
        b.torch(-.95, -.35, 0, .95)
    if t >= 3:   # headframe
        for e in (-1, 1): b.beam((e*.75, .8, 1.6), (e*.15, .9, 3.35), .14, 'wood'); b.beam((e*.75, 1.6, 1.6), (e*.15, 1.1, 3.35), .14, 'wood')
        b.beam((-.55, .82, 2.3), (.55, .82, 2.3), .1, 'wood'); b.cyl(0, 1.05, 3.4, .42, .42, .09, 'iron', 20, rx=PI/2); b.cyl(0, 1.06, 3.4, .32, .32, .12, 'wood_l', 20, rx=PI/2); b.gable(0, 1.0, 3.75, .9, .8, .35, 'roof_r', .1)
        b.torch(.95, -.35, 0, .95)
    if t >= 4:
        for (x, y, h, r, a) in ((-1.9, -.2, .8, .15, .25), (-1.65, -.1, .55, .11, -.2), (1.95, .1, .75, .14, -.25), (-1.0, .15, .5, .1, .2), (-.6, .6, .6, .12, .1)):
            with b.push(x, y, 0 if y < .5 else 2.0, 0, 1, 0, a): b.cyl(0, 0, 0, r*.8, r, h*.7, 'crystal', 6, smooth=False); b.cyl(0, 0, h*.7, r, .01, h*.35, 'crystal', 6, smooth=False)
        cart(-.95, -1.75, 'crystal')

def house(b, t):
    roofs = ['thatch', 'thatch', 'roof_r', 'roof_b', 'roof_b']; rf = roofs[t]
    if t == 0: cottage(b, 0, .2, R, 1.7, 1.35, .8, rf, .9, stone=False, chim=False); b.fence((.6, -1.35), (1.8, -.5)); b.bush(-1.35, -.5, 0, .25); return
    if t == 1: cottage(b, -.55, .45, R, 1.7, 1.4, .85, rf); cottage(b, 1.2, -.55, R+PI/2, 1.3, 1.05, .7, rf, .7, chim=False); b.bush(-1.7, -.6, 0, .25, dots='pink'); b.barrel(.1, -.95); return
    if t == 2: cottage(b, -.65, .55, R, 1.8, 1.45, .85, rf, .95, storey=True); cottage(b, 1.25, -.5, R+PI/2, 1.4, 1.1, .8, rf, .75)
    if t == 3:
        cottage(b, -.95, .75, R, 1.8, 1.45, .9, rf, 1.0, storey=True); cottage(b, 1.15, .55, R, 1.4, 1.3, .85, 'roof_r', .85, storey=True, wall='cream'); cottage(b, .25, -1.0, R+PI/2, 1.3, 1.05, .75, rf, .7)
    if t == 4:
        cottage(b, -1.15, .8, R, 2.0, 1.55, .95, rf, 1.1, storey=True, wall='cream'); cottage(b, 1.3, .75, R, 1.55, 1.4, .9, 'roof_r', .95, storey=True); cottage(b, .25, -1.05, R+PI/2, 1.5, 1.15, .85, 'roof_g', .85)
        with b.push(.1, 1.3, 0): b.tower(0, 0, 0, .52, 2.9, 'stone_l', .3, .5); b.cone_roof(0, 0, 2.9, .75, 1.2, rf); b.window(0, -.52, 2.2, .24, .36); b.flagpole(0, 0, 4.1, .35)
    b.bush(-1.9, -.65, 0, .28, dots='pink'); b.bush(1.95, -1.05, 0, .24, dots='gold'); b.barrel(-.75, -1.05)
    if t >= 3: b.torch(-1.2, -1.35); b.crate(1.35, -1.45, a=.32); b.bush(-1.45, -1.05, 0, .2, dots='red')

def castle(b, t):
    if t == 0:    # wooden keep behind a palisade
        with b.push(0, .4, 0, R):
            b.stones(0, 0, 0, 1.9, 1.9, .5, 'stone', .32, .7); b.box(0, 0, .5, 1.7, 1.7, 1.2, 'wood', var=.4)
            for f in range(4):
                with b.push(0, 0, .5, f*PI/2):
                    for k in range(8): b.box(-.85+1.7*(k+.5)/8, -.86, 0, .19, .07, 1.2, 'wood_l')
            b.box(0, 0, 1.7, 2.1, 2.1, .14, 'wood_d'); b.box(0, 0, 1.84, 1.9, 1.9, .5, 'wood_l', var=.6); b.gable(0, 0, 2.34, 2.0, 1.9, .95, 'thatch', .2)
            b.door(0, -.92, .1, .5, .85); b.window(.92, 0, 1.0, .28, .36, rz=PI/2); b.flagpole(-.95, 0, 3.2, .8)
        for k in range(21):
            a = PI*(.98+1.04*k/20)
            if abs(a-1.5*PI) < .2: continue
            b.cyl(2.25*math.cos(a), .3+1.75*math.sin(a), 0, .11, .1, .85, 'wood', 8); b.cyl(2.25*math.cos(a), .3+1.75*math.sin(a), .85, .1, .01, .2, 'wood_l', 8)
        return
    roof = ['', 'roof_b', 'roof_b', 'roof_b', 'roof_p'][t]; st = ['', 'stone', 'stone', 'stone_l', 'stone_l'][t]; s = [0, .86, .95, 1.0, 1.05][t]
    def tw(x, y, r, h, rh=1.3, cren=True, win=2):
        b.tower(x, y, 0, r, h, st); b.crenel(x, y, h, r, st)
        if rh: b.cyl(x, y, h+.1, r*.8, r*.78, .5, st, 18, var=.4); b.cone_roof(x, y, h+.55, r*1.02, rh, roof); b.flagpole(x, y, h+.55+rh, .5)
        for k in range(win): b.window(x+(-.25 if k else .3)*r, y-r*1.0, h*.45+k*h*.28, .2, .36, shutters=False)
    def wall(x0, y0, x1, y1, h):
        L = math.hypot(x1-x0, y1-y0); a = math.atan2(y1-y0, x1-x0)
        with b.push((x0+x1)/2, (y0+y1)/2, 0, a):
            b.stones(0, 0, 0, L, .42, h, st, .36, .5); b.box(0, 0, h, L, .56, .12, st, var=.6)
            n = max(2, round(L/.42))
            for k in range(n): b.box(-L/2+L*(k+.5)/n, -.2, h+.12, L/n*.56, .16, .24, st, j=.01)
    with b.push(0, .3, 0, 0, s):
        W = 2.35; F = -1.25; B_ = 1.35; H = 1.35+.12*t
        # curtain wall, gatehouse and corner towers
        wall(-W, B_, W, B_, H); wall(-W, F, -W, B_, H); wall(W, F, W, B_, H); wall(-W, F, -.6, F, H); wall(.6, F, W, F, H)
        kh = [0, 2.6, 3.3, 4.0, 4.6][t]
        with b.push(0, .55, 0):
            b.stones(0, 0, 0, 2.3, 1.5, kh, st, .4, .5); b.box(0, 0, kh, 2.34, 1.54, .14, st, var=.6)
            for zz in ([1.7] if t < 2 else [1.8, 2.6] if t < 4 else [1.9, 2.75, 3.6]):
                for q in (-.7, 0, .7): b.window(q, -.78, zz, .26, .46, shutters=False)
            b.gable(0, 0, kh+.14, 2.35, 1.5, 1.15, roof, .14)
            if t >= 2: b.banner(-.36, -.86, kh-.35, .34, .85, 'red'); b.banner(.36, -.86, kh-.35, .34, .85, 'red')
        if t >= 2: tw(-1.35, 1.0, .5, kh+.2, 1.35); tw(1.35, 1.0, .5, kh+.2 if t < 4 else kh+.7, 1.35)
        if t >= 3: tw(0, 1.35, .62, kh+1.55, 1.7, win=1)
        for e in (-1, 1):
            tw(e*W, B_, .5, H+.75, 1.05 if t >= 2 else 0, win=0); tw(e*W, F, .56, H+.65, 1.15 if t >= 2 else 0, win=1)
            tw(e*.68, F-.12, .4, H+.75, .95 if t >= 3 else 0, win=1)
        b.stones(0, F-.05, 0, 1.0, .6, H+.35, st, .3, .5); b.box(0, F-.37, 0, .74, .06, .85, 'dark', var=0); b.cyl(0, F-.34, .85, .37, .37, .06, 'dark', 18, rx=PI/2, var=0)
        for k in range(4): b.box(-.27+k*.18, F-.42, .3, .05, .05, .85, 'iron')
        for zz in (.5, .8): b.box(0, F-.42, zz, .72, .05, .05, 'iron')
        b.banner(0, F-.4, H+.42, .44, .55, 'red')
        for e in (-1, 1): b.torch(e*.62, F-.72, 0, .85)
        if t >= 2: b.bush(-1.5, F-.55, 0, .24, dots='red'); b.bush(1.5, F-.55, 0, .24, dots='red')
        if t >= 4:
            for e in (-1, 1): b.box(e*1.25, F-.85, 0, .5, .5, .4, 'stone_l'); b.cyl(e*1.25, F-.85, .4, .13, .1, .5, 'gold', 10); b.ball(e*1.25, F-.85, 1.0, .13, 'gold'); b.box(e*1.25, F-.85, .7, .42, .13, .1, 'gold')

SIX = dict(farm=farm, lumber=lumber, quarry=quarry, mine=mine, house=house, castle=castle)

# ------------------------------------------------------------------ landmarks unlocked as the realm grows
def townhall(b):
    with b.push(0, .3, 0, R, 1.12):
        b.stones(0, 0, 0, 2.5, 1.8, .95, 'stone_l', .36, .6); b.box(0, 0, .95, 2.75, 2.05, .12, 'wood_d'); b.frame(0, 0, 1.07, 2.6, 1.9, .95, 'cream', bays=4)
        for q in (-.95, -.32, .32, .95): b.window(q, -.98, 1.35, .28, .42, shutters=False)
        for q in (-.45, .45): b.window(1.33, q, 1.35, .28, .42, rz=PI/2, shutters=False)
        b.door(0, -.93, 0, .55, .75); b.window(-.8, -.93, .35, .26, .34, shutters=False); b.window(.8, -.93, .35, .26, .34, shutters=False)
        b.gable(0, 0, 2.02, 2.6, 1.9, 1.15, 'roof_r', .2)
        with b.push(0, -.35, 0): 
            b.stones(0, 0, 1.0, .85, .85, 2.75, 'stone_l', .28, .5); b.cyl(0, -.44, 3.15, .28, .28, .06, 'cream', 20, rx=PI/2); b.cyl(0, -.47, 3.15, .31, .31, .03, 'gold', 20, rx=PI/2); b.cyl(0, -.5, 3.15, .26, .26, .03, 'cream', 20, rx=PI/2)
            b.beam((0, -.54, 3.15), (0, -.54, 3.35), .035, 'dark'); b.beam((0, -.54, 3.15), (.13, -.54, 3.1), .035, 'dark')
            b.box(0, 0, 3.75, 1.05, 1.05, .12, 'wood_d'); b.cone_roof(0, 0, 3.85, .72, 1.15, 'roof_r'); b.flagpole(0, 0, 5.0, .4)
    b.torch(-1.0, -1.55); b.bush(1.95, -.75, 0, .27, dots='pink'); b.bush(-1.95, -.3, 0, .25, dots='gold')

def barracks(b):
    with b.push(-.15, .45, 0, R, 1.1):
        b.stones(0, 0, 0, 2.6, 1.5, 1.05, 'stone', .36, .6); b.gable(0, 0, 1.05, 2.6, 1.5, .95, 'slate', .18); b.door(-.2, -.78, 0, .6, .75)
        b.window(.75, -.78, .4, .26, .38, shutters='red'); b.window(-1.0, -.78, .4, .24, .38, shutters='red'); b.window(1.33, 0, .42, .26, .38, rz=PI/2, shutters='red')
        with b.push(-1.2, .5, 0): b.stones(0, 0, 0, .95, .95, 2.4, 'stone', .32, .5); b.box(0, 0, 2.4, 1.15, 1.15, .14, 'stone'); [b.box(e*.45, f*.45, 2.54, .24, .24, .26, 'stone') for e in (-1, 1) for f in (-1, 1)]; b.banner(0, -.55, 2.1, .42, .95, 'red'); b.flagpole(0, 0, 2.54, .9)
    with b.push(1.35, -.75, 0, .3):   # weapon rack
        for e in (-1, 1): b.box(e*.45, 0, 0, .08, .08, .7, 'wood_d')
        b.beam((-.5, 0, .55), (.5, 0, .55), .07, 'wood')
        for k in range(4): b.beam((-.33+k*.22, -.12, 0), (-.33+k*.22, .06, 1.05), .035, 'wood_l'); b.cyl(-.33+k*.22, .06, 1.05, .05, .005, .2, 'iron_l', 6)
    with b.push(-1.05, -1.2, 0): b.cyl(0, 0, 0, .05, .05, .9, 'wood', 8); b.ball(0, 0, .75, .2, 'hay', sq=(1, .8, 1.3)); b.beam((-.38, 0, .85), (.38, 0, .85), .06, 'wood'); b.ball(0, 0, 1.12, .14, 'cloth')
    b.cyl(1.95, .1, .45, .32, .32, .1, 'cream', 18, rx=1.2, rz=.5); b.cyl(1.94, .06, .47, .2, .2, .1, 'red', 18, rx=1.2, rz=.5)

def blacksmith(b):
    with b.push(-.3, .45, 0, R):
        b.stones(-.5, .1, 0, 1.6, 1.6, .95, 'stone_d', .34, .7); b.gable(-.1, .1, .95, 2.6, 1.6, .85, 'slate', .16)
        for f in (-.55, .75): b.box(1.1, f, 0, .14, .14, .98, 'wood')
        b.box(.3, .2, 0, .06, 1.2, .9, 'dark'); b.box(.62, .55, 0, .85, .6, .5, 'stone'); b.box(.62, .5, .5, .55, .35, .1, 'glow'); b.anchor('torch', .62, .3, .6); b.stones(-.6, .35, 1.3, .55, .55, 1.35, 'stone_d', .24, .6); b.anchor('smoke', -.6, .35, 2.8); b.box(-.6, .35, 2.65, .7, .7, .12, 'stone')
        b.door(-.65, -.73, 0, .42, .68)
    b.cyl(.75, -.75, 0, .22, .2, .32, 'bark', 12); b.box(.75, -.75, .32, .2, .16, .12, 'iron'); b.box(.75, -.75, .44, .46, .2, .12, 'iron_l'); b.cyl(.98, -.75, .5, .06, .005, .16, 'iron_l', 8, ry=PI/2)
    b.barrel(1.55, -.35); b.box(1.55, -.35, .42, .2, .2, .02, 'water'); b.beam((-1.55, -.95, 0), (-1.55, -.95, 1.35), .09, 'wood_d'); b.beam((-1.6, -.95, 1.3), (-1.05, -.95, 1.3), .07, 'wood_d'); b.box(-1.25, -.95, .85, .36, .06, .36, 'wood_l'); b.box(-1.25, -1.0, .95, .2, .04, .1, 'iron_l'); b.box(-1.25, -1.0, .9, .05, .04, .22, 'iron_l')

def market(b):
    def stall(x, y, rz, c1, goods):
        with b.push(x, y, 0, rz):
            for e in (-1, 1):
                for f in (-1, 1): b.box(e*.62, f*.42, 0, .08, .08, 1.05 if f > 0 else .92, 'wood')
            b.box(0, -.1, 0, 1.2, .6, .42, 'wood_l'); b.box(0, -.12, .42, 1.3, .7, .06, 'wood')
            for k in range(7):
                with b.push(-.72+1.44*(k+.5)/7, -.06, 1.0, 0, 1, .16): b.box(0, 0, 0, .205, 1.2, .05, c1 if k % 2 == 0 else 'cream', var=.6); b.box(0, -.6, -.13, .205, .03, .15, c1 if k % 2 == 0 else 'cream', var=.5, top=1)
            for k in range(11): b.ball(-.52+.21*(k % 6), -.26+.24*(k//6), .54, .085, goods[k % len(goods)], 8, 5)
    stall(-1.15, .55, R, 'red', ['red', 'gold', 'leaf']); stall(.95, .75, R, 'blue', ['purple', 'orange']); stall(-.05, -.85, R, 'green', ['orange', 'leaf_l', 'red'])
    b.crate(1.35, -.6, a=.36); b.crate(1.7, -.4, a=.3, rz=.8); b.sack(1.1, -1.0); b.barrel(-1.75, -.55); b.barrel(-1.5, -.8, h=.36)

def watchtower(b):
    b.tower(0, 0, 0, .72, 2.6, 'stone', .34, .55, .86); b.cyl(0, 0, 2.6, .66, .92, .2, 'wood_d', 18); b.cyl(0, 0, 2.8, .92, .92, .4, 'wood_l', 18, smooth=False)
    for k in range(6): a = PI*k/3+.3; b.box(.76*math.cos(a), .76*math.sin(a), 3.1, .1, .1, .6, 'wood')
    b.ball(0, 0, 3.35, .16, 'glow', 8, 6); b.cone_roof(0, 0, 3.65, 1.08, 1.15, 'roof_b'); b.flagpole(0, 0, 4.8, .55); b.door(0, -.72, 0, .38, .7); b.window(.2, -.68, 1.55, .2, .34, shutters=False)

def gatehouse(b):
    for e in (-1, 1): b.tower(e*1.15, 0, 0, .62, 2.3, 'stone', .36, .55); b.crenel(e*1.15, 0, 2.3, .62); b.cyl(e*1.15, 0, 2.4, .5, .5, .4, 'stone', 18, var=.4); b.cone_roof(e*1.15, 0, 2.75, .68, 1.0, 'roof_r'); b.flagpole(e*1.15, 0, 3.75, .45); b.window(e*1.15, -.62, 1.35, .2, .36, shutters=False); b.torch(e*.62, -.72, 0, .9)
    for e in (-1, 1): b.stones(e*.62, 0, 0, .2, .8, 1.5, 'stone', .3, .5)
    b.stones(0, 0, 1.25, 1.5, .8, .75, 'stone', .3, .55); b.box(0, 0, 2.0, 1.6, .95, .1, 'stone')
    for k in range(4): b.box(-.52+k*.35, -.38, 2.1, .2, .16, .22, 'stone')
    for k in range(5): b.box(-.4+k*.2, -.38, .95, .05, .05, .4, 'iron')
    b.banner(0, -.46, 1.95, .5, .6, 'blue')

def wallseg(b, kind=1):
    if kind == 0:
        for k in range(9): x = -1.12+k*.28; h = b.r.uniform(.95, 1.12); b.cyl(x, 0, 0, .14, .13, h, 'wood', 9); b.cyl(x, 0, h, .13, .01, .24, 'wood_l', 9)
        b.beam((-1.25, -.15, .35), (1.25, -.15, .35), .1, 'wood_d'); b.beam((-1.25, -.15, .8), (1.25, -.15, .8), .1, 'wood_d'); return
    b.stones(0, 0, 0, 2.5, .5, 1.25, 'stone', .38, .55); b.box(0, 0, 1.25, 2.5, .64, .12, 'stone', var=.6)
    for k in range(6): b.box(-1.25+2.5*(k+.5)/6, -.24, 1.37, .24, .16, .26, 'stone', j=.01)

def monument(b):
    b.cyl(0, 0, 0, 1.0, .95, .16, 'stone_l', 8, smooth=False); b.cyl(0, 0, .16, .75, .7, .16, 'stone', 8, smooth=False); b.box(0, 0, .32, .72, .72, .7, 'stone_l', top=.88); b.box(0, 0, 1.02, .8, .8, .1, 'gold'); b.box(0, -.37, .5, .4, .06, .26, 'gold')
    b.cyl(0, 0, 1.12, .26, .2, .5, 'gold', 10); b.ball(0, 0, 1.7, .24, 'gold', sq=(1.1, .8, 1)); b.ball(0, 0, 2.05, .17, 'gold'); b.cyl(0, 0, 2.17, .16, .19, .1, 'gold', 8); b.beam((.25, -.05, 1.75), (.45, -.1, 2.75), .07, 'gold'); b.beam((.28, -.05, 1.98), (.46, -.1, 1.93), .06, 'gold'); b.cyl(-.3, -.15, 1.5, .24, .24, .06, 'gold', 14, rx=PI/2)

def fountain(b):
    b.cyl(0, 0, 0, 1.1, 1.05, .14, 'stone', 10, smooth=False); b.cyl(0, 0, .14, .9, .95, .3, 'stone_l', 20); b.cyl(0, 0, .42, .8, .8, .04, 'water', 20, var=.7); b.cyl(0, 0, .3, .18, .13, .75, 'stone_l', 12); b.cyl(0, 0, 1.0, .2, .5, .16, 'stone_l', 18); b.cyl(0, 0, 1.15, .42, .42, .03, 'water', 18, var=.8); b.cyl(0, 0, 1.1, .1, .07, .38, 'stone_l', 10); b.ball(0, 0, 1.55, .13, 'gold')

def well(b):
    b.tower(0, 0, 0, .5, .5, 'stone', .26, .8, 1); b.cyl(0, 0, .5, .38, .38, .02, 'dark', 16, var=0)
    for e in (-1, 1): b.box(e*.45, 0, .4, .1, .1, .85, 'wood')
    b.beam((-.5, 0, 1.1), (.5, 0, 1.1), .08, 'wood_l'); b.gable(0, 0, 1.25, 1.1, .8, .42, 'roof_r', .1); b.cyl(0, 0, .72, .09, .11, .18, 'wood_l', 10); b.beam((0, 0, .9), (0, 0, 1.1), .02, 'cloth')

def garden(b):
    for (x, y, c) in ((-.6, .25, 'red'), (0, .45, 'pink'), (.6, .25, 'gold'), (-.35, -.3, 'white'), (.35, -.3, 'purple')): b.bush(x, y, 0, .27, 'leaf', dots=c)
    for k in range(12): a = 2*PI*k/12; b.rock(1.1*math.cos(a), .8*math.sin(a), 0, .14, 'stone_l')

def statue_oak(b):
    b.cyl(0, 0, 0, .95, .9, .22, 'stone_l', 10, smooth=False); b.cyl(0, 0, .2, .3, .18, 1.3, 'bark', 10)
    for (x, y, z, r) in ((0, 0, 2.1, .62), (-.55, .05, 1.75, .45), (.55, 0, 1.8, .47), (.1, -.35, 1.65, .4), (0, .1, 2.6, .42)): b.tuft(x, y, z, r, 'orange')
    b.box(0, -.8, .22, .5, .06, .3, 'gold')

def windmill_base(b):
    b.stones(0, 0, 0, 1.45, 1.45, .3, 'stone', .3, .7); b.cyl(0, 0, .3, .72, .48, 2.3, 'plaster', 12, var=.6, smooth=False)
    for z, r in ((.95, .68), (1.75, .59)): b.cyl(0, 0, z, r, r*.985, .09, 'wood', 12, smooth=False)
    b.door(0, -.72, 0, .38, .72); b.window(.02, -.61, 1.25, .24, .32, shutters=False); b.cone_roof(0, 0, 2.55, .72, .8, 'roof_r'); b.cyl(0, -.45, 2.55, .09, .09, .35, 'wood_d', 10, rx=PI/2)
def windmill_sail(b, ang):
    with b.push(0, -.86, 2.55, 0, 1, 0, ang):
        b.cyl(0, 0, 0, .13, .1, .12, 'wood_d', 10, rx=PI/2)
        for k in range(4):
            with b.push(0, 0, 0, 0, 1, 0, k*PI/2):
                b.beam((0, 0, 0), (0, 0, 1.75), .07, 'wood'); b.box(.17, .0, .38, .34, .025, 1.32, 'cream', var=.8)
                for q in range(5): b.beam((0, -.03, .42+q*.31), (.36, -.03, .42+q*.31), .035, 'wood_l')
                b.beam((.35, -.02, .38), (.35, -.02, 1.7), .035, 'wood_l')
def waterwheel(b, ang):
    with b.push(0, 0, .55, 0, 1, 0, ang):
        for yy in (-.16, .16):
            for k in range(12): a = PI*k/6; c = PI*(k+1)/6; b.beam((.72*math.cos(a), yy, .72*math.sin(a)), (.72*math.cos(c), yy, .72*math.sin(c)), .08, 'wood')
            for k in range(3): a = PI*k/3; b.beam((-.7*math.cos(a), yy, -.7*math.sin(a)), (.7*math.cos(a), yy, .7*math.sin(a)), .06, 'wood_l')
        for k in range(12): b.box(.72*math.cos(PI*k/6), 0, .72*math.sin(PI*k/6)-.1, .05, .4, .2, 'wood_l', ry=-PI*k/6+PI/2)
        b.cyl(0, .3, 0, .08, .08, .6, 'wood_d', 10, rx=PI/2)
def bridge(b):
    for f in (-1, 1): 
        for k in range(9):
            x0 = -1.7+k*.38; z = lambda x: .42*(1-(x/1.9)**2)
            b.beam((x0, f*.62, z(x0)+.5), (x0+.38, f*.62, z(x0+.38)+.5), .1, 'wood_l'); b.box(x0, f*.62, z(x0)-.3, .1, .1, .85, 'wood')
    for k in range(18): x = -1.7+k*.2; b.box(x, 0, .42*(1-(x/1.9)**2), .185, 1.35, .09, 'wood_l', j=.012)
    for f in (-1, 1): b.stones(-1.8, f*.55, -.4, .5, .4, .6, 'stone', .26, .7); b.stones(1.8, f*.55, -.4, .5, .4, .6, 'stone', .26, .7)
def scaffold(b):
    for e in (-1, 1):
        for f in (-1, 1): b.box(e*1.5, f*1.0, 0, .11, .11, 2.5, 'wood_l')
    for z in (.8, 1.65, 2.45):
        for f in (-1, 1): b.beam((-1.6, f*1.0, z), (1.6, f*1.0, z), .08, 'wood')
        for e in (-1, 1): b.beam((e*1.5, -1.1, z), (e*1.5, 1.1, z), .08, 'wood')
    for z in (.85, 1.7): b.box(0, -1.0, z, 3.0, .5, .05, 'wood_l')
    b.beam((-1.5, -1.05, 0), (0, -1.05, 1.65), .07, 'wood'); b.beam((1.5, -1.05, .8), (0, -1.05, 2.45), .07, 'wood')
    for k in range(6): b.beam((.6, -1.3+.04*k, .2+.13*k*1.0), (.95, -1.3+.04*k, .2+.13*k), .04, 'wood')
    b.crate(-.9, -1.5, a=.36); b.sack(1.3, -1.45)

LAND = dict(townhall=townhall, barracks=barracks, blacksmith=blacksmith, market=market, watchtower=watchtower, gatehouse=gatehouse,
            palisade=lambda b: wallseg(b, 0), wall=wallseg, monument=monument, fountain=fountain, well=well, garden=garden, goldenoak=statue_oak,
            windmill=windmill_base, bridge=bridge, scaffold=scaffold)
