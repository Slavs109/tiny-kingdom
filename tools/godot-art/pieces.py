"""Hand tools, toys, crops and dungeon furniture. Drawn with cairo in the ink-and-gouache manner of the painted sheets."""
import cairocffi as C, numpy as np, cv2, os, math, random
from PIL import Image
A=os.path.join(os.path.dirname(__file__),'../../godot/art/')
INK=(.20,.12,.13); rng=np.random.default_rng(5)
def col(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
class Pen:
    def __init__(s,w,h): s.w,s.h=w,h; s.s=C.ImageSurface(C.FORMAT_ARGB32,w,h); s.c=C.Context(s.s); s.c.set_line_join(1); s.c.set_line_cap(1)
    def poly(s,pts,fill,lw=4,close=True,smooth=False):
        c=s.c
        if smooth:
            n=len(pts); c.new_path()
            for i in range(n):
                p0,p1,p2,p3=pts[i-1],pts[i],pts[(i+1)%n],pts[(i+2)%n]
                if i==0: c.move_to(*p1)
                c.curve_to(p1[0]+(p2[0]-p0[0])/6,p1[1]+(p2[1]-p0[1])/6,p2[0]-(p3[0]-p1[0])/6,p2[1]-(p3[1]-p1[1])/6,*p2)
        else:
            c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]
        if close: c.close_path()
        s.ink(fill,lw)
    def ink(s,fill,lw):
        c=s.c
        if fill is not None:
            if isinstance(fill,tuple) and isinstance(fill[0],tuple):
                x0,y0,x1,y1=c.path_extents(); g=C.LinearGradient(x0,y0,x0+(x1-x0)*.25,y1); g.add_color_stop_rgb(0,*fill[0]); g.add_color_stop_rgb(1,*fill[1]); c.set_source(g)
            else: c.set_source_rgba(*fill)
            c.fill_preserve() if lw else c.fill()
        if lw: c.set_source_rgb(*INK); c.set_line_width(lw); c.stroke()
    def oval(s,x,y,rx,ry,fill,lw=4):
        c=s.c; c.new_path(); c.save(); c.translate(x,y); c.scale(rx,ry); c.arc(0,0,1,0,7); c.restore(); s.ink(fill,lw)
    def rect(s,x,y,w,h,fill,lw=4,r=0):
        c=s.c; c.new_path()
        if r: 
            for (cx,cy,a) in [(x+w-r,y+r,-1),(x+w-r,y+h-r,0),(x+r,y+h-r,1),(x+r,y+r,2)]: c.arc(cx,cy,r,a*math.pi/2,(a+1)*math.pi/2)
            c.close_path()
        else: c.rectangle(x,y,w,h)
        s.ink(fill,lw)
    def line(s,pts,color,lw,ink=0):
        c=s.c
        for w,k in ([(lw+ink*2,INK)] if ink else [])+[(lw,color)]:
            c.new_path(); c.move_to(*pts[0]); [c.line_to(*p) for p in pts[1:]]; c.set_source_rgba(*k); c.set_line_width(w); c.stroke()
    def done(s,grain=.10):
        a=np.frombuffer(s.s.get_data(),np.uint8).reshape(s.h,s.w,4).astype(np.float32).copy(); al=a[...,3:]; rgb=np.where(al>0,a[...,2::-1]*255/np.maximum(al,1),0)
        n=cv2.GaussianBlur(rng.normal(size=(s.h,s.w)).astype(np.float32),(0,0),.8); m=cv2.resize(rng.normal(size=(s.h//9+2,s.w//9+2)).astype(np.float32),(s.w,s.h),interpolation=cv2.INTER_CUBIC)
        dark=(rgb.sum(-1)>230); k=1+(n*grain*1.2+m*grain*.34)*dark; return np.dstack([np.clip(rgb*k[...,None],0,255),al]).astype(np.uint8)
WOOD=(col('c98a4b'),col('8a5229')); IRON=(col('dfe4e6'),col('8b96a3')); GOLD=(col('ffd968'),col('d08a24')); STONE=(col('b9b2bd'),col('7d7489')); RED=(col('d9473f'),col('9c2430'))
def shaft(p,x=64,y0=30,y1=122,w=9): p.line([(x,y0),(x,y1)],WOOD[0],w,3); p.line([(x+2,y0+2),(x+2,y1-2)],WOOD[1],3)
def sword(blade,guard,glow=None):
    def f(p):
        if glow: 
            for r in (24,17,11): p.line([(64,16),(64,78)],(*glow,.17),r*2)
        p.poly([(64,4),(73,20),(71,86),(57,86),(55,20)],blade,4); p.line([(64,16),(64,82)],(1,1,1,.55),2.5)
        p.rect(42,84,44,9,guard,3.5,3); p.rect(59,93,10,20,WOOD,3.5,3); p.oval(64,117,7,7,guard,3.5)
    return f
def axe(p): shaft(p,64,12); p.poly([(68,16),(102,8),(110,32),(100,54),(68,44)],IRON,4,True,True); p.rect(56,14,16,30,(col('7a828e'),col('5b626d')),3.5,3)
def pick(p): shaft(p,64,18); p.poly([(10,42),(36,18),(64,12),(92,18),(118,42),(92,32),(64,28),(36,32)],IRON,4,True,True); p.rect(55,10,18,24,(col('7a828e'),col('5b626d')),3.5,3)
def hammer(p): shaft(p,64,30); p.rect(34,12,60,32,(col('a9b1bb'),col('6b7480')),4,6); p.rect(34,12,14,32,IRON,4,4)
def rod(p): p.line([(64,6),(60,60),(64,124)],WOOD[0],7,3)
def staff(p): shaft(p,64,34); p.oval(64,22,16,16,(col('9ff0ff'),col('3a7fd0')),4); p.oval(58,16,4,4,(1,1,1,.9),0); p.poly([(46,30),(54,46),(74,46),(82,30),(74,38),(54,38)],GOLD,3.5)
def basket(p): p.line([(28,64),(40,26),(88,26),(100,64)],WOOD[0],7,3); [p.oval(x,56,13,13,RED,3.5) for x in (42,64,86)]; p.poly([(18,60),(110,60),(98,114),(30,114)],WOOD,4); [p.line([(22+i*3,74+i*14),(106-i*3,74+i*14)],(*INK,.5),2.5) for i in range(3)]; [p.line([(34+i*15,62),(38+i*13,112)],(*INK,.35),2) for i in range(5)]
def ball(p): p.oval(64,64,46,46,RED,5); p.poly([(24,46),(60,60),(104,52),(108,64),(60,78),(20,62)],(col('fff2d8'),col('e8cfa8')),3.5,True,True); p.oval(48,36,8,6,(1,1,1,.8),0)
def bone(p): p.line([(36,64),(92,64)],col('fff3dc'),18,4); [p.oval(x,y,13,12,col('fff3dc'),4) for x,y in [(28,54),(28,75),(100,54),(100,75)]]; p.line([(34,64),(94,64)],col('fff3dc'),16)
def stick(p): p.line([(60,8),(66,48),(62,122)],WOOD[0],10,3.5); p.line([(65,46),(82,32)],WOOD[0],7,3); p.oval(86,28,8,5,(col('7cb342'),col('4d7f24')),3)
def hoe(p): shaft(p,64,18); p.poly([(56,10),(104,16),(108,34),(58,26)],IRON,4)
def broom(p): shaft(p,64,6,86); p.poly([(50,82),(78,82),(92,122),(36,122)],GOLD,4); [p.line([(56+i*8,90),(48+i*16,120)],(*INK,.5),2) for i in range(3)]
def wheat(p):
    for x,b in ((46,-6),(64,0),(82,6)): p.line([(64+b/2,124),(x,44)],col('d8a838'),5,2.5); [p.oval(x+dx*(9 if i<3 else 0),20+i*13,8,10,GOLD,3) for i in range(4) for dx in (-1,1)]
def sack(p): p.poly([(30,112),(22,74),(44,42),(84,42),(106,74),(98,112)],(col('e2c592'),col('a97f4b')),4,True,True); p.poly([(48,42),(42,22),(64,30),(86,22),(80,42)],(col('e2c592'),col('b98f57')),4); p.line([(46,43),(82,43)],col('a33b35'),6,2)
def net(p): shaft(p,64,58); p.oval(64,34,30,24,(.9,.9,.85,.35),6)
def egg(p): p.poly([(64,12),(98,62),(88,106),(64,116),(40,106),(30,62)],(col('ffe9c4'),col('d59a62')),5,True,True); [p.oval(x,y,r,r,(col('d9473f'),col('a83440')),0) for x,y,r in [(50,56,7),(78,72,9),(58,92,6),(70,36,5)]]
def bubble(p): p.oval(64,64,40,40,(.8,.95,1,.35),4)
def crop(k):
    def f(p):
        for x in (30,64,98):
            h=[26,54,92][k]
            for d in (-1,0,1):
                g=(col('86c440'),col('4f8f2a')) if k<2 else GOLD
                p.line([(x,120),(x+d*(8+h*.13),120-h*(1 if d==0 else .74))],g[0],5,2.5)
                if k==2: [p.oval(x+d*19+(0),120-h*(1 if d==0 else .74)+j*8,6,7,GOLD,2.5) for j in range(3)]
        p.line([(10,121),(118,121)],col('8a5a30'),9,0)
    return f
def spark(p): p.poly([(64+ (56 if i%2==0 else 20)*math.sin(i*math.pi/5),64-(56 if i%2==0 else 20)*math.cos(i*math.pi/5)) for i in range(10)],(col('fff7c8'),col('ffb52e')),5)
TOOLS=[stick,sword((col('d6a468'),col('9a6331')),WOOD),sword(IRON,GOLD),sword((col('fff3a6'),col('ff9d2f')),GOLD,col('ffb63a')),axe,pick,hammer,hoe,basket,ball,bone,staff,wheat,sack,rod,egg,crop(0),crop(1),crop(2),spark,broom,net]
sheet=np.zeros((1024,1024,4),np.uint8)
for i,f in enumerate(TOOLS):
    p=Pen(256,256); p.c.scale(2,2); p.c.translate(0,0); f(p); im=cv2.resize(p.done(.07),(200,200),interpolation=cv2.INTER_AREA); y,x=i//5*204,i%5*204; sheet[y:y+200,x:x+200]=im
Image.fromarray(sheet,'RGBA').save(A+'hand.webp',quality=92,method=6)

# ---- dungeon furniture, 256 by 256 cells, standing on the bottom edge
def stoneblock(p,x,y,w,h,k=0): p.rect(x,y,w,h,(tuple(min(1,v+k) for v in STONE[0]),tuple(v+k for v in STONE[1])),4,5); p.line([(x+7,y+7),(x+w-12,y+7)],(1,1,1,.28),3)
def pillar(p):
    stoneblock(p,70,222,116,30); [stoneblock(p,88,222-38*(i+1),80,38,[.02,-.03,.0,.03,-.02][i]) for i in range(5)]; stoneblock(p,72,10,112,24)
    p.poly([(92,120),(100,150),(94,196),(88,196),(88,120)],(col('8fae4b'),col('55782c')),0); p.line([(112,60),(120,84),(114,104),(126,128)],(*INK,.7),3)
def broken(p): stoneblock(p,70,222,116,30); [stoneblock(p,88,222-38*(i+1),80,38,[.02,-.03][i]) for i in range(2)]; p.poly([(88,146),(88,118),(108,128),(122,104),(140,122),(168,112),(168,146)],STONE,4); stoneblock(p,186,228,46,24,-.04); p.poly([(20,250),(28,226),(56,222),(64,250)],STONE,4)
def torch(p): p.poly([(104,152),(152,152),(138,250),(118,250)],WOOD,5); p.rect(98,140,60,22,(col('6b7480'),col('3e4550')),5,5); p.rect(108,196,40,12,(col('6b7480'),col('3e4550')),4,3)
def brazier(p): p.line([(98,170),(76,250)],col('4a4552'),9,3); p.line([(158,170),(180,250)],col('4a4552'),9,3); p.line([(128,170),(128,248)],col('4a4552'),9,3); p.poly([(58,118),(198,118),(176,176),(80,176)],(col('8f8798'),col('4f4859')),5,True); p.oval(128,118,70,15,(col('ff9d3c'),col('b9371d')),5)
def bones(p): 
    p.poly([(28,250),(60,214),(120,204),(190,210),(232,250)],(col('e9dcc0'),col('ab9470')),5,True,True)
    for a in range(9): x,y=44+a*21,232-10*math.sin(a*2.1); p.line([(x,y),(x+20*math.cos(a*1.7),y-14*math.sin(a*1.7))],col('fff3dc'),7,3)
    p.oval(120,196,28,25,(col('fff3dc'),col('d2bf98')),5); p.oval(110,196,7,8,INK,0); p.oval(130,196,7,8,INK,0); p.line([(112,214),(130,214)],INK,3)
def skull(p): p.oval(128,206,42,38,(col('fff3dc'),col('cdb88e')),5); p.rect(106,226,44,26,(col('fff3dc'),col('cdb88e')),5,6); p.oval(112,206,11,13,INK,0); p.oval(145,206,11,13,INK,0); p.poly([(128,216),(122,226),(134,226)],INK,0); [p.line([(x,232),(x,248)],INK,3) for x in (117,128,139)]
def web(p):
    c=(1,1,1,.62); pts=[(4,4+0),(250,8),(214,96),(150,160),(84,206),(8,244)]
    for q in pts[1:]: p.line([(4,4),q],c,2.6)
    for k in (.3,.5,.7,.92): p.line([(4+(x-4)*k,4+(y-4)*k-(6*k)) for x,y in pts[1:]],c,2.2)
def crystal(h1,h2):
    def f(p):
        for pts in ([(52,248),(40,176),(62,140),(88,180),(92,248)],[(150,248),(158,160),(188,120),(208,170),(202,248)],[(82,250),(84,110),(122,44),(158,112),(162,250)]):
            p.poly(pts,(col(h1),col(h2)),5); a,b=pts[2],pts[0]; p.line([a,((pts[1][0]+pts[3][0])/2,pts[1][1]+10),((pts[0][0]+pts[-1][0])/2,246)],(1,1,1,.45),4)
    return f
def shroom(p):
    for x,y,s in ((78,250,1.2),(150,250,1.7),(208,250,.9)): p.poly([(x-10*s,y),(x-7*s,y-46*s),(x+7*s,y-46*s),(x+10*s,y)],(col('f7ead0'),col('c9ad86')),4); p.poly([(x-38*s,y-44*s),(x-24*s,y-74*s),(x,y-84*s),(x+24*s,y-74*s),(x+38*s,y-44*s),(x,y-38*s)],(col('66e3d8'),col('2a7fa6')),5,True,True); [p.oval(x+a*s,y+b*s,5*s,4*s,(.92,1,1,.9),0) for a,b in ((-16,-58),(4,-68),(20,-54))]
def barrel(p): p.poly([(74,120),(64,184),(74,250),(182,250),(192,184),(182,120)],WOOD,5,True,True); p.oval(128,122,54,14,(col('a86f3a'),col('7a4a24')),5); [p.line([(68,y),(128,y+10),(188,y)],col('6b7480'),9,3) for y in (152,216)]
def crate(p): p.rect(56,130,144,120,WOOD,6,4); [p.line([(58,y),(198,y)],(*INK,.8),3.5) for y in (170,210)]; p.line([(66,242),(190,138)],col('a86f3a'),14,3.5)
def coffin(p): p.poly([(84,60),(172,60),(200,110),(178,250),(78,250),(56,110)],STONE,6); p.poly([(94,74),(162,74),(184,112),(166,236),(90,236),(72,112)],(col('a39bab'),col('6d6478')),4); p.line([(128,96),(128,190)],col('e2b551'),9,3); p.line([(104,122),(152,122)],col('e2b551'),9,3)
def statue(p): stoneblock(p,64,214,128,38); p.poly([(92,214),(84,130),(104,96),(152,96),(172,130),(164,214)],STONE,5,True,True); p.oval(128,72,30,32,STONE,5); p.poly([(98,56),(128,22),(158,56),(128,48)],STONE,5); p.line([(128,120),(128,214)],col('8b8396'),9,3); p.line([(108,136),(148,136)],col('8b8396'),8,3); p.oval(118,72,4,5,(.5,1,.9,1),0); p.oval(138,72,4,5,(.5,1,.9,1),0)
def altar(p): stoneblock(p,46,206,164,44); stoneblock(p,64,162,128,46,.02); stoneblock(p,40,136,176,28,.04); p.poly([(94,136),(162,136),(156,210),(142,200),(128,214),(114,200),(100,210)],RED,4); p.oval(128,176,12,12,GOLD,3); [ (p.rect(x-6,108,12,30,(col('fff6df'),col('e3cfa4')),3,2)) for x in (58,198)]
def gold(p):
    p.poly([(20,250),(56,206),(104,176),(150,170),(200,204),(238,250)],GOLD,5,True,True)
    for i in range(26): a=rng.random()*3.14; r=rng.random(); p.oval(128+92*r*math.cos(a),244-62*r*math.sin(a),13,8,GOLD,3)
    p.poly([(150,190),(162,160),(182,190),(166,206)],(col('ff8fa0'),col('c2264b')),4); p.poly([(84,200),(94,178),(110,198),(96,212)],(col('8fe9ff'),col('2b77c9')),4)
def bars(p): p.rect(34,16,188,234,(.09,.06,.11,1),0); [p.line([(50+i*31,16),(50+i*31,250)],col('7d8794'),11,3.5) for i in range(6)]; [p.line([(34,y),(222,y)],col('7d8794'),11,3.5) for y in (72,186)]
def chain(p): [p.oval(128,14+i*24,9,15,None,6) for i in range(8)]; p.line([(100,214),(100,240),(156,240),(156,214)],col('7d8794'),10,3); p.line([(128,196),(100,214),(156,214),(128,196)],col('7d8794'),8,3)
def banner(p): p.line([(58,14),(198,14)],col('b98142'),9,3); p.poly([(68,18),(188,18),(186,196),(166,180),(146,214),(126,186),(106,206),(86,178),(70,194)],RED,5); p.poly([(128,58),(150,92),(128,126),(106,92)],GOLD,4)
def door(p):
    p.c.new_path(); p.c.move_to(28,252); p.c.line_to(28,108); p.c.curve_to(28,-20,228,-20,228,108); p.c.line_to(228,252); p.c.close_path(); p.ink(STONE,6)
    p.c.new_path(); p.c.move_to(56,252); p.c.line_to(56,112); p.c.curve_to(56,20,200,20,200,112); p.c.line_to(200,252); p.c.close_path(); p.ink(WOOD,5)
    [p.line([(x,58),(x,250)],(*INK,.6),3.5) for x in (92,128,164)]; [p.line([(58,y),(198,y)],col('5f6874'),11,3) for y in (110,204)]; p.oval(180,160,9,10,GOLD,4)
def urn(p): p.poly([(96,140),(160,140),(150,156),(188,196),(166,250),(90,250),(68,196),(106,156)],(col('d98a4e'),col('94492a')),5,True,True); p.line([(76,190),(180,190)],col('f3d08a'),8,0); p.line([(80,206),(176,206)],INK,3)
def spikes(p): [p.poly([(18+i*46,250),(40+i*46,196-(i%2)*16),(62+i*46,250)],IRON,4) for i in range(5)]
def lily(p): [p.oval(x,y,rx,rx*.42,(col('7fcf6a'),col('3d8a4b')),4) for x,y,rx in ((74,226,48),(170,236,56))]; p.poly([(150,222),(140,196),(158,206),(170,186),(182,206),(200,196),(190,222)],(col('ffd0e4'),col('e277a8')),4)
def throne(p): p.poly([(70,250),(70,70),(96,30),(128,14),(160,30),(186,70),(186,250)],STONE,6); p.poly([(92,190),(92,84),(128,48),(164,84),(164,190)],RED,5); p.rect(56,186,144,34,GOLD,5,5); p.oval(128,86,13,13,(col('9ff0ff'),col('3a7fd0')),4)
def moss(p): p.poly([(8,252),(28,226),(66,232),(96,212),(134,228),(178,216),(214,232),(248,252)],(col('95bd4f'),col('4c7a30')),4,True,True)
def rock(p): p.poly([(16,252),(34,190),(86,150),(120,166),(166,128),(218,182),(242,252)],STONE,6); p.line([(86,152),(104,200),(86,250)],(*INK,.5),4); p.line([(166,130),(158,190),(184,250)],(*INK,.5),4)
def stal(p): [p.poly([(x-w,4),(x+w,4),(x+3,h),(x-3,h)],STONE,5) for x,w,h in ((46,34,120),(122,42,206),(200,36,150))]
def campfire(p): [p.line([(128-60*math.cos(a),246-10*math.sin(a)),(128+60*math.cos(a),226-10*math.sin(a))],WOOD[1],15,3.5) for a in (.1,.5,-.4)]; [p.oval(128+78*math.cos(a),242+10*math.sin(a),13,9,STONE,3.5) for a in np.linspace(.2,2.9,6)]
PROPS=dict(pillar=pillar,broken=broken,torch=torch,brazier=brazier,bones=bones,skull=skull,web=web,crystal=crystal('b6f4ff','3f79d8'),ember=crystal('ffd27a','d2381f'),shroom=shroom,barrel=barrel,crate=crate,coffin=coffin,statue=statue,altar=altar,gold=gold,bars=bars,chain=chain,banner=banner,door=door,urn=urn,spikes=spikes,lily=lily,throne=throne,moss=moss,rock=rock,stal=stal,campfire=campfire)
sheet=np.zeros((1024,2048,4),np.uint8)
for i,(k,f) in enumerate(PROPS.items()):
    p=Pen(256,256); f(p); y,x=i//8*256,i%8*256; sheet[y:y+256,x:x+256]=p.done(.09)
Image.fromarray(sheet,'RGBA').save(A+'dungeon.webp',quality=92,method=6); print(list(PROPS))
# soft light, one texture for every lamp, torch and spell
g=np.zeros((256,256,4),np.uint8); yy,xx=np.mgrid[0:256,0:256]; r=np.hypot(xx-127.5,yy-127.5)/127.5; g[...,:3]=255; g[...,3]=(np.clip(1-r,0,1)**2.1*255); Image.fromarray(g,'RGBA').save(A+'glow.png')

# ---- three rooms, wall and floor only; furniture is placed by the game
W,H=1410,740; FL=402
def room(kind):
    p=Pen(W,H); r=random.Random(kind); c=p.c
    pal={'crypt':('6d6480','3b3450','857a92','544a68'),'cavern':('8a7c8e','4a4260','8d8293','5a5070'),'temple':('4f7f86','234a5c','77a59c','35636c')}[kind]
    p.rect(-9,-9,W+18,FL+20,(col(pal[0]),col(pal[1])),0)
    if kind=='cavern':
        for lay in range(4):
            y=60+lay*96; pts=[(-20,y+r.randint(-20,20))]+[(x,y+r.randint(-38,38)) for x in range(80,W,110)]+[(W+20,y),(W+20,FL+10),(-20,FL+10)]
            k=.94-.13*lay+.2*(lay%2); p.poly(pts,(tuple(min(1,v*k*1.12) for v in col(pal[0])),tuple(v*k for v in col(pal[1]))),5)
        for _ in range(46): x,y=r.randint(0,W),r.randint(40,FL-20); p.line([(x,y),(x+r.randint(-26,26),y+r.randint(16,60)),(x+r.randint(-34,34),y+r.randint(50,94))],(*INK,.5),4)
        for _ in range(60): x,y=r.randint(0,W),r.randint(30,FL-20); p.oval(x,y,r.randint(6,20),r.randint(4,10),(1,1,1,.07),0)
    else:
        for row in range(9):
            h=46; off=(row%2)*48-60; x=off
            while x<W:
                w=r.choice([84,96,108,120]); k=r.uniform(.86,1.14)*(1.08-.045*abs(row-4)); q=tuple(min(1,v*k) for v in col(pal[0])); d=tuple(v*k*.82 for v in col(pal[0]))
                p.rect(x+2,row*h-10,w-4,h-4,(q,d),3.4,6)
                if r.random()<.2: p.line([(x+r.randint(12,w-20),row*h-4),(x+r.randint(20,w-14),row*h+12),(x+r.randint(12,w-20),row*h+30)],(*INK,.6),3)
                if r.random()<.55: p.line([(x+9,row*h-4),(x+w-26,row*h-4)],(1,1,1,.13),3)
                x+=w
        for i in range(5):                                         # arches
            x=62+i*292; w=196; top=74
            c.new_path(); c.move_to(x,FL+4); c.line_to(x,top+92); c.curve_to(x,top-26,x+w,top-26,x+w,top+92); c.line_to(x+w,FL+4); c.close_path()
            g_=C.LinearGradient(0,top,0,FL); g_.add_color_stop_rgb(0,*(v*.34 for v in col(pal[1]))); g_.add_color_stop_rgb(1,*(v*.72 for v in col(pal[1]))); c.set_source(g_); c.fill_preserve(); c.set_source_rgb(*INK); c.set_line_width(24); c.stroke_preserve(); c.set_source_rgb(*col(pal[2])); c.set_line_width(16); c.stroke()
            for a in np.linspace(math.pi,2*math.pi,9): p.line([(x+w/2+(w/2-9)*math.cos(a),top+72+80*math.sin(a)),(x+w/2+(w/2+9)*math.cos(a),top+72+92*math.sin(a))],(*INK,.8),3)
            if kind=='temple': p.oval(x+w/2,top+150,34,34,(.5,.95,.9,.25),4); p.poly([(x+w/2+30*math.cos(t),top+150+30*math.sin(t)) for t in np.linspace(0,6.283,7)],(.6,1,.92,.3),3)
    floor=(col(pal[2]),col(pal[3])); p.rect(-9,FL,W+18,H,floor,0)
    rows=[FL,428,462,508,568,644,H+20]                              # flagstones widen as they come nearer
    for a,(y0,y1) in enumerate(zip(rows,rows[1:])):
        n=15-a*1.5; w=W*1.3/n; vx=W/2; x=vx-w*n/2+(a%2)*w*.5-w
        while x<W+w:
            s0=(y0-FL+230)/(y1-FL+230); k=r.uniform(.88,1.13); q=tuple(min(1,v*k) for v in col(pal[2])); d=tuple(v*k for v in col(pal[3]))
            j=3; quad=[(vx+(x-vx)*s0+j,y0+j),(vx+(x+w-vx)*s0-j,y0+j),(vx+(x+w-vx)-j,y1-j),(vx+(x-vx)+j,y1-j)]
            p.poly(quad if kind!='cavern' else [(u+r.randint(-9,9),v+r.randint(-5,5)) for u,v in quad],(q,d),3.4)
            if r.random()<.24: p.line([(quad[0][0]+w*.3,y0+8),(quad[0][0]+w*.42,(y0+y1)/2),(quad[3][0]+w*.3,y1-8)],(*INK,.5),3)
            x+=w
    p.line([(0,FL),(W,FL)],INK,6)
    if kind=='temple':                                             # a still channel across the floor
        c.new_path(); c.move_to(-10,520); c.curve_to(300,488,560,556,860,520); c.curve_to(1080,496,1260,548,W+10,516); c.line_to(W+10,566); c.curve_to(1200,596,1060,548,860,572); c.curve_to(560,606,300,540,-10,572); c.close_path(); p.ink((col('5fd3cf'),col('1f7d95')),6)
    a=p.done(.10).astype(np.float32)[...,:3]
    yy,xx=np.mgrid[0:H,0:W]; v=1.22-.62*np.clip(np.hypot((xx-W/2)/(W*.62),(yy-H*.56)/(H*.8)),0,1.1)**2.3; foot=1-.42*np.exp(-np.abs(yy-FL)/16.)*(yy>FL); up=np.clip(.72+yy/420.,0,1)
    a*= (v*foot*up)[...,None]; return np.clip(a,0,255).astype(np.uint8)
rooms=[room(k) for k in ('crypt','cavern','temple')]
for k,a in zip(('crypt','cavern','temple'),rooms): Image.fromarray(a).save(A+'room_%s.webp'%k,quality=92,method=6)
v=np.zeros((1500,1800,3),np.uint8)+np.array([110,120,110],np.uint8)
def over(d,s): al=s[...,3:]/255.; d[:]=(d*(1-al)+s[...,:3]*al).astype(np.uint8)
over(v[:1024,:1024][:, :],np.asarray(Image.open(A+'hand.webp').convert('RGBA'))); 
q=cv2.resize(np.asarray(Image.open(A+'dungeon.webp').convert('RGBA')),(1536,768),interpolation=cv2.INTER_AREA); 
u=np.zeros((1240,1536,3),np.uint8)+np.array([110,100,120],np.uint8); over(u[:768],q)
for i,a in enumerate(rooms): u[790:790+269,i*512:i*512+512]=cv2.resize(a,(512,269),interpolation=cv2.INTER_AREA)
h=np.zeros((1024,1024,3),np.uint8)+np.array([110,150,110],np.uint8); over(h,np.asarray(Image.open(A+'hand.webp').convert('RGBA'))); Image.fromarray(h).resize((700,700)).save('/tmp/hand.png'); Image.fromarray(u).save('/tmp/dung.png')
