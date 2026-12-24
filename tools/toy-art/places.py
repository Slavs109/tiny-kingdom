"""Buildings, plants, icons, hand tools and dungeon furniture as painted wood and clay."""
from people import *
WALL='f6e8cc'; BEAM='8a5a38'; ROOF='d9574a'; STONE='cfc8c2'; DARK='4a3a44'; LEAF=['6fb544','7fc34e','5ea63e']; WOOD='b67a43'
def T(turn=-24): return inside(group(turn=turn))
def matte(c): return mat(c)
def roof(c,w,d,h,at,over=.16):
    """Gable whose ridge runs along x, with rows of rounded shingles."""
    a=math.atan2(h,d/2); L=math.hypot(h,d/2)+over
    for s in (-1,1):
        with inside(group((at[0],at[1],at[2]+h),0,1,(s*-math.degrees(a) if s<0 else -math.degrees(a),0) if 0 else (0,0))):
            n=4
            for k in range(n):
                t=(k+.5)/n*L; y=s*t*math.cos(a); z=-t*math.sin(a); box(c,(0,y,z+.035),(w+2*over,L/n*1.22,.09),(s*-math.degrees(a)+s*-3,0,0),.04)
    cyl(c,(at[0]-w/2-over,at[1],at[2]+h+.04),.075,w+2*over,(0,90,0))
def gable(c,w,d,h,at): prism(c,[(-d/2,0),(d/2,0),(0,h)],w,at,(0,0,90),.02)
def door(x,y,z=0,w=.34,h=.56,c='9a5f36',rot=0):
    with inside(group((x,y,z),rot)):
        prism(BEAM,arch(w+.12,h+.07),.07,(0,0,0)); prism(c,arch(w,h),.11,(0,0,.0)); ball(gold(),(w*.28,-.07,h*.45),.035)
def arch(w,h,n=8): return [(-w/2,0),(w/2,0)]+[(w/2*math.cos(i/n*math.pi),h-w/2+w/2*math.sin(i/n*math.pi)) for i in range(n+1)]
def window(x,y,z,s=.24,rot=0,shut='3d8a8a',lit='8fd0e6'):
    with inside(group((x,y,z),rot)):
        box(BEAM,(0,0,0),(s+.09,.07,s+.09)); box(mat(lit,.12,0,.12),(0,-.02,0),(s,.07,s),bevel=.01); box(BEAM,(0,-.045,0),(.025,.05,s),bevel=.005); box(BEAM,(0,-.045,0),(s,.05,.025),bevel=.005)
        if shut: [box(shut,(k*(s*.5+.12),-.02,0),(.12,.05,s+.06),bevel=.02) for k in (-1,1)]
def frame(w,d,h,at=(0,0,0)):
    for sx in (-1,1):
        for sy in (-1,1): box(BEAM,(at[0]+sx*w/2,at[1]+sy*d/2,at[2]+h/2),(.10,.10,h))
    box(BEAM,(at[0],at[1]-d/2,at[2]+h),(w+.1,.10,.10)); box(BEAM,(at[0],at[1]-d/2,at[2]+.05),(w+.1,.11,.10)); box(BEAM,(at[0]+w/2,at[1],at[2]+h),(.10,d+.1,.10))
def chimney(x,y,z,h=.55):
    box('b9aeb0',(x,y,z+h/2),(.24,.24,h),bevel=.05); box('9a8f98',(x,y,z+h),(.32,.32,.09)); cyl('6b5a62',(x,y,z+h+.03),.08,.06)
def bush(x,y,r=.2,c=None,z=0,flowers=None):
    rng=random.Random(int(x*91+y*37)); c=c or LEAF[rng.randrange(3)]
    for i in range(7): a=i*2.4; q=.55*r*math.sqrt(i/6); ball(matte(c),(x+math.cos(a)*q*1.3,y+math.sin(a)*q,z+r*(.75-.10*(i%3))),r*(.72-.05*(i%3)),seg=16)
    if flowers: [ball(flowers,(x+math.cos(k*2.4)*r*.9,y-r*.55-.05*(k%2),z+r*(.5+.28*(k%4)*.6)),r*.16,seg=10) for k in range(6)]
def base(w,d,c='7cbd4a'): lathe(matte(c),[(0,-.10),(w*.92,-.10),(w,-.03),(w*.96,.015),(0,.02)],scale=(1,d/w,1),seg=48)
def crate(x,y,s=.26,z=0): box('c08a50',(x,y,z+s/2),(s,s,s)); [box(BEAM,(x,y-s/2,z+s*k),(s+.02,.04,.05),bevel=.01) for k in (.12,.88)]
def barrel(x,y,r=.14,h=.32,z=0): lathe(WOOD,[(0,0),(r*.85,0),(r,h/2),(r*.85,h),(0,h)],(x,y,z)); [ring('6e7482',(x,y,z+h*k),r*.95,.014) for k in (.25,.75)]
def pennant(x,y,z,c='d9453c',h=.45): cyl(BEAM,(x,y,z),.022,h); ball(gold(),(x,y,z+h),.04); prism(c,[(0,0),(.36,-.10),(0,-.22)],.03,(x+.02,y,z+h-.03),bevel=.01)
def banner(x,y,z,c='2f6fae',w=.2,h=.42): prism(c,[(-w/2,0),(w/2,0),(w/2,-h),(0,-h-.10),(-w/2,-h)],.04,(x,y,z),bevel=.01); prism(gold(),star(w*.33),.06,(x,y,z-h*.5),bevel=.005)
def blocks(c,x0,x1,y,z0,z1,seed=1):
    rng=random.Random(seed)
    for _ in range(9): box(c,(rng.uniform(x0,x1),y,rng.uniform(z0,z1)),(.17,.03,.09),bevel=.015)
def merlons(c,w,d,z,at=(0,0),n=5):
    for i in range(n): x=at[0]+(i/(n-1)-.5)*w; [box(c,(x,at[1]+s*d/2,z+.07),(w/n*.62,.13,.17)) for s in (-1,1)]
def spire(x,y,r,h,c,rh=.62,win=True,wall=STONE):
    cyl(wall,(x,y,0),r,h,bevel=.03); cyl(wall,(x,y,h-.08),r*1.16,.12); cone(c,(x,y,h+.03),r*1.32,.02,rh,bevel=.03); ball(gold(),(x,y,h+rh+.04),.05)
    if win: box(DARK,(x,y-r*.97,h*.68),(.09,.08,.22),bevel=.04)
def fence(x0,x1,y,h=.24): [box(WOOD,(x0+(x1-x0)*i/max(1,round((x1-x0)/.2)),y,h/2),(.06,.06,h)) for i in range(round((x1-x0)/.2)+1)]; [box(WOOD,((x0+x1)/2,y-.03,h*k),(x1-x0,.035,.05)) for k in (.4,.8)]
def cottage(w=1.3,d=1.0,h=.72,rc=ROOF,wall=WALL,rh=.62): box(wall,(0,0,h/2),(w,d,h),bevel=.02); gable(wall,w-.02,d,rh,(0,0,h)); frame(w,d,h); roof(rc,w,d,rh,(0,0,h))
def castle():
    with T(-18):
        base(1.9,1.3); box(STONE,(0,.1,.50),(2.0,1.1,1.0)); merlons(STONE,1.95,1.1,1.0,(0,.1),8); box(STONE,(0,.3,.95),(1.0,.8,1.7)); merlons(STONE,.95,.8,1.8,(0,.3),4)
        spire(0,.3,.34,2.15,'d9453c',.75); [spire(s*1.02,-.42,.30,1.32,'d9453c',.66) for s in (-1,1)]; [spire(s*.92,.62,.26,1.65,'d9453c',.62) for s in (-1,1)]; pennant(0,.3,2.90); [pennant(s*1.02,-.42,2.0,h=.36) for s in (-1,1)]
        box(STONE,(0,-.50,.45),(.86,.22,.95)); merlons(STONE,.84,.22,.92,(0,-.50),4); door(0,-.63,0,.48,.70); [banner(s*.62,-.48,.88) for s in (-1,1)]; blocks('b7aeac',-.9,.9,-.455,.1,.95); prism(gold(),star(.13),.05,(0,-.64,.82))
        for x,y in ((-1.45,-.75),(1.45,-.72),(-.62,-.95),(.66,-.95)): bush(x,y,.18,flowers='f7a7b4')
def house(rc='e3b04a'):
    with T():
        base(1.12,.95); cottage(1.3,1.0,.70,matte(rc),rh=.66); chimney(.38,.22,.95,.55); door(.12,-.52); window(-.36,-.52,.42); window(.68,0,.42,.24,90); window(.68,0,.95,.16,90,None); [bush(x,-.70,.13,flowers='e8504a') for x in (-.62,-.36)]; barrel(.66,-.66); box('c0b4b0',(.12,-.74,.02),(.40,.26,.06))
def farm():
    with T(-22):
        base(1.4,1.05,'a3c14c'); R='cf4a42'; box(R,(.22,.1,.46),(1.2,.95,.92),bevel=.02); prism(R,[(-.475,0),(.475,0),(.36,.36),(0,.60),(-.36,.36)],1.2,(.22,.1,.92),(0,0,90),.02)
        for s in (-1,1): box('f0c45a',(.22,.1+s*.47,1.12),(1.42,.42,.09),(s*-62,0,0)); box('f0c45a',(.22,.1+s*.20,1.42),(1.42,.50,.09),(s*-32,0,0))
        box('fff6e2',(.22,-.40,.36),(.62,.06,.72)); box(R,(.22,-.42,.36),(.52,.06,.62)); [box('fff6e2',(.22,-.46,.36),(.06,.04,.80),(0,s*40,0),.01) for s in (-1,1)]; window(.84,.1,1.12,.2,90,None)
        cyl('e6ddd0',(-.72,.18,0),.30,1.35); lathe('d9574a',[(.33,0),(.28,.18),(.14,.30),(0,.34)],(-.72,.18,1.33)); [ring('a89d98',(-.72,.18,z),.30,.018) for z in (.35,.75,1.1)]
        for x in (-.78,-.44): cone('efc24d',(x,-.55,0),.17,.05,.36); ring('b8452f',(x,-.55,.20),.105,.025)
        fence(.55,1.25,-.68); cyl('efc24d',(1.02,-.42,.17),.17,.28,(0,90,0))
def mill():
    with T(-14):
        base(1.05,.85); cone(WALL,(0,.05,0),.52,.36,1.28); cyl(STONE,(0,.05,0),.56,.24); ring(BEAM,(0,.05,.72),.45,.035); cone('d9574a',(0,.05,1.26),.50,.05,.52); ball(gold(),(0,.05,1.80),.05); door(0,-.50,0,.30,.50); window(0,-.40,.92,.18)
        cyl(BEAM,(0,-.62,1.30),.06,.34,(-90,0,0)); ball(gold(),(0,-.66,1.30),.08)
        for k in range(4):
            with inside(group((0,-.62,1.30),0,1,(0,k*90+38))): box(BEAM,(0,0,.46),(.05,.05,.92)); box('fff4dc',(.13,.0,.55),(.24,.035,.66),bevel=.015); [box(BEAM,(.13,-.02,.28+.18*j),(.25,.03,.025),bevel=.005) for j in range(4)]
        [bush(x,-.52,.14) for x in (-.64,.66)]; lathe('e9d3a4',[(0,0),(.13,.02),(.14,.16),(.06,.24),(.09,.29)],(.46,-.62,0))
def shed(rc=ROOF,w=1.25,d=.9,h=.78): 
    for sx in (-1,1):
        for sy in (-1,1): box(BEAM,(sx*w/2,sy*d/2,h/2),(.11,.11,h))
    box(WOOD,(0,d/2-.04,h/2),(w,.08,h)); gable(WALL,w-.1,d*.96,.50,(0,0,h)); roof(rc,w,d,.52,(0,0,h)); box(BEAM,(0,-d/2,h),(w+.1,.10,.10))
def logs(x,y,n=3,L=.6,r=.09):
    for row in range(n):
        for i in range(n-row): c=(x,y+(i-(n-row-1)/2)*2*r,r+row*r*1.75); cyl('a86f3f',(c[0]-L/2,c[1],c[2]),r,L,(0,90,0),.015); cyl('ecc58c',(c[0]+L/2-.01,c[1],c[2]),r*.86,.025,(0,90,0),.006)
def sawmill():
    with T():
        base(1.4,1.0); shed(); chimney(-.35,.25,1.0,.40); box(WOOD,(.10,-.12,.32),(.80,.36,.07)); cyl(steel(),(.10,-.12,.36),.20,.025,(90,0,0),0); logs(.72,-.72,3,.62)
        with inside(group((-.86,-.10,.42),90)): ring(BEAM,(0,0,0),.38,.05,(90,0,0)); [box(BEAM,(0,0,0),(.05,.07,.74),(0,k*45,0),.01) for k in range(4)]; [box('d49a58',(math.sin(k*math.pi/4)*.40,0,math.cos(k*math.pi/4)*.40),(.18,.20,.04),(0,k*45,0),.01) for k in range(8)]
        ball(mat('4fb6dc',.08),(-.90,-.12,.02),(.36,.52,.06))
def rockpile(at,s=1,seed=2,c=('b4b0bc','9d99a8','c4bfc6')):
    rng=random.Random(seed)
    for x,y,z,r in ((0,.1,.30,.42),(-.42,-.02,.17,.28),(.40,-.06,.20,.30),(.02,-.30,.12,.21),(-.60,-.24,.07,.13),(.64,-.28,.07,.13)):
        def f(b,r=r):
            bmesh.ops.create_icosphere(b,subdivisions=2,radius=1)
            for v in b.verts: v.co*=1+rng.uniform(-.13,.13)
        o=add(mesh(f),mat(rng.choice(c),.5,0,0,.2),(at[0]+x*s,at[1]+y*s,at[2]+z*s),(rng.uniform(0,50),rng.uniform(0,50),rng.uniform(0,90)),(r*s,r*s*.9,r*s*.95),bevel=.03,smooth=False)
def quarry():
    with T(-20):
        base(1.4,1.0,'b9b18f'); rockpile((-.35,.32,.10),1.55,4); [box('d6d1d3',p,(.34,.30,.26),(0,0,r),.04) for p,r in (((.40,-.45,.13),12),((.74,-.30,.13),-8),((.54,-.38,.38),4),((-.62,-.55,.13),20))]
        box(BEAM,(.82,.25,.72),(.12,.12,1.44)); box(BEAM,(.42,.25,1.40),(1.10,.10,.10),(0,8,0)); box(BEAM,(.62,.25,1.14),(.09,.08,.62),(0,-46,0)); cyl('4a3a44',(-.02,.25,.98),.012,.48,bevel=0); box('d6d1d3',(-.02,.25,.86),(.28,.24,.22),bevel=.03); [box(WOOD,(1.10,-.30,.12+.2*k),(.28,.04,.05)) for k in range(4)]; [box(WOOD,(1.10+s*.15,-.30,.42),(.05,.05,.84)) for s in (-1,1)]
def forge():
    with T():
        base(1.3,1.0,'a9a68c'); shed(); cone(STONE,(.36,.10,0),.36,.24,.92); box(STONE,(.36,.10,1.25),(.30,.30,.9)); box('9a8f98',(.36,.10,1.72),(.38,.38,.09)); ball(DARK,(.36,-.22,.36),(.20,.12,.18)); ball(mat('ff8a2c',.3,0,5),(.36,-.27,.33),(.14,.10,.11)); anvil((-.18,-.72,.16),.62); cyl(WOOD,(-.18,-.72,0),.15,.17); banner(-.62,-.50,.76,w=.26,h=.32); barrel(.80,-.62)
def anvil(at=(0,0,0),s=1):
    with inside(group(at,0,s)): m=mat('6d7488',.3,.5); box(m,(0,0,.07),(.62,.40,.14),bevel=.04); box(m,(0,0,.24),(.30,.26,.26),bevel=.05); box(m,(.04,0,.47),(.74,.34,.22),bevel=.05); cone(m,(-.32,0,.49),.15,.02,.40,(0,-90,0),.02)
def market():
    with T(-20):
        base(1.25,.9); [box(BEAM,(sx*.68,sy*.34,.55+.10*(sy>0)),(.08,.08,1.1+.2*(sy>0))) for sx in (-1,1) for sy in (-1,1)]
        for i in range(8): box('e14b45' if i%2 else 'fff6e6',((i-3.5)*.205,0,1.20),(.205,.98,.06),(14,0,0),.02); cyl('e14b45' if i%2 else 'fff6e6',((i-3.5)*.205,-.44,1.04),.102,.04,(90,0,0),.012)
        box(WOOD,(0,-.20,.22),(1.32,.42,.44)); [box('d49a58',(x,-.28,.48),(.38,.36,.10),(18,0,0)) for x in (-.44,0,.44)]
        for k,(x,c) in enumerate(((-.44,'e0413a'),(0,'f5a83a'),(.44,'6fb544'))): [ball(c,(x+(i%4-1.5)*.085,-.38+.10*(i//4),.55+.03*(i//4)),.055,seg=12) for i in range(12)]
        crate(-.78,-.55); [ball('e0413a',(-.78+.07*a,-.55+.06*b,.28),.055,seg=10) for a in (-1,0,1) for b in (-1,1)]; barrel(.86,-.48); tube('4a3a44',[(-.72,-.36,1.34),(0,-.40,1.26),(.72,-.36,1.34)],.01)
def tavern():
    with T():
        base(1.3,1.05); box(STONE,(0,0,.30),(1.30,1.0,.60)); 
        with inside(group((0,0,.60))): cottage(1.38,1.06,.62,ROOF,rh=.60)
        chimney(-.42,.2,1.45,.52); door(-.05,-.52,0,.36,.54); [window(x,-.52,.34,.18,lit='ffd27a',shut=None) for x in (-.46,.40)]; [window(x,-.555,.92,.22,lit='ffd27a',shut='b8433c') for x in (-.38,.32)]; window(.72,0,.92,.22,90,lit='ffd27a')
        box(BEAM,(.86,-.44,1.12),(.40,.05,.05)); 
        with inside(group((.96,-.44,.86),0,.9)): tool('mug')
        box(WOOD,(-.55,-.80,.20),(.50,.20,.05)); [box(WOOD,(-.55+s*.2,-.80,.1),(.05,.16,.2)) for s in (-1,1)]; barrel(.62,-.70); barrel(.36,-.78,.11,.26)
def church():
    with T():
        B='3f6fb0'; base(1.25,1.0); cottage_plain(1.25,.80,.72,B); box(STONE,(-.42,-.16,.68),(.46,.62,1.36)); cone(B,(-.42,-.16,1.36),.40,.02,.72,(0,0,45),.03,4); ball(gold(),(-.42,-.16,2.10),.05); box(gold(),(-.42,-.16,2.24),(.05,.05,.28)); box(gold(),(-.42,-.16,2.28),(.18,.05,.05)); door(-.42,-.49,0,.30,.50); cyl(BEAM,(-.42,-.46,.96),.17,.06,(90,0,0)); cyl(mat('6cc7e8',.1,0,.3),(-.42,-.50,.96),.13,.05,(90,0,0)); prism(mat('f7b43c',.2,0,.4),star(.10),.03,(-.42,-.56,.96),bevel=.005)
        for x in (.08,.40): prism(BEAM,arch(.21,.42),.06,(x,-.41,.20)); prism(mat('e87f8f' if x<.2 else '6cc7e8',.1,0,.3),arch(.15,.36),.09,(x,-.41,.22),bevel=.01)
        [bush(x,-.66,.13,flowers='fffaf0') for x in (.12,.46,-.86)]
def cottage_plain(w,d,h,rc,wall=STONE,rh=.60): box(wall,(0,0,h/2),(w,d,h)); gable(wall,w-.02,d,rh,(0,0,h)); roof(rc,w,d,rh,(0,0,h))
def mage():
    with T(-16):
        base(1.0,.85); cone(STONE,(0,0,0),.46,.36,1.30); blocks('b7aeac',-.26,.26,-.40,.2,.9,5); cyl(BEAM,(0,0,1.02),.52,.07); [box(WOOD,(math.cos(a)*.50,math.sin(a)*.50,1.16),(.045,.045,.22)) for a in [k/10*math.tau for k in range(10)]]; ring(WOOD,(0,0,1.27),.50,.025)
        cone('4a57a8',(0,0,1.32),.60,.16,.56); cone('4a57a8',(.02,0,1.84),.17,.02,.42,(0,14,0)); prism(gold(),star(.14),.05,(.13,0,2.36)); [prism(gold(),star(.08),.03,(math.sin(a)*.44,-math.cos(a)*.44,1.55),(-38,0,math.degrees(a)),.005) for a in (-.7,0,.7)]
        door(0,-.47,0,.30,.52,'5a4a9a'); window(-.02,-.40,.82,.15,shut=None,lit='ffd27a'); [cone(mat('62c9f2',.1,0,.8),(x,-.52,.0),.08,.01,h,(0,x*30,0),0,6) for x,h in ((.50,.34),(.64,.24),(-.52,.28))]; bush(-.72,-.35,.15)
def barracks():
    with T(-18):
        base(1.5,1.05,'a9b07c'); box(STONE,(0,.05,.42),(1.7,.85,.84)); merlons(STONE,1.65,.85,.84,(0,.05),7); [spire(s*.84,-.34,.25,1.12,'d9574a',.48) for s in (-1,1)]; [pennant(s*.84,-.34,1.60,h=.32) for s in (-1,1)]; door(0,-.40,0,.42,.62); [banner(s*.42,-.40,.76,'c8383c') for s in (-1,1)]
        for i in range(3): cyl(WOOD,(.30+.12*i,-.62,0),.018,.74,(8,0,0),0); cone(steel(),(.30+.12*i,-.725,.73),.045,.004,.14,(8,0,0),0)
        cyl(WOOD,(-.45,-.72,0),.04,.42); cyl('fff4dc',(-.45,-.70,.48),.19,.06,(90,0,0)); cyl('d9453c',(-.45,-.75,.48),.12,.04,(90,0,0)); cyl('fff4dc',(-.45,-.78,.48),.05,.03,(90,0,0))
def scaffold():
    with T():
        base(1.2,.95,'b89a62'); box(STONE,(0,0,.10),(1.3,.95,.20)); W='d3a062'
        for x in (-.62,0,.62):
            for y in (-.44,.44): box(W,(x,y,.60),(.08,.08,.85))
            for s in (-1,1): box(W,(x,s*.23,1.26),(.07,.72,.07),(s*-44,0,0))
        for y in (-.44,.44): [box(W,(0,y,z),(1.34,.07,.07)) for z in (.58,1.02)]
        box(W,(0,0,1.52),(1.40,.08,.08)); box(W,(-.31,-.47,.80),(.70,.05,.06),(0,34,0)); logs(.62,-.74,2,.5,.08); [box('c96a4e',(-.62+.17*(i%3),-.74,.05+.09*(i//3)),(.15,.12,.08),bevel=.015) for i in range(6)]
def mine():
    with T(-16):
        base(1.25,.95,'b9b18f'); rockpile((0,.42,.22),1.75,9); prism('221a28',arch(.74,.84),.30,(0,-.36,0)); [box(BEAM,(s*.40,-.44,.42),(.13,.13,.84)) for s in (-1,1)]; box(BEAM,(0,-.44,.88),(1.06,.15,.14)); cyl(gold(),(0,-.54,.72),.05,.08); ball(mat('ffd27a',.2,0,4),(0,-.54,.68),.055)
        [box('6e7482',(s*.13,-.72,.03),(.035,.56,.04)) for s in (-1,1)]; [box(BEAM,(0,-.52-.16*k,.015),(.40,.06,.035)) for k in range(3)]; box('7a8294',(0,-.70,.22),(.38,.34,.24),bevel=.05); [ball(gold(),(math.cos(a)*.11,-.70+math.sin(a)*.10,.36),.075,seg=10) for a in range(6)]; [cyl('4a3a44',(s*.20,-.70+d,.08),.07,.04,(0,90,0)) for s in (-1,1) for d in (-.1,.1)]
def stables():
    with T(-20):
        base(1.4,.95); shed(ROOF,1.6,.85,.80); [box(BEAM,(x,-.40,.40),(.08,.08,.80)) for x in (-.27,.27)]; [box(WOOD,((k-1)*.53,-.40,.17),(.46,.07,.32)) for k in range(3)]
        for x,c in ((-.53,'a9683c'),(.0,'f3ead9')): ball(c,(x,-.36,.52),(.10,.14,.13)); ball(c,(x,-.50,.46),(.075,.11,.075)); [cone(c,(x+s*.05,-.32,.62),.03,.005,.10,bevel=0) for s in (-1,1)]; [ball('1d1622',(x+s*.08,-.44,.55),.02,seg=8) for s in (-1,1)]; ball('4a2c22',(x,-.32,.66),(.03,.08,.06))
        [box('efc24d',p,(.34,.24,.20),(0,0,r),.05) for p,r in (((.72,-.68,.10),8),((-.86,-.64,.10),-10),((.72,-.66,.30),-4))]; tube(gold(),[(.62,-.47,.92),(.56,-.47,1.04),(.68,-.47,1.12),(.80,-.47,1.04),(.74,-.47,.92)],.025); fence(-.55,.35,-.74)
def townhall():
    with T(-16):
        base(1.4,1.0); box(STONE,(0,0,.14),(1.6,.95,.28)); 
        with inside(group((0,0,.2))): cottage(1.5,.85,.72,ROOF,rh=.52)
        box(WALL,(0,-.36,.78),(.52,.42,1.56)); frame(.52,.42,1.5,(0,-.36,0)); cone(ROOF,(0,-.36,1.55),.46,.02,.62,(0,0,45),.03,4); pennant(0,-.36,2.12,h=.36); cyl(gold(),(0,-.56,1.22),.18,.06,(90,0,0)); cyl('fffaf0',(0,-.60,1.22),.145,.04,(90,0,0)); box(DARK,(0,-.65,1.26),(.02,.02,.09),bevel=0); box(DARK,(.03,-.65,1.22),(.07,.02,.02),bevel=0); door(0,-.58,0,.32,.58); [banner(s*.17,-.58,.95,w=.12,h=.24) for s in ()]; [window(s*.50,-.45,.60,.20,lit='ffd27a') for s in (-1,1)]; [bush(s*.52,-.68,.14,flowers='f7c83c') for s in (-1,1)]
def bakery():
    with T():
        base(1.2,1.0); cottage(1.3,1.0,.72,'e08a4a',rh=.62); chimney(.40,.2,1.0,.55); door(-.30,-.52); box(WOOD,(.30,-.60,.36),(.52,.22,.07)); window(.30,-.52,.56,.26,shut=None,lit='ffd27a'); [ball(matte('d99545'),(.14+.16*k,-.62,.44),(.085,.075,.06)) for k in range(3)]; box(BEAM,(.76,-.42,1.02),(.36,.05,.05)); ball(matte('d99545'),(.84,-.42,.88),(.15,.06,.11)); lathe('f3e3bd',[(0,0),(.13,.02),(.14,.18),(.05,.26),(.09,.31)],(-.66,-.62,0)); bush(.62,-.72,.13,flowers='e8504a')
def gate(small=False):
    with T(-12):
        base(1.35,.75); box(STONE,(0,0,.62),(1.0,.46,1.24)); merlons(STONE,.98,.46,1.24,(0,0),5); [spire(s*.62,-.04,.29,1.36,'3f6fb0',.56) for s in (-1,1)]; prism('221a28',arch(.56,.82),.06,(0,-.225,0)); [box('6e7482',(x*.12,-.27,.34),(.035,.03,.70),bevel=.01) for x in (-2,-1,0,1,2)]; [box('6e7482',(0,-.275,z),(.56,.03,.035),bevel=.01) for z in (.2,.45)]; prism(gold(),star(.12),.05,(0,-.25,1.02)); [banner(s*.40,-.25,1.06,w=.15,h=.32) for s in ()]
def school():
    with T(-20):
        base(1.25,1.0); cottage(1.4,.95,.74,'3d8a8a',rh=.54); box(WALL,(0,-.1,1.40),(.30,.30,.36)); cone('3d8a8a',(0,-.1,1.56),.28,.02,.34,(0,0,45),.02,4); ball(gold(),(0,-.27,1.42),.08); door(0,-.50); [window(s*.44,-.50,.42,.24) for s in (-1,1)]; box('365c4c',(.74,-.60,.36),(.36,.05,.28)); [box(WOOD,(.74+s*.15,-.58,.2),(.04,.04,.44),(8,0,0)) for s in (-1,1)]; box('fffaf0',(.72,-.63,.38),(.18,.01,.02),(0,14,0),0); bush(-.74,-.60,.14)
def library():
    with T(-18):
        base(1.25,1.0); box(STONE,(0,0,.08),(1.5,1.0,.16)); box(WALL,(0,.08,.60),(1.30,.80,.95)); [cyl('fffaf0',((i-1.5)*.36,-.42,.14),.07,.86) for i in range(4)]; box(STONE,(0,-.02,1.10),(1.46,1.0,.12)); prism(STONE,[(-.72,0),(.72,0),(0,.42)],.95,(0,-.02,1.14)); [box('6a4fa0',(s*.40,-.02,1.40),(.94,1.05,.07),(0,s*30,0)) for s in (-1,1)]; door(0,-.34,.14,.32,.56,'5a4a9a')
        box('fff3d6',(-.07,-.52,1.29),(.15,.05,.17),(0,-10,0)); box('fff3d6',(.09,-.52,1.29),(.15,.05,.17),(0,10,0)); [box(c,(.70,-.66,.05+.08*k),(.28,.20,.075),(0,0,10*k-8),.015) for k,c in enumerate(('c8383c','2f6fae','e3b04a'))]
def wall_():
    with T(-8): base(1.2,.5); box(STONE,(0,0,.42),(1.9,.40,.84)); merlons(STONE,1.85,.40,.84,(0,0),7); blocks('b7aeac',-.85,.85,-.20,.1,.7,3); blocks('ddd7d2',-.85,.85,-.20,.1,.7,8); banner(0,-.21,.72,'c8383c'); bush(-.80,-.32,.13); bush(.74,-.32,.11)
def watch():
    with T(-20):
        base(.85,.75); [box(BEAM,(sx*.30,sy*.30,.72),(.10,.10,1.50),(-sy*5,sx*5,0)) for sx in (-1,1) for sy in (-1,1)]; [box(BEAM,(0,-.33,z),(.62,.05,.06),(0,r,0)) for z,r in ((.35,34),(.35,-34),(.92,34),(.92,-34))]; box(WOOD,(0,0,1.42),(.95,.95,.10)); [box(WOOD,(0,s*.43,1.62),(.92,.05,.24)) for s in (-1,1)]; [box(WOOD,(s*.43,0,1.62),(.05,.92,.24)) for s in (-1,1)]; [box(BEAM,(sx*.40,sy*.40,1.85),(.07,.07,.80)) for sx in (-1,1) for sy in (-1,1)]; cone(ROOF,(0,0,2.20),.80,.02,.52,(0,0,45),.03,4); pennant(0,0,2.68,h=.36); [box('d49a58',(.52,-.30,.15+.2*k),(.05,.28,.04)) for k in range(6)]
def port():
    with T(-20):
        ball(mat('46add8',.08),(0,-.2,.0),(1.35,.95,.05)); [cyl(BEAM,(x,y,-.05),.055,.42) for x in (-.8,-.27,.27,.8) for y in (-.75,-.2)]; [box('d49a58',(x*.155-.85,-.47,.36),(.14,.74,.06),bevel=.015) for x in range(12)]; box('d49a58',(0,.35,.32),(1.7,.95,.08))
        with inside(group((-.22,.35,.36))): cottage(.95,.72,.56,'3f86b8',rh=.46); door(.10,-.38,0,.26,.42); window(-.24,-.38,.32,.18)
        barrel(.55,-.62,.12,.28,.39); crate(.42,.12,.26,.36); ball('5f9ec4',(.42,.12,.68),(.16,.07,.06)); cyl(WOOD,(.78,-.70,.36),.02,.80,(0,14,0),0); ring('e8504a',(-.76,-.10,.72),.11,.035,(90,0,0))
        with inside(group((.62,-1.02,.05),18)): lathe('c8503c',[(0,0),(.16,.02),(.22,.15),(.18,.15),(.13,.06),(0,.05)],scale=(1.8,1,1)); cyl(WOOD,(0,0,.05),.02,.60,bevel=0); prism('fff6e2',[(0,0),(.32,.05),(0,.42)],.02,(.02,0,.18),bevel=.005)
def hospital():
    with T():
        base(1.2,1.0); cottage(1.3,1.0,.72,'5aa88a',rh=.62); chimney(-.40,.2,1.0,.45); door(-.24,-.52,c='5aa88a'); window(.32,-.52,.42); box(BEAM,(.80,-.42,1.0),(.36,.05,.05)); lathe(mat('e8597a',.08,0,.3),[(0,0),(.10,.03),(.12,.11),(.045,.20),(.045,.26),(.0,.26)],(.88,-.42,.70)); [bush(x,-.70,.13,flowers=c) for x,c in ((.18,'b687e0'),(.48,'fffaf0'),(-.66,'f7c83c'))]
def bridge():
    with T(0):
        n=11
        for i in range(n): x=(i/(n-1)-.5)*2.4; z=.36*math.cos(x/1.25*math.pi/2.1); box('d49a58',(x,0,z+.12),(.20,.80,.08),(0,math.degrees(x*.36),0),.02)
        for s in (-1,1): tube(BEAM,[(-1.25,s*.40,.42),(-.6,s*.40,.74),(0,s*.40,.84),(.6,s*.40,.74),(1.25,s*.40,.42)],.045); [box(BEAM,(x,s*.40,.36*math.cos(x/1.25*math.pi/2.1)+.24),(.09,.09,.46)) for x in (-1.2,-.6,0,.6,1.2)]
        [box(STONE,(s*1.15,0,.06),(.34,.86,.34),bevel=.05) for s in (-1,1)]
HOMES={64+i:f for i,f in enumerate((castle,house,farm,mill,sawmill,quarry,forge,market,tavern,church,mage,barracks,scaffold,mine,stables,townhall))}
SOLO=dict(apothecary=hospital,bakery=bakery,bridge=bridge,fishery=port,gatehouse=gate,library=library,school=school,wall=wall_,watchtower=watch)
# plants and stage things: trees.webp
def crown_(c,at,r,n=26,seed=3,fruit=None):
    rng=random.Random(seed)
    ball(matte(c[0]),at,(r*.86,r*.80,r*.78))
    for i in range(n):
        z=1-1.72*(i+.5)/n; a=i*2.39996; q=math.sqrt(max(0,1-z*z)); ball(matte(c[i%len(c)]),(at[0]+math.cos(a)*q*r*.82,at[1]+math.sin(a)*q*r*.76,at[2]+z*r*.72),r*(.30+.10*rng.random()),seg=18)
    if fruit: [ball(fruit,(at[0]+math.cos(a)*r*1.10*math.cos(e),at[1]-abs(math.sin(a))*r*1.17*math.cos(e),at[2]+math.sin(e)*r*.88),r*.115) for a,e in ((.3,.1),(1.0,.5),(1.6,-.1),(2.2,.45),(2.8,.05),(1.3,-.45),(2.0,-.5),(.7,-.4))]
def trunk(h=.62,r=.13,c='9a6540'): cone(matte(c),(0,0,0),r*1.35,r*.85,h); [ball(matte(c),(math.cos(a)*r*1.3,math.sin(a)*r*1.2,.03),(r*.6,r*.6,r*.4)) for a in (0.4,2.3,4.0,5.2)]
def oak(c=LEAF): trunk(); crown_(c,(0,0,1.10),.62)
def pine(c=('2f8a62','3a9a6c')):
    trunk(.4,.11); [lathe(matte(c[k%2]),[(0,.0),(.60-.13*k,.0),(.62-.13*k,.06),(.33-.09*k,.32),(.05,.50),(0,.53)],(0,0,.28+.33*k)) for k in range(4)]
    for k in range(4): [ball(matte(c[k%2]),(math.cos(a)*(.57-.13*k),math.sin(a)*(.57-.13*k),.31+.33*k),.10-.012*k,seg=14) for a in [j/(11-k*2)*math.tau for j in range(11-k*2)]]
def grass(): [cone(matte(LEAF[i%3]),(math.cos(i*2.4)*.05*math.sqrt(i),math.sin(i*2.4)*.04*math.sqrt(i),0),.055,.008,.34+.12*(i%3),(math.sin(i*2.4)*-16,math.cos(i*2.4)*24,0),0,10) for i in range(20)]
def flower(x,y,h,c,r=.08): tube(matte('5ea63e'),[(x*.7,y*.7,0),(x,y,h)],.016); [ball(c,(x+math.cos(a)*r,y-.03,h+math.sin(a)*r),(r*.62,r*.32,r*.62),seg=12) for a in [k/5*math.tau+.3 for k in range(5)]]; ball('f7c83c',(x,y-.05,h),r*.42,seg=12)
def flowers():
    for i,(x,y,h,c) in enumerate(((-.30,0,.34,'e8504a'),(-.10,-.10,.44,'fffaf0'),(.12,.02,.56,'e8504a'),(.32,-.05,.38,'b687e0'),(.02,-.22,.24,'f59ac0'),(-.24,-.18,.18,'f7c83c'),(.26,-.22,.20,'fffaf0'))): flower(x,y,h,c)
    [cone(matte(LEAF[i%3]),(math.cos(i*2.4)*.26,math.sin(i*2.4)*.13,0),.05,.008,.20,(0,math.cos(i*2.4)*30,0),0,8) for i in range(14)]
def snowbush(): bush(0,0,.5,'4f9a4a'); [ball(mat('fbfdff',.5),(x,y,z),(r,r*.9,r*.5)) for x,y,z,r in ((0,0,.68,.34),(-.32,-.10,.52,.22),(.32,-.08,.54,.23),(.06,-.32,.44,.20))]
def pond():
    ball(matte('8abf55'),(0,0,0),(.82,.56,.06)); ball(mat('46add8',.05),(0,0,.025),(.68,.44,.055)); rng=random.Random(3); [ball(matte('bdb7bd'),(math.cos(a)*.72,math.sin(a)*.48,.05),(.12,.10,.08)) for a in [k/14*math.tau+rng.random()*.2 for k in range(14)]]
    cyl('5ea63e',(.16,-.10,.075),.13,.02); [ball('f9b8cf',(.16+math.cos(a)*.06,-.10+math.sin(a)*.05,.13),(.04,.04,.07),seg=10) for a in range(6)]; [ (cyl('5ea63e',(-.5+.09*k,.28,0),.015,.55,bevel=0),cyl('8a5a38',(-.5+.09*k,.28,.50),.04,.17)) for k in range(3)]
def siege():
    with T(28): 
        box(WOOD,(0,0,.24),(1.2,.13,.13)); box(WOOD,(.34,0,.14),(.12,.62,.12)); [cyl(BEAM,(x,s*.36,.17),.17,.07,(90,0,0)) for x in (-.42,.36) for s in (-1,1)]; box(BEAM,(.12,0,.46),(.12,.12,.42)); box(WOOD,(.14,0,.70),(1.05,.12,.10),(0,-10,0)); tube(BEAM,[(.42,-.62,.72),(.62,0,.82),(.42,.62,.72)],.045); tube('fff4da',[(.42,-.62,.72),(-.18,0,.70),(.42,.62,.72)],.010); cyl(steel(),(-.1,0,.76),.022,.95,(0,80,0),0); cone(steel(),(.82,0,.93),.07,.004,.18,(0,80,0),0)
def chest():
    with T(-28):
        R='b8433c'; box(R,(0,0,.22),(.86,.56,.44)); prism(R,[(-.28,0),(.28,0),(.24,.16),(.12,.24),(-.12,.24),(-.24,.16)],.86,(0,0,.46),(0,0,90),.03); [box(gold(),(x,0,.22),(.10,.60,.46),bevel=.02) for x in (-.36,0,.36)]; [prism(gold(),[(-.30,0),(.30,0),(.26,.18),(.13,.265),(-.13,.265),(-.26,.18)],.10,(x,0,.46),(0,0,90),.02) for x in (-.36,0,.36)]; box(gold(),(0,-.30,.45),(.90,.06,.07)); box(gold(),(0,-.33,.40),(.18,.06,.22)); cyl(DARK,(0,-.355,.42),.03,.03,(90,0,0),0)
def flag(): cyl(WOOD,(-.45,0,0),.035,1.35); ball(gold(),(-.45,0,1.38),.07); prism('d9453c',[(0,0),(.36,.05),(.62,-.02),(.92,.05),(.74,-.22),(.92,-.50),(.60,-.45),(.36,-.52),(0,-.46)],.05,(-.42,0,1.28)); prism(gold(),star(.12),.08,(-.08,0,1.02),bevel=.01)
def cloud(): [ball(mat('ffffff',.6,0,.12),(x,0,z),(r,r*.7,r*.8)) for x,z,r in ((-.55,.12,.24),(-.25,.24,.32),(.12,.30,.36),(.46,.18,.28),(.72,.10,.18),(0,.10,.36))]
def fly():
    with inside(group(turn=0,tilt=(-24,18))): 
        for s in (-1,1): ball('3f9fe0',(s*.30,0,.22),(.27,.03,.25),(0,s*-28,0)); ball('2f7fc4',(s*.22,0,-.18),(.18,.03,.19),(0,s*28,0)); ball('fff3c0',(s*.40,-.025,.30),(.06,.02,.06)); ball('fff3c0',(s*.26,-.025,-.22),(.05,.02,.05)); tube(DARK,[(s*.02,0,.30),(s*.08,0,.46),(s*.15,0,.52)],.012)
        ball(DARK,(0,0,.04),(.05,.06,.26)); ball(DARK,(0,0,.30),.07)
TREES=[oak,lambda:rockpile((0,0,0)),lambda:(trunk(),crown_(LEAF,(0,0,1.05),.60,fruit='e23b36')),lambda:oak(['f08a32','e8632e','f6b03c']),grass,lambda:(bush(0,0,.5,'5aa346'),[ball('d8353a',(x,-.42+abs(x)*.25,z),.045,seg=10) for x,z in ((-.3,.4),(-.1,.55),(.12,.32),(.3,.5),(0,.75),(.38,.28))]),flowers,snowbush,pine,pond,siege,anvil,chest,flag,cloud,fly]
# items.webp
def coin(at,r=.30,rot=(0,0,0)):
    with inside(group(at,rot[2],1,(rot[0],rot[1]))): cyl(gold(),(0,0,0),r,.10); cyl(mat('ffd765',.25,.4),(0,0,.09),r*.74,.025); prism(gold(),star(r*.42),.03,(0,0,.125),(90,0,0),.005)
def cog():
    with inside(group(tilt=(0,0))):
        ring(gold(),(0,0,.6),.36,.10,(90,0,0)); cyl(gold(),(0,.05,.6),.13,.14,(90,0,0)); [box(gold(),(math.sin(a)*.52,0,.6+math.cos(a)*.52),(.16,.18,.18),(0,math.degrees(a),0),.04) for a in [k/8*math.tau for k in range(8)]]; [box(gold(),(math.sin(a)*.22,0,.6+math.cos(a)*.22),(.07,.10,.26),(0,math.degrees(a),0),.02) for a in [k/4*math.tau for k in range(4)]]
def heart(c='e63946'): 
    pts=[]; 
    for i in range(48): t=i/48*math.tau; pts.append((16*math.sin(t)**3/30,(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))/30))
    o=prism(c,pts,.26,(0,0,.6),bevel=.115); ball(mat('ffd3d6',.2),(-.27,-.13,.77),(.08,.03,.055),(0,-34,0))
def sunny(): ball('ffc93c',(0,0,.6),(.33,.16,.33)); [cone('f59a2c' if k%2 else 'ffb52e',(math.sin(a)*.36,0,.6+math.cos(a)*.36),.10,.01,.26 if k%2 else .20,(0,math.degrees(a),0),.01) for k,a in enumerate([k/12*math.tau for k in range(12)])]
def hourglass(): [cyl(gold(),(0,0,z),.36,.10) for z in (0,1.12)]; [cyl(WOOD,(math.cos(a)*.29,math.sin(a)*.29,.08),.035,1.06) for a in (.5,2.6,4.7)]; lathe(mat('bfe8f2',.06),[(0,.10),(.24,.12),(.24,.32),(.045,.61),(.24,.90),(.24,1.10),(0,1.12)]); lathe('f3c04a',[(0,.12),(.262,.13),(.262,.30),(.05,.42),(0,.43)]); lathe('f3c04a',[(0,.66),(.10,.72),(.262,.90),(.262,.98),(0,.98)])
def potion(): lathe(mat('4fb8f0',.05,0,.25),[(0,0),(.28,.03),(.42,.24),(.40,.44),(.20,.62),(.13,.66),(0,.66)],sub=2); cyl(mat('d8f2fa',.06),(0,0,.64),.13,.20); ring(gold(),(0,0,.66),.15,.03); cyl(WOOD,(0,0,.82),.11,.15); prism('ffffff',star(.09,.35,4),.03,(-.10,-.41,.30),(8,0,0),.003); ball('e2f7ff',(.16,-.36,.42),.045)
def scroll(): box('f7e6bd',(0,0,.55),(.72,.05,.80),(0,8,0),.01); [cyl('ecd29a',(-.42+s*0-(.07 if s>0 else -.05),0,.55+s*.42),.085,.86,(0,98,0)) for s in (-1,1)]; ring('d9453c',(0,0,.5),.10,.03,(90,0,0)); cyl('d9453c',(.02,-.02,.44),.14,.08,(90,0,0)); prism(gold(),star(.07),.04,(.02,-.10,.44),bevel=.004); [box('b08a5a',(.0,-.03,.76-.07*k),(.42-.1*k,.02,.022),(0,8,0),0) for k in range(2)]
def pack():
    with T(-24): C='b5653a'; box(C,(0,0,.44),(.74,.46,.82),bevel=.13); box('9a4f2c',(0,-.12,.66),(.78,.36,.34),bevel=.09); box(C,(0,-.26,.26),(.44,.16,.34),bevel=.06); [box('7a3d24',(x,-.30,.56),(.08,.05,.34),bevel=.015) for x in (-.20,.20)]; [box(gold(),(x,-.335,.44),(.13,.04,.11),bevel=.02) for x in (-.20,.20)]; cyl('3d8a8a',(-.42,0,1.0),.15,.84,(0,90,0),.05); [ring('7a3d24',(x,0,1.0),.155,.028,(0,90,0)) for x in (-.22,.22)]
def openbook():
    with inside(group(tilt=(52,0))): box('3d8a8a',(0,.0,0),(1.10,.74,.06)); [box('fff5da',(s*.27,0,.08),(.50,.66,.10),(0,s*7,0),.03) for s in (-1,1)]; [box('b08a5a',(s*.27,.18-.11*k,.137),(.34,.016,.01),(0,s*7,0),0) for s in (-1,1) for k in range(4)]; box('d9453c',(.06,-.40,.03),(.07,.20,.02))
    tube('fffaf0',[(.10,-.36,.36),(.30,-.30,.72),(.46,-.24,1.02)],.02); ball('3d9ac0',(.42,-.25,.92),(.07,.03,.26),(0,24,0))
def map_(): 
    for i,s in enumerate((-1,1,-1)): box('f3dba6',((i-1)*.36,0,.45),(.37,.04,.74),(0,0,s*16),.01)
    tube('4fa8d0',[(-.44,-.07,.70),(-.28,-.10,.52),(-.05,-.09,.46),(.10,-.09,.20)],.022); [box('d9453c',(.36,-.09,.30),(.045,.03,.24),(0,s*45,0),.005) for s in (-1,1)]; [cone('4f9a45',(-.42+.13*k,-.10,.18),.055,.004,.15,bevel=0) for k in range(3)]; cone('a99c98',(.05,-.08,.62),.10,.01,.15,seg=4,bevel=0); cone('a99c98',(.17,-.08,.60),.08,.01,.12,seg=4,bevel=0)
def shieldsword(): 
    with inside(group((-.10,0,.60),0,1.35)): shield('d9453c')
    with inside(group((.32,-.24,1.05),0,1.0,(0,192))): tool('sword')
def crossed():
    with inside(group((-.18,0,.36),0,1.15,(0,38))): tool('hammer')
    with inside(group((.26,-.16,.34),0,1.0,(0,-46))): prism(steel(),[(-.10,.06),(.10,.06),(.05,1.0),(-.05,1.0)],.04,bevel=.01); [cone(steel(),(.10-.0045*k*5,0,.14+.09*k),.035,.002,.05,(0,90,0),0,4) for k in range(9)]; box(WOOD,(0,0,-.05),(.24,.09,.26),bevel=.05)
def bigcrown(): cone('c5343a',(0,0,.12),.40,.34,.40); cone(gold(),(0,0,0),.42,.44,.22); [ (cone(gold(),(math.cos(a)*.43,math.sin(a)*.43,.18),.11,.015,.36,(-math.sin(a)*10,math.cos(a)*10,0),.01),ball('2f9bd1' if k%2 else 'fff3d8',(math.cos(a)*.50,math.sin(a)*.50,.57),.055)) for k,a in enumerate([k/8*math.tau+.2 for k in range(8)])]; [ball('e8443e' if k%2 else '35b27a',(math.cos(a)*.435,math.sin(a)*.435,.11),.05) for k,a in enumerate([k/12*math.tau for k in range(12)])]
ITEMS=[lambda:([coin((0,0,.11*k),.34) for k in range(5)],coin((.46,-.30,.33),.32,(66,0,20))),lambda:(ball(matte('d99545'),(-.05,0,.28),(.56,.38,.30)),[ball(matte('f6d59a'),(x-.05,-.20,.50-abs(x)*.22),(.045,.17,.045),(-32,0,24)) for x in (-.25,0,.25)],[(tube(matte('e3b13f'),[(.40+.10*i,.1,0),(.46+.13*i,.1,.7)],.018),[ball(matte('f3c74d'),(.46+.13*i+(.04 if k%2 else -.04),.08,.62+.07*k),(.045,.045,.06),seg=10) for k in range(5)]) for i in range(3)]),lambda:inside(group(turn=-38)).__enter__() and None or logs(0,0,2,1.1,.24),lambda:rockpile((0,0,0),1,5,('a9b4cc','8f9bb8','bcc5d6')),bigcrown,crossed,shieldsword,map_,openbook,scroll,cog,pack,heart,potion,sunny,hourglass]
# hand.webp: upright, grip near the foot of the picture
def hoe(): cyl(WOOD,(0,0,-.35),.045,1.1); box(steel(),(.14,0,.72),(.36,.07,.16),(0,14,0))
def stick(): tube(matte('a9713b'),[(0,0,0),(.03,0,.45),(-.03,0,.85),(.02,0,1.25)],.055,.05); tube(matte('a9713b'),[(0,0,.9),(.16,0,1.06)],.035,.025); ball(LEAF[0],(.20,0,1.11),(.09,.03,.05),(0,-30,0))
def blade(c,glow=0): L=.95; m=mat(c,.25,.35,glow); box(m,(0,0,.26+L/2),(.17,.05,L),bevel=.022); cone(m,(0,0,.26+L),.086,.005,.18,seg=4,bevel=0); box(gold(),(0,0,.22),(.44,.11,.09)); cyl('7a4527',(0,0,-.02),.05,.22); ball(gold(),(0,0,-.05),.075)
def crop(k):
    ball(matte('8a5a38'),(0,0,0),(.62,.16,.07))
    for i in range(7):
        x=(i-3)*.15; h=(.18,.42,.70)[k]; tube(matte(LEAF[i%3] if k<2 else 'e3b13f'),[(x,0,.02),(x+.02,0,h*.6),(x+.05*(1 if i%2 else -1),0,h)],.022)
        if k<2: ball(matte(LEAF[i%3]),(x+.05,-.02,h*.6),(.07,.02,.035),(0,-40,0),14)
        else: [ball(matte('f3c74d'),(x+.05*(1 if i%2 else -1)+(.03 if j%2 else -.03),-.01,h-.05+.05*j),(.035,.035,.05),seg=10) for j in range(5)]
def broom(): cyl(WOOD,(0,0,.32),.035,1.0); cone(matte('e3b13f'),(0,0,0),.26,.09,.38); ring('d9453c',(0,0,.30),.12,.03)
def net(): cyl(WOOD,(0,0,-.2),.035,.95); ring(gold(),(0,0,1.0),.26,.035,(90,0,0)); [tube('fffaf0',[(x,0,1-math.sqrt(max(0,.0625-x*x))),(x,0,1+math.sqrt(max(0,.0625-x*x)))],.008) for x in (-.16,-.08,0,.08,.16)]; [tube('fffaf0',[(-math.sqrt(max(0,.0625-z*z)),0,1+z),(math.sqrt(max(0,.0625-z*z)),0,1+z)],.008) for z in (-.16,-.08,0,.08,.16)]
def bone(): cyl('fbf3e0',(-.30,0,.3),.085,.60,(0,90,0)); [ball('fbf3e0',(s*.32,0,.3+q*.09),.115) for s in (-1,1) for q in (-1,1)]
HAND=[stick,lambda:blade('c98d4c'),lambda:blade('dfe6ee'),lambda:blade('ffd45a',.6),lambda:tool('axe'),lambda:tool('pick'),lambda:tool('hammer'),hoe,lambda:tool('basket'),lambda:(ball('d8403c',(0,0,.3),.3),ring('fff6e2',(0,0,.3),.285,.03,(20,20,0))),bone,lambda:tool('staff'),lambda:tool('wheat'),lambda:tool('pouch'),lambda:tube(matte('a9713b'),[(0,0,0),(.0,0,.7),(.06,0,1.5)],.035,.014),lambda:(lathe('fff3dc',[(0,0),(.20,.05),(.28,.24),(.22,.48),(.10,.64),(0,.68)],sub=2),[ball('e8504a',(x,-.24+abs(x)*.35,z),(.055,.03,.06)) for x,z in ((-.12,.2),(.08,.32),(-.04,.44),(.16,.16))]),lambda:crop(0),lambda:crop(1),lambda:crop(2),lambda:prism(gold(),star(.5),.18,(0,0,.5),bevel=.05),broom,net]
# dungeon.webp
GS='a69fb4'; GD='857d98'
def skull(at=(0,0,0),s=1): 
    with inside(group(at,18,s)): ball('f3ecd9',(0,0,.34),(.32,.31,.29)); box('f3ecd9',(0,-.12,.10),(.30,.24,.16),bevel=.05); [ball('2b2230',(s_*.12,-.27,.33),(.08,.06,.09)) for s_ in (-1,1)]; cone('2b2230',(0,-.31,.21),.035,.005,.06,seg=3,bevel=0); [box('2b2230',(x*.07,-.24,.08),(.015,.02,.09),bevel=0) for x in (-1,0,1)]
def crystals(c): m=mat(c,.08,0,.55); [cone(m,(x,y,0),r,r*.75,h*.7,(0,t,0),.0,6) and cone(m,(x+math.sin(math.radians(t))*h*.7,y,h*.7*math.cos(math.radians(t))),r*.75,.005,h*.3,(0,t,0),0,6) for x,y,r,h,t in ((0,0,.17,1.0,0),(-.26,-.05,.12,.65,-14),(.26,-.04,.13,.72,13),(-.10,-.20,.09,.40,-8),(.14,-.22,.08,.34,16))]
def pillar(h=1.6,broken=False):
    box(GS,(0,0,.08),(.62,.62,.16)); [cyl(GS if k%2 else GD,(0,0,.16+.24*k),.22,.235,bevel=.03) for k in range(2 if broken else 5)]
    if broken: rockpile((.42,-.10,0),.35,3,(GS,GD)); cyl(GS,(0,0,.64),.21,.16,(12,8,0))
    else: box(GS,(0,0,1.44),(.60,.60,.16))
def torch(): cone(WOOD,(0,0,0),.05,.10,.55); cyl('5b5468',(0,0,.50),.15,.14); ball('3a2a2e',(0,0,.63),(.12,.12,.05)); box('5b5468',(0,.12,.22),(.16,.05,.22))
def web(): [tube(mat('f1edf7',.5),[(0,0,1),(math.sin(a)*1.0,0,1-math.cos(a)*1.0)],.009) for a in (0,.39,.785,1.18,1.571)]; [[tube(mat('f1edf7',.5),[(math.sin(a)*r,0,1-math.cos(a)*r),(math.sin(a+.195)*r*.90,0,1-math.cos(a+.195)*r*.90),(math.sin(a+.39)*r,0,1-math.cos(a+.39)*r)],.007) for a in (0,.393,.785,1.178)] for r in (.3,.55,.82)]
def shrooms(): [(cone('f3ecd9',(x,y,0),.07*s,.055*s,.42*s),lathe(mat('37b8c4',.2,0,.3),[(0,.02),(.28*s,.0),(.27*s,.09*s),(.16*s,.21*s),(0,.25*s)],(x,y,.40*s)),[ball('e6fbff',(x+math.cos(a)*.17*s,y+math.sin(a)*.17*s,.40*s+.165*s),.034*s,seg=10) for a in (3.6,4.6,5.6,2.2)]) for x,y,s in ((0,0,1.15),(-.38,-.08,.75),(.36,-.10,.68))]
def statue(): box(GS,(0,0,.10),(.62,.50,.20)); box(GD,(0,0,.28),(.48,.40,.18)); lathe(GS,[(.24,.36),(.20,.70),(.13,.95),(0,.97)]); ball(GS,(0,0,1.10),.19); cone(GS,(0,0,1.22),.20,.02,.24); box(GS,(0,-.22,.62),(.05,.04,.50),bevel=.01); box(GS,(0,-.22,.76),(.22,.05,.05),bevel=.01)
def altar(): box(GS,(0,0,.18),(.95,.50,.36)); box(GD,(0,0,.42),(1.10,.62,.12)); box('b8343a',(0,-.02,.45),(.34,.66,.10)); prism('b8343a',[(-.17,0),(.17,0),(.17,-.24),(0,-.34),(-.17,-.24)],.03,(0,-.34,.46),bevel=.008); prism(gold(),star(.08),.05,(0,-.35,.32),bevel=.005); [(cyl('fff6e2',(s*.40,0,.48),.05,.20),ball(mat('ffb34a',.3,0,4),(s*.40,0,.73),(.03,.03,.055))) for s in (-1,1)]
def goldpile(): rng=random.Random(6); ball(gold(),(0,0,0),(.62,.42,.30)); [coin((math.cos(i*2.4)*.55*math.sqrt(i/30),math.sin(i*2.4)*.36*math.sqrt(i/30),.30-.27*i/30),.10,(rng.uniform(-30,30),rng.uniform(-30,30),0)) for i in range(30)]; [ball(mat(c,.05,0,.2),p,.09,seg=8) for c,p in (('e8443e',(.15,-.22,.27)),('35a6e8',(-.22,-.18,.25)),('41c47e',(.02,-.33,.17)))]
def stal(): [cone(matte(c),(x,0,1.0),.012,r,h,(180,0,0),0,9) for x,r,h,c in ()] ; [lathe(matte(c),[(0,1-h),(r*.25,1-h*.75),(r*.6,1-h*.35),(r,1.0),(0,1.0)],(x,0,0),seg=9) for x,r,h,c in ((-.34,.20,.62,GS),(0,.25,1.0,GD),(.34,.20,.72,GS))]
def ironbars(): [cyl('6e7482',(x*.17,0,0),.032,1.5) for x in range(-3,4)]; [box('5b6172',(0,0,z),(1.18,.09,.09)) for z in (.10,.75,1.40)]
def chain(): [ring('7c8498',(0,0,1.35-.13*k),.065,.022,(90,0,90*(k%2)),(1,1,1.3)) for k in range(9)]; ring('7c8498',(0,0,.12),.15,.035,(90,0,0))
def lily(): [cyl('5ea63e',(x,y,0),r,.035) for x,y,r in ((-.30,0,.28),(.28,-.10,.33),(.06,.20,.20))]; [ball('f59ac0' if k%2 else 'ffd3e2',(.28+math.cos(a)*.12,-.10+math.sin(a)*.10,.12),(.055,.055,.13),(-math.sin(a)*30,math.cos(a)*30,0)) for k,a in enumerate([k/9*math.tau for k in range(9)])]; ball(gold(),(.28,-.10,.12),.05)
def throne(): box(GD,(0,0,.10),(1.0,.75,.20)); prism(GS,arch(.80,1.55),.20,(0,.20,.15)); prism('b8343a',arch(.56,1.22),.24,(0,.19,.26)); box(GS,(0,-.05,.42),(.80,.55,.44)); box('b8343a',(0,-.08,.66),(.58,.46,.10),bevel=.045); [box(gold(),(s*.42,-.08,.74),(.13,.58,.12)) for s in (-1,1)]; [ball(gold(),(s*.42,-.36,.82),.08) for s in (-1,1)]; ball(mat('35a6e8',.05,0,.4),(0,.08,1.52),.09); prism(gold(),star(.17),.06,(0,.09,1.52),bevel=.01)
def coffin(): p=[(-.22,0),(.22,0),(.36,.95),(.20,1.30),(-.20,1.30),(-.36,.95)]; prism(GD,p,.30); prism(GS,[(x*.86,.07+z*.90) for x,z in p],.36); box(gold(),(0,-.19,.74),(.06,.04,.50),bevel=.01); box(gold(),(0,-.19,.84),(.26,.04,.06),bevel=.01)
PIECES=[pillar,lambda:pillar(broken=True),torch,lambda:([cyl('5b5468',(math.cos(a)*.18,math.sin(a)*.18,0),.03,.48,(math.sin(a)*14,-math.cos(a)*14,0)) for a in (.6,2.7,4.8)],lathe('5b5468',[(0,.44),(.26,.46),(.36,.64),(.30,.64),(0,.56)]),[ball(mat('ff7a2c',.4,0,2.5),(math.cos(a)*.16,math.sin(a)*.14,.62),.09,seg=10) for a in range(6)]),lambda:([tube('f3ecd9',[(-.5+.13*k,-.10+.05*(k%3),.05),(-.30+.13*k,.04-.06*(k%2),.06)],.035) for k in range(7)],skull((0,.10,.04),.62)),lambda:skull(s=1),web,lambda:crystals('4fa8f5'),lambda:crystals('ff7a35'),shrooms,lambda:barrel(0,0,.34,.80),lambda:(box('c08a50',(0,0,.35),(.70,.62,.70)),[box(BEAM,(0,-.32,z),(.74,.05,.09)) for z in (.06,.64)],[box(BEAM,(x,-.32,.35),(.09,.05,.66)) for x in (-.32,.32)],box(BEAM,(0,-.32,.35),(.80,.04,.08),(0,40,0))),coffin,statue,altar,goldpile,ironbars,chain,lambda:(cyl(gold(),(-.40,0,1.32),.035,.80,(0,90,0)),prism('b8343a',[(-.32,0),(.32,0),(.32,-1.0),(.16,-1.16),(0,-1.0),(-.16,-1.16),(-.32,-1.0)],.05,(0,0,1.30)),prism(gold(),star(.17),.09,(0,0,.82),bevel=.01)),lambda:(prism(GS,arch(1.15,1.50),.24),prism('a9683c',arch(.86,1.32),.30),[box('5b5468',(0,-.17,z),(.84,.04,.08),bevel=.015) for z in (.30,.92)],[box('7c4a2a',(x,-.155,.55),(.018,.02,1.1),bevel=0) for x in (-.2,0,.2)],ring(gold(),(.26,-.19,.60),.07,.02,(90,0,0))),lambda:(lathe('cf7a45',[(0,0),(.15,.0),(.32,.26),(.30,.42),(.13,.60),(.20,.68),(.16,.68),(.08,.60)]),ring('fff0d0',(0,0,.34),.315,.022)),lambda:(box(GD,(0,0,.03),(1.2,.34,.06)),[cone(steel(),(-.48+.16*k,(-.08 if k%2 else .08),.05),.075,.004,.36,bevel=0) for k in range(7)]),lily,throne,lambda:[ball(matte(LEAF[k%3]),((k-3)*.17,.04*(k%2),.02),(.17,.13,.10+.03*(k%2))) for k in range(7)],lambda:rockpile((0,0,0),1.1,11,(GS,GD,'948ca6')),stal,lambda:([cyl(matte('9a6540'),(math.cos(a)*.34,math.sin(a)*.24,.06),.07,.68,(0,90,math.degrees(a)+180),.02) for a in (.5,2.6,4.2)],[ball(matte('b5afb8'),(math.cos(a)*.46,math.sin(a)*.32,.05),(.10,.09,.075)) for a in [k/10*math.tau for k in range(10)]])]
