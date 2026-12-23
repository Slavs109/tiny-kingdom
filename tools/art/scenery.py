"""Standing cut-outs: trees, crops, clutter. Each has a white cut edge and throws a flat paper shadow."""
import json, os, sys, random
from paper import *
G1, G2, G3, G4 = '#6cc04a', '#4aa84e', '#97d455', '#2f8f63'; BR = '#9a623c'; K = 1.5     # drawn at 1.5x map size
def cloud(c, x, y, a, b, n, col, seed=1, j=.12, **k):
    r = random.Random(seed); n *= 1; c.c.new_path()
    for i in range(n):
        t = 2*PI*i/n; u = 2*PI*(i+1)/n; p = (x+a*math.cos(t), y+b*math.sin(t)); q = (x+a*math.cos(u), y+b*math.sin(u)); m = ((p[0]+q[0])/2, (p[1]+q[1])/2); o = 1.42+r.uniform(-j, j); e = (x+(m[0]-x)*o, y+(m[1]-y)*o)
        if i == 0: c.c.move_to(*p)
        c.c.curve_to(p[0]*.35+e[0]*.65, p[1]*.35+e[1]*.65, q[0]*.35+e[0]*.65, q[1]*.35+e[1]*.65, *q)
    c.c.close_path(); return c.fill(col, **k)
def trunk(c, h, w=9): c.poly((-w*.7, 0), (-w*.5, -h), (w*.5, -h), (w*.7, 0)).fill(BR); c.line(-1, -h*.2, -1, -h*.6, shade_h(BR, .7), 1.6)
def shade_h(h, k): return '#%02x%02x%02x' % tuple(int(255*v) for v in shade(h, k))
def oak(c, m=G1, s=1, dots=None, seed=1):
    trunk(c, 44*s, 11*s); cloud(c, 0, -78*s, 38*s, 32*s, 9, m, seed); cloud(c, -7*s, -88*s, 21*s, 15*s, 7, shade_h(m, 1.22), seed+3, line=False, crease=.96)
    if dots: r = random.Random(seed); [c.oval(38*s*math.sin(i*2.4)*r.uniform(.3, .95), -78*s+30*s*math.cos(i*1.9)*r.uniform(.3, .95), 5.4*s).fill(dots) for i in range(8)]
def pine(c, m=G4, s=1):
    trunk(c, 22*s, 10*s)
    for i, (y, w, h) in enumerate(((-16, 40, 42), (-44, 32, 38), (-70, 23, 36))): n = 5-i; pts = [(0, (y-h)*s)]+[(w*s, y*s)]+[(w*s-2*w*s*(k+.5)/n, (y+(5 if k % 2 == 0 else -1)*1.0)*s) for k in range(n)]+[(-w*s, y*s)]; c.poly(*pts).fill(shade_h(m, 1+.07*i))
    c.poly((-5*s, -96*s), (0, -106*s), (6*s, -92*s), (1*s, -88*s)).fill(shade_h(m, 1.45), line=False, crease=1)
def bush(c, m=G2, dots=None): cloud(c, 0, -17, 25, 15, 8, m, 4); cloud(c, -5, -21, 13, 7, 6, shade_h(m, 1.2), 2, line=False, crease=.96); dots and [c.oval(24*math.sin(i*2.2), -16+12*math.cos(i*1.7), 4).fill(dots) for i in range(7)]
def flower(c, x, y, r, m): [c.oval(x+r*math.cos(PI*2*k/5), y+r*math.sin(PI*2*k/5), r*.72).fill(m, crease=1) for k in range(5)]; c.oval(x, y, r*.55).fill('#ffd84a', crease=1)
def flowers(c, m):
    for i, (x, h) in enumerate(((-22, 18), (-8, 26), (7, 17), (20, 24))): c.line(x, 0, x, -h, '#3f9a4a', 3); c.oval(x+5, -h*.4, 5, 2.4, -.5).fill(G1, crease=1); flower(c, x, -h, 5, m)
def grass(c): [c.poly((x-6, 0), (x+dx, -h), (x+7, 0)).fill(G1 if i % 2 else G3) for i, (x, dx, h) in enumerate(((-15, -8, 17), (14, 8, 19), (-5, -3, 27), (6, 4, 23)))]
def rocks(c): c.blob([(-30, 0), (-27, -18), (-10, -27), (8, -18), (12, 0)], .35).fill('#b9c0cc'); c.blob([(4, 0), (8, -13), (20, -17), (32, -8), (33, 0)], .35).fill('#a3abba'); c.poly((-18, -17), (-10, -22), (-4, -17)).fill('#d9dee6', line=False, crease=1)
def stump(c): c.poly((-17, 0), (-13, -20), (13, -20), (17, 0)).fill(BR); c.oval(0, -20, 13.5, 5.5).fill('#f0cf96'); c.oval(0, -20, 7, 2.7).stroke('#c79a5e', 1.6)
def crop(c, n):
    for i in range(6):
        x = -45+18*i; h = [13, 28, 40][n]+3*(i % 2)
        if n < 2: [c.oval(x+d*h*.26, -h*.62, h*.36, h*.17+1, -d*.8).fill(G3 if n == 0 else G1, crease=1) for d in (-1, 1)]; n and c.oval(x, -h, 5, 9).fill(G3)
        else: c.line(x, 0, x, -h, '#d99a2b', 3.4); [c.oval(x+d*4, -h+7*k, 3, 5.4, d*.5).fill('#ffd24a', crease=.92) for k in range(3) for d in (-1, 1)]; c.oval(x, -h-6, 3, 5.6).fill('#ffd24a')
def barrel(c, x, y=0, s=1): c.blob([(x-13*s, y), (x-16*s, y-15*s), (x-13*s, y-30*s), (x+13*s, y-30*s), (x+16*s, y-15*s), (x+13*s, y)], .3).fill('#c07f49'); [c.poly((x-15.5*s, y-q*s), (x+15.5*s, y-q*s), (x+15.5*s, y-(q+4)*s), (x-15.5*s, y-(q+4)*s)).fill('#8a93a3', crease=1) for q in (6, 20)]
def crate(c, x, y=0, s=1): a = 30*s; c.poly((x-a/2, y), (x+a/2, y), (x+a/2, y-a), (x-a/2, y-a)).fill('#e0ad69'); c.line(x-a/2+3, y-3, x+a/2-3, y-a+3, '#a9713a', 3.2); c.poly((x-a/2, y-a+6), (x+a/2, y-a+6), (x+a/2, y-a), (x-a/2, y-a)).fill('#c98d4d', crease=1); c.poly((x-a/2, y), (x+a/2, y), (x+a/2, y-6), (x-a/2, y-6)).fill('#c98d4d', crease=1)
def sack(c, x, y=0): c.blob([(x-13, y), (x-14, y-14), (x-4, y-24), (x+4, y-24), (x+14, y-14), (x+13, y)], .5).fill('#ecd6a4'); c.bar(x-4, y-24, x+4, y-24, 2.4, '#c0563f')
def clutter(c): crate(c, -20); crate(c, 14, 0, .9); crate(c, -8, -30, .8); sack(c, 36)
def barrels(c): barrel(c, -18, -4); barrel(c, 16, -3, .95); barrel(c, 0, 2, .9)
def hay(c): c.blob([(-28, 0), (-27, -24), (-12, -42), (12, -42), (27, -24), (28, 0)], .5).fill('#ffd65c'); [c.line(x, -8-abs(x)*.2, x+5, -20-abs(x)*.2, '#d99a2b', 2) for x in (-17, -4, 9, 17)]; c.bar(20, 0, 34, -48, 2.6, BR)
def lamp(c): c.bar(0, 0, 0, -52, 4, '#5b5168'); c.oval(0, 0, 9, 3.6).fill('#5b5168'); c.poly((-8, -54), (8, -54), (10, -73), (-10, -73)).fill('#ffe58a', crease=1); c.poly((-13, -73), (0, -84), (13, -73)).fill('#5b5168')
def cart(c): c.poly((-34, -16), (30, -16), (35, -36), (-39, -36)).fill('#d99a56'); [sack(c, x, -34) for x in (-20, 0, 18)]; c.poly((-34, -16), (30, -16), (33, -29), (-37, -29)).fill('#d99a56'); c.bar(30, -20, 54, -10, 3, BR); c.oval(-3, -13, 14).fill('#a5683c'); c.oval(-3, -13, 7.5).fill('#ecc88d', crease=1); c.oval(-3, -13, 2.6).fill(BR)
def sign(c): c.bar(0, 0, 0, -58, 5, BR); c.poly((-26, -56), (20, -56), (32, -46), (20, -36), (-26, -36)).fill('#f0cf96'); c.star(-2, -46, 8).fill('#f28a2e', crease=1)
def tent(c, m='#e2483d'): c.poly((-62, 0), (0, -92), (62, 0)).fill('#fff1cf'); [c.poly((-62+q*31, 0), (0, -92), (-62+(q+.5)*31, 0)).fill(m, line=False, crease=.92) for q in range(4)]; c.poly((-62, 0), (0, -92), (62, 0)).stroke(); c.poly((-15, 0), (0, -48), (15, 0)).fill('#4b3648', crease=1); c.bar(0, -90, 0, -108, 3, BR); c.poly((1, -108), (26, -101), (1, -94)).fill('#443542')
def fence(c): [c.poly((x-5, 0), (x-5, -28), (x, -35), (x+5, -28), (x+5, 0)).fill('#f3ddb0') for x in range(-60, 61, 20)]; [c.poly((-66, y), (66, y), (66, y-5), (-66, y-5)).fill('#e6c88f') for y in (-9, -21)]
def garden(c): [bush_at(c, x, y, m, q) for x, y, m, q in ((-46, -22, G2, '#ff8fab'), (0, -34, G1, '#ffffff'), (46, -22, G2, '#ffd24a'), (-24, 0, G1, '#ef5350'), (26, 2, G1, '#c08bf0'))]
def bush_at(c, x, y, m, dots): c.c.save(); c.c.translate(x, y); bush(c, m, dots); c.c.restore()
def well(c): c.bar(-22, -20, -22, -64, 5, BR); c.bar(22, -20, 22, -64, 5, BR); c.bar(0, -62, 0, -40, 1.6, '#fff1cf'); c.poly((-7, -42), (7, -42), (5, -29), (-5, -29)).fill('#d99a56'); c.poly((-40, -60), (0, -90), (40, -60)).fill('#e2483d'); c.poly((-30, 0), (-33, -26), (33, -26), (30, 0)).fill('#b9c0cc'); [c.round(x, y, 15, 8, 2).fill('#d3d9e2', crease=.95) for x, y in ((-26, -21), (-5, -21), (13, -11), (-16, -11))]; c.oval(0, -26, 33, 8).stroke('#3b2b33', 2)
def fountain(c):
    c.blob([(-78, -14), (-60, -30), (0, -36), (60, -30), (78, -14), (60, 2), (0, 8), (-60, 2)], .8).fill('#d3d9e2'); c.oval(0, -19, 60, 14).fill('#5fc9ee', crease=1.12); c.poly((-9, -18), (-6, -56), (6, -56), (9, -18)).fill('#e6eaf0'); c.oval(0, -56, 30, 8).fill('#e6eaf0'); c.oval(0, -58, 24, 5).fill('#5fc9ee', crease=1.12); c.poly((-5, -58), (0, -84), (5, -58)).fill('#e6eaf0'); c.star(0, -88, 11).fill('#ffc83a')
def goldenoak(c): c.oval(0, -4, 48, 12).fill('#d3d9e2'); oak(c, '#ffb52e', 1.35, None, 5); c.poly((-20, -2), (20, -2), (20, -18), (-20, -18)).fill('#ffd65c')
def monument(c): c.poly((-46, 0), (-46, -14), (46, -14), (46, 0)).fill('#b9c0cc'); c.poly((-30, -14), (-26, -58), (26, -58), (30, -14)).fill('#d3d9e2'); c.poly((-34, -56), (34, -56), (34, -66), (-34, -66)).fill('#ffc83a'); c.star(0, -36, 13).fill('#ffc83a'); Y = -66; c.blob([(-15, Y), (-16, Y-26), (-9, Y-40), (9, Y-40), (16, Y-26), (15, Y)], .5).fill('#ffc83a'); c.oval(0, Y-52, 14).fill('#ffd65c'); c.poly((-14, Y-60), (-17, Y-78), (-7, Y-70), (0, Y-82), (7, Y-70), (17, Y-78), (14, Y-60)).fill('#ffc83a'); c.bar(14, Y-28, 32, Y-66, 5, '#ffd65c')
def cloudp(c, seed, col='#ffffff'): r = random.Random(seed); cloud(c, 0, -34, 78, 25, 9, col, seed, .16, line=False, crease=.93); cloud(c, 14, -42, 40, 14, 6, '#ffffff', seed+2, line=False, crease=.97)
def wheel(c): [(c.c.save(), c.c.rotate(PI*k/4), c.poly((-7, -60), (7, -60), (6, -44), (-6, -44)).fill('#d99a56'), c.c.restore()) for k in range(8)]; c.oval(0, 0, 46).fill('#c07f49'); c.oval(0, 0, 33).fill('#8c5a38', crease=1); [c.bar(-44*math.cos(PI*k/4), -44*math.sin(PI*k/4), 44*math.cos(PI*k/4), 44*math.sin(PI*k/4), 5, '#d99a56') for k in range(4)]; c.oval(0, 0, 9).fill('#8a93a3')
def sail(c):
    for k in range(4): c.c.save(); c.c.rotate(PI*k/2); c.poly((3, -26), (34, -30), (34, -128), (3, -130)).fill('#fff6df'); [c.line(4, y, 33, y, '#e2b97a', 2.6) for y in (-52, -76, -100)]; c.poly((18, -29), (34, -30), (34, -128), (18, -129)).fill('#f58b7a', line=False, crease=1); c.poly((3, -26), (34, -30), (34, -128), (3, -130)).stroke(); c.bar(0, 0, 0, -132, 5, BR); c.c.restore()
    c.oval(0, 0, 11).fill('#ffc83a')
def bird(c, up): c.blob([(-16, -4), (0, -9), (13, -5), (20, -1), (12, 3), (-6, 4)], .6).fill('#ffffff'); c.poly((19, -3), (27, 0), (18, 2)).fill('#f28a2e'); c.oval(13, -3, 1.6).flat(INK); (c.poly((-6, -4), (-18, -26), (6, -5)) if up else c.poly((-6, -2), (-14, 18), (6, 0))).fill('#d3e4f5')
def arrow(c): c.bar(-26, 0, 20, 0, 3, BR); c.poly((18, -6), (32, 0), (18, 6)).fill('#cfd8e4'); c.poly((-30, -6), (-18, 0), (-30, 6), (-25, 0)).fill('#e2483d')
def boom(c): c.star(0, 0, 60, .56, 9).fill('#f28a2e'); c.star(0, 0, 40, .55, 9, .2).fill('#ffd24a', line=False); c.star(0, 0, 20, .55, 8).flat('#ffffff')
def puff(c): cloud(c, 0, 0, 22, 19, 7, '#fff6e6', 3, line=False, crease=.92)
def caravan(c):
    c.poly((-52, -20), (44, -20), (50, -42), (-56, -42)).fill('#d99a56'); c.blob([(-54, -40), (-50, -78), (-20, -92), (20, -92), (46, -78), (48, -40)], .5).fill('#fff1cf'); [c.line(x, -44, x*.86, -86, '#e2b97a', 2.4) for x in (-28, 0, 28)]; c.poly((-56, -36), (50, -36), (50, -46), (-56, -46)).fill('#e2483d'); [(c.oval(x, -16, 18).fill('#a5683c'), c.oval(x, -16, 10).fill('#ecc88d', crease=1), c.oval(x, -16, 3).fill(BR)) for x in (-32, 26)]
def pennant(c, m): c.poly((0, -13), (46, -11), (34, 0), (46, 11), (0, 13)).fill(m); c.star(14, 0, 6.5).flat('#ffffff', .95)
# name: (painter, half width, height above the ground, below)
A = dict(oak1=(lambda c: oak(c), 70, 140, 8), oak2=(lambda c: oak(c, G2, 1.12, None, 7), 80, 156, 8), oak3=(lambda c: oak(c, G3, .9, None, 4), 66, 130, 8), apple=(lambda c: oak(c, G1, 1, '#ef5350', 9), 70, 140, 8), blossom=(lambda c: oak(c, '#ff9fbc', 1, '#ffe3ea', 6), 70, 140, 8),
 pine1=(lambda c: pine(c), 50, 116, 8), pine2=(lambda c: pine(c, '#3fa06b', .85), 46, 104, 8), pine3=(lambda c: pine(c, '#2a7d5c', 1.22), 60, 138, 8), bush1=(lambda c: bush(c, G2, '#ff8fab'), 48, 50, 6), bush2=(lambda c: bush(c, G1, '#ef5350'), 48, 50, 6), flowers1=(lambda c: flowers(c, '#ff8fab'), 36, 40, 6), flowers2=(lambda c: flowers(c, '#ffffff'), 36, 40, 6), flowers3=(lambda c: flowers(c, '#7fb0ff'), 36, 40, 6),
 grass=(grass, 26, 32, 5), rocks=(rocks, 40, 34, 6), stump=(stump, 24, 32, 6), crop0=(lambda c: crop(c, 0), 60, 30, 6), crop1=(lambda c: crop(c, 1), 62, 46, 6), crop2=(lambda c: crop(c, 2), 62, 58, 6), barrels=(barrels, 40, 42, 8), clutter=(clutter, 56, 64, 8), hay=(hay, 42, 54, 6), lamp=(lamp, 20, 92, 8), cart=(cart, 64, 66, 8), sign=(sign, 40, 66, 6), tent=(tent, 72, 118, 8), fence=(fence, 74, 42, 6),
 garden=(garden, 84, 90, 18), well=(well, 48, 98, 8), fountain=(fountain, 88, 108, 18), goldenoak=(goldenoak, 90, 190, 18), monument=(monument, 56, 164, 10), caravan=(caravan, 70, 102, 10))
FREE = dict(cloud0=(lambda c: cloudp(c, 3), 150, 100, 30), cloud1=(lambda c: cloudp(c, 5), 150, 100, 30), cloud2=(lambda c: cloudp(c, 8), 150, 100, 30), wheel=(wheel, 68, 68, 68), sail=(sail, 142, 142, 142), bird0=(lambda c: bird(c, True), 34, 34, 26), bird1=(lambda c: bird(c, False), 34, 34, 26), arrow=(arrow, 38, 12, 12), boom=(boom, 66, 66, 66), puff=(puff, 40, 40, 40), flagr=(lambda c: pennant(c, '#e2483d'), 52, 18, 18), flagb=(lambda c: pennant(c, '#3f7fd6'), 52, 18, 18), flagp=(lambda c: pennant(c, '#8a55c4'), 52, 18, 18))
def stand(im, px, py, edge=4, long=.42):
    """White cut edge, plus the shadow a standing card throws along the ground."""
    n = 70; h, w = im.shape[:2]; im = cv2.copyMakeBorder(im, 8, 14, 8, n, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0)); px += 8; py += 8; b = over(backing(im, edge), im); a = b[..., 3].astype(np.float32)
    M = np.float32([[1, -long, long*py], [0, long*.62, py*(1-long*.62)]]); s = cv2.GaussianBlur(cv2.warpAffine(a, M, (a.shape[1], a.shape[0])), (0, 0), 1.6)*.30; o = np.zeros_like(im); o[..., 0], o[..., 1], o[..., 2] = 70, 40, 40; o[..., 3] = s.astype(np.uint8); return over(o, b), px, py
def make(name):
    """Image, pivot and scale for one cut-out."""
    if name in A: f, w, u, d = A[name]; c = Cut(2*w, u+d, w, u, K); f(c); im, px, py = stand(c.image(), w*K, u*K); return im, px, py
    f, w, u, d = FREE[name]; c = Cut(2*w, u+d, w, u, K); f(c); im = pad(c.image(), 12); im = shadow(over(backing(im, 4), im), 3, 5, 3, .22) if not name.startswith('puff') else im; return im, w*K+12, u*K+12
if __name__ == '__main__':
    R = []; row = []; W = 0
    for n in list(A)+list(FREE):
        im = make(n)[0]
        if W+im.shape[1] > 2400: R.append(row); row = []; W = 0
        row.append(im); W += im.shape[1]
    R.append(row); o = np.vstack([np.pad(np.hstack([np.pad(i, ((max(j.shape[0] for j in r)-i.shape[0], 0), (0, 0), (0, 0))) for i in r]), ((0, 6), (0, 2400-sum(i.shape[1] for i in r)), (0, 0))) for r in R]).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite('/tmp/sc.jpg', cv2.resize((o[..., :3]*a+np.array([96, 205, 150])*(1-a)).astype(np.uint8), None, fx=.8, fy=.8, interpolation=cv2.INTER_AREA))
