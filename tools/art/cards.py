"""Buildings folded from card: a front face, a shaded side flap and printed details."""
import random, sys
from paper import *
from scenery import BR, G1, G2, stand, oak, pine, bush_at, barrel, crate, sack, hay, cloud, shade_h as sh
K = 2.0; R1, R2, R3, R4, TH = '#e2483d', '#3f7fd6', '#4fae4d', '#8a55c4', '#f2c552'; ST, ST2, WO, PL = '#c9cfda', '#dfe3ea', '#c98d4d', '#fff1cf'; GO = '#ffc83a'; DX, DY = .62, -.34
class Card(Cut):
    def __init__(s, w, h, ox, oy): super().__init__(w, h, ox, oy, K, 2.4); s.an = []; s.r = random.Random(4)
    def anchor(s, k, x, y): s.an.append((k, x, y))
    def quad(s, x0, y0, x1, y1): return s.poly((x0, y0), (x1, y0), (x1, y1), (x0, y1))
    def bricks(s, x, y, w, h, col, n=None):
        for i in range(n or int(w*h/900)+2): a, b = s.r.uniform(x+4, x+w-18), s.r.uniform(y-h+6, y-10); s.round(a, b, s.r.uniform(11, 16), 6.5, 1.6).fill(sh(col, .88), line=False, crease=1)
    def window(s, x, y, w=15, h=20, shut=None, arch=True):
        s.anchor('w', x, y-h/2)
        if shut: s.quad(x-w/2-7, y, x-w/2, y-h).fill(shut, crease=1); s.quad(x+w/2, y, x+w/2+7, y-h).fill(shut, crease=1)
        (s.blob([(x-w/2, y), (x-w/2, y-h*.75), (x, y-h*1.06), (x+w/2, y-h*.75), (x+w/2, y)], .35) if arch else s.quad(x-w/2, y, x+w/2, y-h)).fill('#ffe27a', crease=1); s.line(x, y-1, x, y-h+1, INK, 1.8); s.line(x-w/2, y-h*.45, x+w/2, y-h*.45, INK, 1.8)
        if w >= 14 and h < 24:
            [s.poly((x+q*(w/2-1), y-h+3), (x+q*w*.12, y-h+3), (x+q*(w/2-1), y-h*.42)).fill('#ffffff', line=False, crease=1) for q in (-1, 1)]
            if s.r.random() < .75: s.quad(x-w/2-3, y+5, x+w/2+3, y-1).fill('#b5713f', crease=1); [s.oval(x-w/2+(w)*i/3, y-3, 2.7).fill(s.r.choice(['#ff8fab', '#ef5350', '#ffd24a', '#ffffff']), line=False, crease=1) for i in range(4)]
    def door(s, x, y, w=22, h=34, col=BR): s.c.new_path(); s.c.move_to(x-w/2, y); s.c.line_to(x-w/2, y-h+w/2); s.c.arc(x, y-h+w/2, w/2, PI, 0); s.c.line_to(x+w/2, y); s.c.close_path(); s.fill(col); s.line(x, y-2, x, y-h+3, sh(col, .7), 1.6); s.oval(x+w*.25, y-h*.42, 2).flat(GO)
    def timber(s, x, y, w, h, n=2, col='#a5683c'):
        for i in range(n+1): s.bar(x+2+(w-4)*i/n, y-2, x+2+(w-4)*i/n, y-h+2, 3, col)
        for i in range(n): a, b = x+2+(w-4)*i/n, x+2+(w-4)*(i+1)/n; a, b = (a, b) if i % 2 else (b, a); s.line(a, y-3, b, y-h+3, col, 3)
        s.bar(x, y-h+2, x+w, y-h+2, 3, col)
    def shingles(s, p, q, r, t, col, rows=4, straw=False):
        """Roof face p-q along the eave, r-t along the ridge (above q and p)."""
        s.poly(p, q, r, t).fill(col, crease=1); L = lambda a, b, u: (a[0]+(b[0]-a[0])*u, a[1]+(b[1]-a[1])*u); s.c.save(); s.poly(p, q, r, t).c.clip()
        for i in range(rows):
            a, b = L(p, t, i/rows), L(q, r, i/rows); n = max(3, int(math.hypot(b[0]-a[0], b[1]-a[1])/(11 if not straw else 7)))
            for k in range(n+1):
                m = L(a, b, (k+(.5 if i % 2 else 0))/n); d = abs(t[1]-p[1])/rows
                if straw: s.line(m[0], m[1], m[0]+2, m[1]-d*.7, sh(col, .8), 1.8)
                else: s.c.new_path(); s.c.arc(m[0], m[1]-d*.35, abs(b[0]-a[0])/n/2, 0, PI) if abs(b[1]-a[1]) < 6 else (s.c.move_to(m[0], m[1]), s.c.line_to(m[0]+(t[0]-p[0])/rows, m[1]-d)); s.stroke(sh(col, .74), 1.8)
            if not straw and i: s.line(*a, *b, sh(col, 1.25), 1.6)
            if not straw and rows > 2:
                m = L(a, b, s.r.uniform(.1, .85)); tw = (b[0]-a[0])/n; th = abs(t[1]-p[1])/rows; s.quad(m[0], m[1]-1, m[0]+tw, m[1]-th*.8).fill(sh(col, s.r.choice([.86, 1.2])), line=False, crease=1)
        s.c.restore(); s.poly(p, q, r, t).stroke()
    def long(s, x, y, w, h, dep, rh, wall=PL, roof=R1, tim=0, straw=False, base=0):
        """House whose ridge runs left to right: front wall, right flap, front roof slope."""
        X = x+w; ex, ey = dep*DX, dep*DY; o = 9; s.poly((X, y), (X+ex, y+ey), (X+ex, y+ey-h), (X+ex/2, y+ey/2-h-rh), (X, y-h)).fill(sh(wall, .80), crease=1); s.quad(x, y, X, y-h).fill(wall)
        if base: s.quad(x, y, X, y-base).fill(ST); s.bricks(x, y, w, base+8, ST, int(w/22)); s.poly((X, y), (X+ex, y+ey), (X+ex, y+ey-base), (X, y-base)).fill(sh(ST, .8), crease=1)
        if tim: s.timber(x, y-base, w, h-base, tim)
        if h > 36: s.ivy(x+1, y, h*.8, 13)
        s.poly((X+4, y-h+7), (X+ex/2+2, y+ey/2-h-rh), (X+ex+o, y+ey-h+6), (X+ex+o, y+ey-h-2), (X+ex/2, y+ey/2-h-rh-9), (X, y-h-3)).fill(sh(roof, .72), crease=1); s.shingles((x-o, y-h+7), (X+o*.5, y-h+7), (X+ex/2, y+ey/2-h-rh-5), (x-o+ex/2+5, y+ey/2-h-rh-5), roof, max(3, int(rh/11)), straw)
    def gable(s, x, y, w, h, dep, rh, wall=PL, roof=R1, tim=0, straw=False, base=0):
        """House whose gable faces the viewer."""
        X = x+w; ex, ey = dep*DX, dep*DY; m = x+w/2; s.poly((X, y), (X+ex, y+ey), (X+ex, y+ey-h), (X, y-h)).fill(sh(wall, .80), crease=1); s.poly((x, y), (X, y), (X, y-h), (m, y-h-rh), (x, y-h)).fill(wall)
        if base: s.quad(x, y, X, y-base).fill(ST); s.bricks(x, y, w, base+8, ST, int(w/22)); s.poly((X, y), (X+ex, y+ey), (X+ex, y+ey-base), (X, y-base)).fill(sh(ST, .8), crease=1)
        if tim: s.timber(x, y-base, w, h-base, tim)
        s.shingles((X+7, y-h+8), (X+7+ex, y-h+8+ey), (m+ex, y-h-rh+ey-4), (m, y-h-rh-4), roof, 4, straw); s.poly((x-8, y-h+8), (m, y-h-rh-6), (m, y-h-rh+7), (x-2, y-h+15)).fill(sh(roof, 1.12), crease=1); s.poly((X+8, y-h+8), (m, y-h-rh-6), (m, y-h-rh+7), (X+2, y-h+15)).fill(roof, crease=1)
    def ivy(s, x, y, h, w=16, side=1):
        for i in range(int(h/4.2)): u = i/(h/4.2); s.oval(x+side*s.r.uniform(0, w*(1-u*.8)), y-u*h+s.r.uniform(-2, 2), s.r.uniform(3, 4.6), 3.2, s.r.uniform(-1, 1)).fill(s.r.choice([G1, G2, '#3f9a4a']), line=False, crease=.85)
    def signboard(s, x, y, icon, col=WO):
        """A hanging shop sign on an iron bracket."""
        s.bar(x, y, x+24, y, 2.6, '#606b7e'); [s.line(x+q, y, x+q, y+7, INK, 1.6) for q in (7, 21)]; s.round(x+2, y+7, 24, 19, 4).fill(col); icon(x+14, y+16.5)
    def chimney(s, x, y, h=24, w=13): s.quad(x, y, x+w, y-h).fill('#d9785c'); s.quad(x-2, y-h, x+w+2, y-h-6).fill('#e99a7e', crease=1); s.anchor('s', x+w/2, y-h-6)
    def pole(s, x, y, h=30): s.bar(x, y, x, y-h, 2.6, BR); s.oval(x, y-h-1, 3.4).fill(GO, crease=1); s.anchor('f', x+2, y-h+2)
    def tower(s, x, y, w, h, wall=ST, roof=R2, rh=0, cren=True, win=1, flag=0):
        s.quad(x-w/2, y, x+w/2, y-h).fill(wall, crease=1); s.quad(x+w*.2, y, x+w/2, y-h).fill(sh(wall, .84), line=False, crease=1); s.quad(x-w/2, y, x+w/2, y-h).stroke(INK, 2.4); s.bricks(x-w/2, y, w, h, wall, int(h/26)+1)
        for i in range(win): s.window(x-w*.06, y-h*.42-i*h*.32, max(9, w*.24), max(14, w*.38))
        if cren: s.quad(x-w/2-5, y-h, x+w/2+5, y-h-11).fill(sh(wall, 1.1), crease=.9); [s.quad(x-w/2-5+(w+10)*(i+.12)/4, y-h-11, x-w/2-5+(w+10)*(i+.80)/4, y-h-20).fill(sh(wall, 1.1), crease=.9) for i in range(4)]
        if rh:
            b = y-h-(11 if cren else 0)+3; W = w/2+9; s.blob([(x-W, b), (x, b+7), (x+W, b), (x+W*.42, b-rh*.5), (x, b-rh), (x-W*.42, b-rh*.5)], .28).fill(roof, crease=1); s.c.save(); s.blob([(x-W, b), (x, b+7), (x+W, b), (x+W*.42, b-rh*.5), (x, b-rh), (x-W*.42, b-rh*.5)], .28).c.clip(); s.poly((x+W*.25, b+12), (x+W*1.2, b+12), (x, b-rh)).fill(sh(roof, .78), line=False, crease=1)
            for k in range(1, 4): s.c.new_path(); s.c.arc(x, b-rh*k/3.4-rh*.55, rh*.62, .62, PI-.62); s.stroke(sh(roof, .72), 1.8)
            s.c.restore(); s.blob([(x-W, b), (x, b+7), (x+W, b), (x+W*.42, b-rh*.5), (x, b-rh), (x-W*.42, b-rh*.5)], .28).stroke(INK, 2.4)
            if flag: s.pole(x, b-rh+3, flag)
    def banner(s, x, y, w=22, h=44, col=R1): s.poly((x-w/2, y), (x+w/2, y), (x+w/2, y+h), (x, y+h-9), (x-w/2, y+h)).fill(col); s.star(x, y+h*.42, w*.28).flat(GO); s.bar(x-w/2-3, y, x+w/2+3, y, 2.4, GO)
    def wall(s, x, y, w, h, col=ST): s.quad(x, y, x+w, y-h).fill(col); s.bricks(x, y, w, h, col); n = max(2, int(w/19)); s.quad(x-2, y-h, x+w+2, y-h-7).fill(sh(col, 1.1), crease=.9); [s.quad(x+w*(i+.15)/n, y-h-7, x+w*(i+.8)/n, y-h-17).fill(sh(col, 1.1), crease=.9) for i in range(n)]
    def torch(s, x, y): s.bar(x, y, x, y-34, 3.4, BR); s.poly((x-6, y-34), (x+6, y-34), (x+4, y-27), (x-4, y-27)).fill('#606b7e', crease=1); s.anchor('t', x, y-40)
    def rock(s, pts, col='#a9b0c2'): s.poly(*pts).fill(col, crease=1)
    def log(s, x, y, r=9, L=46): ex, ey = L*DX, L*DY; s.poly((x, y+r), (x+ex, y+ey+r), (x+ex, y+ey-r), (x, y-r)).fill(BR, crease=1); s.oval(x, y, r).fill('#f0cf96', crease=1); s.oval(x, y, r*.5).stroke('#c79a5e', 1.6)
def logs(c, x, y, n): [c.log(x+(i+r*.5)*19, y-9-r*15) for r in range(n) for i in range(n-r)]
def crag(c, x, y, w, h, col='#a9b0c2', seed=1):
    """A folded-paper rock: a fan of flat facets, light on the left."""
    r = random.Random(seed); n = 5; top = (x+w*r.uniform(-.08, .1), y-h); P = [(x-w/2, y)]+[(x-w/2+w*(i+.5)/n*1.0, y-h*(.35+.5*math.sin(PI*(i+.7)/n))*r.uniform(.85, 1.1)) for i in range(n)]+[(x+w/2, y)]; q = (x+w*.02, y-h*.42)
    P[3] = top; c.poly(*P).fill(col)
    for i in range(len(P)-1): c.poly(P[i], P[i+1], q).fill(sh(col, 1.28-.12*i), line=False, crease=1)
    c.poly(P[0], q, P[-1]).fill(sh(col, .94), line=False, crease=1); c.poly(*P).stroke(INK, 2.4); [c.line(*p, *q, sh(col, .74), 1.6) for p in P[1:-1]]

def farm(c, t):
    if t == 0: c.long(-72, -6, 88, 40, 60, 40, PL, TH, 2, True); c.door(-32, -6); c.window(-6, -20); c.c.save(); c.c.translate(74, 4); hay(c); c.c.restore(); return
    w = [0, 96, 108, 124, 136][t]; h = [0, 52, 56, 62, 68][t]; wall = R1 if t < 4 else '#fff6df'; roof = [0, '#8d99ae', '#8d99ae', '#8a4a3a', R2][t]; tr = '#fff6df' if t < 4 else R1
    if t >= 2: sx = 104; c.quad(sx-20, -18, sx+22, -112-8*t).fill('#e8d3a4', crease=.85); [c.line(sx-20, y, sx+22, y, '#b58b52', 2.4) for y in (-44, -70, -96)]; c.c.new_path(); c.c.arc(sx+1, -112-8*t, 21, PI, 0); c.c.close_path(); c.fill(roof)
    if t >= 4: sx = 150; c.quad(sx-17, -10, sx+17, -96).fill('#e8d3a4', crease=.85); c.c.new_path(); c.c.arc(sx, -96, 17, PI, 0); c.c.close_path(); c.fill(roof)
    x = -92; dep = 74; X = x+w; ex, ey = dep*DX, dep*DY; m = x+w/2; H = h; k = 30+2*t      # gambrel barn, gable to the front
    c.poly((X, 0), (X+ex, ey), (X+ex, ey-H), (X, -H)).fill(sh(wall, .8), crease=1); F = [(x, 0), (X, 0), (X, -H), (X-16, -H-k), (m, -H-k-24), (x+16, -H-k), (x, -H)]; c.poly(*F).fill(wall); [c.line(x+w*i/7, -2, x+w*i/7, -H-(12 if i in (1, 6) else 26), sh(wall, .82), 2) for i in range(1, 7)]
    c.shingles((X+6, -H+5), (X+6+ex, -H+5+ey), (X-13+ex, -H-k+ey), (X-13, -H-k), roof, 3); c.shingles((X-13, -H-k), (X-13+ex, -H-k+ey), (m+ex, -H-k-28+ey), (m, -H-k-28), sh(roof, 1.12), 2); T = [(x-6, -H+6), (x+13, -H-k), (m, -H-k-29), (X-13, -H-k), (X+6, -H+6)]; c.c.new_path(); [c.c.line_to(*p) for p in T]; c.stroke(INK, 11); c.c.new_path(); [c.c.line_to(*p) for p in T]; c.stroke(tr, 6.5)
    dw = 46; c.quad(m-dw/2, 0, m+dw/2, -42).fill(sh(wall, .9) if t < 4 else R1, crease=1); [c.line(*a, tr if t < 4 else '#fff6df', 4) for a in ((m-dw/2+2, -2, m-2, -40), (m-2, -2, m-dw/2+2, -40), (m+2, -2, m+dw/2-2, -40), (m+dw/2-2, -2, m+2, -40))]; c.quad(m-dw/2, 0, m+dw/2, -42).stroke(INK, 2.4); c.line(m, 0, m, -42, INK, 2.4); c.window(m, -H-14, 19, 19, None, False)
    if t >= 3: a, b = m+ex*.5, -H-k-26+ey*.5; c.quad(a-12, b+4, a+12, b-20).fill('#fff6df'); c.poly((a-18, b-19), (a, b-40), (a+18, b-19)).fill(roof); c.pole(a, b-38, 20)
    c.c.save(); c.c.translate(-118, 10); hay(c); c.c.restore()
    if t >= 2: sack(c, 24, 14); sack(c, 48, 16)
    if t >= 3: crate(c, 76, 16); barrel(c, 104, 16, .9)
    if t >= 4: crate(c, 82, -13, .85); bush_at(c, 140, 12, G2, '#ef5350'); c.star(m, -H-k-24, 11).fill(GO)
def lumber(c, t):
    if t == 0: [c.bar(x, 0+y, x, -54+y, 4, BR) for x, y in ((-66, -14), (20, -14))]; c.shingles((-82, -46), (36, -46), (48, -86), (-66, -86), WO, 3); [c.bar(x, 0, x, -46, 4.4, BR) for x in (-74, 28)]; logs(c, -52, -6, 3); stump(c, 66, 6); return
    w = [0, 112, 122, 138, 150][t]; roof = [0, '#b58b52', R3, R3, '#2f8f63'][t]; h = [0, 48, 52, 62, 68][t]
    if t >= 4: c.chimney(-40, -112, 38, 17)
    c.long(-100, -10, w, h, 70, 46, '#d99a56' if t < 3 else PL, roof, 3 if t >= 3 else 0, False, 14 if t > 1 else 0)
    if t < 3: [c.line(-100, -10-y, -100+w, -10-y, '#a9713a', 2.2) for y in range(9 if t == 1 else 22, h-3, 9)]
    c.quad(-84, -10, -38, -48).fill('#5a4152', crease=1); c.window(-14, -26-(6 if t > 1 else 0), 17, 19, R3 if t > 1 else None, False)
    if t >= 2: c.gable(-60 if t < 4 else -72, -66-(h-52)-14, 36, 14, 34, 22, '#ffe9bd', roof); c.window(-42 if t < 4 else -54, -70-(h-52)-10, 11, 13)
    c.quad(-96, 6, -22, -6).fill(WO); c.oval(-58, -10, 17).fill('#cfd8e4', crease=1.1); [c.line(-58+12*math.cos(k*PI/6), -10+12*math.sin(k*PI/6), -58+18*math.cos(k*PI/6), -10+18*math.sin(k*PI/6), INK, 2) for k in range(12)]; c.quad(-96, 8, -22, -4).fill(WO); logs(c, 58, 8, 2+t//2)
    if t >= 3: c.torch(20, 14)
    if t >= 4: c.bar(118, -20, 118, -134, 6, BR); c.bar(118, -128, 44, -118, 5, BR); c.line(50, -118, 50, -92, PL, 2.4); c.log(38, -84, 8, 34)
def stump(c, x, y): c.poly((x-16, y), (x-12, y-20), (x+12, y-20), (x+16, y)).fill(BR); c.oval(x, y-20, 13, 5).fill('#f0cf96'); c.bar(x+2, y-24, x+20, y-52, 3, BR); c.poly((x-6, y-26), (x+8, y-32), (x+8, y-18)).fill('#cfd8e4')
def quarry(c, t):
    crag(c, -66, -14, 120, 96, '#b4bacb', 2); crag(c, 40, -16, 130, 118, '#a6adc0', 5); crag(c, 104, -6, 70, 52, '#b4bacb', 3)
    if t >= 3: c.gable(6, -88, 46, 24, 40, 24, PL, R2, 1); c.window(29, -92, 12, 15); [c.quad(66+i*9, -60+i*9, 92+i*9, -69+i*9).fill('#e6eaf0', crease=1) for i in range(5)]
    for i in range(3+t): x, y = -96+36*(i % 4)+(i//4)*14, 8-(i//4)*17; c.quad(x, y, x+30, y-19).fill(ST2); c.poly((x, y-19), (x+7, y-26), (x+37, y-26), (x+30, y-19)).fill('#f3f5f9', crease=1); c.poly((x+30, y), (x+37, y-7), (x+37, y-26), (x+30, y-19)).fill('#aab2c2', crease=1)
    if t >= 1: [c.bar(x, 10, x, -36, 4, BR) for x in (58, 122)]; c.quad(62, 10, 118, -8).fill(WO); c.quad(76, -8, 104, -22).fill(ST2); c.shingles((48, -32), (132, -32), (122, -62), (58, -62), [0, TH, '#8d99ae', R2, R1][t], 3, t == 1)
    if t >= 2: c.bar(-104, -4, -84, -120, 5, BR); c.bar(-64, -4, -84, -120, 5, BR); c.bar(-100, -110, -22, -146, 5.4, WO); c.line(-26, -144, -26, -104, PL, 2.4); c.quad(-40, -86, -12, -104).fill(ST2); c.oval(-84, -66, 17).fill(WO); c.oval(-84, -66, 5).fill(BR)
    if t >= 4: x = 146; c.quad(x-22, 14, x+22, 4).fill(ST); c.quad(x-15, 4, x+15, -14).fill(ST2); c.blob([(x-12, -14), (x-10, -38), (x+10, -38), (x+12, -14)], .4).fill(ST2); c.oval(x, -46, 10).fill(ST2); c.torch(-118, 14)
def mine(c, t):
    crag(c, -62, -4, 130, 104, '#8f86a8', 4); crag(c, 62, -4, 130, 112, '#857ca0', 7); crag(c, 0, -20, 150, 158, '#9a91b3', 9)
    if t >= 3: [c.bar(a, -104, b, -190, 5, BR) for a, b in ((-34, -9), (34, 9))]; c.bar(-25, -136, 25, -136, 4, BR); c.oval(0, -186, 22).fill(WO); c.oval(0, -186, 13).fill('#f0cf96', crease=1); c.oval(0, -186, 4).fill(BR); c.poly((-34, -204), (0, -228), (34, -204)).fill(R1)
    c.c.new_path(); c.c.move_to(-30, 0); c.c.line_to(-30, -42); c.c.arc(0, -42, 30, PI, 0); c.c.line_to(30, 0); c.c.close_path(); c.fill('#3a2c46', crease=1); f = BR if t < 3 else ST2; [c.quad(x-7, 2, x+7, -66).fill(f) for x in (-35, 35)]; c.quad(-52, -62, 52, -78).fill(f)
    if t >= 1: c.oval(0, -76, 15).fill('#fff1cf', crease=1); c.line(-8, -68, 8, -84, BR, 3.4); c.line(8, -68, -8, -84, BR, 3.4)
    [c.poly((-26-i*3, 6+i*8), (26+i*3, 6+i*8), (27+i*3, 10+i*8), (-27-i*3, 10+i*8)).fill(BR, crease=1) for i in range(4)]; [c.line(s*13, 0, s*20, 38, '#606b7e', 3.6) for s in (-1, 1)]
    def cart(x, y, col): [c.oval(x+d, y-3, 6.5).fill('#606b7e', crease=1) for d in (-13, 13)]; [c.oval(x+d, y-34-e, 8).fill(col) for d, e in ((-13, 0), (0, 5), (13, 0))]; c.poly((x-19, y-6), (x+19, y-6), (x+25, y-32), (x-25, y-32)).fill(WO)
    if t >= 1: cart(0, 34, GO if t >= 3 else '#e58a3c')
    if t >= 2: c.gable(78, 14, 46, 32, 36, 24, WO, R2); c.door(100, 14, 16, 24); c.torch(-60, 22)
    if t >= 3: c.torch(60, 22)
    if t >= 4:
        for x, y, h, a in ((-96, 10, 44, -.2), (-82, 12, 62, .05), (-68, 14, 38, .25), (-58, -66, 34, -.1), (66, -62, 40, .15)): c.c.save(); c.c.translate(x, y); c.c.rotate(a); c.poly((-8, 0), (-10, -h*.6), (0, -h), (10, -h*.6), (8, 0)).fill('#66dbe8', crease=1); c.poly((1, 0), (0, -h), (10, -h*.6), (8, 0)).fill('#3db4cc', line=False, crease=1); c.poly((-8, 0), (-10, -h*.6), (0, -h), (10, -h*.6), (8, 0)).stroke(); c.c.restore()
        cart(-46, 34, '#66dbe8')
def house(c, t):
    def cot(x, y, w, h, roof, kind='long', storey=0, wall=PL, straw=False, ch=1):
        if ch: c.chimney(x+w*.18+18, y-h*(1+storey)-18, 30, 12)
        H = h*(1+storey); (c.long if kind == 'long' else c.gable)(x, y, w, H, 46, 36 if kind == 'long' else 32, wall, roof, 2 if not straw else 0, straw, 9); c.door(x+w*.28, y, 19, 29)
        c.window(x+w*.72, y-13, 14, 17, sh(roof, .9)); storey and [c.window(x+w*q, y-h-14, 14, 17, sh(roof, .9)) for q in (.27, .73)]
    if t == 0: cot(-52, -4, 84, 40, TH, straw=True, ch=0); bush_at(c, -74, 8, G2, '#ff8fab'); return
    if t == 1: cot(-96, -26, 82, 40, TH, straw=True); cot(6, 6, 66, 38, TH, 'gable', straw=True, ch=0); bush_at(c, -34, 10, G2, '#ff8fab'); return
    if t == 2: cot(-98, -26, 84, 40, R1, storey=.9); cot(8, 6, 70, 40, R1, 'gable', wall='#ffe4c0')
    if t == 3: cot(-118, -34, 84, 42, R2, storey=.9); cot(4, -30, 78, 40, R1, storey=.8, wall='#ffe4c0'); cot(-40, 14, 66, 38, R3, 'gable', ch=0)
    if t == 4: c.tower(-6, -48, 42, 150, ST2, R4, 62, False, 1, 26); cot(-128, -34, 90, 44, R2, storey=.95); cot(16, -32, 88, 42, R1, storey=.85, wall='#ffe4c0'); cot(-44, 16, 72, 40, R3, 'gable', ch=0)
    bush_at(c, -108, 10, G2, '#ff8fab'); bush_at(c, 104, 12, G1, '#ffd24a'); t >= 3 and c.torch(-62, 16); t >= 3 and barrel(c, 62, 16, .8)
def castle(c, t):
    if t == 0:
        c.gable(-52, -22, 92, 74, 72, 48, '#d99a56', TH, 0, True, 18); [c.line(-52, y, 40, y, '#a9713a', 2.2) for y in range(-88, -44, 9)]; c.door(-6, -22, 28, 42); [c.window(x, -62, 14, 17) for x in (-34, 22)]; c.window(-6, -98, 14, 17); c.pole(-6, -148, 34)
        for i in range(19):
            x = -128+14.2*i
            if abs(x+4) < 24: continue
            y = 12-abs(x)*.10; c.poly((x-6.5, y), (x-6.5, y-44), (x, y-56), (x+6.5, y-44), (x+6.5, y)).fill(WO)
        return
    st, rf = [0, ST, ST, ST2, '#fff3dc'][t], [0, R2, R2, R1, R4][t]; W = [0, 118, 132, 146, 158][t]; H = 62+4*t; kh = [0, 120, 146, 176, 204][t]
    if t >= 3: c.tower(0, -60, 58, kh+76, st, rf, 84, True, 1, 34)
    if t >= 2: [c.tower(s*72, -46, 48, kh+(8 if t < 4 else 34), st, rf, 68, True, 2, 28) for s in (-1, 1)]
    c.long(-60, -38, 120, kh, 30, 46, st, rf); c.bricks(-60, -38, 118, kh, st, 14)
    for r in range(1 if t < 2 else 2 if t < 4 else 3): [c.window(x, -84-r*42-(6 if t > 1 else 0), 18, 26) for x in (-36, 0, 36)]
    if t >= 2: [c.banner(x, -kh-30, 20, 38, R1 if rf != R1 else R2) for x in (-18, 18)]
    [c.tower(s*W, -24, 44, H+34, st, rf, 52 if t >= 2 else 0, True, 1, 24 if t >= 2 else 0) for s in (-1, 1)]; c.wall(-W+14, 0, 2*W-28, H, st); [c.tower(s*W, 8, 50, H+20, st, rf, 58 if t >= 2 else 0, True, 1, 26 if t >= 2 else 0) for s in (-1, 1)]
    [c.tower(s*38, 10, 38, H+34, st, rf, 50 if t >= 3 else 0, True, 1, 22 if t >= 3 else 0) for s in (-1, 1)]; c.quad(-22, 10, 22, -H-14).fill(st); c.c.new_path(); c.c.move_to(-17, 10); c.c.line_to(-17, -26); c.c.arc(0, -26, 17, PI, 0); c.c.line_to(17, 10); c.c.close_path(); c.fill('#3a2c46', crease=1); [c.line(x, 8, x, -40, '#8a93a3', 2.6) for x in (-9, 0, 9)]; [c.line(-16, y, 16, y, '#8a93a3', 2.6) for y in (-4, -20)]
    c.banner(0, -H-10, 22, 24, R1 if rf != R1 else R2); [c.torch(s*66, 16) for s in (-1, 1)]
    if t >= 2: [bush_at(c, s*96, 18, G2, '#ef5350') for s in (-1, 1)]
    if t >= 4:
        for s in (-1, 1): x = s*98; c.quad(x-15, 24, x+15, 8).fill(ST2); c.blob([(x-8, 8), (x-9, -14), (x+9, -14), (x+8, 8)], .4).fill(GO); c.oval(x, -22, 9).fill(GO); c.poly((x-9, -28), (x-10, -40), (x-3, -34), (x, -42), (x+3, -34), (x+10, -40), (x+9, -28)).fill(GO)
def townhall(c): c.long(-92, -6, 158, 92, 64, 54, PL, R1, 4, False, 40); [c.window(x, -58, 17, 25, R3) for x in (-72, -34, 34, 52) if x != 34]; [c.window(x, -8-6, 15, 18) for x in (-72, 46)]; c.gable(-40, 4, 58, 146, 30, 44, ST2, R1); c.bricks(-40, 4, 58, 140, ST2, 8); c.door(-11, 4, 28, 44, R1); c.oval(-11, -118, 20).fill('#ffffff', crease=1); c.oval(-11, -118, 20).stroke(GO, 3); c.line(-11, -118, -11, -131, INK, 3); c.line(-11, -118, -2, -113, INK, 3); c.window(-11, -70, 17, 24); c.pole(-11, -190, 28); bush_at(c, 88, 14, G2, '#ff8fab'); bush_at(c, -100, 14, G1, '#ffd24a'); c.torch(32, 16)
def barracks(c): c.long(-60, -6, 144, 58, 62, 42, ST, '#5d6f94', 0); c.bricks(-60, -6, 142, 54, ST, 10); c.door(16, -6, 32, 42); [c.window(x, -20, 15, 20, R1) for x in (-14, 58)]; c.tower(-72, 0, 56, 128, ST, R1, 0, True, 1); c.banner(-72, -104, 26, 50); c.pole(-72, -148, 34); [c.bar(x, 18, x+4, -36, 2.8, BR) or c.poly((x-1, -36), (x+5, -50), (x+10, -36)).fill('#cfd8e4') for x in (96, 108, 120)]; c.bar(88, -10, 134, -10, 3, BR); c.oval(-20, 6, 15).fill('#ffffff', crease=1); c.oval(-20, 6, 9.5).fill(R1, crease=1); c.oval(-20, 6, 4).fill('#ffffff', crease=1)
def blacksmith(c): c.chimney(-58, -70, 76, 28); c.long(-88, -6, 150, 54, 62, 42, '#b9a7a0', '#5d6f94', 0, False, 16); c.quad(-14, -4, 50, -48).fill('#4b3648', crease=1); c.quad(6, -4, 44, -22).fill(ST); c.blob([(10, -22), (12, -36), (20, -30), (26, -42), (33, -30), (40, -34), (40, -22)], .5).fill('#ff9a2e'); c.anchor('t', 25, -34); c.door(-58, -6, 24, 36); c.window(-31, -22, 14, 18); c.quad(72, 14, 96, -2).fill(BR); c.poly((60, -14), (72, -20), (106, -20), (104, -10), (92, -8), (94, -1), (74, -1), (76, -8)).fill('#606b7e'); c.bar(-104, 14, -104, -52, 4, BR); c.bar(-104, -48, -78, -48, 3.4, BR); c.quad(-96, -22, -72, -44).fill(PL); c.star(-84, -33, 7).fill(R1, crease=1)
def market(c):
    def stall(x, y, col, goods):
        [c.bar(x+d, y, x+d, y-62, 3.6, BR) for d in (-38, 38)]; c.quad(x-36, y, x+36, y-22).fill(WO); [c.oval(x-27+18*i, y-27, 8).fill(goods[i % len(goods)]) for i in range(4)]
        for i in range(6): a, b = x-48+16*i, x-48+16*(i+1); q = col if i % 2 == 0 else '#ffffff'; c.poly((a, y-58), (b, y-58), (x+(b-x)*.8, y-88), (x+(a-x)*.8, y-88)).fill(q, crease=1); c.c.new_path(); c.c.arc((a+b)/2, y-58, 8, 0, PI); c.c.close_path(); c.fill(q, crease=.92)
    stall(-66, -34, R1, ['#ef5350', '#ffd24a', '#97d455']); stall(48, -40, R2, ['#8a55c4', '#f28a2e']); stall(-10, 14, R3, ['#f28a2e', '#ef5350', '#ffd24a']); crate(c, 60, 16); crate(c, 88, 14, .9); crate(c, 72, -14, .8); sack(c, -76, 14); barrel(c, -104, 12, .9)
def bakery(c):
    c.chimney(24, -92, 40, 18); c.long(-74, -4, 116, 52, 56, 44, '#ffe4c0', '#f28a2e', 3, False, 10); c.door(-46, -4, 24, 36, R1); c.window(-14, -20, 17, 20, R1); c.quad(4, -12, 38, -40).fill('#ffe27a', crease=1); [c.oval(x, -17, 6, 4.4).fill('#e9a24a') for x in (12, 22, 32)]; [c.oval(x, -29, 5, 3.6).fill('#d9843a') for x in (15, 28)]
    for i in range(5): a = 0+8.6*i; c.poly((a, -40), (a+8.6, -40), (a+10, -28), (a-1.4, -28)).fill(R1 if i % 2 else '#ffffff', crease=1)
    c.signboard(-76, -48, lambda x, y: c.oval(x, y, 8, 5).fill('#e9a24a')); c.quad(52, 12, 100, -4).fill(WO); [c.oval(x, y, 9, 6).fill(m) for x, y, m in ((62, -8, '#e9a24a'), (78, -9, '#d9843a'), (92, -8, '#e9a24a'))]; sack(c, -92, 12); sack(c, -70, 15); c.torch(48, 14)
def tavern(c):
    c.chimney(-52, -128, 40, 18); c.long(-88, -4, 140, 88, 62, 48, PL, R3, 4, False, 14); c.gable(-20, 6, 56, 84, 26, 40, '#ffe4c0', R3, 1, False, 12); c.door(8, 6, 28, 42, '#8a4a3a'); c.window(8, -56, 18, 22, R1); [c.window(x, -20, 16, 20, R1) for x in (-68, -40)]; [c.window(x, -58, 15, 19, R1) for x in (-68, -40)]
    c.signboard(38, -62, lambda x, y: (c.round(x-6, y-6, 10, 13, 2).fill('#ffc83a'), c.oval(x-1, y-7, 6, 3).fill('#ffffff', crease=1))); barrel(c, 74, 12); barrel(c, 100, 14, .9); barrel(c, 87, -8, .85); c.quad(-104, 16, -52, 6).fill(WO); [c.round(x, -4, 9, 11, 2).fill('#e0ad69') for x in (-96, -72)]; c.torch(-38, 16)
def school(c):
    c.long(-88, -4, 150, 58, 60, 46, '#e9b79a', '#3f7fd6', 0, False, 12); c.bricks(-88, -4, 148, 56, '#e9b79a', 12); c.gable(-38, 4, 54, 62, 26, 34, PL, '#3f7fd6'); c.door(-11, 4, 26, 40, R1); [c.window(x, -20, 17, 22, None) for x in (-72, 34)]; c.oval(-11, -66, 11).fill('#ffffff', crease=1); c.line(-11, -66, -11, -73, INK, 2); c.line(-11, -66, -5, -64, INK, 2)
    c.quad(-24, -96, 2, -122).fill(PL); c.quad(-18, -98, -4, -118).fill('#5a4152', crease=1); c.oval(-11, -106, 6).fill(GO); c.poly((-32, -121), (10, -121), (-11, -146)).fill('#3f7fd6'); c.pole(-11, -144, 22); c.quad(72, 14, 112, -20).fill('#2f5d50'); c.quad(72, 14, 112, -20).stroke(BR, 4); [c.line(78, y, x, y, '#ffffff', 2) for y, x in ((-12, 100), (-4, 106), (4, 92))]; bush_at(c, -106, 10, G2, '#ffd24a')
def chapel(c):
    c.tower(58, -8, 44, 112, ST2, R4, 70, False, 2, 0); c.star(57, -193, 9).fill(GO); c.gable(-70, 0, 88, 60, 66, 52, ST2, R4); c.bricks(-70, 0, 86, 58, ST2, 9); c.door(-26, 0, 30, 46, '#8a4a3a'); c.oval(-26, -74, 14).fill('#ffe27a', crease=1); [c.poly((-26, -74), (-26+14*math.cos(a), -74+14*math.sin(a)), (-26+14*math.cos(a+PI/6), -74+14*math.sin(a+PI/6))).fill(m, crease=1) for a, m in zip([i*PI/3 for i in range(6)], (R1, R2, R3, R4, '#f28a2e', '#ff8fab'))]; c.oval(-26, -74, 14).stroke(INK, 2.4); c.anchor('w', -26, -74); [c.window(x, -14, 13, 26) for x in (-56, 4)]
    bush_at(c, -90, 10, G2, '#ffffff'); bush_at(c, 96, 10, G2, '#c08bf0'); c.torch(26, 14)
def stable(c):
    c.long(-94, -4, 160, 48, 60, 42, WO, TH, 0, True); [c.line(-94, -4-y, 66, -4-y, '#a9713a', 2.2) for y in (12, 24, 36)]
    for i, x in enumerate((-80, -30, 20)):
        c.quad(x, -4, x+38, -44).fill('#4b3648', crease=1); c.quad(x, -4, x+38, -20).fill('#d99a56'); c.line(x+2, -6, x+36, -18, '#a9713a', 3)
        if i != 1: q = '#b9794a' if i == 0 else '#e8d3a4'; c.blob([(x+10, -18), (x+12, -32), (x+18, -44), (x+26, -38), (x+36, -28), (x+32, -21), (x+24, -24), (x+24, -17)], .5).fill(q); c.oval(x+24, -34, 1.7, 2.4).flat(INK); c.blob([(x+9, -20), (x+10, -34), (x+18, -46), (x+18, -36), (x+14, -22)], .5).fill(BR)
    c.c.save(); c.c.translate(92, 10); hay(c); c.c.restore(); c.quad(-112, 14, -66, 2).fill('#606b7e'); c.quad(-109, 4, -69, -1).fill('#5fc9ee', crease=1); c.pole(64, -84, 24)
def library(c):
    c.long(-84, -4, 146, 74, 62, 48, ST2, '#2fa7a0', 0, False, 16); [c.window(x, -26, 16, 34, None) for x in (-66, -44, 26, 46)]; [c.window(x, -66, 13, 14, None, False) for x in (-66, -44, 26, 46)]; c.poly((-38, -72), (18, -72), (-10, -102)).fill('#ffffff'); [c.quad(x-4, 6, x+4, -72).fill('#ffffff', crease=.9) for x in (-34, -18, -2, 14)]; c.door(-10, 0, 13, 40); c.quad(-44, 8, 24, 0).fill(ST); c.quad(-40, -70, 20, -78).fill(GO, crease=1)
    c.poly((-20, -84), (-10, -81), (0, -84), (0, -93), (-10, -90), (-20, -93)).fill(R2, crease=1); c.tower(78, 2, 42, 96, ST2, '#2fa7a0', 0, False, 1); c.c.new_path(); c.c.arc(78, -94, 24, PI, 0); c.c.close_path(); c.fill('#2fa7a0'); c.c.save(); c.c.translate(82, -106); c.c.rotate(.9); c.quad(-7, 6, 7, -30).fill(GO); c.quad(-9, -28, 9, -34).fill('#606b7e'); c.c.restore(); bush_at(c, -98, 12, G2, '#7fb0ff')
def fishery(c):
    [c.bar(x, 20, x, -4, 5, BR) for x in (14, 54, 94)]; c.quad(6, 6, 106, -4).fill(WO); [c.line(x, 5, x, -3, '#a9713a', 2) for x in range(16, 104, 12)]; c.long(-86, -4, 92, 44, 52, 38, '#7fc4d8', '#f28a2e', 0, False, 10); [c.line(-86, y, 6, y, sh('#7fc4d8', .84), 2) for y in (-22, -32, -42)]; c.door(-60, -4, 22, 34); c.window(-24, -16, 16, 18, '#ffffff'); c.bar(80, -4, 80, -70, 4, BR); c.bar(44, -4, 44, -70, 4, BR); c.bar(40, -66, 84, -66, 3, BR)
    for x in (52, 62, 72): c.line(x, -65, x, -58, INK, 1.4); c.blob([(x, -58), (x+5, -48), (x, -36), (x-5, -48)], .6).fill('#8fb4d6'); c.poly((x, -38), (x+5, -30), (x-5, -30)).fill('#8fb4d6')
    c.oval(-34, -52, 0.1).flat(INK); c.oval(-98, 0, 13).fill('#ffffff', crease=1); c.oval(-98, 0, 13).stroke(R1, 4); c.oval(-98, 0, 6).fill('#7fc4d8', crease=1); barrel(c, 24, 16, .8); crate(c, 98, -4, .7)
def apothecary(c):
    c.blob([(-52, 0), (-58, -44), (-44, -78), (28, -80), (46, -46), (42, 0)], .5).fill('#c9a184'); [c.line(x, -4, x+3, -62, '#a07a5e', 2.4) for x in (-40, -20, 24)]; c.door(-4, 0, 28, 42, R3); c.window(-32, -28, 17, 20, None); c.window(27, -26, 14, 17, None)
    c.blob([(-94, -62), (-74, -104), (-14, -138), (50, -110), (76, -66), (0, -54)], .8).fill(R4); [c.oval(x, y, r, r*.72).fill('#fff1cf', crease=1) for x, y, r in ((-52, -84, 11), (-14, -112, 13), (34, -88, 12), (-4, -74, 8))]; c.chimney(30, -112, 26, 12); [c.oval(x, 6, 5, 7).fill(m, crease=.9) for x, m in ((62, '#7be0c8'), (76, '#ff8fab'), (90, '#ffd24a'))]; c.quad(54, 18, 98, 10).fill(WO); [bush_at(c, x, 10, G2, m) for x, m in ((-80, '#c08bf0'),)]; c.torch(-52, 16)
def watchtower(c): c.tower(0, 0, 70, 132, ST, R2, 0, False, 1); c.door(-2, 0, 24, 38); c.quad(-46, -130, 46, -146).fill(WO); [c.bar(x, -146, x, -180, 4, BR) for x in (-38, 38)]; c.quad(-34, -146, 34, -180).fill('#5a4152', crease=1); c.anchor('t', 0, -160); c.quad(-46, -146, 46, -160).fill(WO); b = -178; c.poly((-56, b), (56, b), (0, b-62)).fill(R2); c.poly((8, b), (56, b), (0, b-62)).fill(sh(R2, .8), line=False, crease=1); c.poly((-56, b), (56, b), (0, b-62)).stroke(); c.pole(0, b-60, 32)
def gatehouse(c): c.quad(-46, 0, 46, -104).fill(ST); c.bricks(-46, 0, 92, 100, ST, 7); c.c.new_path(); c.c.move_to(-34, 0); c.c.line_to(-34, -34); c.c.arc(0, -34, 34, PI, 0); c.c.line_to(34, 0); c.c.close_path(); c.fill('#f2d49b', crease=1); [c.line(x, -40, x, -64+abs(x)*.3, '#606b7e', 3) for x in (-20, -7, 7, 20)]; [c.quad(x, -104, x+15, -116).fill(ST2) for x in (-44, -20, 4, 28)]; [c.tower(s*80, 4, 66, 112, ST, R1, 66, True, 1, 28) for s in (-1, 1)]; c.banner(0, -104, 30, 32, R2); [c.torch(s*42, 14) for s in (-1, 1)]
def palisade(c): [c.poly((x-8, 0), (x-8, -52-(i*7 % 5)), (x, -66-(i*7 % 5)), (x+8, -52-(i*7 % 5)), (x+8, 0)).fill(WO) for i, x in enumerate(range(-96, 97, 16))]; [c.quad(-104, y, 104, y-7).fill(BR, crease=1) for y in (-14, -36)]
def wallseg(c): c.wall(-102, 0, 204, 66, ST)
def windmill(c): c.poly((-46, 0), (46, 0), (30, -134), (-30, -134)).fill(PL); c.poly((14, 0), (46, 0), (30, -134), (8, -134)).fill(sh(PL, .86), line=False, crease=1); c.poly((-46, 0), (46, 0), (30, -134), (-30, -134)).stroke(INK, 2.4); c.quad(-50, 2, 50, -16).fill(ST); c.door(0, 0, 26, 40); c.window(0, -66, 17, 22, R1); b = -130; c.poly((-42, b), (42, b), (22, b-34), (0, b-48), (-22, b-34)).fill(R1); c.oval(0, -146, 6).fill(BR)
def bridge(c):
    z = lambda x: -26*(1-(x/152)**2); [c.poly((x, z(x)-4), (x+17, z(x+17)-4), (x+17, z(x+17)-50), (x, z(x)-50)).fill('#e0ad69' if i % 2 else '#d49b57', crease=1) for i, x in enumerate(range(-152, 150, 17))]
    for y, q in ((-46, 1), (4, 0)): [c.bar(x, z(x)+y, x, z(x)+y-26, 4.4, BR) for x in range(-144, 145, 48)]; [c.bar(x, z(x)+y-23, x+24, z(x+24)+y-23, 4, '#f0cf96') for x in range(-144, 143, 24)]
def scaffold(c): [c.bar(x, 0, x, -170, 4.4, '#f0cf96') for x in (-112, -38, 38, 112)]; [c.quad(-122, y, 122, y-7).fill(WO) for y in (-52, -108, -160)]; c.bar(-112, 0, -38, -52, 3.6, '#f0cf96'); c.bar(38, -56, 112, -108, 3.6, '#f0cf96'); crate(c, -86, 12); sack(c, 84, 12)
SIX = dict(farm=(farm, 206, 250, 24), lumber=(lumber, 160, 220, 24), quarry=(quarry, 172, 170, 24), mine=(mine, 176, 240, 48), house=(house, 150, 290, 28), castle=(castle, 214, 470, 36))
LAND = dict(bakery=(bakery, 128, 170, 26), tavern=(tavern, 136, 196, 28), school=(school, 134, 186, 26), chapel=(chapel, 130, 220, 26), stable=(stable, 136, 126, 26), library=(library, 134, 186, 26), fishery=(fishery, 122, 126, 28), apothecary=(apothecary, 116, 164, 28), townhall=(townhall, 128, 236, 26), barracks=(barracks, 146, 206, 26), blacksmith=(blacksmith, 134, 170, 26), market=(market, 128, 136, 26), watchtower=(watchtower, 66, 290, 14), gatehouse=(gatehouse, 130, 240, 24), palisade=(palisade, 110, 76, 8), wall=(wallseg, 110, 90, 8), windmill=(windmill, 62, 190, 14), bridge=(bridge, 170, 124, 22), scaffold=(scaffold, 130, 182, 22))
def make(name):
    if name in LAND: (f, w, u, d), a = LAND[name], ()
    else: (f, w, u, d), a = SIX[name[:-1]], (int(name[-1]),)
    c = Card(2*w, u+d, w, u); f(c, *a); im, px, py = stand(c.image(), w*K, u*K, 5, .34); return im, px, py, [(k, x*K, y*K) for k, x, y in c.an]
if __name__ == '__main__':
    def sheet(ns, out, W=3000, q=.62):
        R, row, w = [], [], 0
        for n in ns:
            im = make(n)[0]
            if w+im.shape[1] > W: R.append(row); row, w = [], 0
            row.append(im); w += im.shape[1]
        R.append(row); o = np.vstack([np.hstack([np.pad(i, ((max(j.shape[0] for j in r)-i.shape[0], 0), (0, 0), (0, 0))) for i in r]+[np.zeros((max(j.shape[0] for j in r), W-sum(i.shape[1] for i in r), 4), np.uint8)]) for r in R]).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite(out, cv2.resize((o[..., :3]*a+np.array([96, 205, 150])*(1-a)).astype(np.uint8), None, fx=q, fy=q, interpolation=cv2.INTER_AREA))
    sheet([k+str(t) for k in SIX for t in range(5)], '/tmp/c1.jpg', 4400, .42); sheet(list(LAND), '/tmp/c2.jpg', 3000, .6)
