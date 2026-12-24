"""Citizens put together from parts: painted heads with their own hair and skin, clothes in many cloths, two free arms, and
things to hold. Writes folk_heads.webp, folk_bodies.webp, goods.webp and folk.gd. usage: folk.py [preview.jpg]"""
import cv2, numpy as np, os, sys, io, runpy
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); R=HERE+'/../../godot/'; A=R+'art/'
argv=sys.argv; sys.argv=['rig.py']; g=runpy.run_path(HERE+'/rig.py'); sys.argv=argv
cell,mask,lids,crumbs,L,P,NEAR=[g[k] for k in ('cell','mask','lids','crumbs','L','P','NEAR')]; INK=np.array([46,28,28])
def box(x0,y0,x1,y1): return [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
SKINS=[(251,214,178),(226,170,124),(172,116,82),(124,80,60)]
HAIRS=[(66,46,46),(126,78,46),(182,84,40),(226,176,88),(196,192,194)]
PAIRS=[(0,0),(0,1),(0,2),(0,3),(0,4),(1,0),(1,1),(1,2),(1,4),(2,0),(2,1),(2,4),(3,0),(3,4)]
CLOTHS=[(178,52,48),(46,110,120),(74,112,58),(196,140,52),(108,74,132),(120,86,58),(66,86,140),(206,190,160),(150,92,96),(86,92,96)]
# ---- heads: figure, outline, skin it was painted with, hair by hue/sat/val, cloth of the hat by hue, who wears it
B1=[(0,0),(256,0),(256,99),(92,99),(94,122),(86,152),(58,164),(34,142),(34,96),(0,96)]
HEADS={
 'scarf':(4,B1,(250,212,176),(3,17,70,30,150),'pale','f'),
 'straw':(10,[(28,0),(215,0),(196,62),(166,66),(160,102),(100,102),(86,130),(74,150),(78,166),(62,192),(26,188),(28,158),(50,146),(48,120),(24,100)],(250,212,176),(17,29,90,120,256),None,'f'),
 'hood':(7,[(48,0),(200,0),(192,94),(104,94),(100,70),(92,62),(52,62)],(226,166,120),(0,14,40,20,110),'green','f'),
 'kerchief':(34,box(0,0,256,119),(250,212,176),(3,17,70,30,150),'pale','c'),
 'curly':(5,box(0,0,172,103),(250,206,168),(2,12,150,90,256),None,'m'),
 'topknot':(6,box(0,0,174,97),(150,96,66),(0,30,0,18,76),None,'m'),
 'beret':(8,box(0,0,180,99),(250,206,168),(4,16,60,30,130),'plum','m'),
 'bald':(9,[(0,0),(256,0),(256,84),(176,92),(156,96),(152,114),(140,116),(122,106),(104,98),(96,88),(0,88)],(250,206,168),(8,30,0,150,256),None,'o'),
 'shaggy':(11,[(0,0),(178,0),(178,97),(74,97),(74,76),(40,76),(40,0)],(250,206,168),(3,17,70,30,150),None,'m'),
 'granny':(35,box(0,0,256,121),(246,206,172),(0,180,0,110,215),'pale','o'),
 'band':(37,[(0,0),(256,0),(190,30),(172,62),(166,70),(166,98),(0,98)],(250,206,168),(3,17,70,30,130),'pale','m'),
 'feather':(39,box(0,0,256,113),(250,212,176),(3,17,70,30,150),'red','a'),
 'long':(33,[(0,0),(256,0),(256,112),(112,113),(104,120),(100,140),(92,170),(70,196),(40,196),(30,140),(52,118),(40,96),(36,50)],(251,214,178),(14,29,90,110,256),None,'f'),
 'messy':(32,box(0,0,256,119),(250,212,176),(3,17,70,28,150),None,'a'),
 'curls':(1,[(0,0),(256,0),(256,112),(126,112),(118,130),(60,134),(50,100),(50,0)],(196,132,90),(0,180,0,18,72),None,'f')}
CROWN={'long':[(94,58),(100,44),(120,36),(136,24),(146,10),(158,8),(170,26),(182,34),(186,50),(170,52),(150,46),(124,54),(106,66)],
 'messy':[(64,72),(70,62),(84,64),(92,56),(108,46),(120,46),(138,32),(148,18),(166,26),(184,50),(160,58),(140,54),(110,68),(80,88),(66,84)],
 'curls':[(86,44),(92,28),(106,26),(112,0),(180,0),(172,44),(150,38),(120,46),(98,68),(88,62)]}
BASES={'scarf':0,'straw':0,'hood':1,'kerchief':0,'curly':0,'topknot':2,'beret':0,'bald':0,'shaggy':0,'granny':0,'band':0,'feather':0,'long':0,'messy':0,'curls':1}
# ---- clothes: figure, head region to clear, what else to clear, patches [outline, colour], cloth by hue, own colour index, sleeve colour, arms, who
C4=B1
TORSO={
 'vest':(34,box(0,0,256,119),[box(0,0,97,139),NEAR[34][0],P[34][0]],[],('teal',),1,(240,226,196),'nf','ca'),
 'dress':(4,B1,[box(0,0,107,112),box(0,0,97,119),box(151,0,256,112),[(84,108),(108,108),(118,120),(128,128),(150,112),(222,100),(222,166),(150,166),(100,160),(84,150)]],[([(108,116),(126,124),(148,112),(160,122),(163,162),(106,162),(104,134)],'cloth')],('red',),0,(240,226,196),'nf','fc'),
 'apron':(10,HEADS['straw'][1],[box(0,0,106,112),box(0,0,97,119),box(152,0,256,112),[(84,108),(106,108),(118,120),(140,112),(156,104),(240,60),(240,170),(166,202),(126,202),(124,164),(90,162)]],[([(107,114),(122,118),(144,112),(158,118),(160,160),(108,160)],'cloth'),([(118,160),(162,160),(168,204),(112,204)],'apron')],('red','teal'),0,(240,226,196),'nf','fc'),
 'host':(5,box(0,0,172,103),[[(168,50),(242,50),(242,150),(214,152),(196,164),(180,154),(174,130),(168,104)]],[],('teal',),1,(240,226,196),'f','m'),
 'builder':(37,box(0,0,256,98),[box(0,0,84,109),P[37][0]],[],('brown',),5,(240,226,196),'f','ma'),
 'smith':(6,box(0,0,256,97),[P[6][0]],[],('brown',),5,None,'f','m'),
 'woods':(11,HEADS['shaggy'][1],[P[11][0]],[],('green',),2,(216,196,156),'f','ma'),
 'trader':(8,box(0,0,180,99),[[(180,78),(242,78),(242,158),(214,160),(198,150),(186,132)]],[],('plum',),4,(110,48,98),'f','mo'),
 'robe':(9,HEADS['bald'][1],[[(108,100),(132,104),(168,90),(212,88),(214,150),(208,200),(196,206),(178,182),(150,182),(134,206),(112,206),(82,176),(78,134)]],[([(96,112),(172,104),(192,150),(198,206),(100,208),(86,160)],'cloth')],('blue',),6,(52,82,140),'nf','oa'),
 'doublet':(39,box(0,0,256,113),[box(0,0,126,121),box(186,0,256,124),P[39][0]],[],('red',),0,(46,96,106),'f','ma'),
 'tabard':(41,box(0,0,256,106),[box(0,0,58,119),NEAR[41][0],P[41][0]],[],('blue',),6,(236,220,190),'nf','ma'),
 'cloak':(32,box(0,0,256,119),[NEAR[32][0],P[32][0]],[],('blue',),6,(50,90,130),'nf','af'),
 'shawl':(35,box(0,0,256,121),[[(136,152),(168,152),(174,146),(214,146),(232,178),(226,234),(170,236),(158,200),(150,182),(136,176)]],[([(140,156),(172,158),(182,196),(190,234),(150,236),(146,190)],'skirt')],('teal',),1,(150,66,52),'nf','o')}
def hsv(im): return cv2.cvtColor(im[...,:3],cv2.COLOR_RGB2HSV).astype(int)
def soft(m): return cv2.GaussianBlur(m.astype(np.float32),(3,3),0)[...,None]
def paint(im,m,col,ref,power=1.0):
    """Give the masked cloth another colour and keep its folds."""
    v=im[...,:3].max(-1).astype(float); l=np.clip(v/ref,0,1.35)[...,None]**power; new=np.clip(np.array(col,float)*l,0,255); k=soft(m); im[...,:3]=(im[...,:3]*(1-k)+new*k).astype(np.uint8)
def skin_of(im,base):
    f=im[...,:3].astype(float)+1; b=np.array(base,float); lum=f.max(-1)/b[0]; rg=f[...,0]/f[...,1]; gb=f[...,1]/f[...,2]; r0=b[0]/b[1]; g0=b[1]/b[2]
    m=(np.abs(rg-r0)<.30)&(rg>r0-.10)&(np.abs(gb-g0)<.30)&(lum>.60)&(im[...,3]>120); m=cv2.morphologyEx(m.astype(np.uint8),cv2.MORPH_OPEN,np.ones((2,2),np.uint8)); n,lab,st,_=cv2.connectedComponentsWithStats(m,connectivity=8)
    keep=np.zeros(m.shape,bool)
    for i in range(1,n):
        if st[i,4]>26: keep|=lab==i
    return cv2.morphologyEx(keep.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((3,3),np.uint8))>0
def tone(im,m,base,to):
    k=soft(m); im[...,:3]=np.clip(im[...,:3]*(1-k)+im[...,:3]*(np.array(to,float)/np.array(base,float))*k,0,255).astype(np.uint8)
HUES={'red':lambda h:((h[...,0]<9)|(h[...,0]>172))&(h[...,1]>120),'teal':lambda h:(h[...,0]>76)&(h[...,0]<104)&(h[...,1]>70),'blue':lambda h:(h[...,0]>92)&(h[...,0]<122)&(h[...,1]>80),
 'green':lambda h:(h[...,0]>34)&(h[...,0]<72)&(h[...,1]>70),'plum':lambda h:(h[...,0]>140)&(h[...,0]<174)&(h[...,1]>60),'brown':lambda h:(h[...,0]>5)&(h[...,0]<16)&(h[...,1]>95)&(h[...,2]<175),
 'pale':lambda h:(h[...,0]>12)&(h[...,0]<30)&(h[...,1]<100)&(h[...,2]>120)}
def outline(m,w=3): return m&~(cv2.erode(m.astype(np.uint8),np.ones((w*2-1,w*2-1),np.uint8))>0)
rng=np.random.default_rng(5); GR=cv2.GaussianBlur(rng.normal(0,1,(256,256)).astype(np.float32),(0,0),1.1)*13
def fold(m,col):
    """A plain piece of cloth in the painter's manner: grain, light from the left, a few creases."""
    yy,xx=np.mgrid[0:256,0:256]; xs=np.nonzero(m.any(0))[0]; w=max(1,xs[-1]-xs[0]); t=(xx-xs[0])/w
    s=1.06-.30*t+.05*np.sin(xx*.33+yy*.05)+GR*.006; return np.clip(np.array(col,float)*s[...,None],0,255)
def head(name):
    c,poly,base,hair,hat,who=HEADS[name]; im=cell(c); src=im.copy(); m=mask(poly); im[~m]=0; crumbs(im,120)
    if name in ('scarf','hood','long','curls','straw'):
        cut_=outline(im[...,3]>100,3)&(cv2.erode((src[...,3]>100).astype(np.uint8),np.ones((7,7),np.uint8))>0)&~skin_of(src,base); cut_[:,112:]=False; im[cut_,:3]=INK
    h=hsv(im)
    if name in CROWN:
        cm=mask(CROWN[name])&(im[...,3]>0); above=cm.copy(); hm=(h[...,0]>=hair[0])&(h[...,0]<=hair[1])&(h[...,1]>=hair[2])&(h[...,2]>=hair[3])&(h[...,2]<=hair[4])&(im[...,3]>0)&~cm
        ref=np.median(im[hm][:,:3],axis=0); ys,xs=np.nonzero(cm); dome=np.zeros((256,256),np.uint8)
        cx,cy,rx,ry={'long':(140,72,46,52),'messy':(128,74,62,56),'curls':(132,72,52,46)}[name]; cv2.ellipse(dome,(cx,cy),(rx,ry),0,0,360,255,-1); inside=cm&(dome>0); im[cm]=0
        im[inside,:3]=fold(inside,ref)[inside]; im[inside,3]=255; strands=np.zeros((256,256),np.uint8)
        for k in range(9): cv2.ellipse(strands,(cx,cy),(int(rx*(.25+k*.09)),int(ry*(.98-k*.04))),0,190+k*4,335-k*3,255,1,cv2.LINE_AA)
        sm=inside&(strands>90); im[sm,:3]=(im[sm,:3]*.72).astype(np.uint8)
        full=im[...,3]>100; edge=outline(full,3)&cv2.dilate(cm.astype(np.uint8),np.ones((5,5),np.uint8)).astype(bool); im[edge,:3]=INK; h=hsv(im)
    hm=(h[...,0]>=hair[0])&(h[...,0]<=hair[1])&(h[...,1]>=hair[2])&(h[...,2]>=hair[3])&(h[...,2]<=hair[4])&(im[...,3]>120)
    sk=skin_of(im,base)
    if name=='straw': hm&=mask([(28,100),(48,96),(84,96),(98,80),(104,60),(126,50),(134,38),(150,36),(168,52),(160,66),(150,58),(136,62),(118,76),(114,102),(86,130),(74,150),(78,192),(26,192)])
    if name=='bald': hm&=~sk; hm&=h[...,1]<70
    if name=='granny': hm&=(h[...,1]<46)&mask([(110,40),(196,44),(206,100),(120,124),(50,150),(50,100),(100,96)])
    sk=cv2.morphologyEx(sk.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((7,7),np.uint8))>0; sk&=(h[...,2]>104)&(im[...,3]>120)
    hm&=~sk; live=(im[...,3]>120)&(h[...,2]>52)
    hm=(cv2.morphologyEx(hm.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8))>0)&~sk&(im[...,3]>120)
    ht=np.zeros(hm.shape,bool)
    if hat: ht=HUES[hat](h)&(im[...,3]>120)&~sk&~hm; ht=cv2.morphologyEx(ht.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8))>0; ht=(cv2.morphologyEx(ht.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((9,9),np.uint8))>0)&live&~sk&~hm
    neck={'scarf':99,'straw':102,'hood':94,'kerchief':119,'curly':103,'topknot':97,'beret':99,'bald':112,'shaggy':97,'granny':121,'band':98,'feather':113,'long':113,'messy':119,'curls':112}[name]
    xs=np.nonzero(sk[neck-14:neck-4,90:190].any(0))[0]; jx=int(90+np.median(xs)) if len(xs) else 135
    return im,sk,hm,ht,base,(jx-4,neck-5),who
def torso(name):
    c,hp,clear,patches,hue,own,sleeve,arms,who=TORSO[name]; im=cell(c); gone=mask(hp); was=im[...,3]>100
    for q in L.get(c,[]): 
        lm=mask(q); im[np.roll(lm,3,0)&lm]=0
    im[gone]=0; cl=np.zeros((256,256),bool)
    for q in clear: cl|=mask(q)
    keep=im.copy(); im[cl]=0
    a=(im[...,3]>100).astype(np.uint8); shut=cv2.morphologyEx(cv2.copyMakeBorder(a,40,40,40,40,cv2.BORDER_CONSTANT),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(35,35)))[40:-40,40:-40]>0
    hole=shut&cl; 
    if hole.any() and not patches:
        full=cv2.inpaint(im[...,:3].copy(),((im[...,3]<200)|cv2.dilate(cl.astype(np.uint8),np.ones((3,3),np.uint8)).astype(bool)).astype(np.uint8)*255,5,cv2.INPAINT_TELEA); im[hole,:3]=full[hole]; im[hole,3]=255
    h=hsv(im); cm=np.zeros((256,256),bool)
    for k in hue: cm|=HUES[k](h)&(im[...,3]>120)
    if name=='smith': cm&=~mask([(0,86),(98,86),(98,120),(84,176),(0,176)])
    base=np.median(im[cm][:,:3],axis=0)*1.12 if cm.any() else CLOTHS[own]; src=cell(c)
    sample={'apron':np.median(src[205:214,120:160,:3].reshape(-1,3),axis=0),'skirt':np.median(src[206:230,92:104,:3].reshape(-1,3),axis=0)*1.05}
    for q,col in patches:
        pm=mask(q)&((im[...,3]<100)|cl); f=fold(mask(q),base if col=='cloth' else sample[col]); im[pm,:3]=f[pm]; im[pm,3]=255
        if col=='cloth': cm|=pm
    if name=='robe':
        trim_=np.zeros((256,256),np.uint8); cv2.polylines(trim_,[np.int32([(134,102),(140,130),(142,170),(144,214)])],False,255,9,cv2.LINE_AA); t=(trim_>90)&(im[...,3]>100); im[t,:3]=fold(t,(222,166,62))[t]; e=cv2.dilate(t.astype(np.uint8),np.ones((5,5),np.uint8)).astype(bool)&~t&(im[...,3]>100); im[e,:3]=INK; cm&=~(t|e)
        for q in ([(112,120),(108,160),(100,212)],[(168,118),(176,160),(184,214)],[(156,130),(160,176),(164,216)]):
            z=np.zeros((256,256),np.uint8); cv2.polylines(z,[np.int32(q)],False,255,2,cv2.LINE_AA); z=(z>70)&(im[...,3]>100)&~t; im[z,:3]=(im[z,:3]*.62).astype(np.uint8)
    crumbs(im,240); solid=im[...,3]>100; edge=outline(solid,3)&cv2.dilate((cl|gone).astype(np.uint8),np.ones((5,5),np.uint8)).astype(bool); im[edge,:3]=INK; cm&=~edge&(im[...,3]>0)
    ys,xs=np.nonzero(solid); top=ys.min(); line={34:119,4:99,10:102,5:103,37:98,6:97,11:97,8:99,9:104,39:113,41:106,32:119,35:121}[c]; row=np.nonzero(solid[line+6,70:200])[0]+70
    # a neck to stand the head on
    jx=int({34:142,4:128,10:132,5:128,37:136,6:138,11:140,8:128,9:134,39:158,41:112,32:150,35:140}[c]); nk=np.zeros((256,256),np.uint8); cv2.rectangle(nk,(jx-13,line-14),(jx+13,line+9),255,-1); nm=(nk>0)&(im[...,3]<100); 
    im[nm,:3]=(np.array(SKINS[0])*.86).astype(np.uint8); im[nm,3]=255
    sk=skin_of(im,(251,208,170)) if c not in (6,) else skin_of(im,(150,96,66)); hands={'host':box(50,160,98,192),'trader':box(66,140,134,180),'builder':box(48,146,112,186),'woods':box(80,166,112,198),'smith':[(0,86),(98,86),(98,120),(84,176),(0,176)]}
    sk&=mask(hands[name]) if name in hands else np.zeros(sk.shape,bool); sk|=nm
    cm&=~sk
    return im,cm,sk,nm,(jx,line-5)
HJ={}; heads=[]; bodies=[]; out={}
def trim(im): ys,xs=np.nonzero(im[...,3]>8); return im[ys.min():ys.max()+1,xs.min():xs.max()+1],int(xs.min()),int(ys.min())
def store(lst,im): p,x,y=trim(im); lst.append(p); return [len(lst)-1,x,y]
HO={}; TO={}
HATS=[(238,220,186),(178,60,52),(60,110,124),(96,122,66),(208,156,66),(120,84,140)]
for n,name in enumerate(HEADS):
    im,sk,hm,ht,base,j,who=head(name); ref=np.percentile(im[hm][:,:3].max(-1),80) if hm.any() else 200; hr=np.percentile(im[ht][:,:3].max(-1),82) if ht.any() else 200; HO[name]={'joint':j,'who':who,'v':{}}
    for k,(s,hc) in enumerate(PAIRS):
        q=im.copy(); 
        if hm.any(): paint(q,hm,HAIRS[hc],ref)
        if ht.any(): paint(q,ht,HATS[(k*5+n)%6],hr)
        tone(q,sk,base,SKINS[s]); l=lids(q); HO[name]['v'][(s,hc)]=(store(heads,q),store(heads,l) if l is not None else None)
SLEEVES={}
def arms(sl,s,part):
    key=(sl,s,part)
    if key in SLEEVES: return SLEEVES[key]
    im=cell(34); poly=NEAR[34][0] if part=='near' else P[34][0]; m=mask(poly); im[~m]=0; crumbs(im,60); sk=skin_of(im,(250,212,176)); sk[:166]=False; cl=(im[...,3]>120)&~sk&(im[...,:3].max(-1)>95)
    if sl is None: paint(im,cl,np.array(SKINS[s])*.98,240)
    elif sl!=(240,226,196): paint(im,cl,sl,238)
    tone(im,sk,(250,212,176),SKINS[s]); SLEEVES[key]=store(bodies,im); return SLEEVES[key]
for name in TORSO:
    c,hp,clear,patches,hue,own,sleeve,ar,who=TORSO[name]; im,cm,sk,nm,j=torso(name); ref=np.percentile(im[cm][:,:3].max(-1),78) if cm.any() else 200; legs=[]
    for i,q in enumerate(L.get(c,[])):
        if c==41 and i==1: q=[(124,212),(157,212),(157,247),(110,247),(110,234),(124,230)]
        src=cell(c); lm=mask(q)&(src[...,3]>0); p=src.copy(); p[~lm]=0; crumbs(p,40)
        solid=p[...,3]>150; top=min(y for _,y in q)
        for x in np.nonzero(solid.any(0))[0]:
            y=int(np.argmax(solid[:,x]))
            if y-top<=3: p[max(0,y-16):y+2,x,:3]=np.median(p[y+2:y+8,x,:3],axis=0)*.72; p[max(0,y-16):y+2,x,3]=255
        if c==9: continue
        hidden=np.zeros((256,256),bool); hidden[:top]=True; p[hidden&(im[...,3]<100)]=0
        xs=np.nonzero((p[...,3]>8).any(0))[0]; legs.append(store(bodies,p)+[int(xs.mean()),top-14,i])
    if not legs:
        src=cell(4)
        for i,x in enumerate((90,142)):
            p=src.copy(); p[~mask(L[4][i])]=0; xs=np.nonzero((p[...,3]>8).any(0))[0]; p=cv2.warpAffine(p,np.float32([[1,0,x-xs.mean()],[0,1,0]]),(256,256)); legs.append(store(bodies,p)+[x,226,i])
    v=[]; hands=name in ('host','builder','smith','woods','trader','doublet'); cloths=[own]+[k for k in range(10) if k!=own]
    for k in range(8 if hands else 8):
        s=k%4 if hands else (k*3)%4; q=im.copy(); cl=cloths[(k*3)%10] if k else own; 
        if cl!=own: paint(q,cm,CLOTHS[cl],ref)
        tone(q,sk&~nm,(251,208,170) if c!=6 else (150,96,66),SKINS[s]) ; tone(q,nm,SKINS[0],SKINS[s]); sl=sleeve
        if sleeve is not None and name in ('trader','robe','cloak','shawl') and cl!=own: sl=tuple(int(x*.86) for x in CLOTHS[cl])
        v.append([s,store(bodies,q),arms(sl,s,'near') if 'n' in ar else None,arms(sl,s,'far')])
    TO[name]={'joint':j,'who':who,'legs':legs,'v':v,'c':c}
# where each body carries its arms (near shoulder, far shoulder)
SH={'vest':((100,136),(171,146)),'dress':((104,120),(160,128)),'apron':((104,120),(160,128)),'host':(None,(172,124)),'builder':(None,(169,122)),'smith':(None,(168,120)),'woods':(None,(169,128)),'trader':(None,(179,122)),
 'robe':((100,122),(182,124)),'doublet':(None,(180,146)),'tabard':((54,138),(142,142)),'cloak':((111,152),(180,152)),'shawl':((98,152),(170,152))}
def shelf(lst,W):
    idx=sorted(range(len(lst)),key=lambda i:-lst[i].shape[0]); at={}; x=y=h=0
    for i in idx:
        p=lst[i]
        if x+p.shape[1]+2>W: x=0; y+=h+2; h=0
        at[i]=(x,y); x+=p.shape[1]+2; h=max(h,p.shape[0])
    S=np.zeros((y+h+2,W,4),np.uint8)
    for i,(a,b) in at.items(): p=lst[i]; S[b:b+p.shape[0],a:a+p.shape[1]]=p
    return S,at
HS,ha=shelf(heads,2048); BS,ba=shelf(bodies,2048)
Image.fromarray(HS).save(A+'folk_heads.webp',quality=92,method=6,exact=True); Image.fromarray(BS).save(A+'folk_bodies.webp',quality=92,method=6,exact=True); print('heads',HS.shape,'bodies',BS.shape)
def spot(e,lst,at): return [*at[e[0]],lst[e[0]].shape[1],lst[e[0]].shape[0],e[1],e[2]]
# ---- things to hold
G=np.zeros((256,1024,4),np.uint8); homes=np.asarray(Image.open(A+'homes.webp').convert('RGBA')); goods=['bread','mug','purse','book','flowers','apples','lantern','ring']
def lift(c,q,least=90): im=cell(c) if not isinstance(c,np.ndarray) else c.copy(); im[~mask(q)]=0; crumbs(im,least); return trim(im)[0]
def nohand(p,base,to=None):
    m=skin_of(p,base); m=cv2.dilate(m.astype(np.uint8),np.ones((5,5),np.uint8))>0; q=p.copy()
    if to is None: q[m]=0; crumbs(q,120); return trim(q)[0]
    q[...,:3]=cv2.inpaint(p[...,:3].copy(),m.astype(np.uint8)*255,5,cv2.INPAINT_TELEA); return q
ring=np.zeros((240,240,4),np.uint8); cv2.circle(ring,(120,150),62,(*INK.tolist(),255),30,cv2.LINE_AA); cv2.circle(ring,(120,150),62,(236,182,66,255),18,cv2.LINE_AA); cv2.ellipse(ring,(120,150),(62,62),0,190,260,(255,232,150,255),7,cv2.LINE_AA)
gem=np.int32([(120,20),(160,46),(148,88),(92,88),(80,46)]); cv2.fillPoly(ring,[gem],(*INK.tolist(),255),cv2.LINE_AA); cv2.fillPoly(ring,[np.int32([(120,32),(148,50),(140,80),(100,80),(92,50)])],(96,196,226,255),cv2.LINE_AA); cv2.fillPoly(ring,[np.int32([(120,32),(134,42),(112,62),(98,54)])],(206,244,250,255),cv2.LINE_AA)
got=[lift(4,[(141,130),(141,120),(148,110),(170,105),(202,108),(217,130),(214,142),(190,150),(160,148),(146,142)]),lift(5,[(180,78),(178,66),(200,54),(234,60),(238,92),(234,142),(186,142),(184,104),(184,94)]),
 lift(8,[(186,80),(228,80),(228,100),(240,126),(232,152),(204,160),(186,148),(182,126),(196,104)]),nohand(lift(9,[(160,96),(206,92),(208,100),(192,170),(150,177),(146,168)]),(250,206,168),1),
 lift(7,[(158,112),(156,98),(190,90),(200,56),(228,60),(228,90),(236,116),(224,130),(214,150),(196,138),(182,132),(172,132),(162,128)]),nohand(lift(35,[(158,160),(166,150),(184,158),(206,160),(214,172),(234,178),(224,196),(222,234),(168,234),(154,200)]),(246,206,172)),
 lift(homes[256:512,768:1024],[(16,133),(42,133),(42,174),(16,174)]),ring]
for i,p in enumerate(got):
    k=min(120/p.shape[1],120/p.shape[0]); p=np.asarray(Image.fromarray(p).resize((max(1,int(p.shape[1]*k)),max(1,int(p.shape[0]*k))),Image.LANCZOS)); y=(i//8)*128+126-p.shape[0]; x=i%8*128+(128-p.shape[1])//2; G[y:y+p.shape[0],x:x+p.shape[1]]=p
Image.fromarray(G[:128]).save(A+'goods.webp',quality=94,method=6,exact=True)
with open(R+'folk.gd','w') as f:
    f.write('extends RefCounted\n## Written by tools/godot-art/folk.py. Every rect: atlas x, y, w, h, place x, y.\nconst GOODS=%s\nconst HEADS={\n'%str(goods).replace("'",'"'))
    for n,h in HO.items(): f.write('\t"%s":{"who":"%s","joint":%s,"v":{%s}},\n'%(n,h['who'],list(h['joint']),','.join('"%d%d":[%s,%s]'%(s,c,spot(a,heads,ha),spot(b,heads,ha) if b else []) for (s,c),(a,b) in h['v'].items())))
    f.write('}\nconst BODIES={\n')
    for n,t in TO.items(): f.write('\t"%s":{"who":"%s","joint":%s,"near":%s,"far":%s,"legs":%s,"v":[%s]},\n'%(n,t['who'],list(t['joint']),list(SH[n][0]) if SH[n][0] else [],list(SH[n][1]),[spot(l,bodies,ba)+l[3:] for l in t['legs']],','.join('[%d,%s,%s,%s]'%(s,spot(b,bodies,ba),spot(a,bodies,ba) if a else [],spot(q,bodies,ba)) for s,b,a,q in t['v'])))
    f.write('}\n')
if len(argv)>1:
    def over(d,p,x,y):
        x,y=int(x),int(y); h,w=p.shape[:2]; X0,Y0=max(0,x),max(0,y); X1,Y1=min(d.shape[1],x+w),min(d.shape[0],y+h); 
        if X1<=X0 or Y1<=Y0: return
        s=p[Y0-y:Y1-y,X0-x:X1-x]; a=s[...,3:]/255.; d[Y0:Y1,X0:X1]=(d[Y0:Y1,X0:X1]*(1-a)+s[...,:3]*a).astype(np.uint8)
    def whole(tn,vi,hn,hc,plain=False):
        d=np.zeros((290,256,3),np.uint8)+np.array([150,185,140],np.uint8); t=TO[tn]; s,b,a,q=t['v'][vi]; o=30
        for l in t['legs']: over(d,bodies[l[0]],l[1],l[2]+o)
        over(d,bodies[b[0]],b[1],b[2]+o)
        if not plain:
            if a: over(d,bodies[a[0]],a[1]+SH[tn][0][0]-100,a[2]+SH[tn][0][1]-136+o)
            h=HO[hn]; k=(s,hc) if (s,hc) in h['v'] else (s,0); e=h['v'][k][0]; over(d,heads[e[0]],e[1]+t['joint'][0]-h['joint'][0],e[2]+t['joint'][1]-h['joint'][1]+o)
            over(d,bodies[q[0]],q[1]+SH[tn][1][0]-171,q[2]+SH[tn][1][1]-146+o)
        return d
    T=list(TO); H=list(HO); rows=[]
    rows.append(np.hstack([whole(t,0,H[0],1,True) for t in T]))
    for r in range(4): rows.append(np.hstack([whole(t,(r*3+i)%8,H[(i*2+r*4+r)%len(H)],(i+r)%5) for i,t in enumerate(T)]))
    im=Image.fromarray(np.vstack(rows)); im=im.resize((im.width*5//8,im.height*5//8),Image.LANCZOS); im.save(argv[1],quality=88)
    d=np.zeros((300,256*8,3),np.uint8)+np.array([150,185,140],np.uint8); W2=[np.hstack([ (lambda z:(over(z,trim(heads[HO[h]['v'][(0,1)][0][0]])[0],20,20),z)[1])(np.zeros((220,240,3),np.uint8)+np.array([150,185,140],np.uint8)) for h in H[i:i+8]]+[np.zeros((220,240,3),np.uint8)]*(8-len(H[i:i+8]))) for i in (0,8)]
    gd=np.zeros((128,1920,3),np.uint8)+np.array([150,185,140],np.uint8); over(gd,G[:128],0,0); Image.fromarray(np.vstack(W2+[gd])).save(argv[1].replace('.jpg','2.jpg'),quality=88)
