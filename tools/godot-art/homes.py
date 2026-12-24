"""Buildings in one painted style. Restores homes.webp from the original paintings and assembles the ten that used
to be flat drawings (homes2.webp) out of the same painted walls, roofs, towers and signs. bridge.webp is repainted plank by plank."""
import cv2, numpy as np, os, io, subprocess
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'); A=ROOT+'/godot/art/'
def orig(n,rev='dbd64e4'): return np.asarray(Image.open(io.BytesIO(subprocess.run(['git','-C',ROOT,'show',rev+':godot/art/'+n],capture_output=True,check=True).stdout)).convert('RGBA')).copy()
rng=np.random.default_rng(4); H=orig('homes.webp'); INK=(46,28,26)
H[8:68,256+143:512]=0; H[256+4:256+33,512+146:512+216]=0            # the game makes its own smoke
Image.fromarray(H).save(A+'homes.webp',quality=94,method=6,exact=True)
items=np.asarray(Image.open(A+'items.webp').convert('RGBA')); cast=np.asarray(Image.open(A+'cast.webp').convert('RGBA'))
def cell(k,s=H): return s[k//4*256:k//4*256+256,k%4*256:k%4*256+256].copy()
def cut(im,box=None,poly=None):
    if poly is not None:
        m=np.zeros(im.shape[:2],np.uint8); cv2.fillPoly(m,[np.array(poly,np.int32)],255); im=im.copy(); im[m==0]=0
    if box: x0,y0,x1,y1=box; im=im[y0:y1,x0:x1]
    return im.copy()
def size(im,w,h): return np.asarray(Image.fromarray(im).resize((int(w),int(h)),Image.LANCZOS)).copy()
def put(dst,im,x,y):
    x,y=int(x),int(y); h,w=im.shape[:2]; X0,Y0=max(0,x),max(0,y); X1,Y1=min(dst.shape[1],x+w),min(dst.shape[0],y+h); s=im[Y0-y:Y1-y,X0-x:X1-x].astype(float); d=dst[Y0:Y1,X0:X1].astype(float)
    a=s[...,3:]/255; b=d[...,3:]/255; o=a+b*(1-a); rgb=(s[...,:3]*a+d[...,:3]*b*(1-a))/np.maximum(o,1e-4); dst[Y0:Y1,X0:X1]=np.concatenate([rgb,o*255],-1).clip(0,255).astype(np.uint8)
def dye(im,hue,sat=1.0,val=1.0,src='red',box=None):
    h=cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV).astype(float); H_,S_=h[...,0],h[...,1]
    m=((H_<11)|(H_>170))&(S_>108) if src=='red' else (H_>95)&(H_<125)&(S_>90)
    k=m.astype(np.float32)
    if box: z=np.zeros_like(k); x0,y0,x1,y1=box; z[y0:y1,x0:x1]=1; k*=z
    k=cv2.GaussianBlur(k,(3,3),0)[...,None]; n=h.copy(); n[...,0]=hue; n[...,1]=(S_*sat).clip(0,255); n[...,2]=(h[...,2]*val).clip(0,255)
    c=cv2.cvtColor(n.astype(np.uint8),cv2.COLOR_HSV2RGB); out=im.copy(); out[...,:3]=(im[...,:3]*(1-k)+c*k).astype(np.uint8); return out
def flip(im): return im[:,::-1].copy()
def disc(im,x,y,rx,ry,col):
    big=np.zeros((*im.shape[:2],4),np.uint8); cv2.ellipse(big,(int(x*16),int(y*16)),(int(rx*16),int(ry*16)),0,0,360,(*col,255),-1,cv2.LINE_AA,4); big[...,:3]=col; put(im,big,0,0)
def fish(w,tone):
    k=4; im=np.zeros((40*k,18*k,4),np.uint8)
    def shape(g,col):
        cv2.ellipse(im,(9*k,17*k),(int((5.6+g)*k),int((12+g)*k)),0,0,360,(*col,255),-1,cv2.LINE_AA); cv2.fillPoly(im,[np.int32([(9,25-g),(3-g,37+g),(9,34+g),(15+g,37+g)])*k],(*col,255),cv2.LINE_AA)
    shape(1.5,INK); shape(0,tone); cv2.ellipse(im,(7*k,16*k),(2*k,9*k),0,0,360,(*[min(255,c+45) for c in tone],255),-1,cv2.LINE_AA); cv2.circle(im,(10*k,9*k),int(1.4*k),(*INK,255),-1,cv2.LINE_AA)
    for y in (16,21): cv2.ellipse(im,(9*k,y*k),(4*k,2*k),0,0,180,(*[int(c*.7) for c in tone],255),k//2,cv2.LINE_AA)
    return size(im,w,w*40/18)
bread=cell(1,items); heart=cell(12,items); tav=cell(8); mkt=cell(7); sack=cut(mkt,poly=[(52,193),(72,193),(76,200),(75,206),(83,218),(83,232),(76,238),(48,238),(41,230),(41,218),(50,206),(48,199)],box=(40,192,85,239)); basket=cut(mkt,(185,188,227,234)); barrel=cut(tav,(9,200,42,236))
out={}
def sign(im,x,y,rx,ry,pic,w): disc(im,x,y,rx,ry,(92,56,32)); disc(im,x,y-1,rx-2,ry-2,(110,68,38)); q=size(cut(pic,box=Image.fromarray(pic).getbbox()),w,w*0.9); put(im,q,x-q.shape[1]/2,y-q.shape[0]/2)
b=dye(tav,13,1.0,1.12,box=(0,0,256,112)); sign(b,221,133,23,21,bread,38); put(b,size(sack,46,50),200,192); put(b,sack,176,198); out['Bakery']=b
b=dye(flip(tav),62,.62,.92,box=(0,0,256,112)); sign(b,35,133,23,21,heart,32); out['Hospital']=b
b=cell(9); b[0:34]=0; b=dye(b,82,.78,1.02,'blue',(0,20,256,166)); th=cell(15); put(b,cut(th,(122,5,172,40)),149,0); clock=cut(th,poly=[(137+25*np.cos(t),113+25*np.sin(t)) for t in np.linspace(0,6.28,40)],box=(111,87,163,139)); disc(b,155,146,27,27,(150,128,100)); put(b,clock,129,120); out['School']=b
b=dye(th,92,.74,.74,box=(0,0,256,150)); book=cut(cast[512:768,256:512],poly=[(162,98),(202,93),(206,100),(192,170),(152,176),(146,168)]); 
disc(b,137,113,19,19,(38,66,104)); q=size(cut(book,box=Image.fromarray(book).getbbox()),22,28); put(b,q,126,99); out['Library']=b
cas=cell(0); tower=cut(cas,poly=[(24,50),(90,50),(90,112),(88,124),(80,132),(80,158),(77,190),(78,205),(80,236),(10,240),(10,206),(34,196),(38,132),(24,124)])
bar=cell(11); mid=cut(bar,(118,112,184,236))
b=np.zeros((256,256,4),np.uint8); m=size(mid,96,150); put(b,m,80,90)
t=size(cut(tower,(8,48,92,242)),96,222); put(b,t,0,20); put(b,flip(t),160,20)
# the gate stands open: look through the arch at the road behind
gx,gy=(143-118)/66*96+80,(228-112)/124*150+90; gate=np.zeros((256,256),np.uint8); cv2.fillPoly(gate,[np.int32([(gx-23,gy+4),(gx-23,gy-34),(gx-17,gy-47),(gx,gy-54),(gx+17,gy-47),(gx+23,gy-34),(gx+23,gy+4)])],255)
b[gate>0]=0; edge=(cv2.dilate(gate,np.ones((3,3),np.uint8))>0)&(gate==0); b[edge]=(*INK,255)
for i in range(-2,3):
    x=int(gx+i*9); top=int(gy-52+abs(i)*4); cv2.line(b,(x,top),(x,int(gy-33)),(*INK,255),5); cv2.line(b,(x,top),(x,int(gy-34)),(122,116,120,255),2)
cv2.line(b,(int(gx-21),int(gy-38)),(int(gx+21),int(gy-38)),(*INK,255),4); cv2.line(b,(int(gx-21),int(gy-38)),(int(gx+21),int(gy-38)),(122,116,120,255),1); out['Gate']=b
b=np.zeros((256,256,4),np.uint8); s=cut(bar,(98,113,125,180)); lowr=cut(bar,(98,138,125,178))
for i in range(9):
    f=(lambda q:flip(q)) if i%2 else (lambda q:q); x=6+i*27
    for y in (188,150): put(b,f(lowr) if (i+y//38)%2 else f(cut(bar,(98,140,125,180))),x,y)
    put(b,f(s),x,88)
base=np.nonzero(b[...,3].any(0))[0]; b[96:228,base[0]:base[0]+3]=(*INK,255); b[96:228,base[-1]-2:base[-1]+1]=(*INK,255)
for x in (44,184): put(b,cut(bar,poly=[(126,130),(163,130),(163,166),(144,180),(126,166)],box=(124,130,164,181)),x-6,122)
bush=cut(cas,(38,204,86,242)); grass=cut(bar,(150,226,250,242))
for x in (-4,60,130,196): put(b,size(grass,96,18),x,220)
put(b,bush,96,198); put(b,size(flip(bush),40,34),212,204); put(b,size(bush,36,30),-2,208); out['Wall']=b
b=np.zeros((256,256,4),np.uint8); T=np.zeros((256,100,4),np.uint8); put(T,cut(cas,poly=[(37,186),(76,186),(78,204),(88,216),(88,242),(8,242),(8,208),(34,204)],box=(8,186,92,242)),0,200); body=cut(cas,poly=[(37,134),(75,134),(75,192),(35,192)],box=(34,134,78,192)); body[:,41:43]=np.where(body[:,41:43,3:]>0,np.array([*INK,255]),0); put(T,size(body,48,58),24,116); put(T,size(body,50,58),23,152)
put(T,cut(tower,(20,48,92,136)),12,36); T=dye(T,104,.86,.92,box=(0,0,100,112)); put(b,size(T,112,256),70,-6); out['Watchtower']=b
b=cell(14); b=dye(b,104,.80,.86,box=(0,0,256,128))
for x0,x1 in ((87,143),(153,196)):
    cv2.rectangle(b,(x0,130),(x1,170),(48,30,24,255),-1)
    cv2.line(b,(x0,133),(x1,133),(150,104,60,255),2)
    for i in range(3): put(b,fish(15,[(96,150,186),(206,128,96),(120,170,150)][(i+x0)%3]),x0+4+i*(x1-x0-8)/3,134)
sign(b,225,133,15,15,np.pad(fish(60,(110,164,200)),((0,0),(36,36),(0,0))),30)
put(b,barrel,16,196); put(b,barrel,44,202); put(b,size(barrel,30,33),28,176); put(b,basket,180,196); out['Port']=b
b=flip(cell(2)); b=dye(b,13,.62,.74,box=(0,70,200,256)); put(b,barrel,146,204); put(b,sack,118,196); put(b,size(sack,38,42),92,202); out['Warehouse']=b
sheet=np.zeros((768,1024,4),np.uint8); order=['Bakery','Gate','School','Library','Wall','Watchtower','Port','Hospital','Warehouse']
for i,k in enumerate(order): sheet[i//4*256:i//4*256+256,i%4*256:i%4*256+256]=out[k]
Image.fromarray(sheet).save(A+'homes2.webp',quality=94,method=6,exact=True)
# the bridge, plank by plank
B=size(orig('bridge.webp','1f8fab9'),560,560); a=B[...,3]; g=B[...,:3].min(-1); solid=((g>70)&(a>150)).astype(np.uint8); n,lab,st,_=cv2.connectedComponentsWithStats(solid,connectivity=4)
yy,xx=np.mgrid[0:560,0:560]; P=np.zeros((560,560,3),float)+np.array(INK); grain=cv2.GaussianBlur(rng.normal(0,1,(560,560)).astype(np.float32),(0,0),sigmaX=1.1,sigmaY=14)*9; fleck=cv2.GaussianBlur(rng.normal(0,1,(560,560)).astype(np.float32),(0,0),1.2)*2.4
for i in range(1,n):
    if st[i,4]<12: continue
    m=lab==i; pale=B[m][:,2].mean()>135; tone=np.array([222,184,122] if pale else [[196,132,66],[182,118,56],[206,144,76],[188,124,64]][rng.integers(4)],float)*rng.uniform(.94,1.05)
    d=cv2.distanceTransform(m.astype(np.uint8),cv2.DIST_L2,3); lightv=np.clip((d-1)/5,0,1); x0,y0,w,h=st[i,:4]; side=1.10-0.26*((xx-x0)/max(w,1)); 
    if pale: side=1.12-0.30*((yy-y0-(0))/max(h,1))
    shade=(0.74+0.26*lightv)*side+(grain+fleck)*0.035; P[m]=(tone*shade[...,None])[m]
P=P.clip(0,255); B=np.dstack([P.astype(np.uint8),a]); Image.fromarray(B).save(A+'bridge.webp',quality=92,method=6,exact=True)
v=np.zeros((768,1024+560,3),np.uint8)+np.array([150,185,140],np.uint8); w=np.dstack([v,np.full(v.shape[:2],255,np.uint8)]); put(w,sheet,0,0); put(w,B,1024,0); Image.fromarray(w[...,:3]).save('/tmp/v/new.jpg',quality=90)
