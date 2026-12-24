"""Draws the townspeople: every head, outfit, arm and leg from nothing, as clean pieces that overlap at the joints.
usage: people.py [preview.jpg]   writes godot/art/folk_heads.webp, folk_bodies.webp and godot/folk.gd
Everything is laid out in a 256-pixel cell, looking right. Neck at (130,112), feet on y=244."""
import math,random,sys,os
import numpy as np
from PIL import Image
try: import cairocffi as cairo
except ImportError: import cairo
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,'../../godot/'); A=R+'art/'
S=3; UP=36; BIG=1.14; INK=(58,30,34)
SKINS=[(252,212,176),(226,168,122),(168,112,76),(136,90,64)]
HAIRS=[(222,172,84),(168,78,38),(98,58,36),(48,36,42),(206,204,206)]
CLOTH=[(190,58,52),(46,110,124),(84,130,64),(218,152,54),(112,74,136),(64,88,156),(196,106,72),(150,60,96)]
CREAM=(248,234,206); LEATHER=(134,84,50); DARK=(84,58,54); GOLD=(232,180,70); WHITE=(250,246,236)

def mix(a,b,k): return tuple(a[i]*(1-k)+b[i]*k for i in range(3))
def dark(c,k=.3): return mix(c,(56,20,58),k)
def lite(c,k=.3): return mix(c,(255,246,214),k)

class Pen:
    def __init__(s):
        s.im=cairo.ImageSurface(cairo.FORMAT_ARGB32,256*S,256*S); s.c=cairo.Context(s.im); s.c.scale(S,S); s.c.set_line_join(cairo.LINE_JOIN_ROUND); s.c.set_line_cap(cairo.LINE_CAP_ROUND)
    def ink(s,c,a=1.): s.c.set_source_rgba(c[0]/255,c[1]/255,c[2]/255,a)
    def curve(s,pts,closed=True,t=.5):
        """a smooth line through the points; a point (x,y,1) is a corner"""
        c=s.c; n=len(pts); P=lambda i:pts[i%n] if closed else pts[max(0,min(n-1,i))]
        c.move_to(*pts[0][:2])
        for i in range(n if closed else n-1):
            a,b,d,e=P(i-1),P(i),P(i+1),P(i+2); k=t/3*2
            u=(0,0) if len(b)>2 else ((d[0]-a[0])*k/2,(d[1]-a[1])*k/2); v=(0,0) if len(d)>2 else ((e[0]-b[0])*k/2,(e[1]-b[1])*k/2)
            c.curve_to(b[0]+u[0],b[1]+u[1],d[0]-v[0],d[1]-v[1],d[0],d[1])
        if closed: c.close_path()
    def oval(s,x,y,rx,ry,a=0):
        c=s.c; c.save(); c.translate(x,y); c.rotate(a); c.scale(rx,ry); c.new_sub_path(); c.arc(0,0,1,0,math.tau); c.close_path(); c.restore()
    def body(s,make,col,line=3.1,inside=None,soft=.30,edge=5,ink=None):
        """one solid thing: colour, shade below right, light above left, whatever is painted on it, then the ink line"""
        c=s.c; make(); x0,y0,x1,y1=c.path_extents(); c.save(); c.clip()
        s.ink(col); c.paint()
        g=cairo.LinearGradient(x0,y0,x0+(x1-x0)*.45,y1); d=dark(col,.55); l=lite(col,.55)
        g.add_color_stop_rgba(0,*[v/255 for v in l],soft*.8); g.add_color_stop_rgba(.42,*[v/255 for v in l],0); g.add_color_stop_rgba(.55,*[v/255 for v in d],0); g.add_color_stop_rgba(1,*[v/255 for v in d],soft)
        c.set_source(g); c.paint()
        if inside: inside()
        for dx,dy,q,a in ((-edge,-edge*.8,dark(col,.5),.34),(edge*.55,edge*.6,lite(col,.6),.32)):
            c.new_path(); c.rectangle(x0-30,y0-30,x1-x0+60,y1-y0+60); c.save(); c.translate(dx,dy); make(); c.restore(); c.set_fill_rule(cairo.FILL_RULE_EVEN_ODD); s.ink(q,a); c.fill(); c.set_fill_rule(cairo.FILL_RULE_WINDING)
        c.restore(); c.new_path()
        if line: make(); s.ink(ink or INK); c.set_line_width(line); c.stroke()
    def stroke(s,pts,col,w=2.,a=1.): s.curve(pts,False); s.ink(col,a); s.c.set_line_width(w); s.c.stroke()
    def fill(s,make,col,a=1.): make(); s.ink(col,a); s.c.fill()
    def out(s):
        a=np.ndarray((256*S,256*S,4),np.uint8,bytes(s.im.get_data())).astype(np.float32); a=a.reshape(256,S,256,S,4).mean((1,3))
        al=a[...,3:]; rgb=np.where(al>0,a[...,2::-1]*255/np.maximum(al,1e-3),0); rgb*=GRAIN[...,None]
        # colour runs on under the clear edge, so nothing shines at the rim
        rgb=np.where(al>0,rgb,np.array(INK)); return np.dstack([np.clip(rgb,0,255),al]).round().astype(np.uint8)
rng=np.random.default_rng(4)
def grain():
    g=np.zeros((256,256),np.float32)
    for n,k in ((16,.030),(48,.022),(128,.018)):
        q=Image.fromarray((rng.random((n,n))*255).astype(np.uint8)).resize((256,256),Image.BICUBIC); g+=(np.asarray(q,np.float32)/255-.5)*2*k
    return 1+g
GRAIN=grain()

# ---------------------------------------------------------------- heads
def face(p,sk,her,old=False,child=False,freckle=False,brow=None,ear=True):
    c=p.c
    if ear: 
        p.body(lambda:p.oval(97,78,9,11),sk,2.8,lambda:p.stroke([(94,74),(99,77),(97,84)],dark(sk,.35),1.8))
    jaw=[(89,64),(93,38),(122,22),(154,28),(172,52),(174,74),(168,93),(150,107),(126,109),(103,99),(92,84)]
    def skin():
        g=cairo.RadialGradient(127,90,1,127,90,13); 
        for x,y in ((123,91),(167,90)):
            g=cairo.RadialGradient(x,y,1,x,y,12); g.add_color_stop_rgba(0,.93,.36,.30,.42 if sum(sk)>420 else .30); g.add_color_stop_rgba(1,.93,.36,.30,0); c.set_source(g); c.paint()
        if freckle:
            for x,y in ((119,87),(125,85),(130,89),(163,86),(168,88)): p.fill(lambda:p.oval(x,y,1.3,1.2),dark(sk,.35),.8)
        if old:
            p.stroke([(118,84),(114,87),(113,91)],dark(sk,.4),1.6,.8); p.stroke([(137,96),(134,100)],dark(sk,.4),1.6,.8)
    p.body(lambda:p.curve(jaw),sk,3.1,skin,.22,4)
    b=brow or mix(INK,sk,.12)
    for x,w in ((133,5.0),(161,4.6)):
        p.fill(lambda:p.oval(x,73,w,8.2),INK); p.fill(lambda:p.oval(x+.4,76,w*.62,4.2),mix(INK,(150,84,50),.55))
        p.fill(lambda:p.oval(x+1.7,69.6,1.9,2.6),WHITE); p.fill(lambda:p.oval(x-1.6,77.5,1.0,1.2),WHITE,.8)
        if her: p.stroke([(x-w-.2,68),(x-w-3.4,65.6)] if x<150 else [(x+w,68),(x+w+2.6,66)],INK,2.0)
    p.stroke([(125,59.5),(132,57 if not old else 56),(139,59.5)],b,3.0 if not her else 2.3); p.stroke([(156,59.5),(162,57.4),(167,60)],b,3.0 if not her else 2.3)
    p.stroke([(150,80),(153.6,83.6),(149.6,85.2)],dark(sk,.45),2.0)
def mouth(p,sk,her=False,open_=False):
    p.stroke([(141,93),(148,97.2),(156,93)],mix(INK,(150,40,40),.35),2.4)
def grow(p):          # big heads, like everybody else in this world
    p.c.translate(130,UP+110); p.c.scale(BIG,BIG); p.c.translate(-130,-110)
def lids(sk,her):
    p=Pen(); grow(p)
    for x,w in ((133,5.0),(161,4.6)):
        p.fill(lambda:p.oval(x,72.6,w+2.0,10),sk); p.stroke([(x-5.4,73),(x,76.6),(x+5.4,73)],INK,2.6)
        if her: p.stroke([(x-5.4,73),(x-8,71)] if x<150 else [(x+5.4,73),(x+7.6,71.4)],INK,2.0)
    return p.out()
def locks(p,col,lines,w=2.4):
    for i,l in enumerate(lines): p.stroke(l,dark(col,.42) if i%3!=2 else lite(col,.45),w if i%3!=2 else w*.9,.75)
FR=[(86,72),(84,44),(100,20),(130,10),(160,17),(179,40),(178,60),(170,50),(158,42),(140,46),(124,52),(110,60),(104,76),(96,84)]   # a fringe swept to the right
def cap(p,h,pts=FR,lines=((( 96,66),(100,42),(118,24)),((112,56),(122,38),(144,26)),((138,44),(152,32),(166,34)),((104,52),(114,34),(130,22)))):
    p.body(lambda:p.curve(pts),h,3.1,lambda:locks(p,h,lines),.34)
def beard(p,h,big=False):
    pts=[(98,82),(104,88),(114,90),(126,89),(138,88),(148,86),(158,88),(168,88),(172,84),(172,98),(162,112),(148,124 if big else 116),(130,126 if big else 116),(110,112),(100,98)]
    p.body(lambda:p.curve(pts),h,2.8,lambda:locks(p,h,(((112,98),(118,106),(128,112)),((134,104),(138,112),(140,118)),((156,98),(154,106),(148,112)))),.3)
    p.stroke([(140,95),(147,98.6),(155,95)],mix(INK,(150,40,40),.4),2.4)
def tache(p,h):
    p.body(lambda:p.curve([(149,89),(158,87),(170,93),(176,89),(172,99),(160,99),(149,94),(138,99),(124,99),(119,89),(127,93),(139,87)]),h,2.5,None,.3,2)
def bow(p,x,y,col,k=1.):
    for q in ([(0,0),(-14,-11),(-19,-2),(-14,9)],[(0,0),(13,-12),(19,-3),(14,8)]): p.body(lambda:p.curve([(x+a*k,y+b*k) for a,b in q]),col,2.6,None,.35,3)
    p.body(lambda:p.oval(x,y,4.6*k,5*k),col,2.4,None,.3,2)

def head(name,sk,h,hat,seed):
    """returns (front, behind, lids)"""
    p=Pen(); b=Pen(); grow(p); grow(b); her=name in HER; child=False; fr=seed%3==0; back=False
    f=lambda **k: face(p,sk,her,freckle=fr,brow=dark(h,.35) if h[0]<200 or name in OLDIES else dark(h,.45),**k)
    if name in ('long','braid','pony','hood','flower'): back=True
    if name=='long':
        b.body(lambda:b.curve([(96,40),(82,74),(76,120),(70,158),(84,176),(108,172),(130,178),(150,164),(154,120),(150,60)]),dark(h,.12),3.1,lambda:locks(b,h,(((92,80),(86,120),(84,160)),((106,90),(102,130),(104,166)),((124,100),(124,140),(128,170)),((98,120),(94,150),(94,170)))))
        f(ear=False); mouth(p,sk,her); cap(p,h); p.body(lambda:p.curve([(98,62),(88,86),(84,108),(92,124),(100,108),(105,86),(108,66)]),h,2.9,lambda:locks(p,h,(((98,74),(93,94),(93,114)),))); bow(p,92,38,hat)
    elif name=='braid':
        for i in range(5): b.body(lambda:b.oval(88-i*2.5,104+i*15,12-i*1.0,10.5,.5 if i%2 else -.5),h,2.8,lambda:locks(b,h,(((82,98+i*15),(92,108+i*15)),)),.3,3)
        b.body(lambda:b.curve([(78,170),(84,170),(88,188),(76,190),(70,184)]),h,2.6); b.body(lambda:b.oval(80,170,6.5,4.5),hat,2.4,None,.3,2)
        f(); mouth(p,sk,her); cap(p,h)
        for x,y in ((104,24),(124,14),(146,14),(164,24)): 
            for a in range(5): p.fill(lambda:p.oval(x+4.2*math.cos(a*1.257),y+4.2*math.sin(a*1.257),3,3),WHITE)
            p.fill(lambda:p.oval(x,y,2.4,2.4),GOLD)
    elif name=='pony':
        b.body(lambda:b.curve([(94,34),(70,34),(54,58),(52,96),(62,128),(70,108),(84,84),(100,60)]),h,3.1,lambda:locks(b,h,(((84,44),(66,64),(62,104)),((92,50),(78,72),(70,100)),((74,42),(60,64),(57,90)))))
        f(); mouth(p,sk,her); cap(p,h); p.body(lambda:p.oval(92,40,6,9,.5),hat,2.6,None,.3,2)
    elif name=='flower':
        b.body(lambda:b.curve([(96,40),(80,72),(74,108),(84,132),(106,138),(126,132),(146,110),(150,60)]),dark(h,.1),3.1,lambda:locks(b,h,(((90,80),(84,108),(92,130)),((106,90),(104,114),(112,132)))))
        f(ear=False); mouth(p,sk,her); cap(p,h)
        for a in range(5): p.body(lambda:p.oval(104+9*math.cos(a*1.257),38+9*math.sin(a*1.257),6,6),hat,2.0,None,.2,2)
        p.body(lambda:p.oval(104,38,5,5),GOLD,2.0,None,.2,2)
    elif name=='bob':
        f(ear=False); mouth(p,sk,her)
        cap(p,h,[(84,98),(78,70),(84,38),(104,16),(134,9),(164,18),(181,42),(182,74),(178,88),(171,74),(168,54),(150,50),(130,52),(112,56),(110,80),(108,102),(94,106)],(((90,86),(90,56),(104,30)),((102,92),(102,60),(118,32)),((130,48),(140,30),(156,24)),((174,72),(172,48),(160,28))))
    elif name=='curls':
        f(ear=False); mouth(p,sk,her)
        for x,y,r in ((90,96,14),(82,76,15),(84,54,16),(96,34,17),(116,20,17),(138,17,17),(158,26,16),(173,44,14),(178,62,10),(104,50,12),(124,42,12),(144,38,11),(100,74,10)):
            p.body(lambda:p.oval(x,y,r,r*.94),h,2.8,lambda:p.stroke([(x-r*.5,y+r*.2),(x,y-r*.45),(x+r*.5,y+r*.1)],dark(h,.4),2,.7),.34,4)
        bow(p,112,16,hat,.8)
    elif name=='scarf':
        f(ear=False); mouth(p,sk,her)
        cap(p,h,[(104,66),(104,42),(124,30),(152,32),(172,46),(176,62),(166,56),(150,50),(132,54),(116,62)],(((112,56),(126,42),(146,40)),((140,48),(156,42),(168,50))))
        def dots():
            for x,y in ((92,40),(108,24),(130,16),(152,18),(84,62),(88,84),(98,56),(118,34)): p.fill(lambda:p.oval(x,y,3.4,3.4),lite(hat,.65),.95)
        p.body(lambda:p.curve([(98,108),(84,92),(78,64),(88,34),(112,13),(142,8),(168,20),(180,44),(164,34),(142,28),(120,36),(107,52),(104,78),(110,102)]),hat,3.1,dots,.34)
        p.body(lambda:p.curve([(98,104),(82,112),(72,126),(88,124),(100,114)]),hat,2.8,None,.3,3); p.body(lambda:p.curve([(102,106),(98,122),(102,136),(110,122),(110,108)]),hat,2.8,None,.3,3)
    elif name=='straw':
        f(); mouth(p,sk,her)
        p.body(lambda:p.curve([(98,60),(94,86),(88,104),(100,110),(108,92),(112,64)]),h,2.8,lambda:locks(p,h,(((102,70),(98,90)),)))
        straw=(236,196,110)
        def weave(a):
            for i in range(-6,22): p.stroke([(60+i*9,70),(76+i*9,0)],dark(straw,.3),1.2,.35); 
            for y in range(4,70,8): p.stroke([(50,y+6),(130,y),(210,y+6)],dark(straw,.3),1.2,.35)
        p.body(lambda:p.curve([(92,46),(98,18),(122,4),(146,6),(164,22),(168,46)]),straw,3.1,lambda:weave(0))
        p.body(lambda:p.curve([(91,44),(130,34),(169,44),(170,54),(130,46),(90,54)]),hat,2.6,None,.3,2)
        p.body(lambda:p.curve([(56,64),(74,50),(108,48),(130,46),(156,48),(190,52),(206,64),(190,68),(160,60),(130,58),(98,62),(72,72)]),straw,3.1,lambda:weave(1))
    elif name=='hood':
        b.body(lambda:b.curve([(92,60),(84,96),(82,124),(110,132),(150,130),(168,118),(160,70)]),dark(hat,.3),3.1)
        f(ear=False); mouth(p,sk,her); cap(p,h,[(104,70),(102,44),(124,32),(154,34),(172,50),(174,64),(160,54),(142,50),(124,58),(114,72)],(((110,60),(124,44),(146,42)),))
        p.body(lambda:p.curve([(98,112),(82,92),(74,62),(64,38),(88,26),(118,6),(150,8),(174,26),(186,52),(182,70),(172,48),(152,34),(126,34),(108,52),(104,80),(114,106)]),hat,3.1,lambda:(p.stroke([(84,44),(110,24),(140,18)],lite(hat,.4),2.4,.6),p.stroke([(90,88),(86,66),(94,46)],dark(hat,.4),2.4,.6)))
        p.stroke([(113,102),(107,80),(111,54),(128,38),(152,38),(170,51),(179,68)],GOLD,3.0)
    elif name=='granny':
        p.body(lambda:p.oval(92,22,19,17),h,3.0,lambda:locks(p,h,(((80,24),(92,14),(104,22)),((84,30),(94,22),(102,30)))))
        f(old=True); mouth(p,sk,her); cap(p,h,[(88,76),(84,46),(100,22),(130,12),(160,20),(178,42),(177,58),(162,42),(140,36),(120,42),(106,56),(100,78)])
        for x in (133,161): p.oval(x,74,11.5,11); p.ink(GOLD); p.c.set_line_width(2.6); p.c.stroke()
        p.stroke([(144.5,73),(149.5,73)],GOLD,2.6); p.stroke([(121.5,72),(104,68)],GOLD,2.6)
    elif name=='messy':
        f(); mouth(p,sk,her)
        cap(p,h,[(94,84),(80,76,1),(86,58),(74,46,1),(90,38),(88,18,1),(108,22),(116,2,1),(130,14),(146,0,1),(154,16),(174,14,1),(170,30),(188,38,1),(178,48),(182,66,1),(166,50),(160,62,1),(148,48),(138,62,1),(128,50),(116,66,1),(110,58),(104,78)],(((100,62),(98,42),(112,26)),((120,48),(122,30),(136,18)),((146,42),(152,28),(162,24)),((94,52),(100,36),(108,30))))
    elif name=='curly':
        f(); mouth(p,sk,her)
        for x,y,r in ((92,64,11),(90,46,14),(102,28,15),(122,17,16),(144,16,15),(163,27,14),(175,44,11),(112,40,12),(132,34,12),(152,38,11)):
            p.body(lambda:p.oval(x,y,r,r*.92),h,2.8,lambda:p.stroke([(x-r*.5,y+r*.2),(x,y-r*.4),(x+r*.5,y+r*.2)],dark(h,.4),2,.7),.34,4)
    elif name=='topknot':
        p.body(lambda:p.oval(118,8+3,14,11),h,2.9,lambda:locks(p,h,(((110,14),(118,6),(128,12)),)))
        f(); mouth(p,sk,her); cap(p,h,[(90,76),(86,46),(100,24),(128,14),(158,20),(177,42),(178,60),(166,44),(142,36),(118,40),(106,56),(102,76)],(((98,56),(106,36),(118,20)),((122,38),(126,26),(124,18)),((150,36),(140,24),(128,18)),((168,44),(154,28),(136,18))))
        p.body(lambda:p.oval(120,19,8,4),hat,2.3,None,.2,2)
        if seed%2: tache(p,h)
    elif name=='beret':
        f(); cap(p,h,[(92,82),(88,54),(104,38),(136,32),(166,38),(178,56),(170,58),(154,50),(130,54),(112,60),(104,80)]); tache(p,h)
        p.body(lambda:p.curve([(76,40),(72,20),(96,4),(132,0),(168,8),(188,26),(184,44),(160,40),(130,38),(100,44)]),hat,3.1,lambda:(p.stroke([(96,34),(104,18),(124,10)],lite(hat,.4),2.4,.6),p.stroke([(150,34),(160,22),(172,22)],dark(hat,.4),2.4,.6)),.36)
        p.stroke([(88,43),(110,41),(130,40),(158,42),(178,46)],dark(hat,.35),5); p.stroke([(130,0),(133,-4)],INK,4)
    elif name=='shaggy':
        f(ear=False); beard(p,h); cap(p,h,[(92,104),(80,88),(78,60),(82,34),(102,14),(132,6),(162,14),(180,36),(182,60),(172,66),(166,48),(152,58),(140,46),(126,60),(114,54),(108,76),(106,98)],(((90,86),(88,58),(100,32)),((100,90),(100,62),(112,38)),((122,50),(130,32),(144,20)),((160,46),(160,32),(150,20))))
    elif name=='fullbeard':
        f(); beard(p,h,True); cap(p,h,[(92,80),(86,52),(98,26),(126,13),(156,18),(177,40),(179,60),(164,44),(142,38),(120,44),(108,58),(102,78)])
    elif name=='band':
        f(); mouth(p,sk,her); cap(p,h,[(94,84),(82,72),(80,46),(94,22),(112,20),(124,6),(140,14),(156,8),(166,24),(182,32),(180,56),(168,50),(150,54),(134,48),(118,58),(106,62),(104,80)])
        p.body(lambda:p.curve([(84,52),(108,42),(140,38),(178,44),(181,53),(142,48),(110,53),(86,62)]),hat,2.7,None,.3,2)
        p.body(lambda:p.curve([(86,54),(70,58),(58,72),(74,72),(88,62)]),hat,2.6,None,.3,2); p.body(lambda:p.curve([(86,58),(76,74),(74,88),(86,78),(91,64)]),hat,2.6,None,.3,2)
    elif name=='feather':
        f(); mouth(p,sk,her); cap(p,h,[(94,90),(84,74),(88,50),(106,36),(140,32),(168,40),(179,56),(170,60),(152,52),(130,56),(112,64),(106,86)])
        p.body(lambda:p.curve([(98,24),(72,2),(44,-2+4),(34,20),(52,26),(76,34),(100,38)]),lite(CLOTH[(seed*3+1)%8],.35),2.7,lambda:p.stroke([(98,31),(74,18),(44,12)],INK,1.8,.6),.3,3)
        p.body(lambda:p.curve([(90,40),(92,16),(120,2),(152,6),(170,24),(172,42)]),hat,3.1)
        p.body(lambda:p.curve([(74,50),(92,38),(130,34),(172,38),(200,34),(196,48),(168,52),(130,46),(96,54)]),hat,3.1,None,.36); p.body(lambda:p.oval(100,36,5,5),GOLD,2.2,None,.2,2)
    elif name=='kerchief':
        f(); mouth(p,sk,her); cap(p,h,[(94,84),(86,68),(90,50),(110,40),(140,34),(168,42),(180,58),(168,58),(154,50),(136,60),(120,52),(108,66),(104,82)])
        p.body(lambda:p.curve([(84,56),(60,52),(44,30),(66,28),(84,18),(110,4),(142,2),(168,16),(180,40),(150,38),(118,42)]),hat,3.1,lambda:(p.stroke([(70,42),(94,30),(120,14)],lite(hat,.4),2.4,.6),p.stroke([(96,48),(120,30),(148,12)],dark(hat,.35),2.4,.5)),.34)
        p.body(lambda:p.curve([(82,54),(114,41),(150,37),(181,40),(183,49),(150,47),(116,52),(85,64)]),GOLD,2.7,None,.3,2)
    elif name=='cap':
        f(); mouth(p,sk,her); cap(p,h,[(94,86),(86,70),(90,50),(110,40),(140,36),(170,44),(178,58),(166,56),(148,54),(126,58),(110,64),(105,82)])
        p.body(lambda:p.curve([(84,50),(82,26),(104,6),(136,1),(164,12),(178,34),(178,44),(130,40)]),hat,3.1,lambda:(p.stroke([(130,2),(126,20),(128,40)],dark(hat,.4),2.2,.6),p.stroke([(104,8),(100,26),(104,44)],dark(hat,.4),2.2,.6),p.stroke([(156,8),(156,24),(158,42)],dark(hat,.4),2.2,.6)))
        p.body(lambda:p.curve([(140,40),(170,36),(196,46),(204,56),(184,54),(158,52),(140,50)]),dark(hat,.15),2.9,None,.3,3); p.body(lambda:p.oval(130,2+3,5,4),hat,2.4,None,.2,2)
    elif name=='bald':
        f(old=True); p.stroke([(112,30),(126,24),(140,24)],WHITE,4,.35)
        p.body(lambda:p.curve([(94,92),(82,84),(82,62),(92,50),(102,60),(104,78)]),h,2.8,lambda:locks(p,h,(((90,84),(90,70),(94,60)),)))
        beard(p,h,True); tache(p,h)
    return p.out(), b.out() if back else None, lids(sk,her)
HER=('scarf','straw','hood','long','curls','granny','braid','bob','pony','flower'); OLDIES=('granny','bald')
HEADS=['scarf','straw','hood','long','curls','braid','bob','pony','flower','messy','curly','topknot','beret','shaggy','fullbeard','band','feather','kerchief','cap','granny','bald']

# ---------------------------------------------------------------- outfits
def neck(p,sk): p.body(lambda:p.curve([(118,94,1),(142,94,1),(142,118),(146,128,1),(114,128,1),(118,118)]),sk,2.8,lambda:p.fill(lambda:p.oval(131,106,16,9),dark(sk,.4),.5),.2,2)
TOR=[(112,115),(130,119),(150,115),(166,121),(173,136),(170,158),(172,182),(176,204),(152,210),(130,211),(106,210),(86,204),(90,182),(92,158),(90,136),(97,121)]          # tunic
FAT=[(112,115),(130,119),(150,115),(167,121),(177,140),(182,166),(180,190),(174,206),(152,212),(130,213),(106,212),(86,206),(80,190),(79,166),(86,140),(96,121)]
LONG=[(112,115),(130,119),(150,115),(164,121),(169,138),(163,158),(170,182),(183,212),(188,230),(160,236),(130,238),(100,236),(72,230),(78,212),(91,182),(98,158),(92,138),(98,121)]    # dress
def buttons(p,x,ys,c=GOLD):
    for y in ys: p.body(lambda:p.oval(x,y,3.1,3.1),c,1.8,None,.2,1)
def belt(p,y=180,c=LEATHER,a=88,b=174,buckle=True):
    p.body(lambda:p.curve([(a,y-5,1),(130,y-1),(b,y-5,1),(b+1,y+5,1),(130,y+9),(a-1,y+5,1)]),c,2.6,None,.3,2)
    if buckle: p.body(lambda:p.curve([(124,y-5,1),(141,y-5,1),(141,y+11,1),(124,y+11,1)]),GOLD,2.2,lambda:p.fill(lambda:p.c.rectangle(128.5,y-1,8,8),c),.25,1.5)
def folds(p,c,ls,a=.6): 
    for l in ls: p.stroke(l,dark(c,.42),2.2,a)
HEM=(((104,196),(100,216),(98,232)),((130,194),(130,216),(131,234)),((154,196),(160,216),(164,230)))
def collar(p,c,big=False):
    p.body(lambda:p.curve([(110,112),(120,118),(130,122),(127,136 if big else 131),(106,128),(102,118)]),c,2.5,None,.25,2); p.body(lambda:p.curve([(152,112),(142,118),(130,122),(134,136 if big else 131),(156,128),(160,118)]),c,2.5,None,.25,2)
def kerchf(p,c): p.body(lambda:p.curve([(106,114),(130,121),(155,114),(160,122),(146,130),(132,142),(118,130),(101,122)]),c,2.7,None,.32,3)
def outfit(name,sk,c,c2,seed):
    p=Pen(); tail=None; t=Pen(); long_=False; B=p.body
    if name in ('cloak','trader','tabard'):
        q=c if name!='trader' else dark(c,.1)
        if name!='trader':
            t.body(lambda:t.curve([(108,112),(150,112),(166,134),(172,176),(178,224),(150,230),(116,232),(82,238),(58,232),(66,196),(80,156),(92,126)]),q if name=='cloak' else c2,3.1,lambda:folds(t,q,(((100,140),(86,186),(78,230)),((124,150),(116,196),(112,230)),((150,150),(152,196),(152,226)))),.4,6); tail=t.out()
    neck(p,sk)
    if name=='vest':
        B(lambda:p.curve(TOR),CREAM,3.1,lambda:folds(p,CREAM,(((130,140),(131,170)),)),.24)
        for s in (0,1):
            q=[(110,116),(118,124),(122,150),(120,196),(118,206,1),(88,204,1),(90,180),(93,158),(91,136),(98,121)] if not s else [(150,116),(143,124),(140,150),(142,196),(144,206,1),(174,204,1),(171,180),(169,158),(172,136),(164,121)]
            B(lambda:p.curve(q),c,2.8,lambda:folds(p,c,(((104,140),(102,170),(104,196)),) if not s else (((158,140),(158,170),(160,196)),)),.34,4)
        kerchf(p,c2); belt(p,186); 
    elif name in ('dress','apron','shawl'):
        long_=True
        def in_():
            folds(p,c,HEM); p.stroke([(74,226),(100,231),(130,233),(160,231),(187,225)],lite(c,.55) if name!='apron' else WHITE,5,.9)
        B(lambda:p.curve(LONG),c,3.1,in_,.36,6)
        if name=='dress':
            B(lambda:p.curve([(114,120),(130,126),(147,120),(150,140),(146,166),(130,170),(114,166),(110,140)]),CREAM,2.6,None,.25,3)
            for y in (136,146,156): p.stroke([(120,y),(141,y+6)],c2,2.4); p.stroke([(141,y),(120,y+6)],c2,2.4)
            belt(p,170,c2,97,165,False); collar(p,WHITE)
        elif name=='apron':
            B(lambda:p.curve([(113,128,1),(130,132),(148,128,1),(150,164),(166,190),(170,218),(150,224),(130,226),(108,224),(90,218),(94,190),(110,164)]),WHITE,2.8,lambda:(folds(p,WHITE,(((112,190),(108,220)),((146,190),(152,220))),.45),p.stroke([(94,212),(130,219),(168,212)],c2,2.6,.8)),.26,4)
            B(lambda:p.curve([(118,184,1),(144,184,1),(142,200),(131,203),(120,200)]),WHITE,2.2,lambda:p.stroke([(118,188),(144,188)],c2,2.2),.2,2); belt(p,168,c2,98,164,False); kerchf(p,c2) if seed%2 else collar(p,WHITE)
        else:
            belt(p,176,DARK,94,167,False)
            B(lambda:p.curve([(108,110),(130,118),(153,110),(172,124),(180,146),(172,160),(150,164),(130,186),(110,164),(88,160),(80,146),(90,124)]),c2,3.0,lambda:[p.stroke([(84+i*12,120+i%2*4),(100+i*8,160)],lite(c2,.4),2,.5) for i in range(8)],.36,5)
            for i,x in enumerate(range(90,174,9)): 
                y=[160,163,165,171,178,184,178,171,165,162][min(9,i)]; p.stroke([(x,y),(x-.5,y+7)],dark(c2,.3),3)
            B(lambda:p.oval(130,130,5,5),GOLD,2.2,None,.2,1.5)
    elif name=='host':
        B(lambda:p.curve(FAT),c,3.1,None,.34,6); collar(p,WHITE); buttons(p,130,(140,150))
        B(lambda:p.curve([(86,166,1),(130,172),(176,166,1),(178,196),(172,216),(130,221),(88,216),(82,196)]),WHITE,2.8,lambda:(folds(p,WHITE,(((106,180),(104,212)),((152,180),(156,212))),.45),p.stroke([(112,190),(120,194),(126,190)],dark(WHITE,.3),2,.6)),.28,5); belt(p,167,c2,82,179,False)
        B(lambda:p.curve([(146,172,1),(160,171,1),(162,200),(148,202)]),lite(c2,.4),2.3,lambda:[p.stroke([(144,y),(164,y-1)],c2,2.2) for y in (180,190)],.2,2)
    elif name=='builder':
        B(lambda:p.curve(TOR),CREAM if seed%2 else lite(c2,.4),3.1,None,.26)
        B(lambda:p.curve([(108,142,1),(153,142,1),(158,168),(173,180),(177,205),(130,212),(85,205),(89,180),(103,168)]),c,2.9,lambda:folds(p,c,(((130,184),(130,210)),)),.34,5)
        for q in ([(108,146),(103,128),(104,117)],[(153,146),(159,128),(158,117)]): p.stroke(q,INK,11.5); p.stroke(q,c,6.6)
        buttons(p,110,(147,)); buttons(p,151,(147,)); B(lambda:p.curve([(117,150,1),(145,150,1),(144,167),(131,170),(118,167)]),lite(c,.12),2.2,None,.2,2)
        p.stroke([(125,156),(127,141)],INK,6); p.stroke([(125,156),(127,142)],GOLD,3.4); belt(p,184); B(lambda:p.curve([(148,186,1),(168,184,1),(170,204),(150,207)]),LEATHER,2.5,lambda:p.stroke([(149,193),(169,191)],dark(LEATHER,.4),2),.3,3)
    elif name=='smith':
        B(lambda:p.curve(FAT),c,3.1,None,.34,6)
        B(lambda:p.curve([(106,132,1),(155,132,1),(160,160),(176,182),(178,218),(130,226),(82,218),(84,182),(100,160)]),LEATHER,3.0,lambda:(folds(p,LEATHER,(((108,190),(104,218)),((152,190),(156,216)))),p.stroke([(108,137),(130,139),(154,137)],lite(LEATHER,.3),2,.7)),.4,5)
        for q in ([(107,136),(102,118)],[(154,136),(160,118)]): p.stroke(q,INK,10); p.stroke(q,LEATHER,5.4)
        belt(p,180,DARK,82,179); B(lambda:p.curve([(94,192,1),(112,194,1),(111,210),(95,208)]),dark(LEATHER,.1),2.3,None,.3,2)
        p.stroke([(102,196),(104,178)],INK,6.4); p.stroke([(102,195),(104,179)],(196,204,214),3.6)
    elif name=='woods':
        def plaid():
            for x in range(86,182,15): p.stroke([(x,112),(x,214)],dark(c,.35),4,.45)
            for y in range(122,214,15): p.stroke([(76,y),(184,y)],dark(c,.35),4,.45); p.stroke([(76,y+6),(184,y+6)],lite(c,.5),1.4,.5)
        B(lambda:p.curve(TOR),c,3.1,plaid,.34,6); belt(p,182); 
        fur=(214,186,146); B(lambda:p.curve([(104,112),(116,120),(130,124),(146,120),(157,112),(168,118),(172,130),(156,134),(144,140),(130,142),(116,140),(104,134),(89,130),(94,118)]),fur,2.9,lambda:[p.stroke([(x,122+(x%7)),(x-3,131+(x%5))],dark(fur,.35),2,.7) for x in range(98,168,8)],.3,4)
    elif name=='trader':
        long_=False
        B(lambda:p.curve([(q[0],q[1]+(10 if q[1]>196 else 0)) for q in FAT]),c,3.1,lambda:folds(p,c,(((98,170),(94,212)),((164,170),(168,212)))),.36,6)
        B(lambda:p.curve([(118,120),(130,126),(144,120),(148,150),(150,214,1),(112,214,1),(114,150)]),lite(c2,.35),2.6,None,.28,3); buttons(p,131,(136,148,160))
        for x,x2 in ((112,108),(150,155)): p.stroke([(x+2,122),(x,160),(x2-1,220)],GOLD,4.2)
        B(lambda:p.curve([(82,170,1),(130,178),(179,170,1),(180,184,1),(130,192),(81,184,1)]),c2,2.7,None,.3,3); B(lambda:p.curve([(150,186),(162,184),(166,208),(152,212)]),c2,2.5,None,.3,2); kerchf(p,WHITE)
    elif name=='robe':
        long_=True
        def in_(): folds(p,c,HEM); p.stroke([(72,222),(100,228),(130,230),(160,228),(188,221)],GOLD,7,1); 
        B(lambda:p.curve([(q[0]+(0 if q[1]<150 else (4 if q[0]>130 else -4)),q[1]) for q in LONG]),c,3.1,in_,.38,6)
        B(lambda:p.curve([(121,121),(130,125),(141,121),(145,170),(148,236,1),(114,236,1),(117,170)]),lite(c2,.3),2.6,None,.28,3)
        for y in (190,208): p.fill(lambda:p.oval(131,y,4,4),GOLD)
        belt(p,172,c2,93,168,False); p.stroke([(122,178),(120,200)],INK,7); p.stroke([(122,178),(120,199)],c2,4); collar(p,c2,True)
    elif name=='doublet':
        B(lambda:p.curve(TOR),c,3.1,lambda:[p.stroke([(x,126),(x+(x-130)*.1,206)],lite(c,.35),3,.6) for x in (104,117,144,157)],.36,6); buttons(p,130,(138,150,162,174)); belt(p,186)
        B(lambda:p.curve([(148,188,1),(167,186,1),(168,204),(150,206)]),LEATHER,2.4,lambda:p.stroke([(149,195),(168,193)],dark(LEATHER,.4),2),.3,2); collar(p,WHITE,True)
    elif name=='tabard':
        steel=(170,180,194); B(lambda:p.curve(TOR),steel,3.1,lambda:[p.stroke([(x-3,y),(x,y+2.6),(x+3,y)],dark(steel,.4),1.5,.8) for y in range(118,212,7) for x in range(82+(y//7%2)*4,184,8)],.34,6)
        B(lambda:p.curve([(106,116),(130,122),(156,116),(160,140),(158,180),(162,220,1),(130,224),(100,220,1),(104,180),(102,140)]),c,3.0,lambda:(p.stroke([(103,214),(130,218),(159,214)],GOLD,4),),.36,5)
        # a clover for Clover Hollow
        for a in range(4): p.fill(lambda:p.oval(131+7*math.cos(a*1.571+.785),149+7*math.sin(a*1.571+.785),6.4,6.4),GOLD)
        p.stroke([(131,150),(134,166)],GOLD,3); belt(p,182); B(lambda:p.curve([(94,114),(130,122),(168,114),(174,126),(150,132),(130,134),(110,132),(88,126)]),steel,2.8,lambda:p.stroke([(98,122),(130,128),(164,122)],lite(steel,.6),2,.8),.34,3)
    elif name=='cloak':
        B(lambda:p.curve(TOR),lite(c2,.15),3.1,lambda:folds(p,c2,(((116,190),(114,208)),((148,190),(150,206)))),.34,5); belt(p,182)
        B(lambda:p.curve([(106,112),(130,120),(155,112),(172,122),(180,142),(160,146),(140,136),(130,132),(118,138),(100,150),(82,146),(90,122)]),c,3.0,lambda:folds(p,c,(((100,122),(94,142)),((162,122),(168,140)))),.36,4); B(lambda:p.oval(130,128,6,6),GOLD,2.4,None,.25,2)
    return p.out(),tail,long_
SLEEVE={'vest':CREAM,'dress':WHITE,'apron':'c','host':WHITE,'builder':None,'smith':'skin','woods':'c','trader':'c','robe':'c','doublet':'c','tabard':(170,180,194),'cloak':'c2','shawl':'c'}
def arm(sl,sk,near,name):
    """shoulder at (100,136) hand at (93,186), or shoulder at (171,146) hand at (177,196)"""
    p=Pen(); x,y=(100,136) if near else (171,146); hx,hy=(93,186) if near else (177,196); d=-1 if near else 1
    wide=name in ('robe',); puff=name in ('dress','doublet'); bare=sl=='skin'; roll=name in ('host','builder','vest')
    p.body(lambda:p.curve([(hx-9,hy-3),(hx-7,hy+8),(hx+2,hy+12),(hx+9,hy+6),(hx+9,hy-4),(hx+6,hy-20),(hx-6,hy-20)]),sk,2.9,lambda:(p.stroke([(hx+5,hy+1),(hx+8,hy+5)],dark(sk,.4),1.8)),.24,2.5)
    if roll or bare: p.body(lambda:p.curve([(x-10,y+16),(x+9,y+16),(hx+8,hy-8),(hx-7,hy-8)]),sk,2.9,None,.24,2.5)
    col=sk if bare else sl; end=hy-7 if not roll and not bare else hy-24; wd=9.5 if not wide else 16
    if bare: end=y+26
    c=sl if not bare else None
    mx=x+(hx-x)*(end-y)/(hy-y)
    if not bare:
        p.body(lambda:p.curve([(x,y-13),(x+11,y-8),(x+(15 if puff else 12),y+8),(mx+wd+1,end-10),(mx+wd+1,end),(mx,end+3),(mx-wd,end),(mx-wd-1,end-10),(x-(15 if puff else 12),y+8),(x-10,y-8)]),col,3.0,lambda:p.stroke([(x+2*d,y+8),(mx+3*d,end-8)],dark(col,.4),2,.5),.32,4)
        cuff={'dress':(0),'robe':GOLD,'trader':GOLD,'tabard':LEATHER,'doublet':WHITE,'woods':(214,186,146)}.get(name)
        if cuff or roll: p.body(lambda:p.curve([(mx-wd-1,end-6),(mx,end-4),(mx+wd+1,end-6),(mx+wd+1,end+2),(mx,end+5),(mx-wd-1,end+2)]),cuff or col,2.5,None,.25,2)
    else:
        p.body(lambda:p.curve([(x,y-13),(x+11,y-8),(x+13,y+6),(x+11,y+20),(x-11,y+20),(x-13,y+6),(x-10,y-8)]),sk,2.9,None,.24,4); p.body(lambda:p.curve([(hx-9,hy-20),(hx+8,hy-20),(hx+9,hy-7),(hx-9,hy-7)]),LEATHER,2.6,lambda:p.stroke([(hx-8,hy-14),(hx+8,hy-14)],GOLD,2),.3,2)
    return p.out()
def leg(x,trouser,boot,short):
    p=Pen(); 
    if short!=2: p.body(lambda:p.curve([(x-13,186,1),(x+13,186,1),(x+12,210),(x+10,226),(x-10,226),(x-12,210)]),trouser,2.9,lambda:p.stroke([(x+3,196),(x+2,220)],dark(trouser,.4),2,.5),.34,4)
    p.body(lambda:p.curve([(x-10,218),(x+9,218),(x+10,230),(x+20,234),(x+23,242),(x+18,245),(x-9,245),(x-12,240)]),boot,2.9,lambda:p.stroke([(x-10,241),(x+21,241.5)],dark(boot,.5),2.6,.8),.34,3)
    p.body(lambda:p.curve([(x-11,216),(x+11,216),(x+11,223),(x,225),(x-11,223)]),lite(boot,.22),2.4,None,.25,1.5)
    return p.out()

# ---------------------------------------------------------------- everything into two sheets
heads=[]; bodies=[]; seen={}
def store(lst,im,up=0):
    k=(id(lst),im.tobytes())
    h=hash(k)
    if h in seen: return seen[h]
    m=im[...,3]>4; ys,xs=np.nonzero(m); x0,x1,y0,y1=max(0,xs.min()-1),min(256,xs.max()+2),max(0,ys.min()-1),min(256,ys.max()+2)
    lst.append(im[y0:y1,x0:x1]); seen[h]=[len(lst)-1,int(x0),int(y0)-up]; return seen[h]
TONES=[(s,h) for s,hs in enumerate([[0,1,2,3,4],[0,1,2,4],[2,3,4],[2,3,4]]) for h in hs]
HO={}
for n,name in enumerate(HEADS):
    HO[name]={}
    for k,(s,h) in enumerate(TONES):
        if name in OLDIES and h!=4: continue
        a,b,l=head(name,SKINS[s],HAIRS[h],CLOTH[(k*5+n*3)%8],n*7+k)
        HO[name][(s,h)]=(store(heads,a,UP),store(heads,l,UP),store(bodies,b,UP) if b is not None else None)
BO={}
OUT=['vest','dress','apron','host','builder','smith','woods','trader','robe','doublet','tabard','cloak','shawl']
PANTS=[(92,72,64),(70,78,104),(116,86,58),(86,92,72)]; BOOTS=[(112,68,42),(78,52,46),(140,92,56)]
for n,name in enumerate(OUT):
    v=[]
    for s in range(4):
        for k in range(4):
            c=CLOTH[(k*2+n+s)%8]; c2=CLOTH[(k*2+n+s+3)%8]
            if name=='builder': c=[(70,98,150),(150,96,56),(96,120,78),(120,84,110)][k]
            if name=='tabard': c=CLOTH[[0,1,5,4][k]]
            if name=='woods': c=CLOTH[[2,0,3,1][k]]
            if name=='shawl': c=[(120,86,92),(96,108,120),(128,110,84),(92,84,116)][k]
            im,tail,long_=outfit(name,SKINS[s],c,c2,k)
            sl=SLEEVE[name]; sl={'c':c,'c2':lite(c2,.15)}.get(sl,sl) if isinstance(sl,str) and sl!='skin' else sl
            if name=='builder': sl=CREAM if k%2 else lite(c2,.4)
            v.append([s,store(bodies,im),store(bodies,arm(sl,SKINS[s],True,name)),store(bodies,arm(sl,SKINS[s],False,name)),store(bodies,tail) if tail is not None else None])
    legs=[]
    for i,x in enumerate((112,148)):
        im=leg(x,PANTS[n%4],BOOTS[n%3],2 if name in ('robe',) else 0); legs.append(store(bodies,im)+[x,192 if name not in ('dress','apron','robe','shawl') else 204,i])
    BO[name]={'legs':legs,'v':v}
def shelf(lst,W):
    idx=sorted(range(len(lst)),key=lambda i:-lst[i].shape[0]); at={}; x=y=h=0
    for i in idx:
        p=lst[i]
        if x+p.shape[1]+2>W: x=0; y+=h+2; h=0
        at[i]=(x,y); x+=p.shape[1]+2; h=max(h,p.shape[0])
    q=np.zeros((y+h+2,W,4),np.uint8); q[...,:3]=INK
    for i,(a,b) in at.items(): p=lst[i]; q[b:b+p.shape[0],a:a+p.shape[1]]=p
    return q,at
HS,ha=shelf(heads,2048); BS,ba=shelf(bodies,2048); print('heads',HS.shape,'bodies',BS.shape)
if '--dry' not in sys.argv:
    Image.fromarray(HS).save(A+'folk_heads.webp',quality=95,method=5,exact=True); Image.fromarray(BS).save(A+'folk_bodies.webp',quality=95,method=5,exact=True)
    spot=lambda e,l,at:[*at[e[0]],l[e[0]].shape[1],l[e[0]].shape[0],e[1],e[2]]
    with open(R+'folk.gd','w') as f:
        f.write('extends RefCounted\n## Written by tools/godot-art/people.py. Every rect: atlas x, y, w, h, place x, y.\nconst GOODS=["bread","mug","purse","book","flowers","apples","lantern","ring"]\n## tone: [head, closed eyes, hair behind (on the sheet of bodies)]\nconst HEADS={\n')
        for n,h in HO.items(): f.write('\t"%s":{%s},\n'%(n,','.join('"%d%d":[%s,%s,%s]'%(s,c,spot(a,heads,ha),spot(l,heads,ha),spot(b,bodies,ba) if b else []) for (s,c),(a,l,b) in h.items())))
        f.write('}\n## v: [skin, body, near arm, far arm, cape behind]\nconst BODIES={\n')
        for n,t in BO.items(): f.write('\t"%s":{"legs":%s,"v":[%s]},\n'%(n,[spot(l,bodies,ba)+l[3:] for l in t['legs']],','.join('[%d,%s,%s,%s,%s]'%(s,spot(b,bodies,ba),spot(a,bodies,ba),spot(q,bodies,ba),spot(z,bodies,ba) if z else []) for s,b,a,q,z in t['v'])))
        f.write('}\n')
pre=[a for a in sys.argv[1:] if a.endswith('.jpg')]
if pre:
    def over(d,e,l,dx=0,dy=0):
        p=l[e[0]]; x,y=int(e[1]+dx),int(e[2]+dy+38); h,w=p.shape[:2]; a=p[...,3:]/255.; q=d[y:y+h,x:x+w]; q[:]=(q*(1-a)+p[...,:3]*a).astype(np.uint8)
    def whole(o,vi,hn,tone):
        d=np.zeros((288,256,3),np.uint8)+np.array([150,190,120],np.uint8); s,b,na,fa,z=BO[o]['v'][vi]; tone=tone if tone in HO[hn] else ((s,4) if (s,4) in HO[hn] else None); hd=HO[hn][tone]
        if z: over(d,z,bodies)
        if hd[2]: over(d,hd[2],bodies)
        for l in BO[o]['legs']: over(d,l,bodies)
        over(d,b,bodies); over(d,na,bodies,1,-3); over(d,hd[0],heads); over(d,fa,bodies,-6,-13); return d
    rows=[]; i=0
    for r in range(3):
        row=[]
        for q in range(7):
            hn=HEADS[i%len(HEADS)]; her=hn in HER; o=(['dress','apron','robe','cloak','shawl','woods','tabard'] if her else ['vest','host','builder','smith','woods','trader','doublet','tabard','robe'])[(i*2+r)%(7 if her else 9)]
            if hn=='granny': o='shawl'
            s=(i*3+r)%4; hs=[h for (a,h) in HO[hn] if a==s]; row.append(whole(o,s*4+(i+r)%4,hn,(s,hs[(i+r)%len(hs)]))); i+=1
        rows.append(np.hstack(row))
    Image.fromarray(np.vstack(rows)).save(pre[0],quality=92)
