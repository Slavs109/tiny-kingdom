"""Cuts the townspeople out of the owner's own figures: the people of the medieval-paper-craft pack. Each figure becomes a body, a head,
two arms and two boots that turn at the joints; what a hand was holding is taken out, and skin, hair and clothes are recolored so that everybody differs.
Writes godot/art/folk_heads.webp, folk_bodies.webp and godot/folk.gd. Coordinates are in the 256-pixel cell of a figure.
usage: citizens.py PACK [preview.png]      PACK: assets/medieval-paper-craft of Sprite-studio"""
import cv2, json, numpy as np, os, sys
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); R=os.path.join(HERE,'../../godot/'); A=R+'art/'; PACK=sys.argv[1]
SKINS=[(255,206,158),(232,170,120),(172,112,76),(130,84,60)]
HAIRS=[(222,168,78),(178,84,38),(112,68,42),(52,40,46),(204,202,206)]
CLOTH=[(190,54,50),(48,116,130),(84,130,64),(222,156,56),(116,76,142),(62,92,166),(200,106,70),(150,60,96)]
INK=(24,16,18)
# ---------------------------------------------------------------- the figures as painted
by={a['name']:a for a in json.load(open(PACK+'/manifest.json'))['assets']}
def pack(n):
    a=by[n]; im=Image.open(PACK+'/'+a['file']).convert('RGBA'); x,y,w,h=a['hitbox']; im=im.crop((x-3,y-3,x+w+3,y+h+3)); k=min(236/h,246/w)
    im=im.convert('RGBa').resize((round(im.width*k),round(im.height*k)),Image.LANCZOS).convert('RGBA'); c=Image.new('RGBA',(256,256)); foot=(a['pivot_px'][0]-x+3)*k
    c.paste(im,(round(min(max(127-foot,2),252-im.width)),round(241-(h+3)*k))); return np.asarray(c).copy()
# ---------------------------------------------------------------- how each one comes apart
# neck: where the head turns. head: its outline (generous where nothing else is near). legs: boxes, back foot first.
# near, far: an arm's outline, shoulder and fist. off: what is taken away (props, and arms that held them). lend: whose arms to wear instead.
# paint: shapes laid over the body where something was taken off: [color, outline]. skin/hair/cloth: what to recolor.
HATLESS=[(0,0),(256,0),(256,100),(0,100)]
F={
'market':{'face':(84, 30, 184, 110),'hands':[(50, 155, 96, 194)],'trunk':(84, 170),'hair':[None,2,19,95,30,175],'scarf':95,'fill':((66,110,196),None),'im':pack('market_woman'),'neck':(142,106),'head':[(20,0),(200,0),(192,96),(176,108),(150,112),(112,111),(104,108),(88,107),(74,126),(68,142),(74,172),(14,172),(14,100)],
	'legs':[(64,220,114,242),(134,218,190,242)],'near':([(74,128),(92,110),(114,112),(116,140),(110,158),(96,172),(94,190),(54,188),(54,160),(66,146)],(100,126),(78,176)),
	'off':[[(150,118),(166,110),(184,118),(236,112),(236,212),(160,206),(142,190),(142,146)]],
	'paint':[['cloth',[(120,150),(172,150),(196,214),(186,223),(120,222)]],['cloth',[(112,116),(130,132),(150,130),(160,116),(172,122),(172,156),(112,154)]],[(255,250,244),[(110,152),(168,152),(178,202),(108,203)]],[(255,250,244),[(114,111),(168,111),(160,128),(144,134),(126,126)]]],
	'lend':'villager','sleeve':(246,238,232),'ref':(66,110,196),'hue':(100,122)},
'nun':{'face':(94, 44, 192, 120),'hands':[(76, 146, 116, 186)],'trunk':(70, 178),'hair':[None,2,16,80,30,140],'fill':((124, 98, 88), (124, 98, 88)),'im':pack('healer'),'neck':(140,112),'head':[(20,0),(202,0),(196,100),(184,126),(166,122),(120,116),(104,124),(90,140),(40,130),(20,90)],
	'legs':[],'near':([(78,152),(94,146),(118,152),(118,178),(104,190),(76,182),(74,164)],(108,142),(96,170)),
	'off':[[(176,128),(190,120),(186,80),(250,80),(250,250),(192,250),(180,180)]],'lend':'villager','sleeve':(158,130,114),'ref':(104,78,72),'hue':None},
'villager':{'face':(78, 54, 182, 110),'hands':[(40, 160, 94, 198), (170, 160, 206, 198)],'trunk':(88, 178),'hair':[None,0,18,60,25,140],'scarf':95,'fill':((116, 60, 48), (116, 60, 48)),'im':pack('villager'),'neck':(140,106),'head':[(20,0),(214,0),(206,84),(182,106),(160,112),(110,111),(96,108),(60,114),(24,92)],
	'legs':[(60,200,118,242),(134,200,194,242)],'near':([(44,150),(88,114),(104,112),(112,134),(106,172),(94,172),(92,192),(70,198),(44,186)],(96,128),(70,180)),
	'far':([(162,116),(178,120),(210,154),(204,196),(170,196),(172,170),(166,150)],(170,128),(186,182)),'ref':(116,60,48),'hue':None,'cloth':[(104,112),(178,112),(178,184),(98,184)]},
'farmer':{'face':(56, 60, 158, 124),'hands':[(24, 160, 82, 210)],'trunk':(62, 162),'fill':((116, 70, 52), (116, 70, 52)),'im':pack('farmer'),'neck':(124,120),'head':[(0,0),(168,0),(176,40),(177,64),(166,86),(162,126),(128,132),(92,124),(60,124),(0,128)],
	'legs':[(58,212,112,242),(110,212,160,242)],'near':([(28,152),(66,122),(86,122),(94,142),(84,178),(74,206),(48,208),(28,196)],(78,136),(52,192)),
	'off':[[(158,128),(180,112),(176,20),(252,20),(252,140),(212,170),(196,250),(162,250),(164,192),(160,160)]],'lend':'villager','sleeve':(238,224,208),'ref':(116,70,52),'hue':None,'cloth':[(80,120),(164,120),(164,186),(80,186)]},
'ginger':{'face':(56, 58, 170, 100),'hands':[(10, 108, 76, 182)],'trunk':(56, 180),'hair':[[(94,84),(186,84),(186,150),(94,150)],2,14,140,40,235],'fill':((74, 68, 72), (148, 92, 64)),'im':pack('blacksmith'),'neck':(140,128),'head':[(64,10),(174,0),(172,72),(174,92),(181,106),(180,122),(172,140),(150,150),(112,150),(100,136),(94,106),(66,104),(60,84),(60,60)],
	'legs':[(34,212,104,242),(124,210,190,242)],'near':([(10,150),(46,110),(70,112),(76,140),(94,166),(92,200),(62,204),(24,184),(10,166)],(58,126),(72,186)),
	'off':[[(180,126),(178,140),(172,150),(178,186),(200,190),(256,130),(256,50),(176,50),(178,120)]],'lend':'villager','sleeve':'skin','ref':(148,92,64),'hue':None,'cloth':[(94,152),(180,152),(180,214),(94,214)]},
'trader':{'face':(108, 50, 204, 116),'hands':[(76, 132, 126, 178), (204, 136, 240, 172)],'trunk':(70, 200),'hair':[[(112,48),(206,48),(206,108),(112,108)],0,14,60,20,120],'fill':((96, 58, 42), (96, 58, 42)),'im':pack('merchant'),'neck':(156,114),'head':[(66,60),(90,40),(94,0),(180,0),(240,14),(240,50),(208,88),(202,110),(180,120),(140,118),(118,112),(64,106)],
	'legs':[(98,212,142,242),(150,212,210,242)],'near':([(78,152),(94,122),(120,116),(136,140),(132,176),(104,180),(80,170)],(118,134),(96,160)),
	'far':([(194,132),(212,130),(242,146),(238,172),(208,174),(196,164)],(198,150),(218,158)),'ref':(204,44,40),'hue':(0,8),'cloth':[(120,112),(204,112),(204,166),(120,166)]},
'youth':{'face':(60, 58, 168, 118),'hands':[(52, 158, 98, 198)],'trunk':(56, 168),'hair':[None,4,20,90,40,215],'fill':((150, 34, 34), None),'im':pack('adventurer'),'neck':(120,114),'head':[(0,0),(200,0),(190,60),(172,92),(166,112),(140,120),(90,118),(60,112),(0,84)],
	'legs':[(62,212,114,242),(126,212,186,242)],'near':([(52,186),(68,142),(98,136),(104,166),(98,194),(76,198)],(90,144),(74,184)),
	'off':[[(164,160),(168,130),(236,82),(254,82),(254,120),(214,184),(186,196),(168,192)]],'lend':'villager','sleeve':(238,228,220),'ref':(196,44,42),'hue':(172,8)},
'elder':{'face':(106, 34, 216, 122),'hands':[(104, 134, 160, 170), (200, 140, 236, 170)],'trunk':(0, 255),'im':pack('elder'),'alone':1,'neck':(166,110),'head':[(60,0),(222,0),(222,120),(200,160),(180,154),(150,122),(120,108),(108,86),(66,86)],'legs':[],'ref':(92,68,100),'hue':(118,178)},
'lady':{'face':(116,66,184,122),'hands':[(74,142,116,184)],'trunk':(98,172),'hair':[None,2,19,60,25,190],'fill':((60,104,170),(40,84,160)),'im':pack('queen'),'neck':(142,112),
	'head':[(30,0),(200,0),(200,96),(188,112),(160,120),(118,117),(104,112),(92,116),(88,140),(78,170),(30,170)],'legs':[],
	'near':([(82,128),(94,112),(116,110),(130,120),(128,144),(116,160),(114,184),(74,182),(74,168),(86,150)],(106,130),(94,172)),
	'off':[[(170,116),(182,110),(200,130),(200,176),(190,176),(172,152)]],'bald':[[(76,0),(190,0),(184,43),(150,45),(120,47),(92,57),(82,50)],[(84,64),(85,48),(92,36),(104,26),(120,19),(138,16),(155,18),(169,25),(178,35),(184,49),(185,64),(150,56),(110,64)]],
	'lend':'villager','sleeve':'cloth','ref':(40,84,160),'hue':(98,124)},
'archer':{'face':(108,68,180,120),'hands':[(54,182,92,206)],'trunk':(44,172),'hair':[[(96,40),(196,40),(196,120),(96,120)],2,19,60,25,150],'fill':((80,122,48),(80,122,48)),'im':pack('archer'),'neck':(142,114),
	'head':[(24,0),(198,0),(194,82),(181,104),(172,116),(152,120),(110,118),(84,114),(64,100),(56,80),(24,60)],'legs':[(68,212,118,242),(126,212,176,242)],
	'near':([(56,164),(74,146),(84,142),(108,150),(104,182),(92,190),(92,208),(52,204)],(94,152),(72,194)),
	'string':[[(214,60),(176,112)],[(158,158),(204,222)]],'off':[[(178,112),(204,50),(256,50),(256,240),(188,240),(182,214),(176,180),(168,160),(166,136),(158,130),(160,122),(172,126)]],'lend':'villager','sleeve':'cloth','ref':(84,132,44),'hue':(34,62)},
'wizard':{'face':(66,66,168,122),'hands':[(66,162,92,190),(188,124,218,150)],'trunk':(0,255),'alone':1,'im':pack('wizard'),'neck':(122,112),
	'head':[(0,0),(170,0),(184,50),(182,78),(172,90),(172,124),(160,150),(138,178),(100,152),(92,124),(70,116),(0,124)],'legs':[],'ref':(112,62,150),'hue':(124,160)},
'knight':{'face':(118,84,182,124),'hands':[],'trunk':(0,255),'alone':1,'im':pack('knight'),'neck':(140,116),
	'head':[(30,0),(206,0),(204,88),(188,122),(150,126),(124,122),(92,114),(84,92),(30,88)],'legs':[(72,214,126,242),(142,212,204,242)],'ref':(176,40,34),'hue':(172,8)},
}
def mask(poly):
    m=np.zeros((256,256),np.uint8); cv2.fillPoly(m,[np.array(poly,np.int32)],255); return m>0
def box(b): return mask([(b[0],b[1]),(b[2],b[1]),(b[2],b[3]),(b[0],b[3])])
def grow(m,k): return cv2.dilate(m.astype(np.uint8),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+1,2*k+1)))>0
def crumbs(im,least=220):
    n,lab,st,_=cv2.connectedComponentsWithStats((im[...,3]>60).astype(np.uint8),connectivity=8)
    big=max([st[i,4] for i in range(1,n)] or [0])
    for i in range(1,n):
        if st[i,4]<min(least,big): im[grow(lab==i,1)]=0
# ---------------------------------------------------------------- color
def tone(im,m,ref,to):
    """Swap one color for another and keep the painter's light and shade."""
    if not m.any(): return
    soft=cv2.GaussianBlur(m.astype(np.float32),(0,0),.8)*grow(m,1); rgb=im[...,:3].astype(np.float32); k=rgb/np.maximum(np.array(ref,np.float32),24)
    lum=k.mean(-1,keepdims=True); k=np.clip(lum*.75+k*.25,0,1.6); t_=np.array(to,np.float32); new=t_*(1+np.where(k>1,(k-1)*.75,k-1))+np.maximum(k-1,0)*(255-t_)*.16
    im[...,:3]=(rgb*(1-soft[...,None])+new*soft[...,None]).clip(0,255).astype(np.uint8)
def hsv(im): return cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV).astype(int)
def tidy(m,least=8):
    n,lab,st,_=cv2.connectedComponentsWithStats(m.astype(np.uint8),connectivity=4); keep=np.zeros(n,bool); keep[1:]=st[1:,4]>=least; return keep[lab]
def like(im,ref,far=26,dark=.28):
    """Pixels of one paint, lit or shaded: near it in hue and strength of color."""
    q=hsv(im); r=cv2.cvtColor(np.uint8([[ref]]),cv2.COLOR_RGB2HSV)[0,0].astype(int); d=np.abs(q[...,0]-r[0]); d=np.minimum(d,180-d)
    return (d<=far)&(q[...,2]>r[2]*dark)&(im[...,3]>120)
def median(im,m): return tuple(int(v) for v in np.median(im[m][:,:3],axis=0)) if m.any() else (200,150,110)
# ---------------------------------------------------------------- taking apart
def shapes(im,todo,line,colors,soft=7):
    """Lay flat shapes with an ink line over the body, four times as large and then made small."""
    for col,poly in todo:
        col=colors.get(col,col) if isinstance(col,str) else col; big=np.zeros((1024,1024),np.uint8); pts=[np.array(poly,np.float32)*4]; pts=[p.astype(np.int32) for p in pts]
        cv2.fillPoly(big,pts,255); big=cv2.GaussianBlur(big,(0,0),soft); fill=(big>127).astype(np.uint8)*255; edge=(grow(fill>0,int(line*2)) if line else fill>0).astype(np.uint8)*255
        f=cv2.resize(fill,(256,256),interpolation=cv2.INTER_AREA)[...,None]/255.; e=cv2.resize(edge,(256,256),interpolation=cv2.INTER_AREA)[...,None]/255.
        y,x=np.mgrid[0:256,0:256]; p=np.array(poly); lit=1.07-.12*((x-p[:,0].min())/max(1,np.ptp(p[:,0])))[...,None]*.6-.1*((y-p[:,1].min())/max(1,np.ptp(p[:,1])))[...,None]
        rng=np.random.RandomState(5); grain=1+(cv2.GaussianBlur(rng.randn(256,256),(0,0),.9)[...,None]*.045); c=(np.array(col)*lit*grain).clip(0,255)
        rgb=im[...,:3]*(1-e)+np.array(INK)*e; rgb=rgb*(1-f)+c*f; im[...,:3]=rgb.clip(0,255); im[...,3]=np.maximum(im[...,3],(e[...,0]*255).astype(np.uint8))
def close(im,hole,line,side,left,span,paint=None,paint_off=False):
    """Paint what a lifted arm had covered. Row by row the clothes run on from beside the hole, up to where the trunk ends; then the outline is drawn anew."""
    x=np.arange(256)[None]; was=im[...,3]>100; y_=np.arange(256)[:,None]; slope=16*np.exp(-np.maximum(0,y_-span[0])/9.)+5*np.exp(-np.maximum(0,span[1]-y_)/5.); trunk=(x<side-slope) if left else (x>side+slope); fill=hole&trunk&(y_>span[0])&(y_<span[1])&((np.cumsum(was&~hole,1)>0) if left else (np.cumsum((was&~hole)[:,::-1],1)[:,::-1]>0))
    rows=np.full((256,3),np.nan); ink=im[...,:3].max(-1)<78
    for y in np.nonzero(fill.any(1))[0]:
        xs=np.nonzero(fill[y])[0]; run=range(xs.min()-1,max(0,xs.min()-30),-1) if left else range(xs.max()+1,min(255,xs.max()+30)); got=[im[y,k,:3] for k in run if was[y,k] and not hole[y,k] and not ink[y,k]][1:7]
        if paint: rows[y]=paint
        elif len(got)>2: rows[y]=np.median(got,axis=0)
    ys=np.nonzero(fill.any(1))[0]; im[hole]=0
    if len(ys):
        good=[y for y in ys if not np.isnan(rows[y,0])]
        if good:
            for c in range(3): rows[ys,c]=np.interp(ys,good,rows[good,c])
            part=rows[ys]; part=np.stack([np.median(part[max(0,i-3):i+4],axis=0) for i in range(len(ys))]); rows[ys]=part
            grain=1+cv2.GaussianBlur(np.random.RandomState(3).randn(256,256),(0,0),.9)*.045; full=(rows[:,None].repeat(256,1)*grain[...,None]*(.95 if left else .9))
            im[fill,:3]=np.nan_to_num(full[fill]).clip(0,255); im[fill,3]=255
    solid=im[...,3]>100; k=int(round(line)); rim=solid&~(cv2.erode(cv2.copyMakeBorder(solid.astype(np.uint8),1,1,1,1,cv2.BORDER_CONSTANT),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+1,2*k+1)))[1:-1,1:-1]>0)
    im[rim&grow(hole,2),:3]=INK
    a=(im[...,3]>100).astype(np.uint8); whole_=cv2.morphologyEx(cv2.copyMakeBorder(a,9,9,9,9,cv2.BORDER_CONSTANT),cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+3,2*k+3)))[9:-9,9:-9]>0
    im[(im[...,3]>0)&~grow(whole_,1)&grow(hole,9)&((y_>span[0]-6)|(x>side-24 if paint_off else False))]=0
def inked(im,m,reach):
    """The ink line around a part goes with it."""
    ink=(im[...,3]>0)&(im[...,:3].max(-1)<78); out=~(im[...,3]>100); return m|(grow(m,reach)&ink&grow(out,reach+2))
def loose(im,m,keep):
    """Lift a part but leave a hidden margin of it on the body, so no gap shows when it turns."""
    solid=im[...,3]>60; piece=im.copy(); piece[~m]=0; rest=(solid&~m).astype(np.uint8); far=cv2.distanceTransform((1-rest).astype(np.uint8),cv2.DIST_L2,5); im[m&(far>keep)]=0; return piece
def round_off(im,m,line,joint):
    """The end of an arm that was hidden gets an ink line too."""
    solid=im[...,3]>100; k=max(2,int(round(line*.8))); core=cv2.erode(cv2.copyMakeBorder(solid.astype(np.uint8),1,1,1,1,cv2.BORDER_CONSTANT),cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*k+1,2*k+1)))[1:-1,1:-1]>0
    y,x=np.mgrid[0:256,0:256]; im[solid&~core,:3]=INK
def lids(head):
    """Eyes are the two tall dark spots inside a face. Paint them shut."""
    rgb=head[...,:3].astype(int); dark=((rgb.max(-1)<62)&(head[...,3]>200)).astype(np.uint8); n,lab,st,ce=cv2.connectedComponentsWithStats(dark,connectivity=4); eyes=[]
    for i in range(1,n):
        x,y,w,h,a=st[i]
        if 35<=a<=330 and 4<=w<=17 and 7<=h<=30 and h>=w*1.05 and a>w*h*.55:
            ring=grow(lab==i,5)&~grow(lab==i,2); eyes.append((a,i,x,y,w,h,rgb[ring]))
    if not eyes: return None
    eyes.sort(key=lambda e:-e[0]); best=[eyes[0]]+[e for e in eyes[1:] if abs(e[3]-eyes[0][3])<9 and 9<abs(e[2]-eyes[0][2])<50 and e[0]>eyes[0][0]*.35][:1]; out=np.zeros_like(head)
    for a,i,x,y,w,h,q in best:
        m=grow(lab==i,2); col=np.median(q[q.max(-1)>70],axis=0); out[m,:3]=col; out[m,3]=255; big=np.zeros((1024,1024),np.uint8)
        cv2.ellipse(big,(int((x+w/2)*4),int((y+h*.5)*4)),(int(w*2.5),int(h*.7)),0,15,165,255,11,cv2.LINE_AA); k=cv2.resize(big,(256,256),interpolation=cv2.INTER_AREA)[...,None]/255.; out[...,:3]=(out[...,:3]*(1-k)+np.array(INK)*k); out[...,3]=np.maximum(out[...,3],(k[...,0]*255).astype(np.uint8))
    return out
CUT={}; SHOES={'nun':(98,150),'elder':(104,164),'lady':(112,166),'wizard':(84,140)}
def cut(n):
    if n in CUT: return CUT[n]
    f=F[n]; im=f['im'].copy(); line=5; f['line']=line; r={}; crumbs(im)
    # colors are found on the whole figure, before anything is cut
    H=mask(f['head']); q=hsv(im); lit=im[...,3]>120; dusk=False; face=mask(f['face']) if isinstance(f['face'],list) else box(f['face'])
    skin=(q[...,0]>=3)&(q[...,0]<=(16 if dusk else 19))&(q[...,1]>=(80 if dusk else 66))&(q[...,1]<=(190 if dusk else 168))&(q[...,2]>=(100 if dusk else 165))&lit
    hands=np.zeros((256,256),bool)
    for b in f.get('hands',[]): hands|=box(b)
    f_=skin&face; r['face']=tidy(f_&grow(cv2.morphologyEx(f_.astype(np.uint8),cv2.MORPH_OPEN,np.ones((5,5),np.uint8))>0,3)); r['skinref']=median(im,r['face'])
    skin=r['face']|(skin&(hands&~H)); r['skin']=skin; r['hair']=np.zeros_like(skin); r['hat']=np.zeros_like(skin)
    if 'hair' in f:
        area,h0,h1,s0,v0,v1=f['hair']; area=H if area is None else mask(area)&H
        r['hair']=tidy(area&~grow(r['face'],1)&(q[...,0]>=h0)&(q[...,0]<=h1)&(q[...,1]>=s0)&(q[...,2]>=v0)&(q[...,2]<=v1)&lit,12); r['hairref']=median(im,r['hair'])
    if isinstance(f.get('scarf'),list): r['hat']=mask(f['scarf'])&(q[...,2]>78)&lit; r['hair']&=~mask(f['scarf']); r['face']&=~mask(f['scarf'])
    elif f.get('scarf'): r['hat']=H&~grow(r['face']|r['hair'],2)&(q[...,1]<f['scarf'])&(q[...,2]>120)&lit
    d=np.zeros_like(skin); h=f['hue']; far=lit&~skin&(np.arange(256)[:,None]>f['neck'][1]+4)
    if h: d=far&((q[...,0]>=h[0])&(q[...,0]<=h[1]) if h[0]<=h[1] else (q[...,0]>=h[0])|(q[...,0]<=h[1]))&(q[...,1]>(24 if n=='elder' else 55 if False else 80))&(q[...,2]>38)
    if 'cloth' in f: d=(d if h else far&(q[...,1]>70)&(q[...,2]>45))&mask(f['cloth'])
    r['cloth']=tidy(d,12)
    if 'string' in f:
        w=np.zeros((256,256),np.uint8)
        for a_,b_ in f['string']: cv2.line(w,a_,b_,255,9)
        w[im[...,3]<200]=0; im[...,:3]=cv2.inpaint(im[...,:3].copy(),w,5,cv2.INPAINT_TELEA)
    if 'bald' in f:                      # no crown for ordinary people: hair goes on where it stood
        gone,cap=f['bald']; top=im.copy(); top[mask(gone)]=0; under=np.zeros_like(im); shapes(under,[[tuple(int(min(255,v*1.12)) for v in r['hairref']),cap]],9,{}); hr=np.array(r['hairref'],float)
        for col,poly in ((1.42,[(96,46),(106,33),(124,25),(138,23),(124,33),(112,48)]),(.72,[(150,24),(153,24),(152,52),(149,52)]),(.72,[(166,30),(170,34),(172,54),(169,54)]),(.72,[(136,26),(138,26),(128,52),(125,52)])): shapes(under,[[tuple((hr*col).clip(0,255).astype(int)),poly]],0,{},2); a_=top[...,3:]/255.; ink=(top[...,:3].max(-1)<70)&grow(mask(gone),7)&(np.arange(256)[:,None]<62); a_=a_*(~ink)[...,None]
        im[...,:3]=(top[...,:3]*a_+under[...,:3]*(1-a_)).astype(np.uint8); im[...,3]=np.maximum((a_[...,0]*255).astype(np.uint8),under[...,3]); r['hair']|=(mask(cap)&(im[...,3]>120)&(im[...,:3].max(-1)>70)&~grow(r['face'],1))
    r['im']=im.copy()
    H0=H&(im[...,3]>0); head=loose(im,H0,11); yy,xx=np.mgrid[0:256,0:256]; nx,ny=f['neck']; im[(yy<ny-12)&(xx>nx+24)&(n not in ('trader','wizard','knight'))]=0
    if 'off' in f:                       # where a tool stood against the hat or the beard, the outline is drawn on
        a=(head[...,3]>100); k=2 if line<5 else 3; rim=H0&a&~(cv2.erode(cv2.copyMakeBorder(a.astype(np.uint8),1,1,1,1,cv2.BORDER_CONSTANT),np.ones((2*k-1,2*k-1),np.uint8))[1:-1,1:-1]>0); head[rim&(yy<ny+4)&((xx>nx+20)|(xx<nx-44)),:3]=INK
    crumbs(head,80); crumbs(im); r['head']=head
    span=(f['neck'][1]+7,min([b[1] for b in f['legs']]+[232])-4)
    for k in ('near','far'):
        if k in f:
            poly,j,fist=f[k]; m=inked(im,mask(poly),line); p=im.copy(); p[~m]=0; crumbs(p,200); a_=(p[...,3]>100).astype(np.uint8); p[~grow(cv2.morphologyEx(a_,cv2.MORPH_OPEN,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(11,11)))>0,1)]=0; round_off(p,m,line,j); r[k]=(p,j,fist); close(im,m,line,f['trunk'][k=='far'],k=='far',span,f.get('fill',(None,None))[k=='far']); crumbs(im)
    legs=[]
    for b in f['legs']:
        m=box(b); p=im.copy(); p[~m]=0; top=b[1]; im[m&(np.mgrid[0:256,0:256][0]>top+3)]=0
        up=p.copy()                      # the shin runs on under the clothes
        row=up[top+4]; at_=np.nonzero(row[:,3]>150)[0]
        if len(at_):
            runs=np.split(at_,np.nonzero(np.diff(at_)>1)[0]+1); run=max(runs,key=len); col=row[run]; col=col[col[:,:3].max(-1)>78]
            if len(col)>3 and len(run)>12:
                l_,r_=run[0]+2,run[-1]-1; up[top-14:top+5,l_:r_]=(*np.median(col[:,:3],axis=0)*.9,255); e_=3 if line==5 else 2; up[top-14:top+5,l_:l_+e_]=(*INK,255); up[top-14:top+5,r_-e_:r_]=(*INK,255)
        crumbs(up,60); xs=np.nonzero((up[...,3]>8).any(0))[0]; legs.append((up,(int(xs.mean()) if len(xs) else b[0],top-6)))
    if not legs:                         # gowns: shoes peep out below the hem
        for (p,j),x in zip(cut('market' if f['line']==5 else 'baker')['legs'],SHOES[n]):
            ys,xs=np.nonzero(p[...,3]>8); M=np.float32([[1,0,x-xs.mean()],[0,1,246-ys.max()]]); legs.append((cv2.warpAffine(p,M,(256,256)),(int(x),232)))
    r['legs']=legs
    for o in f.get('off',[]): close(im,inked(im,mask(o),line),line,f['trunk'][1],True,span,f.get('fill',(None,None))[1],True); crumbs(im)
    if 'paint' in f: shapes(im,f['paint'],line,{'cloth':f['ref'],'cloth2':(36,92,100)})
    r['body']=im; CUT[n]=r; return r
def arms(n):
    """This figure's arms: its own, or those of another of the same hand, in its own sleeves."""
    f=F[n]; r=cut(n); out={}
    for k in ('near','far'):
        if k in r: out[k]=[*r[k],None]
        elif 'lend' in f:
            d=cut(f['lend']); p,j,fist=d[k]; out[k]=[p.copy(),j,fist,f['sleeve']]
    return out
def shoulder(n,k):
    f=F[n]
    if k in f: return f[k][1]
    return f.get(k+'at') or ((f['neck'][0]-38,f['neck'][1]+22) if k=='near' else (f['trunk'][1]-6,f['neck'][1]+24))
def whole(d,im,j=(0,0),to=None,deg=0):
    to=to or j; M=cv2.getRotationMatrix2D((float(j[0]),float(j[1])),-deg,1); M[0,2]+=to[0]-j[0]; M[1,2]+=to[1]-j[1]
    q=cv2.warpAffine(im,M,(256,256)); a=q[...,3:]/255.; d[:]=(d*(1-a)+q[...,:3]*a).astype(np.uint8)
# ---------------------------------------------------------------- in other colors
def headed(n,s,h,c):
    r=cut(n); im=r['head'].copy(); v=im[...,3]>0; tone(im,r['face']&v,r['skinref'],SKINS[s])
    if 'hairref' in r: tone(im,r['hair']&v,r['hairref'],HAIRS[h])
    if r['hat'].any() and c: t=np.array(CLOTH[c%8])*.62+np.array((255,246,228))*.38; tone(im,r['hat']&v,tuple(min(255,int(k*1.06)) for k in median(r['im'],r['hat'])),t)
    if n in ('archer','wizard') and c:      # hoods and pointed hats come in colors
        q=hsv(im); h_=F[n]['hue']; m_=v&(q[...,0]>=h_[0]+(4 if n=='archer' else 0))&(q[...,0]<=h_[1])&(q[...,1]>70)&(q[...,2]>38)&~grow(r['face']|r['hair'],2); tone(im,tidy(m_,20),F[n]['ref'],CLOTH[c-1])
    return im
def dressed(n,s,c):
    f=F[n]; r=cut(n); im=r['body'].copy(); same=(np.abs(im[...,:3].astype(int)-r['im'][...,:3]).max(-1)<3)&(im[...,3]>0); tone(im,(r['skin']&~r['face'])&same,r['skinref'],SKINS[s])
    # the neck and what the row filling carried on
    q=hsv(im); neck=(im[...,3]>120)&grow(r['face'],14)&(q[...,0]<=19)&(q[...,0]>=3)&(q[...,1]>=75)&(q[...,2]>=(90 if False else 130))&mask(f['head']); tone(im,neck,r['skinref'],SKINS[s])
    if c:
        h=f['hue']; d=r['cloth']&same
        if h: more=(im[...,3]>120)&~same&(np.arange(256)[:,None]>f['neck'][1]+4)&((q[...,0]>=h[0])&(q[...,0]<=h[1]) if h[0]<=h[1] else (q[...,0]>=h[0])|(q[...,0]<=h[1]))&(q[...,1]>(24 if n=='elder' else 55 if False else 80))&(q[...,2]>38); d=d|more
        elif 'cloth' in f: d=d|((im[...,3]>120)&~same&mask(f['cloth'])&(q[...,1]>70)&(q[...,2]>45))
        tone(im,d,f['ref'],CLOTH[c-1])
    return im
def limb(line,j,fist,skin,sleeve):
    """The arm on the far side is mostly hidden in the paintings, so it is drawn whole: a sleeve over a forearm and a fist."""
    im=np.zeros((256,256,4),np.uint8); j=np.array(j,float); d=np.array(fist,float)-j; L=np.hypot(*d); d/=L; q=np.array([-d[1],d[0]]); P=lambda t,w:tuple(j+d*t+q*w)
    shapes(im,[[skin,[P(L*.4,-8),P(L*.8,-10),P(L+3,-11),P(L+11,-7),P(L+11,7),P(L+3,11),P(L*.8,10),P(L*.4,8)]]],9,{}); shapes(im,[[sleeve,[P(-10,-4),P(-5,-9),P(L*.3,-12),P(L*.64,-15),P(L*.6,15),P(L*.3,11),P(-5,9),P(-10,4)]]],9,{})
    return im
def sleeved(n,k,s,c):
    f=F[n]; r=cut(n); p,j,fist,sl=arms(n)[k]; src=cut(f['lend']) if sl is not None else r; im=p.copy(); q=hsv(im); lit=im[...,3]>120
    if sl is None:
        tone(im,src['skin']&lit,src['skinref'],SKINS[s])
        if c: tone(im,r['cloth']&lit,f['ref'],CLOTH[c-1])
    else:
        hand=src['skin']&lit; cloth=lit&~grow(hand,1)&(q[...,2]>110)
        if sl=='skin': tone(im,cloth,(246,234,220),SKINS[s])
        elif sl!='cloth' and min(sl)<200: tone(im,cloth,(246,234,220),sl)
        tone(im,hand,src['skinref'],SKINS[s])
    if k=='far' and (sl is not None or n in ('villager','boy')): im=limb(f['line'],j,fist,SKINS[s],SKINS[s] if sl=='skin' else (CLOTH[c-1] if c else f['ref']) if sl=='cloth' else sl or ((246,238,232) if f['line']==5 else (244,226,194)))
    return im,j,fist
# ---------------------------------------------------------------- everything into two sheets
TONES=[(s,h) for s,hs in enumerate([[0,1,2,3,4],[0,1,2,4],[2,3,4],[2,3,4]]) for h in hs]; GREY=('farmer','elder','wizard')
MORE={'market2':'market','market3':'market','villager2':'villager','villager3':'villager','archer2':'archer'}      # the same heads again, with scarves, caps and hoods in other colors
def shelf(lst,W):
    idx=sorted(range(len(lst)),key=lambda i:-lst[i].shape[0]); at={}; x=y=h=0
    for i in idx:
        p=lst[i]
        if x+p.shape[1]+2>W: x=0; y+=h+2; h=0
        at[i]=(x,y); x+=p.shape[1]+2; h=max(h,p.shape[0])
    q=np.zeros((y+h+2,W,4),np.uint8); q[...,:3]=INK
    for i,(a,b) in at.items(): p=lst[i]; q[b:b+p.shape[0],a:a+p.shape[1]]=p
    return q,at
def write():
    heads=[]; bodies=[]; seen={}
    def store(lst,im,dx=0,dy=0):
        m=im[...,3]>4; ys,xs=np.nonzero(m); x0,x1,y0,y1=max(0,xs.min()-1),min(256,xs.max()+2),max(0,ys.min()-1),min(256,ys.max()+2); q=im[y0:y1,x0:x1].copy(); q[q[...,3]==0]=(*INK,0); k=(id(lst),q.shape,q.tobytes())
        if k not in seen: lst.append(q); seen[k]=len(lst)-1
        return [seen[k],int(x0+dx),int(y0+dy)]
    HO={}; BO={}
    for i,n in enumerate(list(F)+list(MORE)):
        more=n in MORE; m_=n; n=MORE.get(n,n); r=cut(n); lid=lids(r['head']); eyes=lid is not None; HO[m_]={}
        for k,(s,h) in enumerate(TONES):
            if n in GREY and h!=4: continue
            im=headed(n,s,h,(k*3+i*3)%8+1 if k%4 or more else 0); HO[m_][(s,h)]=(store(heads,im),store(heads,lids_in(lid,r,s)) if eyes else None)
        if more: continue
        v=[]; full=not arms(n)
        for s in range(4):
            for q in range(7):
                c=0 if q==0 else (i*3+q+s)%8+1; row=[s,store(bodies,dressed(n,s,c))]
                for k in ('near','far'):
                    if full: row.append(None); continue
                    im,j,fist=sleeved(n,k,s,c); t=shoulder(n,k); row.append(store(bodies,im,t[0]-j[0],t[1]-j[1]))
                legs=[]
                for g,(p,j) in enumerate(r['legs']):
                    legs.append(store(bodies,p)+[*j,g])
                row.append(legs); v.append(row)
        joints={}
        if not full:
            for k in ('near','far'):
                _,j,fist=sleeved(n,k,0,0); t=shoulder(n,k); joints[k]=[*t,fist[0]+t[0]-j[0],fist[1]+t[1]-j[1]]
        BO[n]=(v,joints)
    HS,ha=shelf(heads,2048); BS,ba=shelf(bodies,4096); print('heads',HS.shape,len(heads),'bodies',BS.shape,len(bodies))
    Image.fromarray(HS).save(A+'folk_heads.webp',quality=93,method=5,exact=True); Image.fromarray(BS).save(A+'folk_bodies.webp',quality=93,method=5,exact=True)
    spot=lambda e,l,at:[*at[e[0]],l[e[0]].shape[1],l[e[0]].shape[0],e[1],e[2]] if e else []
    with open(R+'folk.gd','w') as f:
        f.write('extends RefCounted\n## Written by tools/godot-art/citizens.py. Every rect: atlas x, y, w, h, place x, y.\nconst GOODS=["bread","mug","purse","book","flowers","apples","lantern","ring"]\n## neck: where the head turns. skin and hair: [head, closed eyes]\nconst HEADS={\n')
        for n,h in HO.items(): f.write('\t"%s":{"neck":%s,%s},\n'%(n,list(F[MORE.get(n,n)]['neck']),','.join('"%d%d":[%s,%s]'%(s,c,spot(a,heads,ha),spot(l,heads,ha)) for (s,c),(a,l) in h.items())))
        f.write('}\n## near, far: shoulder and fist. v: [skin, body, near arm, far arm, [legs: with joint and beat]]\nconst BODIES={\n')
        for n,(v,j) in BO.items(): f.write('\t"%s":{"neck":%s,"near":%s,"far":%s,"v":[%s]},\n'%(n,list(F[n]['neck']),j.get('near',[]),j.get('far',[]),','.join('[%d,%s,%s,%s,[%s]]'%(s,spot(b,bodies,ba),spot(a,bodies,ba),spot(q,bodies,ba),','.join(str(spot(l,bodies,ba)+l[3:]) for l in g)) for s,b,a,q,g in v)))
        f.write('}\n')
def lids_in(lid,r,s):
    im=lid.copy(); tone(im,(im[...,3]>0)&(im[...,:3].max(-1)>90),r['skinref'],SKINS[s]); return im
if __name__=='__main__' and len(sys.argv)<3: write()
if __name__=='__main__' and len(sys.argv)>2:
    rows=[]
    for i,n in enumerate(F):
        r=cut(n); a=arms(n); row=[]
        for t in range(4):
            s,h,c=[(0,2,0),(0,2,0),(2,3,1+i%8),(1,4,1+(i+3)%8)][t]
            d=np.zeros((256,256,3),np.uint8)+np.uint8([120,165,120])
            for k,(p,j) in enumerate(r['legs']): whole(d,p,j,None,(0,0,14,0)[t]*(1-2*k))
            whole(d,dressed(n,s,c) if t else r['body'])
            if t:
                if 'near' in a: p,j,_=sleeved(n,'near',s,c); whole(d,p,j,shoulder(n,'near'),(0,0,-130,0)[t])
                whole(d,headed(n,s,h,c),F[n]['neck'],None,(0,0,7,0)[t])
                if t==3 and lids(r['head']) is not None: pass
                if 'far' in a: p,j,_=sleeved(n,'far',s,c); whole(d,p,j,shoulder(n,'far'),(0,0,-120,0)[t])
            row.append(d)
        rows.append(np.hstack(row))
    for i in range(0,len(rows),8): Image.fromarray(np.vstack([np.hstack(rows[k:k+2]+[np.zeros_like(rows[0])]*(2-len(rows[k:k+2]))) for k in range(i,min(i+8,len(rows)),2)])).save(sys.argv[2].replace('.png','%d.png'%(i//8)))
