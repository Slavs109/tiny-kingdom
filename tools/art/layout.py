"""Single source of truth for where everything stands. x runs right, y runs away from the viewer."""
import numpy as np, math
X0, X1, Y0, Y1 = -20, 20, -31.1, 31.1
SITES = dict(castle=(.5, 9), house=(-4.9, -4.3), farm=(9.6, -9.6), lumber=(-15, .3), quarry=(13, 4.2), mine=(9.4, 14.6),
    townhall=(.7, .1), barracks=(-5.6, 4.4), blacksmith=(6.6, 2.6), market=(6.2, -3.6), windmill=(14.6, -6.6), wheel=(-12.45, .9), bridge=(-10.7, -2.6),
    watchtower=(-5.9, 12.2), watchtower2=(15.6, 10.2), gatehouse=(.5, -17), monument=(.6, -5.6), fountain=(3.3, -8.2), well=(-2.2, -8.8), garden=(-1.9, -12.3), goldenoak=(3.6, -13),
    bakery=(-5.4, -10.2), tavern=(10.7, -1.5), stable=(16.9, -1.2), school=(12.2, 8.9), fishery=(-14.8, -7.6), chapel=(-15.8, 7.4), apothecary=(-16.2, 12.6), library=(-15.6, -13.6))
PASTURE = [(8.6, -20.7, 2.9, 1.7), (17.2, -11, 1.9, 1.7)]      # open grass kept clear for animals
RIVER = [(-12.5, 33), (-11.6, 24), (-11, 17.6), (-11, 14.5), (-11.6, 10), (-9.7, 5), (-10.4, 0), (-10.9, -3), (-12, -7), (-9.4, -12), (-6, -16.6), (-5, -21), (-7.4, -26), (-6.5, -34)]
NODE = dict(out=(.5, -31), camp=(.6, -24), gate=(.5, -17), south=(.5, -11), pl_s=(.5, -7.6), pl_w=(-2, -4.6), pl_e=(3, -4.4), th_w=(-2.5, -.8), th_e=(3.6, -.6), cr=(-1.6, 3.6), cg=(.5, 6), hf=(-4.6, -7.1), bf=(-5.4, 2.0),
    sf=(6.2, .4), mf=(5.6, -6.2), ff=(8.6, -12.4), fe=(12.2, -10.6), wf=(14.4, -8.4), br_e=(-8.4, -2.6), br_w=(-13, -2.6), lf=(-14.8, -2.4), fo=(-17, 3.4), qf=(12.2, 1.8), mi=(9.4, 11.8), ce=(5.6, 7), wt=(-5.4, 10.2),
    bk=(-5.2, -11.9), tv=(10.4, -3.2), st=(16.4, -3.0), sc=(12, 7.1), fh=(-14.4, -9.3), ch=(-15.6, 5.6), ap=(-16, 10.9), li=(-15.4, -15.4))
EDGE = 'out-camp camp-gate gate-south south-pl_s pl_s-pl_w pl_s-pl_e pl_w-pl_e pl_w-th_w pl_e-th_e th_w-cr th_e-cr cr-cg th_w-bf bf-cr pl_w-hf hf-pl_s th_w-br_e br_e-br_w br_w-lf lf-fo th_e-sf sf-qf sf-ce ce-mi cg-ce pl_e-mf mf-ff ff-fe fe-wf mf-pl_s bf-wt hf-bk bk-south mf-tv tv-st st-wf ce-sc sc-mi lf-fh fh-li fo-ch ch-ap'.split()
FIELDS = [(4.7, -12.9, 2.6, 2.0), (8.2, -14.6, 2.6, 1.8), (12.4, -13.7, 3.4, 2.4)]       # centre and size
WALL_Y = -17
BEAST = 'sheep 7.4 -20.4 1.4|sheep 9.2 -21.2 1.4|sheep 10.2 -20.2 1.2|sheep 16.9 -11.4 1.2|sheep 17.6 -10.4 1|cow 6.4 -10.2 .7|cow 17 -10.4 1.2|pig 12.1 -8.9 .7|pig 11.6 -8.6 .7|hen 8 -11 .8|hen 8.8 -11.3 .8|hen 10.4 -11.2 .8|hen -6.6 -6 .6|duck -10.9 -5.6 .7|duck -10.6 -5 .7|duck -10.3 .9 .5|deer -18 14.4 1|deer -17.6 -18 1.2|deer 14.6 -19 1.2'
YARD = 'scarecrow 4.7 -12.5|scarecrow 12.6 -13.2|pumpkins 7.2 -8.4|pumpkins 10.6 -15.6|hives -1.4 -14.6|hives 17.8 -8.2|laundry -7 -6|laundry -3 -9.9|picnic 2.4 -10|picnic 4.6 4.2|target -8.2 5.6|target -7.4 6.4|woodpile -17.4 -1.6|woodpile -13 2.6|bench -2.6 -5.6|bench 3.8 -6|bench 2 3.2|shrine -7.7 9.3|shrine -13.8 9.9|stones -18.1 16|stones 17.6 6.2|mailbox -3.2 -2.4|mailbox 8.3 -3.4|mushrooms -18.4 5.8|mushrooms -14.3 13.6|mushrooms -17.9 9.8|mushrooms 16.2 13.2|reeds -9.6 -3.9|reeds -12.6 -5.2|reeds -8.6 -11.4|reeds -9.4 2.8|reeds -8.1 6.2|reeds -13 9|reeds -6.8 -15.2|lilies -10.5 -1.2|lilies -10 3.4|lilies -11.2 -8.6|lilies -8.2 -13.6|campfire .6 -23.8|flowers4 -4 -13.4|flowers4 3.2 6.6|flowers4 -1.6 6.8|flowers4 13.8 6.6|flowers4 9.4 1.2|flowers4 -14 -4.2|snowman 13.4 14.8|crystals 7.2 14.9|maypole 4.9 -9.2'
LAND_FOG = [(-16, -24), (18, -1), (16, -25), (17.5, 19), (-17.5, -12), (-17, 21), (-18, 9), (0, 26), (8, -27), (-8, -28)]      # in the order they clear

def spline(pts, n=16):
    p = np.array(pts, float); out = []
    for i in range(len(p)-1):
        a, b, c, d = p[max(i-1, 0)], p[i], p[i+1], p[min(i+2, len(p)-1)]
        for t in np.linspace(0, 1, n, endpoint=False): out.append(.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t**3))
    return np.array(out+[p[-1]])
def path(a, b, n=9):
    """A slightly wandering track between two nodes."""
    p, q = np.array(NODE[a]), np.array(NODE[b]); d = q-p; L = np.hypot(*d); nrm = np.array([-d[1], d[0]])/L; k = ((ord(a[0])*7+ord(b[-1])*13) % 11/10-.5)*min(.16*L, .7)
    if 'br_' in a and 'br_' in b: k = 0
    return np.array([p+d*t+nrm*k*math.sin(math.pi*t) for t in np.linspace(0, 1, n)])
def dist(poly, X, Y):
    D = np.full(X.shape, 1e9, np.float32)
    for a, b in zip(poly[:-1], poly[1:]):
        d = b-a; L = (d**2).sum()+1e-9; t = np.clip(((X-a[0])*d[0]+(Y-a[1])*d[1])/L, 0, 1); D = np.minimum(D, np.hypot(X-a[0]-t*d[0], Y-a[1]-t*d[1]))
    return D
def noise(shape, cells, seed, oct=4):
    import cv2
    r = np.random.default_rng(seed); o = np.zeros(shape, np.float32); a = 1; s = 0
    for k in range(oct):
        g = r.random((max(2, int(cells*shape[0]/shape[1]*2**k))+3, int(cells*2**k)+3)).astype(np.float32)
        o += a*cv2.resize(g, shape[::-1], interpolation=cv2.INTER_CUBIC); s += a; a *= .5
    return o/s
def sm(x, a, b): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def river_d(X, Y): return dist(spline(RIVER, 8), X, Y)
PPU, SQ = 80, .6428      # map pixels per unit, and how much the ground is foreshortened
def px(x, y, z=0): return (x-X0)*PPU, (0-X0)*PPU-(y*SQ+z*.766)*PPU
