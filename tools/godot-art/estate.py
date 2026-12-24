"""The farm, the shops and the signs of everyday life: goat, goods, growing crops, furniture for the insides of buildings,
their walls and floors, and the small pictures the interface uses instead of words. Same hand as pieces.py.
usage: estate.py [preview folder]. Writes goat.webp, estate.webp, plants.webp, stations.webp and shell_*.webp"""
import os, sys, math, cv2, numpy as np
from PIL import Image
here=os.path.dirname(os.path.abspath(__file__)); src=open(here+'/pieces.py').read(); __file__=here+'/pieces.py'
exec(src[:src.index('TOOLS=[')])                       # the pen, the woods and metals and the hand tools
A=here+'/../../godot/art/'; PV=sys.argv[1] if len(sys.argv)>1 else None
def g(a,b): return (col(a),col(b))
def shine(p,x,y,rx,ry,k=.55): p.oval(x,y,rx,ry,(1,1,1,k),0)

# ---- the goat: a painted deer without its antlers and finery
def goat():
    im=np.asarray(Image.open(A+'wild.webp').convert('RGBA'))[768:1024,0:256].copy()
    ant=np.zeros((256,256),np.uint8); cv2.fillPoly(ant,[np.array([(60,0),(256,0),(256,48),(196,50),(190,56),(166,55),(158,58),(150,62),(140,58),(118,52),(60,52)])],1); im[ant>0]=0
    rug=np.zeros((256,256),np.uint8); cv2.fillPoly(rug,[np.array([(78,170),(92,112),(118,108),(131,128),(140,140),(130,184),(104,192),(84,180)])],1)
    hsv=cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV).astype(int); fancy=(rug>0)&(im[...,3]>200)
    dim=cv2.dilate(fancy.astype(np.uint8),np.ones((3,3)))>0; base=im[...,:3].copy(); base[(base.max(-1)<110)&(rug>0)]=(190,110,50); fill=cv2.inpaint(base,cv2.dilate(fancy.astype(np.uint8),np.ones((3,3)))*255,7,cv2.INPAINT_TELEA)
    fill=cv2.GaussianBlur(fill,(0,0),3).astype(np.float32)+cv2.GaussianBlur(rng.normal(size=(256,256,1)).astype(np.float32),(0,0),1.2)[...,None]*16
    im[fancy,:3]=np.clip(fill[fancy]*.35+np.array([188,112,52])*.65,0,255)
    r=im[...,:3].astype(np.float32); hsv=cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV); H,S,V=[hsv[...,i].astype(int) for i in range(3)]
    fur=(H<24)&(S>90)&(V>84)&(im[...,3]>120)
    y,x=np.mgrid[0:256,0:256]; keep=((x-168)**2/196+(y-89)**2/110<1)|((x-176)**2+(y-156)**2<170)|((y>216)&(V<150))
    fur&=~keep; l=r.mean(-1,keepdims=True); pale=np.clip(l*np.array([.62,.58,.52])+np.array([112,106,96]),0,255); im[...,:3]=np.where(fur[...,None],pale,r).astype(np.uint8)
    p=Pen(256,256)
    p.poly([(172,56),(166,34),(146,16),(118,12),(128,22),(148,34),(156,58)],g('d8c6a0','8d7a58'),4,True,True)
    p.poly([(190,58),(190,38),(174,18),(152,8),(160,20),(176,36),(178,58)],g('e6d6b2','a08c68'),4,True,True)
    for a,b in (((130,18),(126,25)),((142,20),(136,29)),((153,29),(146,37)),((162,41),(153,46)),((170,20),(163,27)),((180,31),(173,37)),((186,44),(177,48))): p.line([a,b],(*INK,.6),2.4)
    p.poly([(186,104),(204,104),(200,122),(192,136),(188,120)],g('f2ead9','b9a98e'),3.5,True,True)
    h=p.done(.07); a=h[...,3:]/255.; out=im.copy().astype(np.float32); out[...,:3]=out[...,:3]*(1-a)+h[...,:3]*a; out[...,3]=np.maximum(im[...,3],h[...,3]); return out.astype(np.uint8)

# ---- small pictures, 128 by 128
LEAF=g('86c440','4f8f2a'); CREAM=g('fff6de','e3c894'); CLAY=g('d98a4e','94492a')
def leaf(p,x,y,a,s=1,f=LEAF):
    c,d=math.cos(a),math.sin(a); q=lambda u,v:(x+(u*c-v*d)*s,y+(u*d+v*c)*s); p.poly([q(0,0),q(14,-11),q(34,-6),q(44,0),q(34,6),q(14,11)],f,3.2,True,True); p.line([q(4,0),q(36,0)],(*INK,.35),2)
def turnip(p): leaf(p,62,44,-2.0,.9); leaf(p,66,44,-1.1,.9); leaf(p,64,44,-1.55,1); p.poly([(64,40),(104,52),(104,84),(78,104),(66,122),(54,104),(24,84),(24,52)],g('c465b5','fff0dc'),4.5,True,True); shine(p,42,62,9,6)
def corn(p): p.poly([(64,8),(86,36),(86,84),(64,112),(42,84),(42,36)],GOLD,4.5,True,True); [p.oval(52+i*12,34+j*13,6,6,g('ffe27a','f0ad2c'),1.6) for i in range(3) for j in range(6)]; p.poly([(64,122),(26,96),(22,48),(40,72),(56,112)],LEAF,4,True,True); p.poly([(64,122),(102,96),(106,48),(88,72),(72,112)],LEAF,4,True,True)
def pumpkin(p): 
    for x,rx in ((30,24),(98,24),(46,26),(82,26),(64,24)): p.oval(x,76,rx,38,g('ff9f3a','d2601d'),4)
    p.poly([(56,42),(58,18),(74,12),(72,42)],g('7da243','4b6b28'),4); leaf(p,72,36,-.2,.9); shine(p,42,58,8,10,.4)
def berries(p): leaf(p,64,40,-2.7,.9); leaf(p,64,40,-.4,.9); [ (p.oval(x,y,20,20,g('5f7be8','2c3a9c'),4),p.oval(x-6,y-7,5,4,(1,1,1,.7),0),p.poly([(x-5,y-1),(x,y+5),(x+5,y-1)],(*INK,.5),0)) for x,y in ((44,64),(86,66),(64,94))]
def grapes(p): p.line([(64,8),(66,30)],WOOD[0],7,3); leaf(p,64,26,-.3,1); leaf(p,64,26,-2.8,.8); [p.oval(x,y,14,14,g('b06be0','6a2f9b'),3.5) for y,xs in ((44,(34,58,82,)),(64,(44,68,92)),(84,(56,80)),(104,(66,))) for x in xs]; [shine(p,x-4,y-5,4,3,.6) for x,y in ((34,44),(58,44),(82,44),(44,64),(68,64))]
def flax(p):
    for x,b in ((40,-10),(64,0),(88,10)):
        p.line([(64+b*.6,122),(x,40)],LEAF[1],4,2.2)
        for k in range(5): a=k*math.tau/5-1.5; p.oval(x+11*math.cos(a),32+(b!=0)*10+11*math.sin(a),8.5,8.5,g('9cc4ff','4a78d6'),2.6)
        p.oval(x,32+(b!=0)*10,5,5,GOLD,2)
    p.line([(46,92),(82,92)],col('d8a838'),7,2.5)
def sunflower(p): p.line([(64,60),(64,124)],LEAF[1],8,3); leaf(p,64,100,-.4,.9); leaf(p,64,108,-2.8,.9); [p.poly([(64+18*math.cos(a-.4),50+18*math.sin(a-.4)),(64+38*math.cos(a-.24),50+38*math.sin(a-.24)),(64+48*math.cos(a),50+48*math.sin(a)),(64+38*math.cos(a+.24),50+38*math.sin(a+.24)),(64+18*math.cos(a+.4),50+18*math.sin(a+.4))],GOLD,3) for a in [k*math.tau/10 for k in range(10)]]; p.oval(64,50,22,22,g('8a5229','4c2a18'),4); [p.oval(64+dx,50+dy,2.5,2.5,col('c98a4b'),0) for dx in (-9,0,9) for dy in (-9,0,9)]
def milkcan(spot,f):
    def d(p): p.poly([(36,120),(32,60),(46,44),(46,22),(82,22),(82,44),(96,60),(92,120)],f,4.5); p.rect(40,12,48,14,IRON,4,4); p.line([(34,72),(94,72)],(*INK,.5),2.5); p.line([(35,106),(93,106)],(*INK,.5),2.5); p.poly([(64,80),(75,92),(64,102),(53,92)],spot,3,True,True); shine(p,46,84,4,14,.5)
    return d
def wool(p): [p.oval(x,y,r,r*.92,CREAM,4) for x,y,r in ((34,80,24),(94,80,24),(50,56,24),(80,56,24),(64,88,30))]; p.oval(64,74,26,22,CREAM,0); p.line([(50,70),(58,62),(66,70),(60,78)],(*INK,.45),3); p.line([(74,82),(82,76),(88,86)],(*INK,.45),3)
def eggs(p): p.poly([(12,92),(116,92),(102,120),(26,120)],GOLD,4,True,True); [p.poly([(x,36+d),(x+17,66+d),(x+12,86+d),(x-12,86+d),(x-17,66+d)],f,4,True,True) for x,d,f in ((40,14,CREAM),(88,14,g('f7d3ac','cf9560')),(64,2,CREAM))]; [p.line([(14+i*17,96),(28+i*15,110)],col('b9812a'),4,1.5) for i in range(6)]
def flour(p): sack(p); p.oval(64,86,18,16,CREAM,3); p.line([(64,78),(64,96)],col('d8a838'),4,1.5); [p.oval(64+dx*6,80+i*6,4,5,GOLD,1.5) for i in range(3) for dx in (-1,1)]
def bowl(top,bits):
    def d(p): 
        [p.line([(46+i*16,40),(42+i*16,28),(50+i*16,18),(46+i*16,8)],(1,1,1,.7),4) for i in range(3)]
        p.poly([(14,62),(114,62),(98,108),(76,118),(52,118),(30,108)],CLAY,4.5,True,True); p.oval(64,60,50,15,top,4); [p.oval(x,y,8,5,f,2.4) for x,y,f in bits]
    return d
def loafcorn(p): p.poly([(16,96),(20,52),(40,40),(88,40),(108,52),(112,96)],g('ffd363','d98a24'),4.5,True,False); p.rect(12,92,104,16,WOOD,4,5); [p.line([(x,46),(x,92)],(*INK,.4),3) for x in (46,82)]; [p.oval(x,y,3.5,3,g('fff0a8','ffe27a'),0) for x,y in ((32,62),(62,56),(96,66),(70,78))]
def pie(f):
    def d(p): p.poly([(10,72),(118,72),(100,110),(28,110)],IRON,4.5); p.oval(64,68,54,24,g('e9b566','b9712c'),4.5); p.oval(64,65,42,16,f,3); [p.line([(64+x-20,54+abs(x)*.05),(64+x+16,78)],col('f0c27a'),6,2) for x in (-20,0,20)]; [p.line([(64+x+18,54),(64+x-18,78)],col('f0c27a'),6,2) for x in (-20,2,22)]
    return d
def jar(f,label):
    def d(p): p.rect(28,34,72,84,f,4.5,12); p.rect(24,14,80,24,g('e2574b','a32b34'),4.5,6); p.rect(40,62,48,36,CREAM,3,4); p.oval(64,80,11,10,label,2.6); shine(p,38,58,4,16,.6)
    return d
def bottle(f,label): 
    def d(p): p.poly([(50,8),(78,8),(78,42),(94,60),(94,120),(34,120),(34,60),(50,42)],f,4.5); p.rect(48,4,32,14,WOOD,3.5,3); p.rect(34,72,60,30,CREAM,3,0); p.oval(64,87,10,10,label,2.6); shine(p,44,66,4,12,.5)
    return d
def bolt(f,l): 
    def d(p): p.poly([(16,52),(92,30),(114,46),(114,86),(38,110),(16,94)],f,4.5); p.oval(27,74,14,24,l,4); p.oval(27,74,6,11,f,3); p.line([(40,56),(108,38)],(1,1,1,.4),4); p.line([(42,98),(110,76)],(*INK,.35),3); p.line([(62,50),(66,102)],col('e6ad59'),6,2.4)
    return d
def cheese(f,holes=True): 
    def d(p): p.poly([(12,70),(92,34),(116,58),(116,98),(12,108)],f,4.5); p.poly([(12,70),(92,34),(116,58)],tuple(tuple(min(1,v*1.12) for v in c) for c in f),4.5); [p.oval(x,y,r,r*.8,f[1],2.6) for x,y,r in ((40,90,8),(72,82,10),(98,88,6))] if holes else [p.line([(24+i*24,84),(36+i*24,98)],(*INK,.35),3) for i in range(4)]
    return d
def heart(f=g('ff6d7a','c4263f'),broken=False):
    def d(p):
        p.poly([(64,38),(82,18),(108,24),(114,52),(92,88),(64,114),(36,88),(14,52),(20,24),(46,18)],f,5,True,True); shine(p,40,40,10,7)
        if broken: p.line([(64,34),(52,54),(74,68),(58,84),(66,112)],INK,6)
    return d
def zzz(p): [p.line([(x,y),(x+s,y),(x,y+s),(x+s,y+s)],col('cfe4ff'),s*.22,4) for x,y,s in ((14,64,40),(60,34,30),(94,10,20))]
def cloud(face): 
    def d(p): [p.oval(x,y,r,r*.9,g('e6ecf5','a9b7cf'),4.5) for x,y,r in ((34,70,24),(94,70,24),(56,50,28),(82,54,24))]; p.rect(24,58,82,34,g('d5ddea','a9b7cf'),0,14); p.line([(30,93),(98,93)],INK,4.5); [p.oval(x,68,4.5,6,INK,0) for x in (52,78)]; p.line([(54,86),(65,79),(76,86)],INK,4); [p.line([(x,102),(x-5,120)],col('6fb7ee'),6,2.5) for x in (42,66,90)]
    return d
def angry(p): p.oval(64,66,48,46,g('ff8a5c','c93a2b'),5); p.line([(34,46),(56,58)],INK,6); p.line([(94,46),(72,58)],INK,6); p.oval(48,66,5,7,INK,0); p.oval(80,66,5,7,INK,0); p.line([(46,94),(56,86),(72,86),(82,94)],INK,5)
def smile(m):
    def d(p): p.oval(64,64,50,50,{2:g('ffe27a','f0a52c'),1:g('ffe9a8','d9b25c'),0:g('bcd0ee','6f8cc0')}[m],5); [p.oval(x,54,6,9,INK,0) for x in (46,82)]; p.line({2:[(40,76),(50,90),(64,95),(78,90),(88,76)],1:[(46,84),(82,84)],0:[(42,94),(52,84),(64,81),(76,84),(86,94)]}[m],INK,5.5); [p.oval(x,74,8,5,(1,.45,.4,.5),0) for x in (32,96)] if m else None
    return d
def cross(p): p.rect(12,12,104,104,CREAM,5,20); p.poly([(50,28),(78,28),(78,50),(100,50),(100,78),(78,78),(78,100),(50,100),(50,78),(28,78),(28,50),(50,50)],RED,4)
def drop(p): p.poly([(64,8),(98,64),(92,100),(64,118),(36,100),(30,64)],g('9fe0ff','2f86d6'),5,True,True); shine(p,48,76,7,14)
def bolt_(p): p.poly([(74,6),(26,72),(58,72),(46,122),(102,50),(70,50),(88,6)],GOLD,5)
def fire_(p): p.poly([(64,6),(84,36),(104,62),(100,98),(64,120),(28,98),(24,66),(40,48),(48,60)],g('ff7a3a','d02f22'),5,True,True); p.poly([(66,54),(84,82),(80,104),(64,112),(48,104),(46,84)],g('ffe98a','ffa32e'),0,True,True)
def lens(p): p.line([(80,80),(114,114)],WOOD[0],14,4); p.oval(52,52,38,38,(.72,.92,1,.55),9); p.oval(52,52,38,38,None,5); shine(p,38,38,9,7,.8)
def fist(p): p.rect(34,62,52,52,g('ffcf9f','d98f5c'),4.5,12); [p.rect(24+i*20,30+(i==0)*6,20,44,g('ffd9b0','e2a06c'),4,9) for i in range(4)]; p.rect(20,66,48,22,g('ffd9b0','e2a06c'),4,10); p.rect(34,104,52,18,RED,4,3)
def shield(p): p.poly([(64,8),(112,24),(108,76),(64,122),(20,76),(16,24)],g('6fa8dc','2f5b96'),5); p.poly([(64,24),(96,34),(92,72),(64,100)],g('8fc0ea','4a7cb8'),0); p.poly([(64,24),(32,34),(36,72),(64,100)],GOLD,0); p.poly([(64,8),(112,24),(108,76),(64,122),(20,76),(16,24)],None,5)
def scroll(p): p.rect(26,22,76,84,CREAM,4.5,0); p.rect(16,12,96,18,g('f0dcae','c79f63'),4.5,8); p.rect(16,98,96,18,g('f0dcae','c79f63'),4.5,8); [p.line([(38,y),(38+w,y)],(*INK,.6),4) for y,w in ((46,50),(60,40),(74,48))]
def bulb(p): p.poly([(64,8),(100,30),(98,66),(80,88),(48,88),(30,66),(28,30)],g('fff2a0','ffbe3a'),5,True,True); p.rect(48,86,32,28,IRON,4.5,5); p.line([(50,100),(78,100)],(*INK,.6),3); p.line([(54,84),(50,58),(64,66),(78,58),(74,84)],col('e07a1e'),4); shine(p,46,40,8,10)
def mask_(p): p.poly([(12,34),(64,26),(116,34),(108,78),(78,86),(64,72),(50,86),(20,78)],g('e477b4','93338a'),5,True,True); [p.oval(x,56,13,9,CREAM,3.5) for x in (40,88)]; [p.oval(x,56,5,6,INK,0) for x in (42,86)]; p.poly([(64,24),(54,4),(74,4)],GOLD,3.5)
def clover(p): [ (lambda w,c:(p.c.new_path(),p.c.move_to(34,108),p.c.curve_to(-4,8,132,8,94,108),p.c.set_source_rgb(*c),p.c.set_line_width(w),p.c.stroke()))(w,c) for w,c in ((36,INK),(25,col('9aa5b2')))]; [p.oval(x,y,4,4,INK,0) for x,y in ((26,82),(26,58),(40,38),(88,38),(102,58),(102,82))]; p.line([(38,50),(52,34)],(1,1,1,.6),4)
def boot(p): p.poly([(36,10),(78,10),(76,66),(112,84),(116,112),(30,112),(38,60)],g('b9743c','6d3d22'),5,True,False); p.rect(32,8,50,18,CREAM,4,5); p.line([(30,112),(116,112)],INK,8); p.line([(66,50),(80,46)],GOLD[0],4,1.5); p.line([(68,62),(84,58)],GOLD[0],4,1.5)
def paw(p): p.poly([(64,56),(94,84),(86,112),(64,106),(42,112),(34,84)],g('a86f4a','6d3d22'),5,True,True); [p.oval(x,y,12,16,g('a86f4a','6d3d22'),4.5) for x,y in ((22,58),(46,30),(82,30),(106,58))]
def clock_(p): p.oval(64,66,52,50,GOLD,5); p.oval(64,66,40,38,CREAM,4); p.line([(64,68),(64,40)],INK,6); p.line([(64,68),(84,78)],INK,6); p.oval(64,68,4,4,RED,2)
def pin(p): p.poly([(64,122),(26,62),(26,36),(46,12),(82,12),(102,36),(102,62)],RED,5,True,True); p.oval(64,44,20,20,CREAM,4)
def cart(p): p.poly([(10,42),(118,42),(104,86),(26,86)],WOOD,5); p.line([(16,58),(112,58)],(*INK,.6),3); p.line([(22,73),(108,73)],(*INK,.6),3); [ (p.oval(x,96,20,20,WOOD,5),p.oval(x,96,5,5,GOLD,2.5),[p.line([(x-15*math.cos(a),96-15*math.sin(a)),(x+15*math.cos(a),96+15*math.sin(a))],(*INK,.7),3) for a in (0,.8,1.6,2.4)]) for x in (38,92)]; [p.oval(x,34,14,12,f,3.5) for x,f in ((36,RED),(62,GOLD),(88,LEAF))]
def box(p): p.poly([(14,42),(64,20),(114,42),(64,64)],g('e2ae6c','c98a4b'),4.5); p.poly([(14,42),(64,64),(64,120),(14,96)],g('c98a4b','9a6331'),4.5); p.poly([(114,42),(64,64),(64,120),(114,96)],g('a86f3a','7a4a24'),4.5); p.line([(14,68),(64,92),(114,68)],(*INK,.7),3); p.line([(40,31),(90,53)],RED[0],8,2.5)
def grass_(p): [p.line([(x,120),(x+d,120-h)],LEAF[i%2],8,3) for i,(x,d,h) in enumerate(((30,-14,50),(46,-6,78),(62,0,96),(78,8,76),(94,16,56)))]; p.line([(16,121),(112,121)],col('8a5a30'),9,3)
def male(p): p.oval(50,78,32,32,None,18); p.oval(50,78,32,32,None,0); p.line([(50,78)],INK,0); [ (lambda w,c:(p.c.new_path(),p.c.arc(50,78,30,0,7),p.c.set_source_rgb(*c),p.c.set_line_width(w),p.c.stroke()))(w,c) for w,c in ((20,INK),(12,col('5aa2e8')))]; p.line([(74,54),(106,22)],col('5aa2e8'),12,4); p.line([(80,20),(108,20),(108,48)],col('5aa2e8'),12,4)
def female(p): [ (lambda w,c:(p.c.new_path(),p.c.arc(64,44,30,0,7),p.c.set_source_rgb(*c),p.c.set_line_width(w),p.c.stroke()))(w,c) for w,c in ((20,INK),(12,col('f27aa8')))]; p.line([(64,76),(64,118)],col('f27aa8'),12,4); p.line([(44,98),(84,98)],col('f27aa8'),12,4)
def up(p): p.poly([(64,10),(112,62),(84,62),(84,118),(44,118),(44,62),(16,62)],g('9be36a','3f9a3a'),5)
def check(p): p.line([(18,68),(50,102),(110,24)],col('7ad84f'),20,5)
def home_(p): p.rect(28,56,72,60,CREAM,5,0); p.poly([(8,64),(64,14),(120,64)],RED,5); p.rect(52,78,24,38,WOOD,4,3); p.rect(82,24,14,24,STONE,4)
def lock(p): [ (lambda w,c:(p.c.new_path(),p.c.arc(64,50,24,math.pi,0),p.c.line_to(88,66),p.c.move_to(40,50),p.c.line_to(40,66),p.c.set_source_rgb(*c),p.c.set_line_width(w),p.c.stroke()))(w,c) for w,c in ((20,INK),(11,col('b9c1ca')))]; p.rect(24,58,80,60,GOLD,5,10); p.oval(64,82,8,9,INK,0); p.line([(64,86),(64,102)],INK,7)
def moon_(p): p.poly([(74,8),(40,20),(20,58),(34,100),(76,118),(108,100),(80,94),(62,64),(70,32),(88,14)],g('fff6c8','f0c24e'),5,True,True); p.poly([(100,28),(105,42),(118,46),(105,51),(100,64),(95,51),(82,46),(95,42)],CREAM,3)
def sun_(p): [p.line([(64+38*math.cos(a),64+38*math.sin(a)),(64+54*math.cos(a),64+54*math.sin(a))],GOLD[0],9,3.5) for a in [k*math.tau/8 for k in range(8)]]; p.oval(64,64,32,32,GOLD,5); shine(p,54,52,8,6)
def talk(p): p.poly([(12,60),(24,24),(64,14),(104,24),(116,60),(104,90),(64,98),(52,98),(30,120),(34,92),(22,84)],CREAM,5,True,True); [p.oval(x,58,7,7,INK,0) for x in (42,64,86)]
def door_(p): p.c.new_path(); p.c.move_to(24,120); p.c.line_to(24,50); p.c.curve_to(24,-6,104,-6,104,50); p.c.line_to(104,120); p.c.close_path(); p.ink(STONE,5); p.c.new_path(); p.c.move_to(38,120); p.c.line_to(38,54); p.c.curve_to(38,14,90,14,90,54); p.c.line_to(90,120); p.c.close_path(); p.ink(g('ffcf6a','e07a1e'),4); p.poly([(38,120),(38,48),(62,30),(62,128)],WOOD,4); p.oval(56,84,4,4,GOLD,2)
def fox(p): p.poly([(14,16),(44,34),(84,34),(114,16),(110,66),(64,116),(18,66)],g('ff9a4a','d2601d'),5); p.poly([(18,66),(44,64),(64,116)],CREAM,3.5); p.poly([(110,66),(84,64),(64,116)],CREAM,3.5); [p.oval(x,62,6,8,INK,0) for x in (44,84)]; p.oval(64,110,8,7,INK,0)
def cap(k):
    def d(p): p.poly([(8,46),(64,18),(120,46),(64,74)],k,5); p.poly([(32,60),(64,76),(96,60),(96,92),(64,106),(32,92)],k,4.5); p.line([(108,50),(108,88)],GOLD[0],5,2); p.oval(108,92,7,9,GOLD,3)
    return d
def cradle(p): p.poly([(12,64),(28,46),(100,46),(116,64),(104,98),(24,98)],WOOD,5,True,False); p.poly([(30,64),(98,64),(92,86),(36,86)],g('bfe3f5','7ab3d8'),4); p.oval(50,52,17,16,g('ffdcb8','e2a878'),4); p.poly([(22,106),(64,120),(106,106)],None,8); p.line([(44,53),(48,53)],INK,3.5); p.line([(54,53),(58,53)],INK,3.5)
def cane(p): p.c.new_path(); 
def cane(p): [ (lambda w,c:(p.c.new_path(),p.c.move_to(76,122),p.c.line_to(76,40),p.c.curve_to(76,2,30,2,30,42),p.c.set_source_rgb(*c),p.c.set_line_width(w),p.c.stroke()))(w,c) for w,c in ((19,INK),(11,WOOD[0]))]
def coin(p): p.oval(64,64,50,50,GOLD,5); p.oval(64,64,36,36,g('ffe48a','e8a834'),3); p.poly([(44,80),(40,48),(54,60),(64,42),(74,60),(88,48),(84,80)],g('fff2b0','f5bd45'),3.5); shine(p,38,38,8,6)
def bag(p): sack(p)
def flourish(p): spark(p)
S=dict(wheat=wheat,turnip=turnip,corn=corn,pumpkin=pumpkin,berries=berries,grapes=grapes,flax=flax,sunflower=sunflower,
 milk=milkcan(g('8ec5ff','3f7fd6'),IRON),goatmilk=milkcan(LEAF,g('e9d9b8','b08a5a')),wool=wool,egg=eggs,flour=flour,loaf=None,stew=bowl(g('d9883a','a8501f'),((44,58,LEAF),(70,62,g('fff0dc','e3c894')),(86,56,RED))),
 cornbread=loafcorn,pie=pie(g('ff9f3a','d2601d')),jam=jar(g('8a63e0','43308f'),g('5f7be8','2c3a9c')),wine=bottle(g('4f7a4a','28452c'),g('b06be0','6a2f9b')),linen=bolt(g('f4ecd8','c8b48c'),CREAM),cloth=bolt(g('e2574b','9c2430'),g('ff8a78','c93a3b')),
 oil=bottle(g('ffe27a','e0a02a'),GOLD),cheese=cheese(g('ffd968','e8a22c')),goatcheese=cheese(g('fffaf0','d9cdb4'),False),
 heart=heart(),broken=heart(g('b7a4c4','6f5b85'),True),sleep=zzz,sad=cloud(0),angry=angry,happy=smile(2),fine=smile(1),low=smile(0),sick=cross,water=drop,energy=bolt_,fire=fire_,lens=lens,might=fist,guard=shield,wit=bulb,charm=mask_,luck=clover,
 speed=boot,paw=paw,time=clock_,pin=pin,cart=cart,box=box,grass=grass_,male=male,female=female,up=up,check=check,home=home_,lock=lock,moon=moon_,sun=sun_,talk=talk,enter=door_,fox=fox,learn=cap(g('4a6fc0','2a3f7a')),baby=cradle,elder=cane,coin=coin,hammer=hammer,deed=scroll,star=spark,hoe=hoe,basket=basket)
S.pop('loaf'); NAMES=list(S)
CELL=128; COLS=10; sheet=np.zeros((((len(S)+COLS-1)//COLS)*CELL,COLS*CELL,4),np.uint8)
for i,(k,f) in enumerate(S.items()):
    p=Pen(256,256); p.c.scale(1.86,1.86); p.c.translate(4.8,4.8); f(p); im=cv2.resize(p.done(.06),(124,124),interpolation=cv2.INTER_AREA); y,x=i//COLS*CELL,i%COLS*CELL; sheet[y+2:y+126,x+2:x+126]=im
Image.fromarray(sheet).save(A+'estate.webp',quality=93,method=6)

# ---- growing things, 128 cells, soil at the bottom: seedling, half grown, then each kind ripe
def bed(p): p.oval(64,118,52,9,g('8a5a30','5e3a1e'),0)
def sprouts(h,w): 
    def d(p): bed(p); [ (p.line([(x,118),(x,118-h)],LEAF[1],5,2.4),leaf(p,x,118-h*.8,-.6,w),leaf(p,x,118-h*.8,-2.5,w)) for x in (32,64,96)]
    return d
def bush(p,n,f,small):
    bed(p); [p.oval(x,y,r,r*.8,LEAF,4) for x,y,r in ((36,92,26),(92,92,26),(64,78,32))]; p.oval(64,90,34,20,LEAF[0],0); [small(p,x,y) for x,y in ((34,88),(56,70),(80,80),(98,92),(60,98),(42,104))[:n]]
def vine(p): 
    bed(p); [p.line([(x,120),(x,26)],WOOD[0],7,3) for x in (24,104)]; [p.line([(24,y),(104,y)],WOOD[1],4,2) for y in (36,66)]; [leaf(p,x,y,a,.75) for x,y,a in ((30,36,-.4),(56,34,-.2),(98,38,-2.8),(74,64,-.3),(36,66,.2))]
    for cx,cy in ((44,60),(78,54),(62,86)): [p.oval(cx+dx*9,cy+dy*9,7,7,g('b06be0','6a2f9b'),2.6) for dx,dy in ((-1,0),(0,0),(1,0),(-.5,1),(.5,1),(0,2))]
def ripecorn(p): bed(p); [ (p.line([(x,118),(x,22)],LEAF[1],7,3),leaf(p,x,92,-.7,.9),leaf(p,x,84,-2.4,.9),leaf(p,x,56,-.9,.8),leaf(p,x,50,-2.2,.8),p.poly([(x+4,72),(x+15,50),(x+20,70),(x+9,86)],GOLD,3,True,True)) for x in (34,86)]
def ripewheat(p): bed(p); [ (p.line([(x,118),(x+d,34)],GOLD[1],4,2),[p.oval(x+d+s*6,24+j*10,5.5,7,GOLD,2.2) for j in range(4) for s in (-1,1)]) for x,d in ((26,-4),(48,2),(70,-3),(92,3),(106,6))]
def ripeturnip(p): bed(p); [ (leaf(p,x,92,-2.2,.8),leaf(p,x,92,-1,.8),leaf(p,x,92,-1.6,.9),p.oval(x,104,17,13,g('c465b5','f6d8ea'),3.6)) for x in (28,64,100)]
def ripepumpkin(p): bed(p); [leaf(p,x,96,a,1.1) for x,a in ((20,-1.2),(108,-2),(64,-1.6),(40,-2.4),(90,-.8))]; [([p.oval(x+dx*r*.5,y,r*.62,r*.78,g('ff9f3a','d2601d'),3.4) for dx in (-1,1,0)],p.line([(x,y-r*.7),(x+3,y-r)],col('5f7f32'),6,2.4)) for x,y,r in ((38,100,20),(86,96,24))]
def ripeflax(p): bed(p); [ (p.line([(x,118),(x+d,40+h)],LEAF[1],3.6,2),[p.oval(x+d+7*math.cos(k*1.257),36+h+7*math.sin(k*1.257),5.5,5.5,g('9cc4ff','4a78d6'),1.8) for k in range(5)],p.oval(x+d,36+h,3.4,3.4,GOLD,1.4)) for x,d,h in ((20,-4,14),(38,0,2),(56,2,18),(74,-1,0),(92,3,12),(108,4,22))]
def ripesun(p):
    bed(p)
    for x,y,r in ((34,52,18),(92,40,21)): p.line([(x,118),(x,y)],LEAF[1],6,2.6); leaf(p,x,96,-.6,.8); leaf(p,x,88,-2.6,.8); [p.poly([(x+r*.6*math.cos(a-.4),y+r*.6*math.sin(a-.4)),(x+r*1.3*math.cos(a-.22),y+r*1.3*math.sin(a-.22)),(x+r*1.6*math.cos(a),y+r*1.6*math.sin(a)),(x+r*1.3*math.cos(a+.22),y+r*1.3*math.sin(a+.22)),(x+r*.6*math.cos(a+.4),y+r*.6*math.sin(a+.4))],GOLD,2.2) for a in [k*math.tau/9 for k in range(9)]]; p.oval(x,y,r*.72,r*.72,g('8a5229','4c2a18'),3)
PL=[sprouts(16,.45),sprouts(38,.8),ripewheat,ripeturnip,ripecorn,ripepumpkin,lambda p:bush(p,6,0,lambda p,x,y:(p.oval(x,y,8,8,g('5f7be8','2c3a9c'),2.6),p.oval(x-2.5,y-3,2,2,(1,1,1,.7),0))),vine,ripeflax,ripesun]
sheet=np.zeros((256,640,4),np.uint8)
for i,f in enumerate(PL): p=Pen(256,256); p.c.scale(2,2); f(p); y,x=i//5*128,i%5*128; sheet[y+1:y+127,x+1:x+127]=cv2.resize(p.done(.06),(126,126),interpolation=cv2.INTER_AREA)
Image.fromarray(sheet).save(A+'plants.webp',quality=93,method=6)

# ---- furniture, 256 cells standing on the bottom edge
BR=g('c9705a','8a3f35'); DK=g('7a4a24','4c2a18')
def bricks(p,x,y,w,h,f=BR): p.rect(x,y,w,h,f,5,4); [p.line([(x+3,y+j*22),(x+w-3,y+j*22)],(*INK,.35),2.5) for j in range(1,int(h/22)+1) if j*22<h-4]; [p.line([(x+18+i*36+(j%2)*18,y+j*22+2),(x+18+i*36+(j%2)*18,min(y+h-2,y+j*22+20))],(*INK,.35),2.5) for j in range(int(h/22)+1) for i in range(int(w/36)+1) if x+18+i*36+(j%2)*18<x+w-6 and y+j*22<y+h-6]
def oven(p): bricks(p,96,8,64,90); p.c.new_path(); p.c.move_to(22,252); p.c.line_to(22,150); p.c.curve_to(22,58,234,58,234,150); p.c.line_to(234,252); p.c.close_path(); p.ink(BR,6); [p.line([(30+i*4,236-i*26),(226-i*4,236-i*26)],(*INK,.3),2.5) for i in range(5)]; p.c.new_path(); p.c.move_to(72,226); p.c.line_to(72,176); p.c.curve_to(72,120,184,120,184,176); p.c.line_to(184,226); p.c.close_path(); p.ink(g('3a2028','1e1018'),6); p.rect(14,226,228,26,STONE,5,4)
def counter(p): p.rect(18,170,220,82,WOOD,6,4); p.rect(6,146,244,28,g('e2ae6c','b9783f'),6,6); [p.line([(x,178),(x,248)],(*INK,.45),3.5) for x in (73,128,183)]; [p.oval(x,212,8,8,GOLD,3) for x in (46,100,156,210)]
def shelf(p): p.rect(20,14,216,238,DK,6,4); [p.rect(30,24+i*74,196,64,g('5e3a22','3a2216'),4,0) for i in range(3)]; [p.rect(16,86+i*74,224,14,g('e2ae6c','b9783f'),4.5,3) for i in range(3)]; p.rect(12,6,232,16,g('e2ae6c','b9783f'),5,4)
def bed_(p): p.rect(10,120,22,132,WOOD,5,6); p.rect(224,150,22,102,WOOD,5,6); p.rect(26,190,204,44,WOOD,5,3); p.poly([(28,192),(30,162),(60,150),(228,168),(228,206),(28,206)],CREAM,5,True,False); p.poly([(88,150),(226,160),(232,212),(88,212)],g('5f8fd0','2f5490'),5,True,False); [p.line([(96+i*34,156+i*1.5),(94+i*34,210)],(1,1,1,.25),6) for i in range(4)]; p.poly([(34,158),(82,146),(86,172),(40,180)],g('ffffff','d9d4e4'),4,True,True)
def table(p): p.poly([(6,176),(30,156),(226,156),(250,176)],g('e2ae6c','c98a4b'),5); p.rect(6,174,244,18,WOOD,5,3); [p.rect(x,190,18,62,WOOD,5,2) for x in (26,212)]; p.line([(44,216),(212,216)],WOOD[1],8,3)
def stool(p): p.rect(76,186,104,20,g('e2ae6c','b9783f'),5,8); p.line([(92,206),(82,250)],WOOD[0],11,3.5); p.line([(164,206),(174,250)],WOOD[0],11,3.5); p.line([(128,206),(128,250)],WOOD[1],11,3.5)
def anvil(p): p.rect(74,196,108,56,DK,6,4); p.line([(78,214),(178,214)],col('8b96a3'),7,3); p.poly([(24,132),(60,128),(212,128),(232,140),(214,160),(166,166),(160,184),(176,198),(80,198),(96,184),(90,164),(56,152)],g('9aa5b2','4c5563'),6); p.line([(66,137),(206,137)],(1,1,1,.45),4)
def hearth(p): bricks(p,22,150,212,102,STONE); p.poly([(60,150),(196,150),(170,60),(170,8),(86,8),(86,60)],g('6d6478','453d50'),6); p.rect(54,128,148,30,g('3a2028','1e1018'),5,4); [p.oval(72+i*19,134,11,9,g('6a3a30','3a1c1c'),3) for i in range(7)]; p.line([(232,150),(250,130),(240,190)],DK[0],9,3)
def books(p): shelf(p); r=np.random.default_rng(3); [ (lambda x,h,c:p.rect(x,86+j*74-h,13,h,(col(c),tuple(v*.65 for v in col(c))),3,1))(34+i*15,int(38+r.integers(0,18)),['d9473f','3f7fd6','e6ad59','4f8f4a','8a6fd0','c98a4b'][r.integers(0,6)]) for j in range(3) for i in range(13) if r.random()>.1]
def desk(p): p.poly([(10,168),(36,142),(220,142),(246,168)],g('c98a4b','a86f3a'),5); p.rect(12,166,232,20,WOOD,5,3); p.rect(20,184,70,68,WOOD,5,2); p.rect(172,184,64,68,WOOD,5,2); [p.oval(x,216,6,6,GOLD,3) for x in (54,204)]; p.poly([(90,152),(150,148),(156,162),(92,164)],CREAM,3.5); p.line([(178,150),(196,112)],col('ffffff'),7,3); p.rect(168,144,20,16,(col('3a4a6a'),col('1e2a40')),3.5,3)
def altar_(p): p.rect(34,170,188,82,STONE,6,3); p.rect(20,146,216,28,g('d9d2dc','a39bab'),6,4); p.poly([(88,146),(168,146),(164,232),(128,216),(92,232)],g('fff6de','e6ad59'),4.5); [ (p.rect(x-7,106,14,42,CREAM,4,3),p.oval(x,96,6,10,g('ffe98a','ffa32e'),3)) for x in (46,210)]; p.line([(128,96),(128,146)],GOLD[0],12,4); [p.line([(128+30*math.cos(a),76+30*math.sin(a)),(128+44*math.cos(a),76+44*math.sin(a))],GOLD[0],7,3) for a in [k*math.tau/8 for k in range(8)]]; p.oval(128,76,26,26,GOLD,5)
def hay(p): p.poly([(16,252),(30,190),(70,160),(130,150),(196,162),(232,198),(242,252)],GOLD,6,True,True); [p.line([(40+i*17,240-(i%4)*14),(58+i*15,204-(i%3)*18)],col('b9812a'),4,1.5) for i in range(12)]
def press(p): p.rect(30,214,196,38,WOOD,6,4); p.poly([(62,214),(54,130),(202,130),(194,214)],WOOD,6); [p.line([(56,y),(200,y)],col('6b7480'),9,3) for y in (150,192)]; p.rect(38,28,22,190,DK,5,3); p.rect(196,28,22,190,DK,5,3); p.rect(24,16,208,26,WOOD,6,5); p.rect(118,38,20,82,IRON,5,2); [p.line([(119,50+i*14),(137,44+i*14)],(*INK,.7),3) for i in range(5)]; p.rect(74,112,108,22,WOOD,5,4)
def loom(p): [p.rect(x,20,20,232,WOOD,5,3) for x in (24,212)]; p.rect(16,24,224,20,WOOD,5,5); p.rect(16,196,224,22,WOOD,5,5); [p.line([(52+i*11,44),(52+i*11,196)],col('fff6de'),3) for i in range(15)]; p.poly([(48,128),(208,128),(208,196),(48,196)],RED,4); [p.line([(50,140+i*14),(206,140+i*14)],col('ffd968'),4) for i in range(4)]; p.rect(36,106,184,14,g('e2ae6c','b9783f'),4,4)
def cauldron(p): p.line([(52,250),(84,206)],INK,11); p.line([(204,250),(172,206)],INK,11); p.poly([(30,136),(226,136),(220,196),(182,234),(74,234),(36,196)],g('5b6470','2c313c'),6,True,True); p.oval(128,134,98,24,g('6b7480','4c5563'),6); p.oval(128,134,80,16,g('b06be0','6a2f9b'),4); [p.oval(x,y,r,r*.7,g('d9a6ff','a55fd6'),2.6) for x,y,r in ((104,132,9),(146,136,12),(128,128,6))]
def chest_(p): p.rect(28,170,200,82,WOOD,6,4); p.c.new_path(); p.c.move_to(28,172); p.c.curve_to(28,96,228,96,228,172); p.c.close_path(); p.ink(g('d99a55','9a6331'),6); [p.line([(x,118 if x!=128 else 114),(x,250)],GOLD[1],11,3) for x in (56,200)]; p.rect(112,156,32,38,GOLD,5,4); p.oval(128,172,5,6,INK,0)
def rack(p): p.rect(20,226,216,26,WOOD,6,4); p.rect(24,60,14,170,DK,4,2); p.rect(218,60,14,170,DK,4,2); p.rect(16,76,224,16,WOOD,5,4); p.rect(16,170,224,16,WOOD,5,4); [ (p.poly([(x,18),(x+8,36),(x+7,150),(x-7,150),(x-8,36)],IRON,4),p.rect(x-17,148,34,9,GOLD,3.5,3),p.rect(x-5,156,10,40,WOOD,3.5,2)) for x in (64,112,196)]; p.line([(154,24),(154,222)],WOOD[0],9,3); p.poly([(154,2),(168,32),(154,48),(140,32)],IRON,4)
def armor(p): p.line([(128,170),(128,248)],WOOD[0],12,4); p.poly([(76,250),(128,232),(180,250)],WOOD,5); p.poly([(78,92),(104,78),(152,78),(178,92),(168,176),(88,176)],IRON,6,True,False); p.oval(74,100,20,18,IRON,5); p.oval(182,100,20,18,IRON,5); p.poly([(98,66),(98,30),(128,12),(158,30),(158,66)],IRON,6,True,False); p.line([(104,46),(152,46)],INK,7); p.line([(128,84),(128,170)],(*INK,.4),3); p.poly([(128,12),(142,-2),(168,8),(150,20)],RED,4)
def millstone(p): p.rect(26,206,204,46,DK,6,4); p.oval(128,200,104,28,STONE,6); p.oval(128,166,86,24,g('d9d2dc','8f879a'),6); p.rect(42,164,172,22,g('b9b2bd','8f879a'),0); p.line([(42,166),(42,186)],INK,6); p.line([(214,166),(214,186)],INK,6); p.oval(128,164,86,24,g('e2dce6','a39bab'),5); p.rect(120,40,16,126,WOOD,5,3); p.poly([(84,96),(172,96),(152,142),(104,142)],WOOD,5)
def vat(p): barrel(p); 
def kegs(p): [ (p.oval(x,y,38,38,WOOD,6),p.oval(x,y,28,28,g('d99a55','a86f3a'),3),p.oval(x,y,5,5,DK,2),p.line([(x-26,y),(x+26,y)],(*INK,.35),3)) for x,y in ((68,212),(150,212),(110,146))]; p.rect(14,240,196,12,DK,4,3); p.line([(150,226),(150,240)],GOLD[0],8,3)
def pots(p): p.line([(20,36),(236,36)],DK[0],10,3.5); [ (p.line([(x,36),(x,60+d)],INK,4),p.poly([(x-24,64+d),(x+24,64+d),(x+18,104+d),(x-18,104+d)],f,5,True,False)) for x,d,f in ((58,0,g('e08a4a','a04a26')),(128,18,IRON),(198,4,g('e08a4a','a04a26')))]
def herbs(p): p.line([(20,30),(236,30)],DK[0],9,3.5); [ (p.line([(x,30),(x,52)],WOOD[0],4,1.5),[leaf(p,x,54,1.57+a,.9,f) for a in (-.5,0,.5)]) for x,f in ((50,LEAF),(102,g('c08adf','7a4aa8')),(154,LEAF),(206,g('e6ad59','a86f3a')))]
def scale_(p): p.rect(84,236,88,16,GOLD,5,4); p.rect(120,110,16,128,GOLD,5,3); p.line([(44,126),(212,112)],GOLD[0],10,3.5); [ (p.line([(x-26,y+46),(x,y),(x+26,y+46)],INK,3),p.poly([(x-34,y+46),(x+34,y+46),(x+18,y+64),(x-18,y+64)],GOLD,4.5)) for x,y in ((48,126),(208,114))]; p.oval(128,106,12,12,GOLD,4.5)
def board(p): p.rect(20,20,216,170,g('3f5a4a','2a3f35'),0,0); p.rect(20,20,216,170,None,14,4); p.rect(20,20,216,170,None,0); [p.line(q,(1,1,1,.8),5) for q in ([(48,96),(62,60),(76,96)],[(53,84),(71,84)],[(96,60),(96,96),(116,96),(118,80),(98,78),(114,70),(112,60),(96,60)],[(164,62),(146,62),(140,78),(148,94),(166,94)],[(48,130),(110,130)],[(48,150),(150,150)])]; [p.line([(20,y),(236,y)],WOOD[0],12,3.5) for y in (20,190)]; [p.line([(x,20),(x,190)],WOOD[0],12,3.5) for x in (20,236)]
def notice(p): [p.rect(x,60,18,192,WOOD,5,2) for x in (30,208)]; p.rect(20,56,216,126,g('d99a55','a86f3a'),6,4); p.poly([(4,62),(128,10),(252,62),(244,76),(12,76)],g('b04a3a','7a2a2a'),6); [(p.poly([(x,y),(x+w,y+d),(x+w-3,y+h),(x+2,y+h-d)],CREAM,3.5),[p.line([(x+8,y+14+i*9),(x+w-9,y+14+i*9)],(*INK,.5),2.5) for i in range(int((h-16)/9))],p.oval(x+w/2,y+5,5,5,f,2.4)) for x,y,w,h,d,f in ((38,88,48,58,3,RED),(98,94,56,50,-3,g('5aa2e8','2f5b96')),(166,86,46,64,2,GOLD),(60,140,60,36,2,LEAF),(132,146,54,32,-2,RED))]
def globe(p): p.line([(128,200),(128,240)],GOLD[1],10,4); p.oval(128,246,48,10,WOOD,5); p.oval(128,132,68,68,g('7fc4ea','2f6fb0'),6); p.poly([(90,96),(124,84),(140,110),(112,136),(86,126)],LEAF,3,True,True); p.poly([(144,142),(178,130),(180,160),(152,178)],LEAF,3,True,True); p.line([(60,132),(196,132)],(*INK,.3),3); shine(p,100,100,12,9)
def orb(p): p.poly([(74,250),(92,200),(164,200),(182,250)],GOLD,6,True,False); p.oval(128,140,70,70,g('b9a0ff','4a2f9b'),6); p.oval(128,140,50,50,(.75,.62,1,.3),0); shine(p,100,110,15,10,.8); p.poly([(140,130),(146,146),(162,152),(146,158),(140,174),(134,158),(118,152),(134,146)],CREAM,0)
def rugs(p): p.oval(128,226,122,26,RED,6); p.oval(128,226,96,18,None,4); p.oval(128,226,60,11,GOLD,4)
def window_(p): pass
def fork(p): shaft(p,64,40)
def stall(p): p.rect(18,30,16,222,DK,5,2); p.rect(222,30,16,222,DK,5,2); [p.rect(12,y,232,18,WOOD,5,4) for y in (110,164,218)]; p.rect(12,22,232,18,WOOD,5,4)
def throne_(p): throne(p)
def ledger(p): desk(p); [p.oval(200+i*8,138-j*7,12,5,GOLD,3) for i in range(1) for j in range(5)]
def crane_(p): p.line([(60,250),(60,20)],WOOD[0],16,5); p.line([(52,30),(214,30)],WOOD[0],14,5); p.line([(60,90),(120,30)],WOOD[1],10,4); p.line([(200,30),(200,120)],INK,5); p.rect(160,120,80,60,WOOD,5,3); p.line([(160,150),(240,150)],(*INK,.6),3); p.line([(200,120),(200,180)],RED[0],8,3)
def rocks_(p): rock(p); [p.poly([(x,y),(x+10,y-16),(x+20,y),(x+10,y+10)],f,3) for x,y,f in ((70,200,g('8fe9ff','2b77c9')),(130,180,GOLD),(180,214,g('ff8fa0','c2264b')))]
def cradle_(p): p.c.save(); p.c.translate(32,92); p.c.scale(1.5,1.34); cradle(p); p.c.restore()
F=dict(oven=oven,counter=counter,shelf=shelf,bed=bed_,table=table,stool=stool,anvil=anvil,hearth=hearth,books=books,desk=desk,altar=altar_,hay=hay,press=press,loom=loom,cauldron=cauldron,chest=chest_,rack=rack,armor=armor,millstone=millstone,kegs=kegs,pots=pots,herbs=herbs,scale=scale_,board=board,globe=globe,orb=orb,rug=rugs,stall=stall,crane=crane_,ore=rocks_,cradle=cradle_,notice=notice)
src2=src[src.index('# ---- dungeon furniture'):src.index('PROPS=dict(')]
exec(src2)
sheet=np.zeros((1024,2048,4),np.uint8)
for i,(k,f) in enumerate(F.items()): p=Pen(256,256); f(p); y,x=i//8*256,i%8*256; sheet[y:y+256,x:x+256]=p.done(.09)
Image.fromarray(sheet).save(A+'stations.webp',quality=92,method=6)

# ---- four rooms: 1410 by 740, floor from y 430. The panes are holes: the sky outside is drawn by the game.
def shell(kind):
    W_,H_=1410,740; p=Pen(W_,H_); wall,beam,floor={'timber':(g('f0dcb4','cfa978'),WOOD,g('b9783f','7a4a24')),'stone':(g('a9a2b2','746b80'),STONE,g('9a93a3','5f586c')),'plank':(g('b9783f','875227'),DK,g('a86f3a','6d3d22')),'fine':(g('5f86b8','3b5a8c'),GOLD,g('c9925a','8a5229'))}[kind]
    p.rect(-10,-10,W_+20,450,wall,0)
    r=np.random.default_rng(len(kind))
    if kind=='stone':
        for j in range(9): [ (lambda x,y,w,k:p.rect(x,y,w,46,(col('a9a2b2'),col('7f7690')) if k<.5 else (col('9a93a3'),col('736a82')),3.4,7))(i*118-60+(j%2)*58,j*48,116,r.random()) for i in range(14)]
    elif kind=='plank': [p.rect(i*94-20,-10,94,450,(col('b9783f'),col('8a5229')) if r.random()<.5 else (col('aa6c38'),col('7d4a25')),3.4,0) for i in range(16)]
    elif kind=='fine': [p.poly([(x,60+y),(x+16,84+y),(x,108+y),(x-16,84+y)],(1,.9,.6,.13),0) for x in range(40,1410,88) for y in range(0,330,110)]; p.rect(-10,330,1440,110,g('8a5a34','5e3a22'),5); [p.rect(20+i*118,346,98,76,g('9a6a3e','6d4527'),4,4) for i in range(12)]
    if kind in('timber',):
        [p.line([(x,0),(x,430)],beam[0],26,5) for x in (20,372,706,1040,1392)]; p.line([(0,210),(1410,210)],beam[1],20,5); [p.line([(x+16,420),(x+330,224)],beam[1],15,4.5) for x in (372,)]
    p.rect(-10,-14,1440,44,beam,6); p.rect(-10,412,1440,26,beam,5)
    for k in range(9): y0=438+k*k*4.0+k*4; y1=438+(k+1)**2*4.0+(k+1)*4; t=tuple(v*(1-.03*(8-k)) for v in floor[0]); p.rect(-10,y0,1440,y1-y0+2,(t,tuple(v*(1-.02*(8-k)) for v in floor[0 if k%2 else 1])),2.6,0)
    for k in range(9):
        y0=438+k*k*4.0+k*4; y1=438+(k+1)**2*4.0+(k+1)*4
        for i in range(9): x=((i*190+(k%2)*95+r.integers(-20,20))-705)*(1+k*.07)+705; p.line([(x,y0),(705+(x-705)*(1+.02*(k+1)),y1)],(*INK,.5),2.4)
    im=p.done(.07)
    q=Pen(W_,H_); holes=[(196,150),(1214,150)]
    for x,y in holes: q.rect(x-76,y-86,152,172,beam,7,12)
    fr=q.done(.06); a=fr[...,3:]/255.; im[...,:3]=(im[...,:3]*(1-a)+fr[...,:3]*a).astype(np.uint8)
    for x,y in holes: 
        m=np.zeros((H_,W_),np.uint8); cv2.rectangle(m,(x-58,y-68),(x+58,y+68),255,-1); im[...,3]=np.where(m>0,0,im[...,3])
    b=Pen(W_,H_)
    for x,y in holes: b.rect(x-58,y-68,116,136,None,6); b.line([(x,y-68),(x,y+68)],beam[0],8,3); b.line([(x-58,y),(x+58,y)],beam[0],8,3); b.rect(x-86,y+80,172,18,beam,5,4)
    fr=b.done(.05); a=fr[...,3:]/255.; im[...,:3]=np.where(im[...,3:]>0,im[...,:3]*(1-a)+fr[...,:3]*a,fr[...,:3]).astype(np.uint8); im[...,3]=np.maximum(im[...,3],fr[...,3])
    # darker towards the corners
    Y,X=np.mgrid[0:H_,0:W_]; v=1-.30*np.clip(((X-705)/800.)**2+((Y-360)/560.)**2-.25,0,1); im[...,:3]=(im[...,:3]*v[...,None]).astype(np.uint8); return im
for k in ('timber','stone','plank','fine'): s=shell(k); Image.fromarray(s).save(A+'shell_%s.webp'%k,quality=88,method=6)
gt=goat(); Image.fromarray(gt).save(A+'goat.webp',quality=95,method=6,exact=True)
open(here+'/../../godot/signs.gd','w').write('extends RefCounted\n## Written by tools/godot-art/estate.py: what lies where on estate.webp and stations.webp.\nconst SIGNS=%s\nconst STATIONS=%s\n'%(str(NAMES).replace("'",'"'),str(list(F)).replace("'",'"')))
if PV:
    def on(a,c=(150,190,140)): b=np.full(a.shape[:2]+(3,),c,np.uint8); k=a[...,3:]/255.; return (b*(1-k)+a[...,:3]*k).astype(np.uint8)
    Image.fromarray(on(np.asarray(Image.open(A+'estate.webp').convert('RGBA')))).save(PV+'/signs.jpg',quality=90)
    a=on(np.asarray(Image.open(A+'plants.webp').convert('RGBA'))); b=on(cv2.resize(gt,(256,256))); Image.fromarray(np.hstack([a,b])).save(PV+'/plants.jpg',quality=92)
    Image.fromarray(on(np.asarray(Image.open(A+'stations.webp').convert('RGBA'))[...,:])).resize((1536,768)).save(PV+'/stations.jpg',quality=90)
    Image.fromarray(np.vstack([np.hstack([on(np.asarray(Image.open(A+'shell_%s.webp'%k).convert('RGBA')),(140,200,240))[::2,::2] for k in r]) for r in (('timber','stone'),('plank','fine'))])).save(PV+'/shells.jpg',quality=90)
