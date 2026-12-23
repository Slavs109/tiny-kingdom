"""Theatre backdrops for battles and story scenes: three tiling strips for a country, one painted wall for a room."""
from paper import *
import scenery as sc
from scenery import shade_h as sh, G1, G2, G3, G4, BR
from cards import Card
W = 1440
def at(c, f, x, y, k=1):
    c.c.save(); c.c.translate(x, y); c.c.scale(k, k); f(c); c.c.restore()
def strip(H, base, amp, col, deco=None, seed=3, tufts=60, jag=0, tuft=None):
    c = Cut(W, H, 0, H, 1, 3.4); r = random.Random(seed); f = lambda x: -(base+amp*math.sin(2*PI*x/W*2+seed)+amp*.45*math.sin(2*PI*x/W*5+2*seed)+(jag*abs(((x*7/W+seed*.3) % 1)*2-1) if jag else 0)); c.poly((-20, 20), *[(x, f(x)) for x in range(-20, W+21, 12)], (W+20, 20)).fill(col, crease=1)
    if deco: deco(c, f, r)
    for _ in range(tufts): x, y, q = r.uniform(10, W-10), r.uniform(-base+30, -8), r.choice((-5, 0, 5)); c.line(x, y, x+q, y-13, tuft or sh(col, .84), 4)
    im = c.image(); im = np.hstack([im[:, -24:], im, im[:, :24]]); w = over(backing(im, 6), im); return w[:, 24:-24]
def many(fs, step, k=(.7, 1), dy=16): return lambda c, f, r: [at(c, fs[i % len(fs)], x, f(x)+dy, r.uniform(*k)) for i, x in enumerate(range(step//2, W-step//3, step))]
P1, P2, OA = lambda c: sc.pine(c, G4), lambda c: sc.pine(c, '#2a7d5c', 1.2), lambda c: sc.oak(c, G2)
def peaks(col, snow):
    def d(c, f, r):
        for i in range(7):
            x = 100+206*i; h = r.uniform(170, 290); w = h*.95; y = 10; t = (x+r.uniform(-14, 14), -h); c.poly((x-w/2, y), t, (x+w/2, y)).fill(col, crease=1); c.poly(t, (x+w/2, y), (x+w*.10, y), (x+w*.06, -h*.5)).fill(sh(col, .82), False, 1)
            if snow: a, b = (x-w*.17, -h*.66), (x+w*.17, -h*.66); c.poly(t, a, (x-w*.08, -h*.58), (x, -h*.68), (x+w*.08, -h*.58), b).fill('#ffffff', crease=1)
    return d
def village(c, f, r):
    for i, x in enumerate(range(70, W-60, 172)):
        q = Card(200, 200, 100, 170); q.c = c.c; q.ink = 2.4; c.c.save(); c.c.translate(x, f(x)+20); c.c.scale(.9, .9)
        (q.long if i % 2 else q.gable)(-44, 0, 76, 46+(i % 3)*14, 36, 34, ['#fff1cf', '#ffe4c0', '#dfe3ea'][i % 3], ['#e2483d', '#3f7fd6', '#4fae4d', '#f28a2e'][i % 4], 2, False, 8); q.door(-20, 0, 18, 28); q.window(14, -16, 14, 17, None); c.c.restore()
def ships(c, f, r): [at(c, sc.boat, x, f(x)+6, .8) for x in (240, 760, 1210)]
def wavy(c, f, r): [(c.c.new_path(), c.c.move_to(x-24, y), c.c.curve_to(x-14, y-10, x-8, y-10, x, y), c.c.curve_to(x+10, y-10, x+16, y-10, x+24, y), c.stroke('#ffffff', 4)) for x, y in [(r.uniform(30, W-30), r.uniform(-120, -20)) for _ in range(26)]]
def drips(c, f, r): [(c.oval(x, f(x)-r.uniform(20, 90), q).fill('#3d3358')) for x, q in [(r.uniform(20, W-20), r.uniform(4, 13)) for _ in range(24)]]
OUT = {
 'forest1': lambda: strip(460, 250, 30, '#8ccfb4', many([P1, P2], 74, (1.1, 1.6)), 2, 0), 'forest2': lambda: strip(440, 160, 26, '#5bb06a', many([P2, OA, P1], 96, (1.1, 1.5)), 5), 'forest3': lambda: strip(260, 80, 14, '#3f9a55', many([sc.mushrooms, sc.bush, sc.stump, sc.grass], 150, (.9, 1.2), 10), 4),
 'marsh1': lambda: strip(420, 230, 40, '#b7c9d8', many([sc.deadtree], 190, (1, 1.4)), 6, 0), 'marsh2': lambda: strip(380, 150, 30, '#8fae7c', many([sc.deadtree, sc.reeds, sc.stones], 170, (1, 1.4)), 3), 'marsh3': lambda: strip(240, 84, 12, '#6f9a68', many([sc.reeds, sc.lilies, sc.reeds, sc.mushrooms], 140, (1, 1.3), 14), 8),
 'snow1': lambda: strip(420, 40, 8, '#cfe3f2', peaks('#a7b6dc', True), 2, 0), 'snow2': lambda: strip(380, 160, 36, '#eaf4fb', many([sc.snowpine], 110, (1, 1.5)), 4, 40, 0, '#c4d9ea'), 'snow3': lambda: strip(260, 86, 16, '#ffffff', many([sc.snowpine, sc.snowman, sc.rocks, sc.crystals], 210, (.9, 1.1), 10), 7, 50, 0, '#cfe0ee'),
 'coast1': lambda: strip(330, 190, 0, '#4db4e4', lambda c, f, r: (ships(c, f, r), wavy(c, f, r)), 1, 0), 'coast2': lambda: strip(300, 96, 12, '#7fd0ee', wavy, 3, 0), 'coast3': lambda: strip(280, 70, 14, '#f4d694', many([sc.palm, sc.rocks, sc.crate_ if hasattr(sc, 'crate_') else sc.clutter], 240, (.9, 1.2), 12), 5, 60, 0, '#dcb56d'),
 'ink1': lambda: strip(440, 40, 8, '#5d5287', peaks('#6f63a0', False), 5, 0), 'ink2': lambda: strip(400, 170, 40, '#4a4070', many([sc.deadtree], 150, (1.1, 1.6)), 3, 0), 'ink3': lambda: strip(260, 84, 16, '#37305a', lambda c, f, r: (many([sc.inkpool, sc.deadtree, sc.inkpool], 230, (.9, 1.1), 14)(c, f, r), drips(c, f, r)), 6, 40, 0, '#54497e'),
 'town1': lambda: strip(420, 250, 60, '#a9d8ef', None, 2, 0), 'town2': lambda: strip(400, 130, 16, '#97d866', village, 4, 40), 'town3': lambda: strip(220, 70, 8, '#d9b67c', many([sc.barrels, sc.lamp, sc.flowers4 if hasattr(sc, 'flowers4') else sc.well_flowers, sc.clutter, sc.bench], 180, (.9, 1.1), 8), 8, 40, 0, '#c29d62'),
}
H = 1000
def wall(col, col2, stripes=True):
    c = Card(W, H, 0, H); c.quad(-10, 10, W+10, -H-10).fill(col, crease=1)
    if stripes: [c.quad(x, 10, x+60, -H-10).fill(sh(col, 1.05), False, 1) for x in range(0, W, 120)]
    c.quad(-10, 10, W+10, -96).fill(col2, crease=1); [c.quad(x+8, -14, x+112, -80).stroke(sh(col2, .8), 4) for x in range(0, W, 120)]; c.quad(-10, -92, W+10, -106).fill(sh(col2, 1.2), crease=1); return c
def big_window(c, x, y, w, h, sky='#8fd6f0'):
    p = [(x-w/2, y), (x-w/2, y-h*.72), (x, y-h*1.04), (x+w/2, y-h*.72), (x+w/2, y)]; c.blob(p, .35).stroke(INK, 22); c.blob(p, .35).stroke('#ffe7ad', 15); c.blob(p, .35).fill(sky, crease=1); c.oval(x-w*.1, y-h*.6, w*.24, w*.1).flat('#ffffff'); [c.line(x+q, y-2, x+q, y-h*(.95 if q == 0 else .86), '#ffe7ad', 7) for q in (-w/4, 0, w/4)]; c.line(x-w/2, y-h*.42, x+w/2, y-h*.42, '#ffe7ad', 7)
def hall():
    c = wall('#c9a7d8', '#8a5c9c'); [big_window(c, x, -250, 130, 330) for x in (180, 540, 900, 1260)]
    for x in (0, 360, 720, 1080, 1440): c.quad(x-30, 0, x+30, -H).fill('#f2e4c4', crease=1); c.quad(x+8, 0, x+30, -H).fill('#dcc79c', False, 1); c.quad(x-30, 0, x+30, -H).stroke(INK, 3.4); c.quad(x-42, 0, x+42, -34).fill('#ffc83a'); at(c, sc.tapestry, x, -300, 1.5)
    return c
def library():
    c = wall('#8fb7a6', '#6d4a3a')
    for i, x in enumerate(range(110, W, 244)): at(c, sc.bookcase, x, -40, 1.9) if i % 3 != 2 else (big_window(c, x, -240, 140, 300, '#4a5fa8'), at(c, sc.desk, x, -40, 1.3))
    for x in range(60, W, 244): c.line(x, -H, x, -560, INK, 3); c.star(x, -548, 20).fill('#ffc83a')
    c.quad(-10, -400, W+10, -416).fill(BR) if 0 else None; return c
def inn():
    c = wall('#e8c48c', '#8a5a38', False); [c.quad(x-14, 0, x+14, -H).fill(BR) for x in (0, 288, 576, 864, 1152, 1440)]; c.quad(-10, -470, W+10, -500).fill(BR); [c.bar(x, -110, x+260, -466, 12, BR) for x in (14, 878)]
    big_window(c, 432, -200, 150, 200, '#3f5796'); big_window(c, 1296, -200, 150, 200, '#3f5796')
    c.quad(640, 0, 800, -200).fill('#a3abba'); c.quad(664, 0, 776, -140).fill('#4b3648', crease=1); at(c, sc.campfire, 720, -10, 2.2); c.quad(620, -196, 820, -220).fill('#c98d4d'); [at(c, lambda c: sc.candle_at(c, 0, 0), x, -220, 1.6) for x in (650, 790)]; c.quad(676, -220, 764, -470).fill('#b9c0cc')
    c.quad(990, -250, 1140, -264).fill(BR); [(c.round(x, -290, 22, 27, 3).fill('#e0ad69')) for x in (1000, 1040, 1080)]; at(c, sc.barrels, 1066, -30, 2.2); at(c, sc.table, 180, -20, 1.9)
    for x in (150, 1010): c.line(x, -500, x, -430, INK, 4); at(c, sc.lamp, x, -330, 1.6)
    return c
ROOM = {'hall': hall, 'library_in': library, 'inn': inn}
def room(n): return cv2.resize(ROOM[n]().image(), (W, H), interpolation=cv2.INTER_AREA)
if __name__ == '__main__':
    R = []
    for b in ('forest', 'marsh', 'snow', 'coast', 'ink', 'town'):
        o = np.zeros((620, W, 4), np.uint8); o[..., 3] = 255; o[..., :3] = (244, 220, 160) if b != 'ink' else (150, 90, 110)
        for i, up in ((1, 60), (2, 30), (3, 0)): s = OUT[b+str(i)](); t = np.zeros_like(o); y = 620-up-s.shape[0]; t[max(0, y):620-up] = s[max(0, -y):]; o = over(o, t)
        R.append(cv2.resize(o, (720, 310), interpolation=cv2.INTER_AREA))
    q = [cv2.resize(cv2.cvtColor(cv2.cvtColor(room(n), cv2.COLOR_BGRA2BGR), cv2.COLOR_BGR2BGRA), (720, 500), interpolation=cv2.INTER_AREA) for n in ROOM]
    cv2.imwrite('/tmp/bio.jpg', np.vstack([np.hstack(R[:2]), np.hstack(R[2:4]), np.hstack(R[4:]), np.hstack(q[:2]), np.hstack([q[2], q[2]])]))
