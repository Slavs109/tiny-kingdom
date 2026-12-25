"""Draws hats and neckwear for the animals (hats.webp) and what festivals, storms and sieges bring to town (fair.webp).
usage: party.py [preview.jpg]"""
import math,os,random,sys
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(HERE,'treasure.py')).read().split('WORKS=[cathedral')[0].split('"""',2)[2])
def flower(p,x,y,r,col):
    for i in range(5): a=i*math.tau/5; p.fill(lambda:p.oval(x+r*.8*math.cos(a),y+r*.8*math.sin(a),r*.66,r*.66),INK); 
    for i in range(5): a=i*math.tau/5; p.fill(lambda:p.oval(x+r*.8*math.cos(a),y+r*.8*math.sin(a),r*.5,r*.5),col)
    p.fill(lambda:p.oval(x,y,r*.42,r*.42),GOLD)
def hat(p,k):
    if k=='straw': p.body(lambda:p.curve([(14,176),(80,150),(176,150),(242,176),(176,206),(80,206)]),(236,200,112),7,None,.36,10); p.body(lambda:p.curve([(70,172,1),(78,104),(128,82),(178,104),(186,172,1),(128,186)]),(244,212,128),7,lambda:p.stroke([(66,160),(128,176),(190,160)],ROOF,22),.4,10)
    elif k=='crown': p.body(lambda:p.curve([(48,190,1),(38,96,1),(82,136,1),(128,70,1),(174,136,1),(218,96,1),(208,190,1),(128,204)]),GOLD,7,lambda:p.stroke([(48,182),(128,196),(208,182)],dark(GOLD,.3),8),.4,10); [p.body(lambda:p.oval(x,y,11,11),c,6,None,.2,3) for x,y,c in ((38,92,(90,170,220)),(128,66,(214,60,70)),(218,92,(90,170,220)))]
    elif k=='wizard': p.body(lambda:p.curve([(150,14,1),(188,60),(196,176,1),(60,176,1),(98,90)]),(86,78,160),7,lambda:[p.stroke([(x+9*math.cos(a),y+9*math.sin(a)),(x,y)],GOLD,5) for x,y in ((120,120),(160,90),(164,146),(96,152)) for a in [i*math.tau/5 for i in range(5)]],.42,10); p.body(lambda:p.curve([(20,186),(128,162),(236,186),(128,214)]),(74,66,144),7,None,.3,8)
    elif k=='party': p.body(lambda:p.curve([(128,40,1),(186,190,1),(128,206),(70,190,1)]),(90,180,190),7,lambda:[p.stroke([(60,y),(196,y-34)],(250,206,90),14) for y in (110,154,198)],.4,8); p.body(lambda:p.oval(128,40,22,22),(228,84,90),6,None,.4,5)
    elif k=='helm': p.body(lambda:p.curve([(56,196,1),(60,116),(128,66),(196,116),(200,196,1),(128,210)]),STEEL,7,lambda:p.stroke([(128,70),(128,206)],dark(STEEL,.3),10),.45,10); [p.poly([(128+d*66,130),(128+d*112,84),(128+d*118,34),(128+d*84,72)],(240,226,196),6) for d in (-1,1)]
    elif k=='wreath': p.stroke([(40,176),(80,196),(128,202),(176,196),(216,176)],INK,24); p.stroke([(40,176),(80,196),(128,202),(176,196),(216,176)],(96,150,74),15); [flower(p,x,y,24,c) for x,y,c in ((44,170,(240,130,140)),(84,190,(250,240,230)),(128,196,(240,180,80)),(172,190,(250,240,230)),(212,170,(150,130,220)))]
    elif k=='bow': [p.body(lambda:p.curve([(128,128),(128+d*50,84),(128+d*98,88),(128+d*102,170),(128+d*48,170)]),(56,112,178),7,None,.36,10) for d in (-1,1)]; p.body(lambda:p.oval(128,128,22,26),(90,150,210),7,None,.3,6)
    elif k=='medal': p.poly([(70,40),(110,40),(140,130),(116,142)],(66,110,170),6); p.poly([(186,40),(146,40),(116,130),(140,142)],(200,60,66),6); p.body(lambda:p.oval(128,176,48,48),GOLD,7,lambda:p.stroke([(128,146),(136,168),(158,168),(142,182),(148,204),(128,192),(108,204),(114,182),(98,168),(120,168),(128,146)],dark(GOLD,.4),5),.4,9)
    elif k=='bell2': p.body(lambda:p.curve([(20,96),(128,130),(236,96),(230,130),(128,166),(26,130)]),(64,120,90),7,None,.3,8); p.body(lambda:p.oval(128,176,36,36),GOLD,7,lambda:(p.stroke([(96,184),(160,184)],INK,5),p.fill(lambda:p.oval(128,196,6,8),INK)),.42,8)
    elif k=='cape': p.body(lambda:p.curve([(36,70,1),(128,100),(220,70,1),(236,190),(190,236),(128,220),(66,236),(20,190)]),(110,76,150),7,lambda:[p.stroke([(x,110),(x-8+(x-128)*.2,230)],dark((110,76,150),.4),6) for x in (80,128,176)],.42,12); p.body(lambda:p.curve([(36,66),(128,96),(220,66),(218,92),(128,122),(38,92)]),(250,240,226),7,None,.25,6)
HATS=['straw','crown','wizard','party','helm','wreath','bow','medal','bell2','cape']
def fair(p,k):
    base2=lambda x,w,y=240:p.fill(lambda:p.oval(x,y,w,w*.16),(40,24,40),.25)
    if k=='maypole':
        p.stroke([(128,240),(128,30)],INK,11); p.stroke([(128,240),(128,31)],(246,236,214),7); [p.stroke([(125,y),(131,y-9)],ROOF,4) for y in range(40,240,20)]
        cols=[ROOF,(80,160,170),(246,196,90),(120,90,170),(110,160,80),(230,130,150)]
        for i,x in enumerate((14,50,88,168,206,242)): m=[(128,44),((128+x)/2,96),(x,214)]; p.stroke(m,INK,7); p.stroke(m,cols[i],4.4)
        [flower(p,128+30*math.cos(a),44+9*math.sin(a),9,cols[i%6]) for i,a in enumerate([j*math.tau/8 for j in range(8)])]; flag(p,128,32,GOLD)
    elif k=='table':
        p.poly([(14,150),(242,150),(248,176),(8,176)],(248,240,224),2.8,lambda:[p.stroke([(x,150),(x-3,178)],(200,70,66),6,.5) for x in range(16,250,20)]); p.poly([(8,176),(248,176),(244,200),(12,200)],(232,220,200),2.6)
        [p.box(x,200,10,40,WOOD,2.6) for x in (26,220)]
        p.body(lambda:p.curve([(94,150),(98,122),(130,110),(162,122),(166,150)]),(206,132,66),2.8,lambda:p.stroke([(110,130),(130,122),(150,130)],lite(WOOD,.6),4)); p.body(lambda:p.oval(52,136,20,16),(230,120,50),2.6,lambda:[p.stroke([(52+x,122),(52+x*1.3,150)],dark(ROOF,.2),2) for x in (-9,0,9)]); p.stroke([(52,121),(56,112)],INK,5)
        [p.body(lambda:p.oval(x,y,8,8),c,2.4) for x,y,c in ((190,142,(200,50,56)),(204,142,(120,170,60)),(197,130,(200,50,56)),(222,142,(246,196,90)))]; p.box(76,128,11,20,(150,200,210),2.4)
    elif k=='target':
        [p.stroke([(128,150),(x,242)],INK,10) or p.stroke([(128,150),(x,241)],WOOD,6) for x in (80,176)]
        for r,c in ((84,(240,226,190)),(64,(60,110,160)),(44,(200,60,60)),(22,GOLD)): p.body(lambda:p.oval(128,110,r,r),c,2.8,None,.18,4)
        p.stroke([(134,104),(186,70)],INK,5); p.poly([(182,66),(200,56),(198,72),(188,78)],WHITE,2.2)
    elif k=='lantern':
        p.body(lambda:p.curve([(70,64),(128,40),(186,64),(178,190),(128,206),(78,190)]),(255,186,92),4,lambda:(p.fill(lambda:p.oval(128,150,34,44),(255,244,180),.8),[p.stroke([(x,56),(x,198)],(220,120,50),3,.7) for x in (100,128,156)]),.2,8); p.box(98,200,60,14,ROOF,3.4); p.box(102,34,52,12,ROOF,3.4)
    elif k=='stall':
        [p.box(x,96,9,144,WOOD,2.6) for x in (28,220)]; p.poly([(16,176),(240,176),(240,238),(16,238)],lite(WOOD,.15),2.8,lambda:[p.stroke([(x,176),(x,240)],dark(WOOD,.4),2,.6) for x in range(36,240,24)])
        for i in range(7): p.body(lambda:p.curve([(10+i*34,70,1),(44+i*34,70,1),(44+i*34,108),(27+i*34,120),(10+i*34,108)]),ROOF if i%2 else (250,240,220),2.6,None,.25,3)
        p.poly([(24,44),(232,44),(248,74),(8,74)],(230,190,90),2.8)
        [p.body(lambda:p.oval(x,166,12,11),c,2.4) for x,c in ((44,(214,60,60)),(68,(120,170,70)),(92,(240,170,60)),(150,(206,132,66)),(178,(206,132,66)),(206,(240,220,150)))]
    elif k=='snowpile':
        p.body(lambda:p.curve([(10,238,1),(24,196),(66,178),(92,146),(140,132),(176,160),(214,176),(244,210),(248,238,1),(128,246)]),(236,244,252),2.8,lambda:[p.fill(lambda:p.oval(x,y,r,r*.5),(200,216,238),.7) for x,y,r in ((70,214,26),(150,190,30),(200,222,26),(110,232,40))],.3,8)
    elif k=='tent':
        p.poly([(128,56),(236,234),(20,234)],(120,52,56),3,lambda:[p.stroke([(128,56),(x,236)],dark((120,52,56),.35),5) for x in (66,190)]); p.poly([(128,120),(156,234),(100,234)],(52,28,38),2.6); flag(p,128,58,(60,40,52),1.4)
    elif k=='siegeflag':
        p.stroke([(110,240),(110,20)],INK,9); p.stroke([(110,240),(110,21)],WOOD,5.4); p.body(lambda:p.curve([(110,28,1),(196,36,1),(182,80),(200,126,1),(110,134,1)]),(120,52,56),3,lambda:(p.stroke([(134,62),(168,100)],WHITE,7),p.stroke([(168,62),(134,100)],WHITE,7)),.3,6)
FAIR=['maypole','table','target','lantern','stall','snowpile','tent','siegeflag']
def sheet(all_,fn,n,cols):
    out=np.zeros((-(-len(all_)//cols)*(n+4),cols*(n+4),4),np.uint8); out[...,:3]=INK
    for i,k in enumerate(all_): p=Big(n); fn(p,k); out[i//cols*(n+4):i//cols*(n+4)+n,i%cols*(n+4):i%cols*(n+4)+n]=p.out()
    return out
H=sheet(HATS,hat,124,5); F=sheet(FAIR,fair,316,4)
Image.fromarray(H).save(A+'hats.webp',quality=94,method=5,exact=True); Image.fromarray(F).save(A+'fair.webp',quality=94,method=5,exact=True)
if len(sys.argv)>1:
    def flat(a): k=a[...,3:]/255.; return Image.fromarray((a[...,:3]*k+np.array([150,190,120])*(1-k)).astype(np.uint8))
    o=Image.new('RGB',(1280,1152)); o.paste(flat(H).resize((1280,512)),(0,0)); o.paste(flat(F),(0,512)); o.save(sys.argv[1],quality=90)
