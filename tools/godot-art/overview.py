"""Paints the town seen from above: grass and road textures come from our own valley.png, roads, river and square are drawn here."""
import cv2, numpy as np, os
from PIL import Image
A=os.path.join(os.path.dirname(__file__),'../../godot/art/')
W,H=2560,1760
rng=np.random.default_rng(7)
val=np.asarray(Image.open(A+'valley.png').convert('RGB'))
vh,vw=val.shape[:2]

def tile(crop,size,soft):
    """Take the shading out of a painted crop and mirror it, so that it repeats without a seam."""
    c=crop.astype(np.float32); low=cv2.GaussianBlur(c,(0,0),soft,borderType=cv2.BORDER_REFLECT)
    c=np.clip(c-low+c.mean((0,1)),0,255)
    c=np.concatenate([c,c[:,::-1]],1); c=np.concatenate([c,c[::-1]],0)
    n=np.tile(c,(size[1]//c.shape[0]+1,size[0]//c.shape[1]+1,1))[:size[1],:size[0]]
    return n
grass=tile(cv2.medianBlur(val[int(vh*.555):int(vh*.655),int(vw*.2):int(vw*.8)].copy(),3),(W,H),9)
dirt=tile(cv2.medianBlur(val[int(vh*.725):int(vh*.77),int(vw*.1):int(vw*.9)].copy(),9),(W,H),6)
def noise(scale,amp):
    n=rng.normal(size=(H//scale+3,W//scale+3)).astype(np.float32)
    n=cv2.resize(n,(W,H),interpolation=cv2.INTER_CUBIC); return n*amp
print(grass.mean((0,1)),dirt.mean((0,1)))
shade=noise(150,.05)+noise(46,.028)
grass=grass*(1+shade[...,None])
grass[...,0]*=1+noise(210,.06); 
ink=np.array([72,58,36],np.float32); cream=np.array([244,226,164],np.float32)

def wob(p,amp=7):
    out=[]
    for (x0,y0),(x1,y1) in zip(p,p[1:]):
        n=max(2,int(np.hypot(x1-x0,y1-y0)/26))
        for i in range(n): 
            t=i/n; out.append((x0+(x1-x0)*t,y0+(y1-y0)*t))
    out.append(p[-1]); out=np.array(out,np.float32)
    j=rng.normal(size=out.shape).astype(np.float32)*amp; j=cv2.GaussianBlur(j,(1,9),2); j[0]=j[-1]=0
    return out+j*2
def stroke(mask,pts,width,amp=7):
    cv2.polylines(mask,[np.round(wob(pts,amp)*8).astype(np.int32)],False,255,int(width),cv2.LINE_AA,3)
def mask(): return np.zeros((H,W),np.uint8)
def edge(img,m,color,width,alpha):
    d=cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(width*2+1,)*2)); r=(cv2.subtract(d,m).astype(np.float32)/255*alpha)[...,None]
    return img*(1-r)+color*r
def lay(img,tex,m,soft=0):
    a=m.astype(np.float32)/255
    if soft: a=cv2.GaussianBlur(a,(0,0),soft)
    a=a[...,None]; return img*(1-a)+tex*a

import json
def bend(p):
    for _ in range(2):
        q=[p[0]]
        for m,n in zip(p,p[1:]): q+=[(m[0]*.75+n[0]*.25,m[1]*.75+n[1]*.25),(m[0]*.25+n[0]*.75,m[1]*.25+n[1]*.75)]
        p=q+[p[-1]]
    return p
MAP=json.load(open(A+'../map.json'))
ROADS=[bend([MAP['nodes'][n] for n in r]) for r in MAP['roads']]
river=mask(); stroke(river,bend([(2240,-40),(2190,170),(2270,420),(2330,650),(2300,930),(2350,1180),(2290,1450),(2340,1800)]),196,10)
def trees_patches(img,n,lo,hi,col,al,where=None):
    m=mask()
    for _ in range(n):
        x,y=rng.integers(0,W),rng.integers(0,H); cv2.ellipse(m,(int(x),int(y)),(int(rng.integers(lo,hi)),int(rng.integers(lo,hi)//2)),0,0,360,255,-1,cv2.LINE_AA)
    a=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),18)[...,None]*al
    return img*(1-a)+np.array(col,np.float32)*a
base=trees_patches(grass,70,40,150,(122,176,34),.22)
base=trees_patches(base,46,50,150,(196,214,70),.2)

def details(img,avoid,n):
    """Tufts, flowers and pebbles, painted small so the meadow is not flat."""
    o=img.astype(np.float32)
    beds=[(rng.integers(60,W-60),rng.integers(60,H-60)) for _ in range(n//26)]
    for j in range(n):
        if j%4==0: x,y=int(rng.integers(20,W-20)),int(rng.integers(20,H-20))
        else:
            bx,by=beds[j%len(beds)]; x,y=int(np.clip(bx+rng.normal()*46,20,W-20)),int(np.clip(by+rng.normal()*26,20,H-20))
        if avoid[max(0,y-9):y+9,max(0,x-9):x+9].any(): continue
        k=rng.random()
        if k<.72:
            for i in range(int(rng.integers(3,6))):
                dx=(i-2)*4; g=(70+int(rng.integers(0,40)),132+int(rng.integers(0,40)),26)
                cv2.line(o,(x+dx//2,y),(x+dx,y-int(rng.integers(7,15))),g,2,cv2.LINE_AA)
        elif k<.93:
            c=[(255,250,236),(250,214,74),(236,96,92),(178,142,232)][int(rng.integers(0,4))]
            for a in range(5):
                cv2.circle(o,(int(x+3.6*np.cos(a*1.257)),int(y+3*np.sin(a*1.257))),3,c,-1,cv2.LINE_AA)
            cv2.circle(o,(x,y),2,(240,170,40),-1,cv2.LINE_AA)
        else:
            r=int(rng.integers(4,8)); cv2.ellipse(o,(x,y),(r+1,r-1),0,0,360,(92,84,70),-1,cv2.LINE_AA); cv2.ellipse(o,(x,y-1),(r-1,r-3),0,0,360,(196,188,166),-1,cv2.LINE_AA)
    return o
def water(img):
    bank=cv2.dilate(river,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(39,39)))
    img=edge(img,bank,ink,3,.55); img=lay(img,dirt*np.array([1.02,.98,.86],np.float32),bank)
    d=cv2.distanceTransform(river,cv2.DIST_L2,5); t=np.clip(d/92,0,1)[...,None]
    w=np.array([112,206,214],np.float32)*(1-t)+np.array([30,132,176],np.float32)*t
    w=w*(1+noise(26,.05)[...,None])
    for _ in range(330):
        x,y=int(rng.integers(2090,2460)),int(rng.integers(0,H))
        if river[y,min(W-1,x)]: cv2.ellipse(w,(x,y),(int(rng.integers(9,24)),3),0,190,350,(196,240,236),2,cv2.LINE_AA)
    img=edge(img,river,ink,3,.8); return lay(img,w,river)

def paint(paths,wide,square):
    r=mask()
    for i,p in enumerate(paths): stroke(r,p,wide if i<2 else wide*.78,8)
    if square: cv2.ellipse(r,(1280,930),(248,152),0,0,360,255,-1,cv2.LINE_AA)
    free=cv2.dilate(cv2.max(r,river),np.ones((25,25),np.uint8))
    img=details(base.copy(),free,3300)
    img=edge(img,r,np.array([96,120,34],np.float32),9,.5); img=edge(img,r,ink,3,.55)
    d=cv2.distanceTransform(r,cv2.DIST_L2,5); lit=(1.0-.13*np.exp(-d/7))[...,None]
    img=lay(img,dirt*lit*(1+noise(60,.03)[...,None]),r)
    for _ in range(1500 if square else 500):   # flat stones and cart marks in the road
        x,y=int(rng.integers(10,W-10)),int(rng.integers(10,H-10))
        if d[y,x]<16: continue
        a,b=int(rng.integers(5,15)),int(rng.integers(3,6))
        cv2.ellipse(img,(x,y),(a,b),0,0,360,(176,128,72),2,cv2.LINE_AA); cv2.ellipse(img,(x,y-1),(a-1,b-1),0,0,360,(233,204,150),-1,cv2.LINE_AA)
    if square:
        s=mask(); cv2.ellipse(s,(1280,930),(214,128),0,0,360,255,-1,cv2.LINE_AA)
        img=edge(img,s,ink,4,.85); st=np.full_like(img,(96,82,70))
        for ring in range(9):
            ra=ring*25+12; n=max(1,int(2*np.pi*ra/42))
            for k in range(n):
                t0=(k+(ring%2)*.5)/n*360; c=np.array([206,196,176])+rng.integers(-16,16)
                q=[]
                for a in np.linspace(t0+90/max(ra,14),t0+360/n-90/max(ra,14),6): q.append((1280+(ra+11)*np.cos(np.radians(a)),930+(ra+11)*.6*np.sin(np.radians(a))))
                for a in np.linspace(t0+360/n-90/max(ra,14),t0+90/max(ra,14),6): q.append((1280+max(0,ra-11)*np.cos(np.radians(a)),930+max(0,ra-11)*.6*np.sin(np.radians(a))))
                cv2.fillPoly(st,[np.round(np.array(q)*8).astype(np.int32)],tuple(float(v) for v in c),cv2.LINE_AA,3)
        img=lay(img,st,s)
    img=water(img)
    v=np.clip(1-.0*img,1,1)
    return np.clip(img,0,255).astype(np.uint8)
meadow=paint([bend([(1300,560),(1250,760),(1290,930),(1240,1160),(1310,1400),(1280,1760)]),bend([(640,980),(960,910),(1280,935),(1620,980),(1900,920),(2230,930)])],26,False)
town=paint(ROADS,74,True)
Image.fromarray(meadow).save(A+'meadow.webp',quality=90,method=6)
Image.fromarray(town).save(A+'town.webp',quality=90,method=6)
c=np.concatenate([cv2.resize(meadow,(1280,880),interpolation=cv2.INTER_AREA),cv2.resize(town,(1280,880),interpolation=cv2.INTER_AREA)],1)
Image.fromarray(c).save('/tmp/ground.png'); Image.fromarray(town[700:1300,900:1900]).save('/tmp/ground2.png')
