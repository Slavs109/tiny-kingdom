"""Cuts every painted figure into a body, legs and a weapon arm, patches the body behind them, and writes
godot/art/rig_body*.webp, rig_parts.webp and godot/rig.gd. Coordinates are in the 256-pixel cell of each figure.
Run figures.py first when the paintings change. usage: rig.py [preview.jpg]"""
import cv2, numpy as np, os, sys
from PIL import Image
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../godot/'); A=R+'art/'
S={k:np.asarray(Image.open(A+n+'.webp').convert('RGBA')) for k,n in enumerate(['cast','wild','folk','wear'])}
def cell(c): s=S[c//16]; k=c%16; return s[k//4*256:k//4*256+256,k%4*256:k%4*256+256].copy()
def B(x0,y0,x1,y1): return [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
W=48  # wear.webp follows the three sheets
# legs: back one first. Two legs step in turn; four go in diagonal pairs.
L={0:[B(87,212,122,250),B(133,212,166,249)],4:[B(89,239,124,252),B(148,239,185,252)],5:[B(52,205,106,250),B(136,224,191,250)],
6:[[(45,200),(72,200),(72,229),(104,231),(104,252),(45,252)],B(138,233,197,252)],7:[B(95,236,130,253),B(143,222,185,250)],
8:[B(62,231,106,250),B(140,227,195,250)],10:[B(80,235,118,251),B(132,235,173,249)],11:[B(66,206,109,251),B(138,209,194,250)],
12:[B(62,213,109,251),[(142,206),(174,206),(180,224),(193,228),(193,249),(142,249)]],13:[B(72,212,111,250),B(151,212,193,249)],
15:[[(78,206),(112,206),(110,251),(58,251),(60,232),(80,222)],B(150,208,210,250)],
16:[B(96,196,131,228),B(180,188,229,228),B(30,196,79,235),B(124,192,181,236)],17:[B(50,197,97,244),B(121,196,171,241)],
18:[B(22,215,96,242),B(121,210,195,240)],19:[B(184,208,231,234),B(62,208,107,241),B(128,206,181,241)],
20:[B(51,209,99,247),B(130,207,182,245)],21:[B(14,214,85,246),B(125,208,190,245)],22:[B(58,213,99,254),B(141,214,188,248)],
23:[B(50,207,97,249),B(141,206,195,248)],24:[B(84,176,116,232),B(165,172,204,230),B(32,186,67,238),B(129,182,163,242)],
25:[B(72,203,103,229),B(149,186,181,233),B(30,188,65,233),B(113,186,147,238)],26:[B(86,206,113,230),B(157,206,183,232),B(47,204,75,235),B(127,208,155,237)],
27:[B(84,204,135,238),B(139,204,191,236)],28:[B(71,198,102,243),B(152,192,182,246),B(18,198,53,249),B(121,192,151,250)],
29:[B(0,212,61,233),B(166,206,237,234),B(62,210,147,243)],32:[B(91,210,130,250),B(142,210,189,249)],
34:[B(79,223,117,253),B(129,224,178,252)],35:[B(92,238,129,250),B(141,238,180,250)],36:[B(68,215,125,245),B(142,213,203,244)],
37:[B(64,222,111,246),B(135,214,189,246)],38:[B(66,240,99,251),B(137,239,173,251)],39:[B(102,215,136,250),B(153,214,194,246)],
40:[B(70,216,111,247),B(143,215,191,245)],41:[B(43,212,85,247),B(108,213,157,247)],42:[B(42,208,91,247),B(142,212,193,244)],
43:[B(76,215,118,247),[(146,218),(170,218),(180,230),(191,234),(191,245),(146,245)]],45:[B(65,211,99,245),B(138,210,181,242)],
46:[B(6,208,85,249),B(107,206,193,244)],47:[B(100,206,139,236),B(193,206,240,241),B(52,208,97,246),B(146,210,189,247)]}
L[W]=[B(78,224,114,253),B(131,224,178,252)]
for k,o in {1:23,2:40,3:12,4:43,5:32,6:0,8:4,9:7,10:40,11:12,12:43,13:32}.items(): L[W+k]=L[o]
SHOES={1:(238,96,146),9:(240,72,136),14:(243,84,150),33:(240,100,150),44:(236,96,140),W+14:(238,96,146)}   # gowns: shoes peep out below the hem
# arms: outline, joint, draw back, strike (degrees, clockwise), push forward, fist
P={0:([(188,132),(206,134),(206,148),(201,160),(207,178),(202,188),(190,185),(184,196),(167,247),(156,249),(155,235),(167,187),(164,176),(168,166),(172,160),(176,152),(188,150)],(177,160),-150,-50,6,None),
6:([(178,46),(242,46),(242,100),(216,106),(216,170),(186,172),(172,162),(172,112),(192,100),(178,84)],(190,160),-42,58,8,None),
11:([(182,62),(246,62),(246,130),(212,132),(206,150),(192,188),(168,188),(172,150),(172,122),(186,112)],(174,150),-48,52,8,None),
12:([(66,150),(96,150),(110,160),(166,222),(164,232),(148,229),(98,196),(80,194),(62,180),(58,150)],(76,150),-125,-18,12,None),
13:([(196,46),(214,42),(226,60),(216,150),(210,180),(186,224),(166,234),(157,222),(178,200),(186,186),(170,166),(166,140),(174,116),(197,80)],(170,152),-10,5,-6,None),
14:([(188,30),(212,14),(240,34),(236,66),(214,92),(209,110),(215,134),(206,146),(201,250),(183,250),(190,146),(184,130),(192,100),(198,88),(188,60)],(190,130),-20,24,8,None),
15:([(188,158),(200,148),(226,116),(236,118),(224,162),(206,184),(190,198),(180,192),(174,172),(166,152),(172,140)],(172,146),-55,38,14,None),
17:([(157,130),(216,46),(228,46),(226,78),(201,166),(172,190),(152,180),(137,165),(135,146),(152,148)],(140,155),-50,60,10,None),
18:([(182,30),(210,18),(250,28),(244,92),(217,126),(218,168),(202,194),(182,192),(170,176),(161,150),(172,128),(186,122)],(168,150),-45,58,8,None),
20:([(166,166),(176,154),(218,128),(226,130),(207,182),(188,204),(162,202),(150,186),(142,172),(150,160)],(147,168),-52,45,12,None),
21:([(184,125),(206,50),(256,74),(232,160),(211,162),(208,184),(188,200),(166,200),(160,168),(164,142),(178,136)],(166,160),-48,58,8,None),
22:([(164,138),(182,142),(205,147),(230,160),(232,186),(222,200),(200,200),(186,182),(168,166)],(170,150),-60,25,14,None),
23:([(168,152),(182,149),(232,90),(246,90),(242,112),(214,184),(198,198),(176,196),(160,178),(158,160)],(162,165),-52,55,12,None),
36:([(174,52),(200,50),(232,64),(256,110),(254,130),(236,112),(217,92),(214,115),(224,150),(212,172),(188,174),(178,178),(172,166),(178,142),(180,120),(198,88),(178,72)],(192,160),-42,58,8,None),
37:([(168,70),(180,50),(237,62),(235,102),(217,116),(196,112),(204,130),(206,160),(188,168),(166,166),(154,164),(156,146),(160,122),(174,112),(182,98),(168,86)],(176,156),-42,58,8,None),
38:([(163,65),(180,32),(205,28),(227,50),(227,76),(211,94),(208,130),(208,240),(190,247),(182,236),(190,160),(178,152),(174,136),(188,126),(188,94),(170,82)],(180,142),-15,20,8,None),
40:([(84,158),(104,156),(114,154),(124,153),(128,158),(216,120),(233,122),(224,147),(137,183),(137,196),(122,195),(104,193),(90,197),(83,190),(82,170)],(94,165),-95,30,14,None),
41:([(168,54),(178,30),(192,2),(204,2),(206,60),(196,120),(174,120),(170,134),(170,163),(160,164),(140,245),(124,245),(141,163),(130,158),(132,132),(156,130)],(142,150),-8,48,26,None),
42:([(158,10),(210,0),(256,8),(256,104),(212,130),(194,120),(194,152),(172,182),(152,246),(124,246),(132,216),(141,184),(96,180),(89,150),(96,136),(140,143),(151,148),(158,116),(177,92),(145,74),(141,40)],(100,156),-24,34,10,None),
43:([(72,142),(104,142),(110,165),(105,189),(78,189),(69,165)],(88,146),40,-80,10,None),
44:([(156,8),(195,0),(233,26),(230,70),(208,90),(202,122),(202,146),(188,150),(186,238),(168,240),(174,150),(164,142),(166,126),(182,120),(180,82),(168,66),(172,40)],(168,138),-18,22,8,None),
45:([(156,128),(176,134),(196,152),(211,206),(206,213),(182,182),(168,168),(155,148)],(161,138),35,-70,14,None),
46:([(170,30),(200,8),(242,8),(252,60),(232,92),(208,98),(206,117),(210,150),(198,170),(184,206),(164,203),(172,166),(162,142),(163,120),(182,100),(172,72),(166,50)],(168,145),-42,58,8,None),
34:([(168,140),(180,148),(192,168),(192,197),(172,197),(166,176)],(171,146),-120,-25,6,(181,184)),
32:([(170,151),(188,152),(197,175),(198,199),(176,199),(170,180)],(178,158),-120,-25,6,(186,188)),
39:([(174,146),(190,148),(197,165),(195,185),(178,185),(173,166)],(180,150),-120,-25,6,(187,174))}
def moved(a,d): return ([(x+d,y) for x,y in a[0]],(a[1][0]+d,a[1][1]),*a[2:5],a[5] and (a[5][0]+d,a[5][1]))
P[W]=moved(P[34],-1)
for k,o in {1:23,2:40,3:12,4:43,5:32,6:0,10:40,11:12,12:43,13:32}.items(): P[W+k]=P[o]
def mask(poly):
    m=np.zeros((256,256),np.uint8); cv2.fillPoly(m,[np.array(poly,np.int32)],255); return m>0
def lift(im,m,root=0):
    """Take the pixels under m out of im. root: grow the piece upwards, so no gap opens when it turns."""
    piece=im.copy(); piece[~m]=0; im[(np.roll(m,3,0)&m) if root else m]=0
    if root:
        solid=piece[...,3]>150
        for x in np.nonzero(solid.any(0))[0]:
            y=int(np.argmax(solid[:,x])); top=min(np.nonzero(m[:,x])[0]); 
            if y-top>3: continue
            c=np.median(piece[y+2:y+8,x,:3],axis=0)*0.72
            piece[max(0,y-root):y+2,x,:3]=c; piece[max(0,y-root):y+2,x,3]=255
    return piece
def crumbs(im,least=260):
    """Neighbours' feathers and slivers of blade that were left behind."""
    n,lab,st,_=cv2.connectedComponentsWithStats((im[...,3]>60).astype(np.uint8),connectivity=8)
    for i in range(1,n):
        if st[i,4]<least: im[cv2.dilate((lab==i).astype(np.uint8),np.ones((3,3),np.uint8))>0]=0
def patch(im,m,joint,was):
    """Paint the body where the arm used to cover it."""
    a=(im[...,3]>100).astype(np.uint8); shut=cv2.morphologyEx(cv2.copyMakeBorder(a,40,40,40,40,cv2.BORDER_CONSTANT),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(37,37)))[40:-40,40:-40]
    xs=np.arange(256)[None]; near=xs<joint[0]+(14 if joint[0]>=128 else 56 if joint[0]!=76 else 120)
    hole=((shut>0) if joint[0]>=128 else (was[...,3]>100))&m&near&(np.arange(256)[:,None]>joint[1]-48)
    if not hole.any(): return
    rgb=im[...,:3].copy(); void=((im[...,3]<200)|cv2.dilate(m.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)).astype(np.uint8)
    full=cv2.inpaint(rgb,void*255,5,cv2.INPAINT_TELEA)
    im[hole,:3]=full[hole]; im[hole,3]=255
    ring=hole&(cv2.erode(((im[...,3]>100)).astype(np.uint8),np.ones((5,5),np.uint8))==0); im[ring,:3]=(44,28,30)
codes=sorted(set(L)|set(P)|set(SHOES)); parts=[]; bodies={}; rig={}
def add(piece):
    ys,xs=np.nonzero(piece[...,3]>8); x0,x1,y0,y1=xs.min(),xs.max()+1,ys.min(),ys.max()+1
    parts.append(piece[y0:y1,x0:x1]); return [len(parts)-1,int(x0),int(y0)]
shoe=None
for c in [4]+[c for c in codes if c!=4]:
    im=cell(c); r={}; crumbs(im)
    if c==45: im[:,246:]=0
    if c in P:
        poly,joint,back,hit,push,fist=P[c]; was=im.copy(); m=mask(poly); arm=lift(im,m); crumbs(arm,60); patch(im,m,joint,was); crumbs(im); r['arm']=add(arm)+[*joint,back,hit,push]+(list(fist) if fist else [])
    r['legs']=[]
    for i,q in enumerate(L.get(c,[])):
        m=mask(q); m&=im[...,3]>0; box=mask(q); p=lift(im,box,16); 
        if not (p[...,3]>8).any(): continue
        if c in (0,W+6) and i==1: p=np.roll(first,45,1); p[:,:45]=0      # the sword hid the other boot
        first=p; crumbs(p,40)
        xs=np.nonzero((p[...,3]>8).any(0))[0]; top=min(y for _,y in q)
        n=len(L[c]); r['legs'].append(add(p)+[int(xs.mean()),top-8 if n>2 else top-14,(i%2) if n==2 else ([0,1,1,0][i] if n==4 else i%2)])
        if c==4: shoe=(shoe or [])+[p]
    if c in SHOES:
        y,a,b=SHOES[c]
        for i,x in enumerate((a,b)):
            s=shoe[i]; xs=np.nonzero((s[...,3]>8).any(0))[0]; M=np.float32([[1,0,x-xs.mean()],[0,1,y-240]]); p=cv2.warpAffine(s,M,(256,256))
            r['legs'].append(add(p)+[int(x),y-14,i])
    bodies[c]=im; rig[c]=r
order=sorted(bodies); n=len(order)
for s in range(0,n,16):
    sh=np.zeros((1024,1024,4),np.uint8)
    for k,c in enumerate(order[s:s+16]): sh[k//4*256:k//4*256+256,k%4*256:k%4*256+256]=bodies[c]; rig[c]['body']=s+k
    Image.fromarray(sh).save(A+'rig_body%d.webp'%(s//16),quality=93,method=6,exact=True)
# shelf-pack the pieces
idx=sorted(range(len(parts)),key=lambda i:-parts[i].shape[0]); at={}; x=y=h=0; WW=1536
for i in idx:
    p=parts[i]
    if x+p.shape[1]+2>WW: x=0; y+=h+2; h=0
    at[i]=(x,y); x+=p.shape[1]+2; h=max(h,p.shape[0])
sheet=np.zeros((y+h+2,WW,4),np.uint8)
for i,(px,py) in at.items(): p=parts[i]; sheet[py:py+p.shape[0],px:px+p.shape[1]]=p
Image.fromarray(sheet).save(A+'rig_parts.webp',quality=93,method=6,exact=True); print('parts',sheet.shape,'bodies',n)
def spot(e): i=e[0]; return [*at[i],parts[i].shape[1],parts[i].shape[0],e[1],e[2]]+e[3:]
with open(R+'rig.gd','w') as f:
    f.write('extends RefCounted\n## Written by tools/godot-art/rig.py. Leg: atlas x, y, w, h, place x, y, joint x, y, beat. Arm: the same to the joint, then draw back, strike, push, fist x, y.\nconst FIGURES={\n')
    for c in order: f.write('\t%d:{"body":%d,"legs":%s,"arm":%s},\n'%(c,rig[c]['body'],[spot(l) for l in rig[c]['legs']],spot(rig[c]['arm']) if 'arm' in rig[c] else []))
    f.write('}\n')
if len(sys.argv)>1:
    def put(dst,p,x,y,j,deg,dx=0,dy=0,dim=1):
        full=np.zeros((384,384,4),np.uint8); full[y+64:y+64+p.shape[0],x+64:x+64+p.shape[1]]=p; full[...,:3]=(full[...,:3]*dim).astype(np.uint8)
        M=cv2.getRotationMatrix2D((j[0]+64,j[1]+64),-deg,1); M[0,2]+=dx; M[1,2]+=dy; full=cv2.warpAffine(full,M,(384,384)); a=full[...,3:]/255.; dst[:]=(dst*(1-a)+full[...,:3]*a).astype(np.uint8)
    def pose(c,ph,swing):
        d=np.zeros((384,384,3),np.uint8)+np.array([150,185,140],np.uint8); r=rig[c]
        for k,l in enumerate(r['legs']):
            f=ph+l[5]*np.pi; put(d,parts[l[0]],l[1],l[2],(l[3],l[4]),-np.sin(f)*24,np.sin(f)*7,-max(0,np.cos(f))*9,.86 if k<len(r['legs'])/2 else 1)
        b=np.zeros((384,384,4),np.uint8); b[64:320,64:320]=bodies[c]; a=b[...,3:]/255.; d[:]=(d*(1-a)+b[...,:3]*a).astype(np.uint8)
        if 'arm' in r: q=r['arm']; put(d,parts[q[0]],q[1],q[2],(q[3],q[4]),q[5]*max(0,-swing)+q[6]*max(0,swing),q[7]*max(0,swing))
        return cv2.resize(d[10:374,10:374],(180,180),interpolation=cv2.INTER_AREA)
    rows=[np.hstack([pose(c,.4,0),pose(c,1.57,-1),pose(c,4.7,1)]) for c in order]
    while len(rows)%4: rows.append(np.zeros_like(rows[0]))
    g=[np.hstack(rows[i:i+4]) for i in range(0,len(rows),4)]
    for i in range(0,len(g),8): Image.fromarray(np.vstack(g[i:i+8])).save(sys.argv[1].replace('.jpg','%d.jpg'%(i//8)),quality=88)
