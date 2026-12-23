"""Mythical creatures as jointed paper, their eggs, and the cut-outs that magic is made of.

A creature stands on y=0 facing right. Pieces: body, head (with neck), wing, leg, tail. JOINT places them.
"""
from puppets import *
import scenery as sc
from scenery import cloud
Z = 2.4
# hind hip x, fore hip x, hip y, head x y, wing x y, tail x y
JOINT = dict(dragon=(-16, 14, -24, 24, -56, -4, -66, -28, -38), griffin=(-24, 18, -28, 26, -58, -2, -60, -34, -48), unicorn=(-24, 20, -36, 28, -60, 0, -60, -36, -58), yeti=(-14, 14, -26, 4, -84, 0, -78, 0, 0), leviathan=(0, 0, 0, 34, -36, 6, -44, -50, -14), phoenix=(-5, 7, -26, 16, -58, 0, -56, -18, -42))
def P(w, h, ox, oy): return Cut(w, h, ox, oy, Z, 2.2)
def eye(c, x, y, r=3): c.oval(x, y, r, r*1.4).flat('#ffffff'); c.oval(x+.8, y+.3, r*.55, r*.9).flat(INK)
def dragon():
    R, D, Y = '#e2553d', '#a8332f', '#ffd98a'; b = P(90, 80, 45, 72); b.blob([(-34, -40), (-26, -62), (0, -70), (24, -64), (32, -44), (22, -22), (-8, -16), (-28, -22)], .8).fill(R); b.blob([(4, -54), (22, -58), (28, -42), (18, -24), (2, -20)], .8).fill(Y); [b.line(6, y, 24, y-2, '#e0a75a', 1.8) for y in (-48, -40, -32)]; [b.poly((x-5, y), (x, y-9), (x+5, y+1)).fill(D) for x, y in ((-26, -58), (-14, -66), (0, -70))]
    h = P(100, 90, 26, 68); h.blob([(-14, 6), (-12, -22), (0, -40), (14, -38), (12, -14), (10, 8)], .7).fill(R); h.blob([(-8, -36), (0, -56), (20, -60), (46, -46), (52, -34), (40, -26), (14, -26), (-2, -28)], .7).fill(R); h.blob([(14, -29), (40, -28), (48, -32), (44, -24), (22, -20)], .6).fill(Y); [h.blob([(x, -54), (x-14, -66), (x-18, -60), (x-6, -48)], .5).fill('#fff1cf') for x in (4, 14)]; eye(h, 20, -46, 4); h.line(13, -54, 26, -52, INK, 2.6); [h.oval(x, -42, 1.6).flat(INK) for x in (43, 48)]; [h.poly((x, -29), (x+5, -29), (x+2.5, -23)).fill('#ffffff', crease=1) for x in (30, 38)]; h.poly((-8, -30), (-18, -36), (-10, -20)).fill(D)
    w = P(110, 110, 88, 92); w.poly((0, 0), (-10, -46), (-44, -84), (-48, -52), (-72, -50), (-58, -28), (-68, -8), (-36, -8)).fill('#f28a2e'); [w.line(0, 0, x, y, D, 3.4) for x, y in ((-44, -84), (-72, -50), (-68, -8))]
    l = P(40, 46, 18, 8); l.blob([(-10, -4), (8, -6), (10, 12), (6, 22), (-6, 22), (-10, 10)], .7).fill(R); l.blob([(-9, 18), (12, 18), (15, 27), (-9, 27)], .4).fill(R); [l.poly((x, 27), (x+5, 27), (x+4, 22)).fill('#fff1cf', crease=1) for x in (0, 7)]
    t = P(90, 70, 82, 44); t.blob([(6, -10), (-24, -4), (-52, -14), (-66, -34), (-58, -36), (-40, -18), (-20, -14), (4, 8)], .5).fill(R) ; t.poly((-70, -26), (-76, -42), (-56, -40)).fill('#f28a2e'); return dict(body=b, head=h, wing=w, leg=l, tail=t)
def griffin():
    G, D = '#e3a84c', '#a86a34'; b = P(110, 80, 55, 72); b.blob([(-40, -44), (-28, -60), (0, -62), (28, -66), (38, -48), (28, -28), (-4, -26), (-34, -26)], .7).fill(G); b.blob([(14, -64), (32, -66), (40, -46), (30, -28), (16, -34)], .8).fill('#fff6e6'); [b.poly((x, y), (x+8, y+2), (x+2, y+9)).fill('#fff6e6', crease=.9) for x, y in ((12, -56), (10, -44), (13, -33))]
    h = P(90, 80, 26, 62); h.blob([(-14, 8), (-12, -20), (0, -32), (12, -26), (14, 6)], .7).fill('#fff6e6'); h.blob([(-14, -30), (-6, -52), (16, -54), (30, -42), (26, -24), (4, -18)], .8).fill('#fff6e6'); h.blob([(24, -44), (42, -42), (52, -30), (46, -20), (40, -28), (26, -28)], .6).fill('#f5a52e'); eye(h, 17, -39, 4); h.line(8, -48, 24, -44, INK, 3); [h.poly((x, -48), (x-12, -60), (x-2, -40)).fill('#fff6e6') for x in (-4, 4)]
    w = P(120, 110, 100, 90); [w.blob([(0, 4), (-20-i*4, -58+i*13), (-58-i*6, -78+i*19), (-66-i*3, -64+i*19), (-28, -18+i*7)], .5).fill(['#7a4a2e', '#9a623c', '#b9794a', D][i]) for i in range(4)]; w.blob([(6, 4), (-10, -30), (-26, -36), (-26, -8)], .7).fill('#e3a84c')
    l = P(36, 48, 16, 8); l.round(-7, -5, 14, 30, 6).fill(G); l.blob([(-9, 20), (11, 20), (13, 30), (-9, 30)], .4).fill(D); [l.line(x, 24, x, 30, INK, 1.8) for x in (2, 7)]
    t = P(70, 60, 62, 40); t.c.new_path(); t.c.move_to(2, 2); t.c.curve_to(-20, 14, -34, 0, -44, -18); t.stroke(INK, 10); t.c.new_path(); t.c.move_to(2, 2); t.c.curve_to(-20, 14, -34, 0, -44, -18); t.stroke(G, 5.5); t.blob([(-38, -14), (-54, -14), (-54, -32), (-42, -34)], .7).fill(D); return dict(body=b, head=h, wing=w, leg=l, tail=t)
def unicorn():
    W, M = '#fbf7ff', '#c08bf0'; b = P(110, 80, 55, 76); b.blob([(-40, -50), (-28, -66), (4, -64), (30, -70), (38, -52), (28, -36), (-4, -34), (-34, -34)], .7).fill(W, crease=.92); b.star(-24, -50, 7).fill('#ffd24a', crease=1); b.star(-12, -44, 4).flat('#ff9fbc')
    h = P(100, 110, 34, 92); h.blob([(-14, 6), (-8, -20), (8, -46), (18, -44), (14, -14), (12, 8)], .6).fill(W, crease=.92); h.blob([(4, -46), (18, -62), (30, -58), (50, -36), (48, -26), (36, -24), (20, -30)], .7).fill(W, crease=.92); h.poly((20, -60), (34, -90), (29, -56)).fill('#ffd24a'); [h.line(23+i*2.4, -64-i*7, 29+i*1.2, -62-i*7, '#d9941f', 1.6) for i in range(3)]; h.poly((12, -58), (10, -72), (20, -62)).fill(W); eye(h, 27, -47, 3.4); h.oval(45, -31, 1.6).flat(INK); h.oval(34, -38, 4, 2.6).flat('#ff9fbc', .6)
    for i, m in enumerate((M, '#ff9fbc', '#7fc4e8')): h.blob([(16-i*5, -62+i*10), (0-i*5, -58+i*13), (-14-i*3, -38+i*13), (-6-i*2, -28+i*13), (4-i*3, -44+i*13)], .7).fill(m)
    w = P(10, 10, 5, 5)
    l = P(34, 58, 16, 8); l.round(-6, -5, 12, 38, 5).fill(W, crease=.9); l.round(-7.5, 28, 15, 10, 3).fill('#ffd24a')
    t = P(70, 80, 60, 30); [t.blob([(2, 0-i*2), (-18-i*6, -8+i*4), (-38+i*2, 14+i*6), (-34+i*5, 38+i*2), (-20+i*3, 14+i*3)], .6).fill(m) for i, m in enumerate((M, '#ff9fbc', '#7fc4e8'))]; return dict(body=b, head=h, wing=w, leg=l, tail=t)
def yeti():
    W, B = '#eef6fd', '#8fb4d6'; b = P(110, 100, 55, 96); b.blob([(-38, -40), (-34, -74), (-10, -88), (14, -88), (36, -74), (40, -38), (24, -18), (-22, -18)], .8).fill(W, crease=.9); b.blob([(-12, -66), (14, -68), (22, -44), (12, -26), (-10, -26)], .8).fill('#d3e4f5', False); [b.poly((x, y), (x+5, y+11), (x+10, y)).fill(W, crease=.9) for x, y in ((-34, -30), (-24, -24), (14, -24), (24, -30))]
    h = P(90, 80, 42, 62); h.blob([(-28, -4), (-32, -30), (-16, -50), (10, -52), (30, -36), (32, -8), (14, 8), (-14, 8)], .8).fill(W, crease=.9); h.blob([(-10, -28), (6, -34), (28, -30), (28, -8), (10, 0), (-8, -4)], .8).fill(B); eye(h, 8, -20, 4); eye(h, 21, -20, 4); h.line(0, -29, 12, -26, INK, 3); h.line(28, -29, 18, -26, INK, 3); h.poly((4, -9), (26, -9), (22, -2), (8, -2)).flat(INK); [h.poly((x, -9), (x+5, -9), (x+2.5, -3)).flat('#ffffff') for x in (7, 18)]; [h.blob([(x, -44), (x+q*12, -56), (x+q*20, -52), (x+q*8, -38)], .5).fill('#cfe0ee') for x, q in ((-16, -1), (18, 1))]
    w = P(60, 90, 28, 14); w.blob([(-12, -6), (12, -6), (16, 26), (14, 50), (-14, 50), (-16, 24)], .7).fill(W, crease=.88); w.blob([(-14, 44), (16, 44), (18, 60), (4, 66), (-12, 60)], .7).fill(B); [w.poly((x, 38), (x+5, 48), (x+9, 38)).fill(W, crease=.9) for x in (-14, -4, 6)]
    l = P(50, 48, 22, 8); l.blob([(-13, -4), (13, -4), (14, 18), (-13, 18)], .5).fill(W, crease=.88); l.blob([(-14, 16), (14, 15), (24, 28), (-14, 29)], .4).fill(B); return dict(body=b, head=h, wing=w, leg=l, tail=P(10, 10, 5, 5))
def leviathan():
    T, D, Y = '#3aa6b9', '#22708a', '#d6f3e4'; b = P(160, 70, 84, 58); [b.c.new_path() or b.c.arc(x, 0, r, PI, 0) or b.c.close_path() or b.fill(T) or [b.poly((x+r*math.cos(a)*.98-4, r*math.sin(a)*.98), (x+r*math.cos(a)*1.25, r*math.sin(a)*1.25), (x+r*math.cos(a)*.98+5, r*math.sin(a)*.98)).fill('#ffd24a') for a in (-2.2, -1.57, -.95)] for x, r in ((-34, 26), (18, 34))]; [b.oval(x, y, 3.4).flat(Y, .8) for x, y in ((-42, -10), (-30, -14), (8, -18), (22, -22), (34, -12))]; b.c.new_path(); b.c.move_to(-78, 0); [b.c.curve_to(-78+20*i+5, -7, -78+20*i+13, -7, -78+20*i+20, 0) for i in range(8)]; b.stroke('#ffffff', 4)
    h = P(110, 130, 30, 104); h.blob([(-18, 36), (-16, -10), (-10, -50), (8, -70), (20, -60), (14, -20), (14, 36)], .5).fill(T); [h.line(0+i*1.2, 24-i*16, 13, 24-i*16, D, 2) for i in range(5)]; h.blob([(-8, -62), (6, -86), (32, -84), (62, -66), (60, -52), (30, -46), (6, -48)], .7).fill(T); h.blob([(18, -52), (56, -56), (58, -48), (32, -42)], .5).fill(Y); eye(h, 26, -70, 4.6); h.line(18, -80, 34, -77, INK, 3); h.oval(56, -64, 1.8).flat(INK); [h.poly((x, -53), (x+5, -53), (x+3, -46)).fill('#ffffff', crease=1) for x in (40, 50)]; [h.poly((-6, y), (-26, y-12), (-10, y-20)).fill('#ffd24a') for y in (-50, -28, -6)]; h.blob([(6, -80), (-12, -100), (-4, -78)], .4).fill('#ffd24a')
    w = P(60, 60, 50, 46); w.poly((0, 0), (-14, -34), (-26, -22), (-40, -26), (-36, -10), (-44, 4), (-18, 6)).fill('#ffd24a'); [w.line(0, 0, x, y, '#d9941f', 2) for x, y in ((-26, -22), (-36, -10))]
    t = P(60, 70, 40, 52); t.blob([(-8, 14), (-14, -16), (-4, -34), (4, -14), (10, 14)], .5).fill(T); t.poly((-6, -28), (-30, -44), (-10, -46), (6, -48), (22, -38), (2, -26)).fill('#ffd24a'); return dict(body=b, head=h, wing=w, leg=P(10, 10, 5, 5), tail=t)
def phoenix():
    O, R, Y = '#f28a2e', '#e2483d', '#ffd24a'; b = P(70, 60, 35, 72); b.blob([(-22, -44), (-10, -62), (14, -62), (24, -44), (12, -26), (-12, -26)], .8).fill(O); b.blob([(2, -56), (16, -56), (20, -42), (8, -30), (-2, -36)], .8).fill(Y, False)
    h = P(70, 80, 26, 60); h.blob([(-10, 6), (-8, -16), (4, -30), (12, -20), (12, 6)], .6).fill(O); h.oval(6, -28, 15, 14).fill(O); h.poly((18, -34), (34, -26), (18, -22)).fill(Y); eye(h, 10, -31, 3.4); [h.blob([(0, -38), (-10+i*7, -56-(i % 2)*5), (4+i*3, -40)], .5).fill(m) for i, m in enumerate((R, Y, R))]
    w = P(110, 110, 92, 80); [w.blob([(4, 2), (-16-i*5, -48+i*12), (-50-i*7, -70+i*20), (-60-i*4, -54+i*20), (-24, -10+i*6)], .5).fill([R, O, Y, R][i]) for i in range(4)]
    l = P(24, 40, 10, 6); l.bar(0, 0, 0, 20, 3, Y); l.poly((-4, 21), (10, 25), (-4, 25)).fill(Y)
    t = P(110, 90, 100, 30); [t.blob([(4, -4+i*3), (-40, -14+i*18), (-82+i*8, 2+i*20), (-70+i*8, 12+i*18), (-30, 2+i*12)], .5).fill([R, O, Y][i]) and t.oval(-72+i*8, 5+i*19, 6).fill('#3f7fd6') for i in range(3)]; return dict(body=b, head=h, wing=w, leg=l, tail=t)
MYTH = dict(griffin=griffin, dragon=dragon, yeti=yeti, unicorn=unicorn, leviathan=leviathan, phoenix=phoenix)
def still(k):
    Q = MYTH[k](); a, b, hy, hx, hyy, wx, wy, tx, ty = JOINT[k]; o = np.zeros((520, 520, 4), np.uint8); L = [('wing', wx+8, wy, .15), ('tail', tx, ty, 0), ('leg', b-7, hy, -.2), ('leg', a+7, hy, .2), ('body', 0, 0, 0), ('leg', a, hy, 0), ('leg', b, hy, 0), ('head', hx, hyy, 0), ('wing', wx, wy, 0)]
    if k == 'leviathan': L = [L[1], L[7], L[4], L[8]]
    def comp(back):
        o = np.zeros((520, 520, 4), np.uint8)
        for n, x, y, r in L:
            c = Q[n]; im = pad(c.image(), 14); im = backing(im, 7) if back else im; q = 2/Z; ca, sa = math.cos(r)*q, math.sin(r)*q; cx, cy = c.ox*Z+14, c.oy*Z+14; X, Y = 260+x*2, 440+y*2; o = over(o, cv2.warpAffine(im, np.float32([[ca, -sa, X-ca*cx+sa*cy], [sa, ca, Y-sa*cx-ca*cy]]), (520, 520), flags=cv2.INTER_AREA))
        return o
    return over(comp(True), comp(False))
# ---- eggs and magic
EGG = dict(griffin=('#e3a84c', '#fff6e6'), dragon=('#e2553d', '#ffd98a'), yeti=('#d3e4f5', '#8fb4d6'), unicorn=('#fbf7ff', '#c08bf0'), leviathan=('#3aa6b9', '#ffd24a'), phoenix=('#f28a2e', '#e2483d'))
def egg(c, k):
    a, b = EGG[k]; p = [(-24, -24), (-16, -54), (0, -66), (16, -54), (24, -24), (0, 0)]; c.blob(p, 1.25).fill(a); c.c.save(); c.blob(p, 1.25).c.clip(); [c.oval(x, y, r).fill(b, False) for x, y, r in ((-14, -20, 8), (12, -14, 6), (6, -42, 8), (-10, -48, 5), (20, -32, 5))]; c.c.restore(); c.blob(p, 1.25).stroke(); c.oval(-9, -46, 3.4, 7, .4).flat('#ffffff', .8)
def f_flame(c): c.blob([(-16, 14), (-20, -8), (-9, -8), (-4, -36), (8, -16), (15, -20), (18, 6), (6, 18), (-8, 19)], .6).fill('#f2602e', crease=1); c.blob([(-7, 13), (-8, -2), (1, -14), (8, 0), (6, 13)], .6).fill('#ffd24a', False, 1)
def f_ice(c): c.poly((0, -34), (12, -8), (6, 26), (-6, 26), (-12, -8)).fill('#9be4f5', crease=1); c.poly((0, -34), (12, -8), (6, 26), (0, 24)).fill('#5cbfe0', False, 1); c.line(-5, -8, -3, 14, '#ffffff', 2.6)
def f_bolt(c): c.poly((6, -60), (-20, 4), (-3, 2), (-12, 58), (22, -12), (4, -9), (20, -60)).fill('#ffe14a', crease=1); c.poly((8, -50), (-6, -4), (6, -6), (0, 24), (10, -14), (-2, -12)).flat('#ffffff', .8)
def f_rock(c): c.blob([(-26, 4), (-20, -20), (4, -28), (26, -12), (24, 14), (4, 28), (-18, 22)], .5).fill('#7a5a5e'); [c.oval(x, y, r).fill('#5c4248', False) for x, y, r in ((-8, -8, 5), (10, 4, 6), (-6, 12, 4))]; [c.line(x, y, x+q, y+w, '#ffb648', 3) for x, y, q, w in ((-16, -2, 8, 6), (4, -18, 6, 8), (4, 18, 10, -4))]
def f_spark(c): c.poly((0, -20), (4, -4), (20, 0), (4, 4), (0, 20), (-4, 4), (-20, 0), (-4, -4)).fill('#ffe27a', crease=1)
def f_heart(c): c.blob([(0, 16), (-17, 0), (-13, -13), (-4, -12), (0, -6), (4, -12), (13, -13), (17, 0)], .7).fill('#ff6f8a')
def f_leaf(c): c.blob([(-16, 8), (-6, -10), (16, -12), (8, 8)], .7).fill('#6cc04a'); c.line(-14, 8, 10, -8, '#3f9a4a', 1.8)
def f_ink(c): cloud(c, 0, 0, 15, 14, 7, '#3d3358', 4, .4); c.oval(-5, -5, 4, 3).flat('#8d80b8'); [c.oval(x, y, r).fill('#3d3358') for x, y, r in ((-24, -10, 4), (22, 12, 5), (18, -18, 3))]
def f_wave(c): c.blob([(-90, 40), (-70, -10), (-20, -50), (40, -52), (64, -28), (44, -14), (30, -26), (16, -4), (40, 40)], .6).fill('#4db4e4'); c.c.new_path(); c.c.move_to(-66, 0); c.c.curve_to(-30, -46, 20, -54, 58, -30); c.stroke('#ffffff', 8); [c.line(x, y, x+34, y-14, '#a5e4f7', 4) for x, y in ((-60, 24), (-30, 8), (-20, 30))]
def f_slash(c): c.c.new_path(); c.c.move_to(-50, 26); c.c.curve_to(-20, -40, 30, -44, 56, -20); c.c.curve_to(24, -24, -10, -10, -50, 26); c.c.close_path(); c.fill('#ffffff', crease=.9)
def f_rune(c): [c.oval(0, 0, r).stroke(m, w) for r, m, w in ((58, '#8a55c4', 7), (58, '#e4c8ff', 3), (42, '#8a55c4', 5), (42, '#e4c8ff', 2))]; c.star(0, 0, 40, .5, 6).stroke('#8a55c4', 5); c.star(0, 0, 40, .5, 6).stroke('#ffffff', 2); [c.star(50*math.cos(a), 50*math.sin(a), 6).fill('#ffd24a', crease=1) for a in (0, PI/3, 2*PI/3, PI, 4*PI/3, 5*PI/3)]
def f_feather(c): c.blob([(-18, 12), (-8, -8), (18, -16), (10, 4), (-8, 14)], .6).fill('#ffffff'); c.line(-20, 14, 14, -12, '#c9a06a', 2)
def f_shield(c): c.oval(0, 0, 56, 62).flat('#8fe0ff', .30); c.oval(0, 0, 56, 62).stroke('#ffffff', 5); c.oval(0, 0, 56, 62).stroke('#5cbfe0', 2.4); c.c.new_path(); c.c.arc(0, 0, 46, 3.5, 4.5); c.stroke('#ffffff', 6)
def f_wind(c): [(c.c.new_path(), c.c.move_to(-w, y), c.c.curve_to(-w*.3, y+12, w*.3, y+12, w, y), c.c.curve_to(w*.4, y-9, -w*.4, y-9, -w, y), c.c.close_path(), c.fill('#e4f1f7')) for w, y in ((14, 44), (24, 22), (34, -2), (44, -28), (54, -54))]
def f_sheet(c): c.poly((-15, -19), (13, -21), (16, 18), (-13, 20)).fill('#fff8e4'); [c.line(-8, y, 9, y-1, '#c2b594', 2) for y in (-10, -2, 6)]
def f_ray(c): c.poly((-3, 0), (3, 0), (16, -110), (-16, -110)).flat('#fff3b0', .8)
FX = dict(flame=(f_flame, 28, 42, 26), ice=(f_ice, 20, 42, 32), bolt=(f_bolt, 30, 68, 66), rock=(f_rock, 34, 36, 36), spark=(f_spark, 26, 26, 26), heart=(f_heart, 24, 22, 22), leaf=(f_leaf, 22, 18, 16), ink=(f_ink, 34, 30, 28), wave=(f_wave, 98, 64, 50), slash=(f_slash, 64, 50, 34), rune=(f_rune, 66, 66, 66), feather=(f_feather, 26, 22, 20), bubble=(f_shield, 64, 70, 70), wind=(f_wind, 64, 70, 62), sheet=(f_sheet, 22, 28, 26), ray=(f_ray, 22, 114, 4))
def fx(n): f, w, u, d = FX[n]; c = Cut(2*w, u+d, w, u, 2.0); f(c); im = pad(c.image(), 12); im = im if n in ('bubble', 'ray') else over(backing(im, 4), im); return im, w*2.0+12, u*2.0+12
def eggs(k): c = Cut(68, 84, 34, 74, 2.0); egg(c, k); return sc.stand(c.image(), 68, 148)
if __name__ == '__main__':
    A = [cv2.resize(still(k), (400, 400), interpolation=cv2.INTER_AREA) for k in MYTH]; B = [fx(n)[0] for n in FX]+[eggs(k)[0] for k in MYTH]; W = 2400; row = np.hstack(A); rows, cur, x = [row], [], 0
    for b in B:
        if x+b.shape[1] > W: rows.append(cur); cur, x = [], 0
        cur.append(b); x += b.shape[1]
    rows.append(cur); out = [rows[0]]+[np.pad(np.hstack([np.pad(i, ((0, max(j.shape[0] for j in r)-i.shape[0]), (0, 0), (0, 0))) for i in r]), ((0, 0), (0, W-sum(i.shape[1] for i in r)), (0, 0))) for r in rows[1:]]
    o = np.vstack(out).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite('/tmp/myth.jpg', (o[..., :3]*a+np.array([150, 190, 120])*(1-a)).astype(np.uint8))
