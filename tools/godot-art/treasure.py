"""Draws what is won and what is built: weapons, charms, potions, the chest (loot.webp) and the five great works in three stages (wonders.webp).
usage: treasure.py [preview.jpg]"""
import math,os,random,sys
import numpy as np
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); exec(open(os.path.join(HERE,'people.py')).read().split('# ---------------------------------------------------------------- heads')[0].split('"""',2)[2])
STONE=(196,184,170); ROOF=(178,62,52); BLUE=(58,98,158); WOOD=(158,104,60); STEEL=(196,206,218)
class Big(Pen):
    """draws in a 256 grid, comes out n pixels wide"""
    def __init__(s,n): s.n=n; super().__init__()
    def out(s):
        a=np.ndarray((256*S,256*S,4),np.uint8,bytes(s.im.get_data())).copy(); im=Image.fromarray(a[...,[2,1,0,3]]) ; b=np.asarray(im).astype(np.float32); al=b[...,3:]/255
        k=np.dstack([b[...,:3],b[...,3]]); k=np.asarray(Image.fromarray(k.astype(np.uint8)).resize((s.n,s.n),Image.BOX)).astype(np.float32)
        g=np.asarray(Image.fromarray(((GRAIN-.9)*1200).clip(0,255).astype(np.uint8)).resize((s.n,s.n),Image.BICUBIC)).astype(np.float32)/1200+.9
        al=k[...,3:]; rgb=np.where(al>0,k[...,:3]*255/np.maximum(al,1),0)*g[...,None]; rgb=np.where(al>0,rgb,np.array(INK)); return np.dstack([rgb.clip(0,255),al]).round().astype(np.uint8)
    def poly(s,pts,col,line=2.6,inside=None,soft=.3,edge=4): s.body(lambda:s.curve([(x,y,1) for x,y in pts]),col,line,inside,soft,edge)
    def box(s,x,y,w,h,col,line=2.6,inside=None,soft=.3,edge=3): s.poly([(x,y),(x+w,y),(x+w,y+h),(x,y+h)],col,line,inside,soft,edge)
def bricks(p,x,y,w,h,col,k=9,seed=1):
    r=random.Random(seed); row=0; yy=y
    while yy<y+h:
        xx=x-(row%2)*k*.8
        while xx<x+w:
            if r.random()<.55: p.fill(lambda:p.c.rectangle(xx+1,yy+1,k*1.6-2,k*.8-2),dark(col,.25) if r.random()<.6 else lite(col,.4),.35)
            xx+=k*1.6
        p.stroke([(x,yy),(x+w,yy)],dark(col,.35),.9,.5); yy+=k*.8; row+=1
def window(p,x,y,w,h,glass=(255,214,120)):
    p.body(lambda:p.curve([(x-w/2,y+h/2,1),(x-w/2,y-h*.1),(x,y-h/2),(x+w/2,y-h*.1),(x+w/2,y+h/2,1)]),glass,2.2,lambda:(p.stroke([(x,y-h/2),(x,y+h/2)],INK,1.2),p.stroke([(x-w/2,y),(x+w/2,y)],INK,1.2)),.35,2)
def roof(p,x,y,w,h,col,over=4):
    def tiles():
        for i in range(1,7):
            yy=y+h*i/7; p.stroke([(x-w/2-over,yy),(x,yy+2.5),(x+w/2+over,yy)],dark(col,.4),1.3,.6)
    p.poly([(x,y),(x+w/2+over,y+h),(x-w/2-over,y+h)],col,2.8,tiles,.36)
def scaffold(p,x,y,w,h):
    for i in range(3): p.stroke([(x+w*i/2,y),(x+w*i/2,y+h)],INK,4.6); p.stroke([(x+w*i/2,y),(x+w*i/2,y+h)],WOOD,2.6)
    n=max(1,int(h/26))
    for i in range(n+1): yy=y+h*i/n; p.stroke([(x-4,yy),(x+w+4,yy)],INK,5); p.stroke([(x-4,yy),(x+w+4,yy)],lite(WOOD,.2),3)
    p.stroke([(x,y+h),(x+w/2,y+h*.5)],INK,3.6); p.stroke([(x,y+h),(x+w/2,y+h*.5)],WOOD,1.8)
def base(p,x,w,y=238):
    p.body(lambda:p.curve([(x-w/2,y-2),(x-w/2+6,y-9),(x+w/2-6,y-9),(x+w/2,y-2),(x+w/2-8,y+7),(x-w/2+8,y+7)]),dark(STONE,.12),2.6,lambda:bricks(p,x-w/2,y-9,w,16,STONE,8),.3,2)
def bush(p,x,y,r=11): p.body(lambda:p.curve([(x-r,y),(x-r*.9,y-r*.8),(x-r*.2,y-r*1.25),(x+r*.7,y-r),(x+r,y)]),(84,130,64),2.4,lambda:[p.fill(lambda:p.oval(x+a,y+b,1.8,1.8),(210,70,60)) for a,b in ((-4,-6),(4,-8),(1,-3))],.35,3)
def flag(p,x,y,col,k=1.):
    p.stroke([(x,y),(x,y-22*k)],INK,3); p.poly([(x,y-22*k),(x+16*k,y-17*k),(x,y-11*k)],col,2)

def cathedral(p,s):
    base(p,128,200); sw=lambda:bricks(p,40,60,180,180,STONE)
    if s==1:
        for x,h in ((40,46),(72,66),(104,40),(152,58),(184,74),(200,38)): p.box(x,232-h,20,h,STONE,2.6,sw)
        p.body(lambda:p.curve([(112,232,1),(112,206),(128,194),(144,206),(144,232,1)]),(92,62,60),2.6); scaffold(p,34,150,60,82); scaffold(p,166,140,56,92); return
    p.box(78,132,100,100,STONE,2.8,sw); 
    if s==3: roof(p,128,84,100,50,BLUE)
    else: p.box(78,124,100,10,lite(STONE,.2))
    for x in (56,200):
        top=66 if s==3 else 118; p.box(x-20,top,40,232-top,lite(STONE,.1),2.8,sw); window(p,x,150,13,30,(120,200,220)); window(p,x,200,13,28,(230,120,110))
        if s==3: p.box(x-23,62,46,9,STONE); roof(p,x,8,40,55,BLUE,5); p.stroke([(x,9),(x,-2+3)],INK,4); p.fill(lambda:p.oval(x,6,3.6,3.6),GOLD); window(p,x,90,12,22,(255,220,130)); p.body(lambda:p.oval(x,95,4.5,5),GOLD,2)
    if s>1:
        p.oval(128,158,21,21); 
        def rose():
            for i in range(8):
                a=i*math.tau/8; p.fill(lambda:p.oval(128+12*math.cos(a),158+12*math.sin(a),5.2,5.2),[(230,90,90),(250,200,90),(90,170,210),(130,190,100)][i%4])
            p.fill(lambda:p.oval(128,158,5,5),(255,240,190))
        p.body(lambda:p.oval(128,158,21,21),(70,70,120),3,rose,.2,2)
        p.body(lambda:p.curve([(106,232,1),(106,206),(128,188),(150,206),(150,232,1)]),lite(STONE,.25),2.6); p.body(lambda:p.curve([(112,232,1),(112,208),(128,195),(144,208),(144,232,1)]),WOOD,2.6,lambda:(p.stroke([(128,196),(128,232)],INK,2),p.fill(lambda:p.oval(124,216,1.6,1.6),GOLD),p.fill(lambda:p.oval(132,216,1.6,1.6),GOLD)))
    if s==2: scaffold(p,30,74,50,46); scaffold(p,176,74,50,46); scaffold(p,96,88,64,36)
    else:
        for x in (92,164): p.box(x-5,128,10,104,lite(STONE,.18),2.2)
        flag(p,128,84,GOLD); bush(p,30,240); bush(p,226,240); bush(p,92,242,8); bush(p,164,242,8)
def harbor(p,s):
    base(p,72,116); 
    top={1:180,2:110,3:58}[s]; f=lambda y:20+ (y-58)*.075
    def rings():
        bricks(p,30,50,90,190,WHITE,9)
        for i,y in enumerate(range(70,240,34)): p.fill(lambda:p.c.rectangle(30,y,90,16),ROOF,.92)
    p.poly([(72-f(top),top),(72+f(top),top),(72+f(232)+2,232),(72-f(232)-2,232)],WHITE,2.9,rings,.38,5)
    if s==3:
        p.box(44,50,56,9,STONE); p.box(56,26,32,25,(255,226,140),2.6,lambda:(p.stroke([(66,26),(66,52)],INK,1.8),p.stroke([(78,26),(78,52)],INK,1.8)),.15); roof(p,72,4,32,23,ROOF,6); p.body(lambda:p.oval(72,4,3.5,3.5),GOLD,2)
    p.body(lambda:p.curve([(62,232,1),(62,212),(72,204),(82,212),(82,232,1)]),WOOD,2.4)
    # the pier
    for x in range(118,206,20): p.stroke([(x,222),(x,240)],INK,6); p.stroke([(x,222),(x,239)],WOOD,3.6)
    p.poly([(106,216),(212,216),(216,225),(104,225)],lite(WOOD,.15),2.6,lambda:[p.stroke([(x,214),(x,228)],dark(WOOD,.4),1.4,.7) for x in range(112,216,9)])
    if s>1: p.box(110,196,17,20,WOOD,2.4,lambda:p.stroke([(110,196),(127,216)],dark(WOOD,.4),2)); p.body(lambda:p.oval(138,207,8,9),(150,92,54),2.4,lambda:[p.stroke([(129,y),(147,y)],DARK,1.8) for y in (202,211)])
    if s==1: scaffold(p,40,130,64,50)
    if s==2: scaffold(p,46,62,52,48); p.stroke([(160,216),(160,150),(196,140)],INK,6); p.stroke([(160,216),(160,150),(196,140)],WOOD,3.4); p.stroke([(194,141),(194,176)],INK,2)
    if s==3:
        p.stroke([(190,214),(190,92)],INK,6); p.stroke([(190,214),(190,93)],WOOD,3.4)
        p.body(lambda:p.curve([(192,102,1),(228,128),(224,176,1),(192,184,1)]),WHITE,2.6,lambda:[p.fill(lambda:p.c.rectangle(190,y,50,9),ROOF,.8) for y in (116,140,164)],.3,4)
        p.body(lambda:p.curve([(187,112,1),(162,142),(164,180,1),(187,184,1)]),WHITE,2.6,None,.3,4); flag(p,190,94,GOLD,.8)
        p.body(lambda:p.curve([(146,196,1),(172,204),(212,204),(246,188,1),(234,222),(206,234),(172,233),(154,220)]),(150,84,50),2.9,lambda:(p.stroke([(150,208),(194,216),(238,204)],GOLD,3),[p.fill(lambda:p.oval(x,221,3,3),INK) for x in (176,192,208)]),.38,4)
def wall(p,s):
    h={1:44,2:78,3:104}[s]; y=236-h; w=lambda:bricks(p,0,y-20,256,h+30,STONE,11,3)
    p.box(-6,y,268,h,STONE,3,w,.36,5)
    if s>1:
        for x in range(-4,262,30): p.box(x,y-15,18,17,lite(STONE,.1),2.6,w)
        p.box(-6,y+2,268,6,lite(STONE,.3),2)
    if s==3:
        for x in (64,192):
            p.box(x-22,y-52,44,h+52,lite(STONE,.12),3,w,.36,5); 
            for q in (-26,-8,10): p.box(x+q,y-66,15,16,lite(STONE,.2),2.4)
            window(p,x,y-26,10,20); p.poly([(x-13,y+2),(x+13,y+2),(x+13,y+44),(x,y+56),(x-13,y+44)],ROOF,2.6,lambda:(p.fill(lambda:p.oval(x,y+22,7,7),GOLD),))
            flag(p,x,y-66,ROOF,1.1)
        for x in (10,128,246): p.stroke([(x,y+34),(x,y+22)],INK,5); p.body(lambda:p.curve([(x-5,y+22),(x,y+6),(x+5,y+22)]),(255,170,60),2)
    if s==1: scaffold(p,20,y-34,60,34); scaffold(p,170,y-34,60,34)
    if s==2: scaffold(p,44,y-60,46,60); scaffold(p,168,y-60,46,60)
def observatory(p,s):
    base(p,128,190); w=lambda:bricks(p,40,90,180,150,(206,192,206)); C=(206,192,206); D=(96,84,150)
    if s==1:
        p.poly([(62,232),(66,190),(190,190),(194,232)],C,2.9,w); scaffold(p,58,130,60,60); scaffold(p,140,130,60,60)
    else:
        p.poly([(56,232),(64,146),(192,146),(200,232)],C,2.9,w,.36,5); p.box(58,138,140,11,GOLD,2.4)
        for x in (86,170): window(p,x,188,18,40,(150,200,240))
        if s==3:
            def stars():
                for x,y in ((86,110),(104,84),(128,122),(158,118),(174,100),(92,128)):
                    for a in range(4): p.stroke([(x,y),(x+5*math.cos(a*1.571),y+5*math.sin(a*1.571))],GOLD,2)
                for i in range(1,5): p.stroke([(62+i*4,138-i*20),(128,146-i*20),(194-i*4,138-i*20)],lite(D,.3),1.2,.5)
            p.body(lambda:p.curve([(60,140,1),(64,98),(92,60),(128,48),(164,60),(192,98),(196,140,1)]),D,3,stars,.4,6)
            p.poly([(122,84),(196,14),(214,32),(142,104)],(206,150,70),2.9,lambda:[p.stroke([(q[0],q[1]),(q[0]+19,q[1]+19)],dark(GOLD,.4),3) for q in ((140,66),(164,43),(186,23))]); p.body(lambda:p.oval(205,23,13,13),(160,216,240),2.8,None,.25,3)
            p.body(lambda:p.curve([(110,100),(128,78),(150,84),(148,108),(126,116)]),INK,2)
            flag(p,60,140,D,.9); bush(p,34,240); bush(p,222,240)
        else: scaffold(p,66,80,124,58)
    p.body(lambda:p.curve([(114,232,1),(114,210),(128,200),(142,210),(142,232,1)]),WOOD,2.6,lambda:p.fill(lambda:p.oval(137,218,1.8,1.8),GOLD))
def colossus(p,s):
    p.box(54,196,148,38,STONE,2.9,lambda:bricks(p,50,190,160,50,STONE,10),.34); p.box(46,188,164,11,lite(STONE,.2),2.6); base(p,128,186,240)
    p.box(98,206,60,19,GOLD,2.4,lambda:[p.stroke([(104,y),(152,y)],dark(GOLD,.4),2) for y in (212,218)])
    G=(238,186,72) if s==3 else (206,196,186); K=(180,122,40) if s==3 else (168,158,150)
    if s==1: p.body(lambda:p.curve([(84,188,1),(80,150),(104,130),(150,134),(174,158),(172,188,1)]),G,2.9); scaffold(p,66,96,124,92); return
    # a corgi, sitting, looking over the valley
    p.body(lambda:p.curve([(84,176),(62,166),(54,142),(66,140),(80,152),(94,158)]),G,2.9,None,.36,4)
    p.body(lambda:p.curve([(86,188,1),(78,160),(88,128),(112,108),(146,110),(160,136),(162,188,1)]),G,3,None,.4,6)
    p.body(lambda:p.curve([(116,120),(142,118),(154,146),(148,170),(128,172),(116,150)]),lite(G,.45),2.2,None,.2,3)
    for x in (128,152): p.body(lambda:p.curve([(x-11,150),(x+10,150),(x+11,178),(x+16,188),(x-12,188)]),G,2.8,None,.36,3)
    p.body(lambda:p.curve([(78,188,1),(76,170),(90,158),(108,168),(112,188,1)]),G,2.8,None,.36,4)
    if s==2: scaffold(p,60,52,130,58); return
    for q in ([(98,62),(84,14),(118,44)],[(140,42),(168,8),(168,62)]): p.poly(q,G,2.9); 
    p.poly([(102,54),(92,28),(112,46)],K,1.6); p.poly([(146,42),(162,22),(162,52)],K,1.6)
    p.body(lambda:p.curve([(94,74),(102,48),(130,38),(160,48),(170,70),(186,84),(184,100),(162,108),(130,112),(104,102)]),G,3,None,.36,5)
    p.body(lambda:p.curve([(130,44),(142,46),(148,72),(182,86),(182,99),(160,106),(138,102),(130,80)]),lite(G,.5),1.8,None,.15,2)
    for x in (122,156): p.fill(lambda:p.oval(x,72,4.6,6.4),INK); p.fill(lambda:p.oval(x+1.6,69,1.8,2.2),WHITE)
    p.body(lambda:p.oval(180,82,6,4.6),INK,1.5); p.stroke([(178,90),(168,98),(158,95)],INK,2.4)
    p.body(lambda:p.curve([(100,104),(132,114),(164,106),(168,116),(150,126),(142,142),(130,126),(104,118)]),(196,60,56),2.7,None,.32,3)
WORKS=[cathedral,harbor,wall,observatory,colossus]

def weapon(p,k):
    c=p.c; hilt=lambda col=GOLD,y=172:(p.box(94,y,12,34,LEATHER,2.6,lambda:[p.stroke([(92,y+i),(108,y+i-4)],DARK,2) for i in (10,18,26)]),p.body(lambda:p.oval(100,y+37,7.5,7),col,2.6,None,.3,2),p.body(lambda:p.curve([(74,y-8),(100,y-4),(126,y-8),(128,y+2),(100,y+5),(72,y+2)]),col,2.8,None,.3,2))
    if k=='frost': p.poly([(100,14),(116,44),(112,166),(88,166),(84,44)],(168,222,246),3,lambda:(p.stroke([(100,24),(100,162)],WHITE,4,.9),[p.stroke([(100,y),(90 if y%2 else 110,y-10)],WHITE,2) for y in (60,85,110,135)]),.35,4); [p.poly([(x,y),(x+d*16,y-10),(x+d*3,y+9)],(200,238,252),2.2) for x,y,d in ((86,70,-1),(114,98,1),(87,126,-1))]; hilt((120,170,210))
    elif k=='flame': p.body(lambda:p.curve([(100,8,1),(116,38),(106,66),(120,96),(110,128),(114,166,1),(86,166,1),(90,128),(80,96),(94,66),(84,38)]),(240,120,50),3,lambda:p.body(lambda:p.curve([(100,30),(106,66),(102,100),(106,164),(94,164),(98,100),(92,66)]),(255,220,110),0),.35,4); hilt((190,70,50))
    elif k=='storm': p.box(94,62,12,148,WOOD,2.8,lambda:[p.stroke([(92,y),(108,y-5)],DARK,2) for y in (160,170,180,190)]); p.body(lambda:p.curve([(50,20,1),(150,20,1),(156,46),(150,76,1),(50,76,1),(44,46)]),(120,130,156),3.2,lambda:p.stroke([(84,28),(104,44),(92,50),(114,68)],(255,226,110),5),.42,6); p.box(84,16,32,64,GOLD,2.6)
    elif k=='waraxe': p.box(94,24,12,186,WOOD,2.8,lambda:[p.stroke([(92,y),(108,y-5)],DARK,2) for y in (160,170,180,190)]); [p.body(lambda:p.curve([(100+d*4,44,1),(100+d*30,24),(100+d*56,18,1),(100+d*64,60),(100+d*54,102,1),(100+d*30,86),(100+d*4,78,1)]),STEEL,3,lambda:p.stroke([(100+d*50,22),(100+d*57,60),(100+d*49,98)],WHITE,4,.9),.36,4) for d in (-1,1)]; p.body(lambda:p.oval(100,60,11,12),ROOF,2.6,None,.3,3)
    elif k=='moon': p.body(lambda:p.curve([(94,166,1),(88,120),(100,74),(140,34),(170,26,1),(152,56),(126,92),(114,130),(112,166,1)]),(206,196,240),3,lambda:p.stroke([(104,160),(104,118),(122,76),(156,38)],WHITE,4,.8),.4,5); hilt((140,110,190))
    elif k=='spear': p.box(95,66,10,150,WOOD,2.6); p.poly([(100,6),(118,44),(106,70),(94,70),(82,44)],STEEL,3,lambda:p.stroke([(100,12),(100,68)],WHITE,3,.9)); p.body(lambda:p.curve([(90,72),(110,72),(118,98),(104,90),(100,106),(94,90),(82,98)]),ROOF,2.6,None,.35,3)
    elif k=='royal': p.poly([(100,8),(115,34),(112,166),(88,166),(85,34)],(250,232,170),3,lambda:(p.stroke([(100,18),(100,164)],GOLD,5),),.32,4); hilt(GOLD); p.body(lambda:p.oval(100,168,8,8),(200,50,60),2.6,None,.2,2)
    elif k=='thorn': p.body(lambda:p.curve([(92,212),(92,130),(76,96),(74,50),(98,22),(124,46),(124,96),(108,130),(108,212)]),(120,82,52),3.1,lambda:[p.stroke([(98,y),(104,y-22)],dark(WOOD,.4),2.4,.7) for y in (70,110,150,190)],.4,5); [p.poly([(x,y),(x+d*17,y-6),(x+d*2,y+9)],(236,226,200),2.4) for x,y,d in ((76,56,-1),(78,86,-1),(122,52,1),(122,80,1),(90,28,-1),(112,30,1))]; p.body(lambda:p.curve([(84,132),(100,140),(116,130),(114,142),(100,150),(86,144)]),(84,140,70),2.6)
WEAP=['frost','flame','storm','waraxe','moon','spear','royal','thorn']
def charm(p,k):
    loop=[(128,98),(84,72),(66,40),(90,16),(128,10),(166,16),(190,40),(172,72),(128,98)]; cord=lambda:(p.stroke(loop,INK,9),p.stroke(loop,LEATHER,5))
    ring=lambda col,y=150,r=56:p.body(lambda:p.oval(128,y,r,r),col,5,None,.36,9)
    if k in('leaf','sun','eye','heart','tooth','drop'): cord()
    if k=='leaf': p.body(lambda:p.curve([(128,86,1),(180,120),(178,190),(128,232,1),(78,190),(76,120)]),(96,170,84),5,lambda:(p.stroke([(128,92),(128,228)],dark(MOSSY,.3),5),[p.stroke([(128,y),(128+d*36,y-22)],dark(MOSSY,.3),3.4) for y in (140,170,200) for d in (-1,1)]),.4,9)
    elif k=='sun': [p.poly([(128+44*math.cos(a-.2),154+44*math.sin(a-.2)),(128+82*math.cos(a),154+82*math.sin(a)),(128+44*math.cos(a+.2),154+44*math.sin(a+.2))],GOLD,4) for a in [i*math.tau/10 for i in range(10)]]; ring((250,206,90),154,48); p.fill(lambda:p.oval(112,148,5,8),INK); p.fill(lambda:p.oval(144,148,5,8),INK); p.stroke([(112,168),(128,178),(144,168)],INK,5)
    elif k=='eye': ring((110,90,170)); p.body(lambda:p.curve([(84,150,1),(128,122),(172,150,1),(128,178)]),WHITE,4,lambda:(p.fill(lambda:p.oval(128,150,18,20),(70,150,190)),p.fill(lambda:p.oval(128,150,8,10),INK),p.fill(lambda:p.oval(134,142,4,4),WHITE)))
    elif k=='heart': p.body(lambda:p.curve([(128,230,1),(74,176),(70,124),(100,104),(128,128,1),(156,104),(186,124),(182,176)]),(214,64,76),5,lambda:p.stroke([(92,150),(92,130),(104,120)],WHITE,8,.6),.42,9)
    elif k=='tooth': p.body(lambda:p.curve([(98,96,1),(158,96,1),(164,150),(136,216),(110,234,1),(114,180),(100,140)]),(244,232,204),5,None,.4,9); p.box(92,86,72,22,GOLD,4)
    elif k=='drop': p.body(lambda:p.curve([(128,84,1),(172,150),(176,196),(128,232),(80,196),(84,150)]),(90,176,226),5,lambda:p.stroke([(100,190),(98,166),(112,136)],WHITE,9,.7),.42,9)
    elif k=='ring': p.body(lambda:p.oval(128,158,66,62),GOLD,5,None,.42,10); p.c.save(); p.c.set_operator(cairo.OPERATOR_CLEAR); p.oval(128,162,42,38); p.c.fill(); p.c.restore(); p.oval(128,162,42,38); p.ink(INK); p.c.set_line_width(5); p.c.stroke(); p.poly([(100,70),(116,50),(140,50),(156,70),(128,106)],(120,220,190),5,lambda:(p.stroke([(100,70),(156,70)],WHITE,3,.7),p.stroke([(128,104),(116,70),(128,50)],WHITE,3,.7)))
    elif k=='bell': p.body(lambda:p.curve([(64,200,1),(84,170),(90,110),(128,72),(166,110),(172,170),(192,200,1)]),GOLD,5,lambda:p.stroke([(100,176),(104,126),(120,100)],WHITE,8,.6),.42,10); p.body(lambda:p.oval(128,212,16,16),dark(GOLD,.35),5); p.box(118,48,20,28,ROOF,4)
MOSSY=(96,170,84); CHARM=['leaf','sun','eye','heart','tooth','drop','ring','bell']
def potion(p,k):
    col={'heal':(222,66,80),'fury':(240,140,50),'stone':(150,150,166),'swift':(90,200,150),'fire':(236,96,40),'luck':(180,110,220)}[k]; glass=(214,232,236)
    if k in('heal','luck'): sh=[(100,70,1),(100,104),(62,140),(56,190),(90,232),(166,232),(200,190),(194,140),(156,104),(156,70,1)]
    elif k in('fire',): sh=[(100,70,1),(100,100),(66,150),(76,220),(128,238),(180,220),(190,150),(156,100),(156,70,1)]
    else: sh=[(98,70,1),(98,96),(74,112),(72,226,1),(88,238),(168,238),(184,226,1),(182,112),(158,96),(158,70,1)]
    def juice():
        p.fill(lambda:p.c.rectangle(40,146,180,110),col); p.stroke([(40,146),(100,140),(150,150),(220,144)],lite(col,.6),7,.9)
        for x,y,r in ((96,190,8),(140,206,6),(158,176,9),(116,168,5)): p.fill(lambda:p.oval(x,y,r,r),lite(col,.5),.7)
        if k=='luck': [p.stroke([(128,192),(128+22*math.cos(a),192+22*math.sin(a))],WHITE,6) for a in [i*math.tau/4 for i in range(4)]]
        if k=='heal': p.stroke([(128,172),(128,212)],WHITE,11); p.stroke([(108,192),(148,192)],WHITE,11)
        if k=='swift': p.stroke([(140,164),(114,194),(140,194),(116,222)],WHITE,8)
        p.stroke([(84,206),(80,170),(94,136)],WHITE,9,.65)
    p.body(lambda:p.curve(sh),glass,5,juice,.25,7); p.box(92,56,72,18,lite(LEATHER,.1),4.4); p.box(106,30,44,28,(196,146,92),4.4)
    if k=='fire': p.body(lambda:p.curve([(118,32),(112,14),(128,-2+4),(144,16),(138,32)]),(255,180,60),4)
POT=['heal','fury','stone','swift','fire','luck']
def chest(p,open_):
    B=(150,92,54)
    if open_:
        p.body(lambda:p.curve([(44,110,1),(52,52),(90,30),(166,30),(204,52),(212,110,1)]),dark(B,.35),5,None,.3,8); 
        for i in range(12): x=62+i*12; p.body(lambda:p.oval(x,116-(i%3)*9,13,11),GOLD,3.4,None,.35,4)
        p.poly([(110,92),(126,74),(142,92),(126,112)],(110,210,200),3.6); p.body(lambda:p.oval(166,96,11,11),(214,64,76),3.6)
        y=118
    else: p.body(lambda:p.curve([(42,122,1),(46,70),(84,46),(172,46),(210,70),(214,122,1)]),B,5,lambda:[p.stroke([(x,40),(x,130)],dark(B,.4),3,.6) for x in range(60,210,26)],.4,8); y=118
    p.box(42,y,172,104,B,5,lambda:[p.stroke([(40,yy),(216,yy)],dark(B,.4),3,.6) for yy in (146,172,198)],.4,8)
    for x in (62,178): p.box(x-2,y-2,20,108,GOLD,4)
    p.box(40,y-6,176,16,GOLD,4); p.body(lambda:p.curve([(108,y-4,1),(148,y-4,1),(150,y+30),(128,y+46),(106,y+30)]),GOLD,4.4,lambda:(p.fill(lambda:p.oval(128,y+16,6,7),INK),p.fill(lambda:p.c.rectangle(125,y+18,6,14),INK)))
cells=[]
for k in WEAP: p=Big(200); p.c.scale(256/200,256/220); weapon(p,k); cells.append(p.out())
for k in CHARM: p=Big(200); charm(p,k); cells.append(p.out())
for k in POT: p=Big(200); potion(p,k); cells.append(p.out())
for k in (0,1): p=Big(200); chest(p,k); cells.append(p.out())
L=np.zeros((3*204,8*204,4),np.uint8); L[...,:3]=INK
for i,q in enumerate(cells): L[i//8*204:i//8*204+200,i%8*204:i%8*204+200]=q
W=np.zeros((3*516,5*516,4),np.uint8); W[...,:3]=INK
for i,f in enumerate(WORKS):
    for s in (1,2,3): p=Big(512); f(p,s); W[(s-1)*516:(s-1)*516+512,i*516:i*516+512]=p.out()
Image.fromarray(L).save(A+'loot.webp',quality=94,method=5,exact=True); Image.fromarray(W).save(A+'wonders.webp',quality=94,method=5,exact=True)
if len(sys.argv)>1:
    def flat(a): 
        k=a[...,3:]/255.; return (a[...,:3]*k+np.array([150,190,120])*(1-k)).astype(np.uint8)
    w=Image.fromarray(flat(W)).resize((1290,774)); l=Image.fromarray(flat(L)).resize((1290,484)); o=Image.new('RGB',(1290,1258)); o.paste(w,(0,0)); o.paste(l,(0,774)); o.save(sys.argv[1],quality=90)
