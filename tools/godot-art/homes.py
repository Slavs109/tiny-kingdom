"""Buildings in one painted style. Restores homes.webp from the original paintings and assembles the ten that used
to be flat drawings (homes2.webp) out of the same painted walls, roofs, towers and signs. bridge.webp is repainted plank by plank."""
import cv2, numpy as np, os, io, subprocess
from PIL import Image
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'); A=ROOT+'/godot/art/'
def orig(n,rev='dbd64e4'): return np.asarray(Image.open(io.BytesIO(subprocess.run(['git','-C',ROOT,'show',rev+':godot/art/'+n],capture_output=True,check=True).stdout)).convert('RGBA')).copy()
rng=np.random.default_rng(4); H=orig('homes.webp'); INK=(46,28,26)
H[8:68,256+143:512]=0; H[256+4:256+36,512+146:512+216]=0            # the game makes its own smoke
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
bush=cut(cas,poly=[(38,236),(38,222),(46,212),(56,206),(68,206),(78,212),(84,224),(84,238),(60,242)],box=(36,204,88,243)); grass=cut(bar,(150,226,250,242))
for i in range(9): put(b,(lambda q:flip(q) if i%2 else q)(lowr)[:34],6+i*27,190)
for x in (-4,60,130,196): put(b,size(grass,96,18),x,216)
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
# ---- what moves. The still painting loses the part; the part is kept whole and drawn over (or under) it.
still={}; parts=[]; moves={}
def base(kind):
    if kind not in still: still[kind]=out[kind].copy() if kind in out else cell({'Castle':0,'House':1,'Mill':3,'Sawmill':4,'Quarry':5,'Market':7,'Tavern':8,'Church':9,'Mage tower':10,'Barracks':11,'Mine':13,'Stables':14,'Town hall':15}[kind])
    return still[kind]
def m_(poly): z=np.zeros((256,256),np.uint8); cv2.fillPoly(z,[np.array(poly,np.int32)],255); return z>0
def box_(x0,y0,x1,y1): return m_([(x0,y0),(x1,y0),(x1,y1),(x0,y1)])
def circ(x,y,r): yy,xx=np.mgrid[0:256,0:256]; return (xx-x)**2+(yy-y)**2<r*r
def keep(kind,piece,joint,motion,amp,speed,under=False):
    ys,xs=np.nonzero(piece[...,3]>8); x0,y0,x1,y1=xs.min(),ys.min(),xs.max()+1,ys.max()+1; parts.append(piece[y0:y1,x0:x1]); moves.setdefault(kind,[]).append([len(parts)-1,int(x0),int(y0),*joint,motion,amp,speed,under])
def take(kind,mask,fill=None):
    b=base(kind); mask=mask&(b[...,3]>0); p=b.copy(); p[~mask]=0
    if fill is None: b[mask]=0
    elif isinstance(fill,tuple): b[mask]=(*fill,255)
    else: b[mask]=fill[mask]
    return p
def inpaint(kind,mask):
    b=base(kind); return np.dstack([cv2.inpaint(b[...,:3].copy(),cv2.dilate((mask|(b[...,3]<100)).astype(np.uint8),np.ones((3,3),np.uint8)),4,cv2.INPAINT_TELEA),np.full((256,256),255,np.uint8)])
def tile(src): h,w=src.shape[:2]; r=np.vstack([np.hstack([src,flip(src)]*(256//w//2+2))]*(256//h+2)); return r[:256,:256]
# the mill: four sails on one hub, tower and roof made good behind them
sail=m_([(60,54),(84,18),(94,20),(136,70),(140,88),(146,90),(150,92),(178,18),(190,18),(216,38),(214,46),(172,96),(170,102),(228,136),(228,144),(208,170),(200,170),(162,128),(158,112),(150,112),(124,176),(116,176),(88,160),(88,152),(130,106),(144,104),(136,88),(66,62)])|circ(153,97,13)
mill=base('Mill'); roof=m_([(66,120),(70,112),(100,82),(142,62),(150,62),(182,116),(170,122)]); tower=m_([(82,118),(168,118),(176,168),(176,172),(72,172),(72,166)])
back=np.zeros((256,256,4),np.uint8); red=tile(np.dstack([cell(4)[62:92,88:138,:3],np.full((30,50),255,np.uint8)])); stone=tile(np.dstack([cas[136:182,40:74,:3],np.full((46,34),255,np.uint8)]))
back[tower]=stone[tower]; back[roof]=red[roof]; sh=np.zeros((256,256),np.uint8); sh[roof|tower]=1; rim=(sh>0)&(cv2.erode(sh,np.ones((5,5),np.uint8))==0); back[rim]=(*INK,255); back[118:122][:, 84:170]=(*INK,255)
wide=cv2.dilate(sail.astype(np.uint8),np.ones((9,9),np.uint8))>0; blades=take('Mill',sail,back); mb=base('Mill'); rest=wide&~sail; sky=rest&~(roof|tower)&(np.mgrid[0:256,0:256][0]<175); mb[sky]=0; fix=rest&(roof|tower)&(np.mgrid[0:256,0:256][0]<166); mb[fix]=back[fix]
n,lab,st,_=cv2.connectedComponentsWithStats((mb[...,3]>60).astype(np.uint8),connectivity=8)
for i in range(1,n):
    if st[i,4]<300: mb[lab==i]=0
keep('Mill',blades,(153,97),'spin',1,.55)
# the sawmill: a wheel under the water, and the blade behind its beam
b=base('Sawmill'); seen=m_([(14,168),(18,140),(38,120),(58,118),(70,128),(82,145),(87,170),(87,196),(66,199),(60,178),(56,173),(30,172),(18,180)])&circ(52,168,38); src=b.copy(); src[~seen]=0; whole=np.zeros_like(b)
for k in range(8):
    M=cv2.getRotationMatrix2D((52,168),45*k,1); r=cv2.warpAffine(src,M,(256,256)); g=(whole[...,3]<200)&(r[...,3]>200); whole[g]=r[g]
whole[~circ(52,168,36)]=0; take('Sawmill',seen&circ(52,168,37)); keep('Sawmill',whole,(52,168),'spin',1,1.1,True)
blade=m_([(156,160),(156,146),(166,134),(182,130),(200,136),(210,148),(211,160)]); src=base('Sawmill').copy(); src[~(blade&circ(183,160,29))]=0; lum=src[...,:3].astype(int); src[(lum.max(-1)<78)&~circ(183,160,22)]=0
full=src.copy(); r=cv2.warpAffine(src,cv2.getRotationMatrix2D((183,160),180,1),(256,256)); g=(full[...,3]<200)&(r[...,3]>200); full[g]=r[g]; take('Sawmill',blade&circ(183,160,29)); keep('Sawmill',full,(183,160),'spin',1,9.0,True)
keep('Quarry',take('Quarry',m_([(214,66),(224,66),(225,100),(234,118),(243,127),(243,160),(195,160),(195,127),(210,116),(214,100)])),(219,64),'swing',5,1.1)
for k,x in (('Church',155),('School',155)): keep(k,take(k,m_([(x-6,63),(x+6,63),(x+11,92),(x-11,92)]),(52,34,34)),(x,64),'swing',16,2.6)
for k,cx,cy,r in (('School',155,147,13),('Town hall',137,113,13)): b=base(k); g=circ(cx,cy,r); b[g]=(250,238,206,255); moves.setdefault(k,[]).append([-1,0,0,cx,cy,'clock',r,0,False])
for k,x0,y0,x1,y1,pole in (('Castle',62,58,88,75,0),('Castle',133,16,185,42,0),('Castle',196,58,231,76,0),('Barracks',69,40,113,63,0),('Barracks',194,53,235,73,0),('Town hall',130,16,171,37,0),
    ('Gate',61,33,92,51,0),('Gate',164,33,195,51,1),('School',159,11,199,32,0),('Library',133,17,172,38,0),('Watchtower',130,41,161,57,0)): keep(k,take(k,box_(x0,y0,x1,y1)),(x1 if pole else x0,(y0+y1)//2),'flag',-1 if pole else 1,6.5)
def board(kind,x0,y0,x1,y1,jx,jy):
    q=box_(x0,y0,x1,y1); keep(kind,take(kind,q),(jx,jy),'swing',3.2,1.7)
board('Tavern',193,99,251,165,221,96); board('Bakery',193,99,251,165,221,96); board('Hospital',4,99,63,165,34,96); board('Port',209,115,246,154,227,112); board('Stables',209,115,246,154,227,112)
for k in ('Port','Stables'): pass
q=m_([(147,98),(157,98),(163,118),(162,146),(142,146),(141,118)]); keep('Mine',take('Mine',q,inpaint('Mine',q)),(152,99),'swing',7,1.9)
q=circ(188,123,27)&(np.mgrid[0:256,0:256][0]<144); keep('Mage tower',take('Mage tower',q),(187,123),'spin',1,.8)
for q,j,sp in ((m_([(88,172),(94,152),(100,142),(112,136),(120,136),(124,146),(136,164),(132,172)]),(98,172),1.3),(m_([(152,172),(158,152),(166,142),(174,136),(182,136),(186,146),(196,162),(192,171)]),(162,172),1.0)):
    b=base('Stables'); p=b.copy(); q&=(b[...,:3].max(-1)>76)|(cv2.dilate((b[...,:3].max(-1)>110).astype(np.uint8),np.ones((5,5),np.uint8))>0); keep('Stables',take('Stables',q,(58,38,30)),j,'nod',5,sp)
for z in ((89,137,141,171),(155,137,196,171)): base('Stables')[box_(*z)]=(52,34,27,255)
b=base('Port')
for x0,x1 in ((89,142),(154,195)): keep('Port',take('Port',box_(x0,136,x1,169),(48,30,24)),((x0+x1)//2,135),'hang',2.2,1.6)
q=m_([(84,48),(205,58),(205,92),(84,88)])&box_(84,48,205,92); mk=base('Market'); low_=cv2.cvtColor(mk[...,:3],cv2.COLOR_RGB2HSV); hue=((low_[...,0]>84)&(low_[...,0]<112)&(low_[...,1]>90))|((low_[...,0]>17)&(low_[...,0]<27)&(low_[...,1]>150)); q=box_(82,46,207,97)&((cv2.dilate(hue.astype(np.uint8),np.ones((7,7),np.uint8))>0)|(q&box_(84,48,205,74))); q&=~box_(84,46,90,60); red_=(low_[...,0]<8)&(low_[...,1]>150); q&=~(red_&box_(84,84,207,97)); keep('Market',take('Market',q),(144,56),'line',2.4,2.6)
kinds=sorted(still); S3=np.zeros((1280,1024,4),np.uint8)
assert len(kinds)<=20,len(kinds)
for i,k in enumerate(kinds): S3[i//4*256:i//4*256+256,i%4*256:i%4*256+256]=still[k]
Image.fromarray(S3).save(A+'homes3.webp',quality=94,method=6,exact=True)
idx=sorted(range(len(parts)),key=lambda i:-parts[i].shape[0]); at={}; x=y=h=0
for i in idx:
    p=parts[i]
    if x+p.shape[1]+2>512: x=0; y+=h+2; h=0
    at[i]=(x,y); x+=p.shape[1]+2; h=max(h,p.shape[0])
PS=np.zeros((y+h+2,512,4),np.uint8)
for i,(px,py) in at.items(): p=parts[i]; PS[py:py+p.shape[0],px:px+p.shape[1]]=p
Image.fromarray(PS).save(A+'homes_parts.webp',quality=94,method=6,exact=True)
with open(ROOT+'/godot/homes_move.gd','w') as f:
    f.write('extends RefCounted\n## Written by tools/godot-art/homes.py. Part: atlas x, y, w, h, place x, y, joint x, y, motion, how far, how fast, under the painting.\nconst STILL=%s\nconst PARTS={\n'%str(kinds).replace("'",'"'))
    for k in moves: f.write('\t"%s":[%s],\n'%(k,','.join('[%d,%d,%d,%d,%d,%d,%d,%d,"%s",%s,%s,%s]'%(*(at[m[0]] if m[0]>=0 else (0,0)),*((parts[m[0]].shape[1],parts[m[0]].shape[0]) if m[0]>=0 else (0,0)),m[1],m[2],m[3],m[4],m[5],m[6],m[7],str(m[8]).lower()) for m in moves[k])))
    f.write('}\n')
z=np.zeros((1280,1536,4),np.uint8)+np.array([150,185,140,255],np.uint8); put(z,S3,0,0); put(z,PS,1024,0); Image.fromarray(z[...,:3]).save('/tmp/v/move.jpg',quality=90); print(len(kinds),PS.shape)
# ---- three stages of every building: humble (level 1), as painted, and grand (level 5 and up)
EXTRA={'v':None}
def roofmask(im):
    h=cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV).astype(int); H_,S_,V_=h[...,0],h[...,1],h[...,2]; a=im[...,3]>100
    m=a&(S_>95)&(V_>70)&((H_<9)|(H_>172)|((H_>9)&(H_<15)&(S_>165)&(V_>150))|((H_>34)&(H_<74)&(S_>120)&(V_>110)&(S_*V_>19000)*0)|((H_>78)&(H_<118)))
    yy=np.mgrid[0:256,0:256][0]
    if EXTRA['v'] in ('House','Farm','Warehouse'): m|=a&(H_>14)&(H_<28)&(S_>110)&(V_>105)&(yy<(168 if EXTRA['v']=='House' else 178))
    if EXTRA['v']=='Hospital': m|=a&(H_>38)&(H_<78)&(S_>70)&(V_>70)&(yy<128)
    m=cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(cv2.dilate(m,np.ones((3,3),np.uint8)),connectivity=8); k=np.zeros(a.shape,bool)
    for i in range(1,n):
        if st[i,4]>420 and st[i,1]<150: k|=lab==i
    return k&a
def humble(im,seed):
    r=np.random.default_rng(seed); o=im.copy(); f=o[...,:3].astype(float); rm=roofmask(im); v=f.max(-1,keepdims=True)
    k=cv2.GaussianBlur(rm.astype(np.float32),(3,3),0)[...,None]; straw=np.array([176,142,92])*(v/215.); f=f*(1-k)+straw*k
    g=f.mean(-1,keepdims=True); f=(g+(f-g)*.74)*.93; o[...,:3]=f.clip(0,255).astype(np.uint8); ys,xs=np.nonzero(cv2.erode(rm.astype(np.uint8),np.ones((13,13),np.uint8)))
    for _ in range(4 if len(xs)>300 else 0):       # boards nailed over the leaks
        j=r.integers(len(xs)); c=(int(xs[j]),int(ys[j])); w,h=int(r.integers(9,15)),int(r.integers(4,6)); q=cv2.boxPoints((c,(w*2,h*2),float(r.uniform(-22,22)))).astype(np.int32); lay=np.zeros(o.shape,np.uint8); cv2.fillPoly(lay,[q],(*INK,255),cv2.LINE_AA); q2=cv2.boxPoints((c,(w*2-4,h*2-4),float(0))) if 0 else (np.array(q)-np.array(c))*.80+np.array(c); cv2.fillPoly(lay,[q2.astype(np.int32)],(150,108,66,255),cv2.LINE_AA)
        a0=lay[...,3:]/255.*(im[...,3:]>100); o[...,:3]=(o[...,:3]*(1-a0)+lay[...,:3]*a0).astype(np.uint8)
    return o
def grand(im):
    o=im.copy(); rm=roofmask(im); h=cv2.cvtColor(o[...,:3],cv2.COLOR_RGB2HSV).astype(float); h[...,1]=(h[...,1]*1.14).clip(0,255); h[...,2]=(h[...,2]*1.06).clip(0,255); o[...,:3]=cv2.cvtColor(h.astype(np.uint8),cv2.COLOR_HSV2RGB)
    hh=cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV); wall=(hh[...,1]<62)&(hh[...,2]>150)&(im[...,3]>100)&~rm; w=cv2.GaussianBlur(wall.astype(np.float32),(3,3),0)[...,None]*.42; o[...,:3]=(o[...,:3]*(1-w)+np.array([255,250,236])*w).astype(np.uint8)
    solid=cv2.morphologyEx(rm.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8)); cs,_=cv2.findContours(solid,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE); lay=np.zeros(o.shape,np.uint8)
    for c in cs:
        if cv2.contourArea(c)<1100 or c[:,0,1].min()>118: continue
        c=cv2.approxPolyDP(c,1.6,True); cv2.polylines(lay,[c],True,(*INK,255),6,cv2.LINE_AA); cv2.polylines(lay,[c],True,(236,184,72,255),3,cv2.LINE_AA)
    a=lay[...,3:]/255.*(im[...,3:]>60); o[...,:3]=(o[...,:3]*(1-a)+lay[...,:3]*a).astype(np.uint8); return o
ALL=['House','Farm','Mill','Sawmill','Quarry','Forge','Market','Tavern','Church','Mage tower','Barracks','Mine','Stables','Town hall','Castle']+order
IDX={'Castle':0,'House':1,'Farm':2,'Mill':3,'Sawmill':4,'Quarry':5,'Forge':6,'Market':7,'Tavern':8,'Church':9,'Mage tower':10,'Barracks':11,'Mine':13,'Stables':14,'Town hall':15}
def plain(k): return still[k] if k in still else (out[k] if k in out else cell(IDX[k]))
TS=np.zeros((256*6,2048,4),np.uint8)
for i,k in enumerate(ALL):
    EXTRA['v']=k
    for t,im in enumerate((humble(plain(k),i+3),grand(plain(k)))): j=i*2+t; TS[j//8*256:j//8*256+256,j%8*256:j%8*256+256]=im
Image.fromarray(TS).save(A+'homes_tiers.webp',quality=92,method=6,exact=True)
with open(ROOT+'/godot/homes_move.gd','a') as f: f.write('## homes_tiers.webp holds two cells for each: humble, then grand.\nconst TIERS=%s\n'%str(ALL).replace("'",'"'))
z=np.zeros((1536,2048,4),np.uint8)+np.array([150,185,140,255],np.uint8); put(z,TS,0,0); Image.fromarray(z[...,:3]).resize((1536,1152)).save('/tmp/v/tiers.jpg',quality=90)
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
