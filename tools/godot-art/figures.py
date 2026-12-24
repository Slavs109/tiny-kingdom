"""Lifts the cream sticker edge off the painted figures, and dresses the ruler for every rank and armor.
Reads the originals from git (commit dbd64e4), so it can be run again safely."""
import cv2, numpy as np, os, io, subprocess, colorsys
from PIL import Image
ROOT=os.path.join(os.path.dirname(__file__),'../..'); A=os.path.join(ROOT,'godot/art/')
def orig(n):
    b=subprocess.run(['git','-C',ROOT,'show','dbd64e4:godot/art/'+n],capture_output=True,check=True).stdout
    return np.asarray(Image.open(io.BytesIO(b)).convert('RGBA')).copy()
def peel(a,depth=70):
    """Walk inwards from the empty outside through pale paper until the ink line stops us."""
    rgb=a[...,:3].astype(int); al=a[...,3]
    lum=rgb.min(-1); pale=(lum>118)&((rgb.max(-1)-lum)<92)
    out=(al<40); k=np.ones((3,3),np.uint8)
    for _ in range(depth):
        grow=cv2.dilate(out.astype(np.uint8),k).astype(bool); out=out|(grow&(pale|(al<150)))
    keep=(~out).astype(np.uint8)*255
    soft=cv2.GaussianBlur(keep,(3,3),0); b=a.copy(); b[...,3]=np.minimum(np.where(keep>0,np.maximum(soft,150),soft//2),255)
    # colour under the soft edge is ink, never paper
    edge=(keep==0); b[edge,:3]=(58,34,38); b[...,3]=np.where(keep>0,np.minimum(al,b[...,3]),b[...,3]*(soft>40))
    return b.astype(np.uint8)
def save(a,n): Image.fromarray(a,'RGBA').save(A+n,quality=93,method=6,exact=True)
for n in ['cast.webp','wild.webp','folk.webp','dante.webp','trees.webp']:   # buildings: homes.py
    save(peel(orig(n)),n)
sheets={k:np.asarray(Image.open(A+n).convert('RGBA')) for k,n in enumerate(['cast.webp','wild.webp','folk.webp'])}
def cell(code):
    s=sheets[code//16]; k=code%16; return s[k//4*256:k//4*256+256,k%4*256:k%4*256+256].copy()
def dusk(a,boxes,hair=False):
    """The queen's skin for a borrowed outfit. Only looks inside the boxes that hold a face or hands."""
    f=a[...,:3].astype(float); r,g,bl=f[...,0],f[...,1],f[...,2]
    skin=(r>196)&(g>128)&(bl>84)&(r-bl>26)&(r-g>14)&(r-g<92)&(a[...,3]>0)
    box=np.zeros(skin.shape,bool)
    for x0,y0,x1,y1 in boxes: box[y0:y1,x0:x1]=True
    flat=cv2.morphologyEx(skin.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8)); n,lab=cv2.connectedComponents(flat,connectivity=4)
    whole=np.isin(lab,[i for i in range(1,n) if (box&(lab==i)).sum()>0.35*(lab==i).sum()])
    m=((skin&box)|whole).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8)); m=cv2.morphologyEx(m,cv2.MORPH_OPEN,np.ones((2,2),np.uint8))
    dark=f.sum(-1)<300; k=cv2.GaussianBlur((m.astype(bool)&~dark).astype(np.float32),(3,3),0)[...,None]
    b=a.copy(); b[...,:3]=np.clip(f*(1-k)+f*np.array([.68,.55,.47])*k,0,255).astype(np.uint8)
    if hair:
        h=cv2.cvtColor(a[...,:3],cv2.COLOR_RGB2HSV).astype(int)
        br=(h[...,0]>=3)&(h[...,0]<=13)&(h[...,1]>95)&(h[...,2]<150)&(a[...,3]>0); br[118:]=False
        b[...,:3]=np.where(br[...,None],(b[...,:3]*np.array([.5,.5,.62])).astype(np.uint8),b[...,:3])
    return b
boy=[34,23,40,12,43,32,0]                      # shirt, cloak, mail, plate, dragon, mantle, robes
wear=np.zeros((1024,1024,4),np.uint8)
girl=[dusk(cell(4),[(119,60,172,112),(98,150,132,170)]),cell(7),dusk(cell(40),[(70,56,186,122),(60,138,120,156)],True),cell(12),dusk(cell(43),[(118,60,182,108)]),dusk(cell(32),[(58,58,172,128),(66,172,200,206)],True),cell(1)]
for i in range(7):
    for g,im in enumerate([cell(boy[i]),girl[i]]):
        k=i+g*8; wear[k//4*256:k//4*256+256,k%4*256:k%4*256+256]=im
save(wear,'wear.webp')
bg=np.zeros((1024,2048,3),np.uint8)+np.array([120,84,120],np.uint8)
def over(dst,src): al=src[...,3:]/255.; dst[:]=(dst*(1-al)+src[...,:3]*al).astype(np.uint8)
over(bg[:,:1024],wear); over(bg[:,1024:],sheets[1]); Image.fromarray(bg).save('/tmp/wear.png')
