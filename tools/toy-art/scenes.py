"""Clay landscapes behind the wild places, three dungeon rooms, the valley seen from above, the title and the icon."""
import sys,time,numpy as np,cv2,json,re; from bake import *; from mathutils import noise as mnoise
def camera(kind,at,elev,scale,shift=0):
    ca=bpy.data.cameras.new('c'); ca.type=kind; o=bpy.data.objects.new('c',ca); S.collection.objects.link(o); o.location=at; o.rotation_euler=(math.pi/2-math.radians(elev),0,0); ca.clip_end=900; ca.shift_y=shift
    if kind=='ORTHO': ca.ortho_scale=scale
    else: ca.lens=scale
    S.camera=o
def land(c,z=0,rough=.05,w=60,y0=-14,y1=26):
    n,m=120,80; v=[];q=[]
    for j in range(m+1):
        for i in range(n+1):
            x=(i/n-.5)*w; y=y0+(y1-y0)*j/m; v.append((x,y,z+rough*mnoise.noise((x*.5,y*.5,z))))
    for j in range(m):
        for i in range(n): a=j*(n+1)+i; q.append((a,a+1,a+n+2,a+n+1))
    me=bpy.data.meshes.new('l'); me.from_pydata(v,[],q); return add(me,c)
def at(x,y,z,s,f,turn=0):
    with inside(group((x,y,z),turn,s)): f()
def mound(c,x,y,r,h): ball(c,(x,y,-.1),(r,r*.7,h),seg=48)
def peak(x,y,r,h,c,snow=None):
    rng=random.Random(int(x*7+y)); 
    def prof(k): return [(r*(1-t)**1.15*k+.02,h*t) for t in (0,.2,.4,.6,.8,1)]
    o=lathe(c,prof(1),(x,y,0),(0,0,rng.uniform(0,40)),seg=11); 
    if snow: lathe(snow,[(r*(1-t)**1.15*1.06+.02,h*t+.05) for t in (.55,.7,.85,1.02) if t<=1]+[(0,h*1.03)],(x,y,0),(0,0,20),seg=9)
def palm():
    tube(mat('a87848'),[(0,0,0),(.10,0,.6),(.05,0,1.2),(.22,0,1.7)],.10,.07)
    for k in range(8): a=k/8*math.tau; tube(mat(LEAF[k%3]),[(.22,0,1.7),(.22+math.cos(a)*.45,math.sin(a)*.4,1.95),(.22+math.cos(a)*.95,math.sin(a)*.8,1.45)],.12,.02)
    [ball('8a5a38',(.22+math.cos(a)*.12,math.sin(a)*.12,1.6),.10) for a in (3.6,4.8,6)]
def cactus(): cyl('5a9a58',(0,0,0),.20,1.1,bevel=.15); [tube(mat('5a9a58'),[(0,0,.45+.1*s),(s*.38,0,.45+.1*s),(s*.38,0,.85+.1*s)],.11) for s in (-1,1)]
def dead(): c=mat('5a4458'); tube(c,[(0,0,0),(.06,0,.7),(-.04,0,1.3)],.13,.06); [tube(c,[(0,0,z),(s*.35,0,z+.32),(s*.55,0,z+.62)],.06,.015) for z,s in ((.6,1),(.8,-1),(1.1,1))]
def arches(c): [box(c,(x,0,.75),(.34,.34,1.5)) for x in (-.75,.75)]; prism(c,[(-.95,1.5),(.95,1.5),(.62,1.95),(-.62,1.95)],.36,bevel=.06); rockpile((1.2,-.2,0),.4,3,(c,c))
def farcastle(wall,rf):
    global STONE; 
    box(wall,(0,0,.5),(2,1,1)); merlons(wall,1.95,1,1,(0,0),8)
    for x,h in ((-1,1.6),(1,1.5),(-.35,2.2),(.4,1.9)): spire(x,-.1 if abs(x)>.9 else .2,.28,h,rf,.75,True,wall)
SC={ # sky top, sky low, far hill, ground, tint of the far things
'Grasslands':dict(sky=('4fa8dc','cfeef4'),far=('7fb98f','93c79a'),near='8cc152',sun=(1,.93,.8)),
'Forest':dict(sky=('7cc4b0','e6f3c9'),far=('5f9a6c','74ae74'),near='6fa84a',sun=(1,.95,.78)),
'Snow':dict(sky=('5b8fd0','dcecf8'),far=('9fb6d4','b7c9e0'),near='e6eef7',sun=(.92,.96,1)),
'Volcano':dict(sky=('3a2748','c8604a'),far=('5a3f52','6b4756'),near='6a5560',sun=(1,.72,.55)),
'Desert':dict(sky=('6fbfe0','fbe9c4'),far=('e0b070','e8bf82'),near='e9bb70',sun=(1,.92,.74)),
'Magic':dict(sky=('4a3a86','d99ad0'),far=('7a68a8','8c78b6'),near='5fa58a',sun=(.95,.82,1)),
'Islands':dict(sky=('3fa8e0','d6f4f4'),far=('6fb58a','86c598'),near='ecd29a',sun=(1,.95,.84)),
'Swamp':dict(sky=('4f7f7c','b9cfb4'),far=('54796c','64897a'),near='76905a',sun=(.86,.95,.86)),
'Blight':dict(sky=('2c1c3c','a8527c'),far=('54385f','62436c'),near='776a80',sun=(.96,.74,.9))}
def hexa(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)
def shot(name,w,h,sun,clear=True,s=26):
    studio(sky=(.80,.88,1),amount=.72,sun=2.9,warm=sun); camera('PERSP',(0,-15.5,4.2),7.5,36,0.0); render(OUT+name+'.png',w,h,s,clear); return np.asarray(Image.open(OUT+name+'.png').convert('RGBA')).astype(np.float32)
def over(b,a,haze=None,k=0):
    c=a[...,:3]; 
    if haze is not None: c=c*(1-k)+haze*k
    m=a[...,3:]/255; return b*(1-m)+c*m
def scene(biome,w,h):
    d=SC[biome]; rng=random.Random(biome); y=np.linspace(0,1,h)[:,None]; t=np.clip(y/.48,0,1); sky=(hexa(d['sky'][0])*(1-t)+hexa(d['sky'][1])*t)[:,None,:].repeat(w,1); hz=hexa(d['sky'][1])
    # far: hills or peaks and something on the horizon
    clear(); F=d['far']
    if biome=='Snow': [peak(x,40+rng.random()*6,8,k,'8d9dbb','f4f8fd') for x,k in ((-22,11),(-11,15),(0,10.5),(11,14),(22,11.5),(31,13))]
    elif biome=='Volcano':
        [peak(x,40,8,k,F[i%2]) for i,(x,k) in enumerate(((-26,8),(9,8),(20,11),(30,9)))]; lathe(F[1],[(12,0),(7,5),(3.2,11),(2.3,11.2),(1.6,10.4),(0,10.2)],(-10,42,0),seg=20); ball(mat('ff7a2c',.5,0,3),(-10,42,10.6),(1.9,1.9,.5)); [tube(mat('ff7a2c',.5,0,3),[(-10+x*.4,39.6,11.1),(-10+x,36.6,7.4),(-10+x*1.7,33.2,3.6)],.34,.2) for x in (-1.3,.5,2)]
    elif biome=='Islands': ball(mat('48b4d6',.1),(0,45,-.6),(70,38,.7),seg=64); [mound(F[i%2],x,34+i*3,r,k) for i,(x,r,k) in enumerate(((-17,6,5),(4,4,3),(18,7,6)))]
    else: [mound(F[i%2],x,38-i%3*5,11+i%3*2,k) for i,(x,k) in enumerate(((-30,7),(-17,5.4),(-4,6.5),(9,4.6),(20,7.4),(33,6)))]
    if biome=='Grasslands': at(-14,27,4.2,2.3,castle,-8); mound(F[1],-14,27,6.5,4.35); [at(x,24,1.2 if 0 else 2.4,1.4,house) for x in ()]; ball(mat('5fb8dc',.1),(9,24,.6),(9,5,.3)); [at(x,20,.7,1.1,house,r) for x,r in ((1.5,10),(4.0,-12))]
    elif biome=='Desert': mound(F[1],11,28,6,3.4); at(11,28,3.2,2.0,lambda:farcastle('f0d8a4','d99a3c'),-10); [prism('d9a860',[(-3,0),(3,0),(0,3.6)],3,(x,25,1.0),(0,0,24)) for x in (-13,-7.5)]
    elif biome in('Volcano','Blight'): mound(F[1],12,27,6,3.8 if biome=='Blight' else 2.7); at(12,27,3.6 if biome=='Blight' else 2.5,2.1,lambda:farcastle('5b4a66','402a50'),-10)
    elif biome in('Magic','Swamp','Forest'): mound(F[1],10,27,6,4.2); at(10,27,4.0,1.8,lambda:farcastle('cfc4d8' if biome=='Magic' else 'b9c4b8','7d62b4' if biome=='Magic' else '5f8a80'),-10)
    elif biome=='Islands': mound(F[1],18,32,6,5.6); at(18,32,5.4,1.7,lambda:farcastle('f0e4d0','4fa0c0'),-10); at(3,20,.1,1.8,lambda:(lathe('b5653a',[(0,0),(.5,.05),(.7,.4),(.6,.4),(0,.2)],scale=(1.8,1,1)),cyl(WOOD,(0,0,.1),.05,1.9),prism('fff6e2',[(-.6,.55),(.65,.55),(.5,1.75),(-.45,1.75)],.06)))
    img=over(sky,shot('far',w,h,d['sun']),hz,.34)
    # middle: tree line at the back edge of the field
    clear(); land(d['near'],0,.10,y0=-13,y1=9); rows=lambda f,n,y0,s0,s1,gap=0:[at((i/(n-1)-.5)*30+rng.uniform(-.8,.8),y0+rng.uniform(-1,1.2),0,rng.uniform(s0,s1),f if not isinstance(f,(list,tuple)) else rng.choice(f),rng.uniform(0,360)) for i in range(n) if abs((i/(n-1)-.5)*30)>gap]
    edge=lambda f,s,xs:[at(x,y_,0,s*rng.uniform(.9,1.1),f if not isinstance(f,(list,tuple)) else rng.choice(f),0) for x,y_ in xs]; side=((-9.2,-1.5),(9.3,-1.2),(-10.6,2.2),(10.9,2.6),(-8.2,5),(8.6,5.4)); low=((-6.6,-9.3),(-5.3,-9.8),(6.7,-9.4),(5.2,-9.9),(-3.6,-10.1),(3.4,-10.2),(1.0,-10.4),(-1.4,-10.4))
    fl=lambda:flowers(); gr=grass; tr=[oak,lambda:TREES[2](),pine]
    if biome=='Grasslands':
        rows(tr,15,8,1.2,1.8,3.4); edge(tr,2.7,side); edge([fl,gr,fl],.75,low); [ball(matte('dcb179'),((i-15)*.95,-4.1+.12*math.sin(i),.0),(.72,.78,.09)) for i in range(31)]; [ball(matte('c9c0bb'),(rng.uniform(-9,9),-4.1+rng.uniform(-.4,.4),.08),(.20,.14,.05)) for _ in range(16)]
    elif biome=='Forest': rows([oak,pine],22,7.5,1.7,2.4); edge([oak,pine],3.3,side); at(-4.6,5.0,0,1.25,lambda:arches('b9beb0'),14); edge([shrooms,fl,gr],.9,low); edge(shrooms,.8,((-7,1),(7.2,.6)))
    elif biome=='Snow': c=('4f8a80','6a9f96'); rows(lambda:pine(c),20,7.5,1.5,2.1,2.5); edge(lambda:pine(c),2.9,side); edge([snowbush,lambda:rockpile((0,0,.0),.8,4,('dfe8f3','a8b6cc'))],.9,low); [ball('f4f8fd',(rng.uniform(-13,13),rng.uniform(-6,7),0),(rng.uniform(1,2.4),.7,.16)) for _ in range(12)]
    elif biome=='Volcano': rows(lambda:rockpile((0,0,0),1.6,rng.randrange(9),('5a4654','6b5360')),12,7.5,.9,1.5,2); edge(lambda:rockpile((0,0,0),2,rng.randrange(9),('5a4654','4c3a48')),1.1,side); edge([lambda:crystals('ff7a35'),lambda:rockpile((0,0,0),.8,5,('5a4654','6b5360'))],.7,low); [tube(mat('ff7a2c',.5,0,3),[(x,7,.04),(x+s,3,.04),(x+s*.4,0,.04),(x+s*1.6,-2,.03)],.13,.05) for x,s in ((-6,1.4),(5.5,-1.2))]
    elif biome=='Desert': rows([cactus,palm],8,7.5,.9,1.4,3); edge([palm],2.0,side); edge([cactus,fl,gr],.65,low); [ball('efc682',(rng.uniform(-13,13),rng.uniform(1,8),-.05),(rng.uniform(2,4),1,.28)) for _ in range(9)]
    elif biome=='Magic': p=['f29ac4','f7b6d6','e27fb4']; rows(lambda:oak(p),16,7.5,1.5,2.1,2.2); edge(lambda:oak(p),3.0,side); at(-4.4,5.2,0,1.2,lambda:arches('8d80ac'),12); edge([fl,shrooms,lambda:crystals('8ab4ff')],.75,low)
    elif biome=='Islands': edge(palm,2.1,side); [ball(mat('58c4dc',.1),(0,9.5,-.02),(26,3.2,.10))]; edge([fl,gr,lambda:rockpile((0,0,0),.7,3)],.75,low); at(-5,5.4,0,.9,lambda:rockpile((0,0,0),1,2)); at(5.6,5.6,0,.8,palm)
    elif biome=='Swamp': c=['5f8f5a','6f9a5c','54805a']; rows(lambda:oak(c),17,7.8,1.5,2.1); edge(lambda:oak(c),3.1,side); [at(x,y_,0,1.6,pond) for x,y_ in ((-4.5,4.4),(4.8,4.8),(.4,6))]; edge([shrooms,gr,lily],.8,low)
    elif biome=='Blight': rows(dead,15,7.5,1.3,2.0,1.5); edge(dead,2.7,side); at(-4.6,5.0,0,1.3,lambda:arches('6d5c7c'),14); at(5.2,5.4,0,1.0,lambda:pillar(1,True)); edge([dead,lambda:crystals('d8487c'),lambda:rockpile((0,0,0),.7,6,(GS,GD))],.62,low)
    img=over(img,shot('near',w,h,d['sun'],s=30)); return np.clip(img,0,255).astype(np.uint8)
def clouds(img,n=3):
    clear(); studio(); cloud(); shoot('cloudy',px=420); c=Image.open(OUT+'cloudy.png').convert('RGBA'); c=c.crop(bbox(c)); im=Image.fromarray(img)
    for x,y,s in ((.33,.05,.17),(.56,.13,.12),(.76,.04,.15))[:n]: k=c.resize((int(im.width*s),int(im.width*s*c.height/c.width)),Image.LANCZOS); k.putalpha(k.getchannel('A').point(lambda v:int(v*.93))); im.paste(k,(int(im.width*x),int(im.height*y)),k)
    return np.asarray(im)
def lands():
    v=clouds(scene('Grasslands',1672,941)); Image.fromarray(v).save(ART+'valley.png'); print('SCENE valley',flush=True)
    for n,q in (('lands',('Forest','Snow','Volcano','Desert')),('dream',('Magic','Islands','Swamp','Blight'))):
        o=np.zeros((941,1672,3),np.uint8)
        for i,b in enumerate(q):
            im=scene(b,836,471); im=clouds(im,2) if b in('Snow','Desert','Islands') else im; y=i//2*470; o[y:y+471][:, i%2*836:i%2*836+836]=im[:min(471,941-y)]; print('SCENE',b,flush=True)
        Image.fromarray(o).save(ART+n+'.png')
def rooms():
    for name,(W1,W2,FL,sun) in dict(crypt=('8d84a0','7a7190','857a98',(1,.86,.8)),cavern=('86708f','735f80','8b7796',(1,.84,.76)),temple=('6fa8a0','5d958f','78aca4',(.9,1,.95))).items():
        clear(); rng=random.Random(name); e=25; ce,se=math.cos(math.radians(e)),math.sin(math.radians(e)); X=lambda px:(px-705)/100; studio(sky=(.7,.7,.9),amount=.42,sun=1.7,warm=sun)
        top=398/100/ce; box(mat('2c2438' if name!='temple' else '1f4246'),(0,.45,2),(18,.2,8)); box(mat('2c2438' if name!='temple' else '1f4246'),(0,-4,-.22),(18,10,.1))
        for r in range(10):
            z=top-(r+.5)*top/9.0+.2; x=-7.6+(r%2)*.35
            while x<7.8:
                wd=rng.uniform(.55,.95)
                if name=='cavern': ball(rng.choice((W1,W2)),(x+wd/2,.35,z),(wd*.72,.38,.42))
                else: box(rng.choice((W1,W2,W1)),(x+wd/2,.2+rng.uniform(-.02,.02),z),(wd-.03,.4,top/9-.03),bevel=.05)
                x+=wd
        if name!='cavern':
            for i in range(6):
                x=X(160+292*i); prism(mat('211a2c' if name=='crypt' else '17383c'),arch(1.80,3.35/ce,14),.1,(x,-.02,0)); prism(mat(W1),arch(2.12,3.52/ce,14),.08,(x,.0,0)); 
                if name=='temple': prism(mat('9fe0d0'),star(.30,.7,6),.10,(x,-.10,2.0),bevel=.03)
        d=342/100/se; y=0
        for r in range(9):
            dy=d/8.4; x=-8+(r%2)*.5
            while x<8: wd=rng.uniform(.9,1.5); box(rng.choice((FL,W1,FL)),(x+wd/2,-.05-dy*(r+.5),-.10+rng.uniform(-.015,.015)),(wd-.04,dy-.05,.2),bevel=.05); x+=wd
        if name=='temple': box(mat('4ab6d6',.1),(0,-3.0,.012),(17,.62,.05),bevel=.02)
        bpy.context.view_layer.update(); up=Vector((0,se,ce)); fwd=Vector((0,ce,-se)); camera('ORTHO',up*((398-370)/100)-fwd*20,e,14.10); render(OUT+'room.png',1410,740,28,False)
        im=np.asarray(Image.open(OUT+'room.png').convert('RGB')).astype(np.float32); yy,xx=np.mgrid[0:740,0:1410]; v=1-.42*np.clip((np.hypot((xx-705)/900,(yy-400)/520))**2,0,1); Image.fromarray(np.clip(im*v[...,None],0,255).astype(np.uint8)).save(ART+'room_%s.webp'%name,quality=92,method=6); print('ROOM',name,flush=True)
def ground():
    src=open(os.path.join(ROOT,'tools/godot-art/overview.py')).read(); src=src[:src.index('base=trees_patches')]
    src=re.sub(r"os\.path\.join\(os\.path\.dirname\(__file__\),'../../godot/art/'\)",repr('/tmp/oldart/'),src); os.makedirs('/tmp/oldart',exist_ok=True); old('valley.png').convert('RGB').save('/tmp/oldart/valley.png'); open('/tmp/map.json','w').write(open(ROOT+'/godot/map.json').read())
    g={'__file__':'x'}; exec(src.replace("A+'../map.json'","'/tmp/map.json'"),g); W,H=2560,1760; river,stroke,mask,bend=g['river'],g['stroke'],g['mask'],g['bend']
    small=[bend([(1300,560),(1250,760),(1290,930),(1240,1160),(1310,1400),(1280,1760)]),bend([(640,980),(960,910),(1280,935),(1620,980),(1900,920),(2230,930)])]
    rng=np.random.default_rng(11); ns=lambda s:cv2.resize(rng.normal(size=(H//s+3,W//s+3)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC)
    N=[ns(150),ns(46),ns(9),ns(4)]
    e=48; se,ce=math.sin(math.radians(e)),math.cos(math.radians(e))
    for name,paths,wide,square in (('meadow',small,26,False),('town',g['ROADS'],74,True)):
        r=mask(); [stroke(r,p,wide if i<2 else wide*.78,8) for i,p in enumerate(paths)]
        if square: cv2.ellipse(r,(1280,930),(248,152),0,0,360,255,-1,cv2.LINE_AA)
        soft=lambda m,s:cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),s)
        c=np.array([138,186,84],np.float32)*(1+.06*N[0]+.05*N[1]+.045*N[2]+.02*N[3])[...,None]; c[...,0]*=1+.05*N[1]
        d=cv2.distanceTransform(r,cv2.DIST_L2,5); a=soft(r,1.6)[...,None]; sand=np.array([216,176,122],np.float32)*(1+.05*N[1]+.035*N[2]+.02*N[3]-.16*np.exp(-d/6))[...,None]; c=c*(1-a)+sand*a
        bank=cv2.dilate(river,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(41,41))); a=soft(bank,2)[...,None]; c=c*(1-a)+np.array([226,196,146],np.float32)*(1+.04*N[2])[...,None]*a
        dr=np.clip(cv2.distanceTransform(river,cv2.DIST_L2,5)/88,0,1)[...,None]; a=soft(river,1.6)[...,None]; c=c*(1-a)+((np.array([122,206,210],np.float32)*(1-dr)+np.array([52,146,186],np.float32)*dr)*(1+.03*N[1])[...,None])*a
        # carved edges: the grass stands a finger above the road and the water, lit from the upper left
        hgt=1-soft(r,3.5)*.8-soft(river,5)*1.5; gx=cv2.Sobel(hgt,cv2.CV_32F,1,0,ksize=5)/48; gy=cv2.Sobel(hgt,cv2.CV_32F,0,1,ksize=5)/48; c=c*np.clip(1+4.2*(gx+gy*1.3),.74,1.14)[...,None]
        im=Image.fromarray(np.clip(c,0,255).astype(np.uint8)); im.save('/tmp/toy/ground.png')
        # The painted ground is the backdrop; everything that stands on it is modelled and laid over it with its shadow.
        clear(); free=cv2.dilate(cv2.max(r,river),np.ones((31,31),np.uint8)); P=lambda x,y:((x-W/2)/100,-(y-H/2)/100/se,0)
        def source(f):
            before=set(S.objects); f(); return [o for o in S.objects if o not in before]
        def bake_(f):
            obs=source(f); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); b=bmesh.new(); mats=[]
            for o in obs:
                if o.type not in('MESH','CURVE'): continue
                t=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); t.transform(o.matrix_world); k=len(mats); mats.append(t.materials[0]); [setattr(p,'material_index',k) for p in t.polygons]; b.from_mesh(t)
            me=bpy.data.meshes.new('inst'); b.to_mesh(me); [me.materials.append(m) for m in mats]; [bpy.data.objects.remove(o,do_unlink=True) for o in obs]; return me
        tuft=[bake_(lambda k=k:[cone(matte(('9ccf66','8bc458','abd878')[(i+k)%3]),(math.cos(i*2.4+k)*.035,math.sin(i*2.4+k)*.03,0),.028,.004,.10+.035*(i%3),(math.sin(i*2.4+k)*-18,math.cos(i*2.4+k)*22,0),0,7) for i in range(6)]) for k in range(3)]
        blooms=[bake_(lambda c_=c_:([ball(matte(c_),(math.cos(a)*.036,-.0+math.sin(a)*.036,.085),(.026,.026,.016),seg=8) for a in [k/5*math.tau for k in range(5)]],ball(matte('f0be3c'),(0,0,.095),.020,seg=8),cyl(matte('5ea63e'),(0,0,0),.008,.08,bevel=0,seg=6))) for c_ in ('fbf4e6','e8604e','b08ad8','f3c94a')]
        peb=[bake_(lambda k=k:ball(matte(('c9bfb6','b3a8a4','ddd0bd')[k]),(0,0,.01),(.075,.055,.035),seg=12)) for k in range(3)]
        def put(me,x,y,s): o=bpy.data.objects.new('i',me); S.collection.objects.link(o); o.location=P(x,y); o.scale=(s,)*3; o.rotation_euler=(0,0,rng.uniform(0,6.28)); 
        beds=rng.uniform((40,40),(W-40,H-40),(110,2))
        for j in range(3000):
            if j%3==0: x,y=rng.uniform(10,W-10),rng.uniform(16,H-6)
            else: q=beds[j%110]; x,y=q[0]+rng.normal()*66,q[1]+rng.normal()*40
            if not(5<x<W-5 and 16<y<H-5) or free[int(y),int(x)]: continue
            put(tuft[j%3] if j%9 else blooms[(j//9+j%110)%4],x,y,rng.uniform(.8,1.5))
        lip=cv2.dilate(r,np.ones((9,9),np.uint8))-cv2.erode(r,np.ones((7,7),np.uint8)); lip[cv2.dilate(river,np.ones((41,41),np.uint8))>0]=0; ys,xs=np.nonzero(lip); 
        for i in rng.integers(0,len(xs),420 if square else 200): put(peb[i%3],xs[i],ys[i],rng.uniform(.7,1.5))
        lip=cv2.dilate(river,np.ones((31,31),np.uint8))-cv2.dilate(river,np.ones((9,9),np.uint8)); ys,xs=np.nonzero(lip)
        for i in rng.integers(0,len(xs),330): put(peb[i%3],xs[i],ys[i],rng.uniform(1.4,3.6))
        if square:
            # Curved stones in rings, each one a wedge with worn edges.
            for ring_ in range(9):
                ra=ring_*25+12; n=max(1,int(math.tau*ra/44)) if ring_ else 1
                for k in range(n):
                    g=3.0/max(ra,12); a0=(k+(ring_%2)*.5)/n*math.tau+g; a1=(k+1+(ring_%2)*.5)/n*math.tau-g; r1,r0=ra+11,max(ra-11,0); m=max(5,int((a1-a0)*8)) if ring_ else 24
                    aa=[a0+(a1-a0)*j/m for j in range(m+1)] if ring_ else [j/24*math.tau for j in range(24)]
                    pts=[P(1280+r1*math.cos(q),930-r1*.6*math.sin(q)) for q in aa]+([P(1280+r0*math.cos(q),930-r0*.6*math.sin(q)) for q in reversed(aa)] if ring_ else [])
                    def f(b_): 
                        face=b_.faces.new([b_.verts.new((x,y,0)) for x,y,_ in pts]); ex=bmesh.ops.extrude_face_region(b_,geom=[face]); bmesh.ops.translate(b_,vec=(0,0,.07),verts=[v for v in ex['geom'] if isinstance(v,bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(b_,faces=b_.faces)
                    add(mesh(f),matte(('cdc2b4','bdb1a6','d8cdbd','c6b8a8')[int(rng.integers(4))]),bevel=.025)
        pl=add(mesh(lambda b:bmesh.ops.create_grid(b,x_segments=1,y_segments=1,size=40)),None); pl.is_shadow_catcher=True
        studio(amount=.72); up=Vector((0,se,ce)); fwd=Vector((0,ce,-se)); camera('ORTHO',-fwd*30,e,W/100); render(OUT+'over.png',W,H,22,True)
        ov=np.asarray(Image.open(OUT+'over.png').convert('RGBA')).astype(np.float32); out=over(np.asarray(im).astype(np.float32),ov); Image.fromarray(np.clip(out,0,255).astype(np.uint8)).save(ART+name+'.webp',quality=88,method=6); print('GROUND',name,flush=True)
def solo2():
    """New pictures: the well on the square, a fence panel and the ploughed bed."""
    def well(): cyl(STONE,(0,0,0),.80,.30,bevel=.06); [box(('d6cdc6','c3b9b2')[k%2],(math.cos(a)*.72,math.sin(a)*.72,.24),(.28,.24,.22),(0,0,math.degrees(a)),.05) for k,a in enumerate([k/16*math.tau for k in range(16)])]; cyl(mat('5cc0dc',.1),(0,0,.27),.60,.04); cyl(STONE,(0,0,0),.13,.95,bevel=.04); lathe(STONE,[(0,.86),(.10,.88),(.34,1.0),(.30,1.05),(0,.98)]); ball(gold(),(0,0,1.12),.10)
    def panel(): [box(matte('b67a43'),(x,0,.30),(.11,.11,.62),bevel=.03) for x in (-.5,.5)]; [box(matte('cf9558'),(0,-.05,z),(1.16,.06,.10),bevel=.025) for z in (.22,.45)]
    def bed(): box(matte('8f6038'),(0,0,.04),(2.3,2.3,.10),bevel=.05); [ball(matte('7a4f2d'),(0,(r_-2.5)*.37,.09),(1.05,.13,.10)) for r_ in range(6)]
    for n,f,el,px in (('fountain',well,24,256),('panel',panel,20,160),('bed',bed,62,420)):
        clear(); studio(); f(); shoot(n,el,px,30,1.0); i=Image.open(OUT+n+'.png').convert('RGBA'); i.crop(bbox(i)).save(ART+n+'.webp',quality=92,method=6); print('SOLO',n,i.crop(bbox(i)).size,flush=True)
def title():
    u=old('ui.webp'); clear(); studio(); f=bpy.data.fonts.load(ROOT+'/godot/fonts/title.ttf'); cols=['d9574a','4a86c8','e9ad3c','5fae5a','9a6cc0','e58a3c','4fa8a8']
    def text(s,y,size,off):
        x=0; obs=[]
        for i,ch in enumerate(s):
            for layer,(c,ex,o_) in enumerate(((cols[(i+off)%7],.11,.0),('fff3da',.05,.055))):
                cu=bpy.data.curves.new('t','FONT'); cu.body=ch; cu.font=f; cu.size=size; cu.extrude=ex; cu.bevel_depth=.028; cu.bevel_resolution=3; cu.offset=o_; cu.materials.append(M(c)); o=bpy.data.objects.new('t',cu); S.collection.objects.link(o); o.rotation_euler=(math.pi/2,math.radians((-1)**i*3),0); o.location=(x,-.12 if layer==0 else 0,y+.05*(i%2)); obs.append(o)
            bpy.context.view_layer.update(); x+=obs[-2].dimensions.x+.10
        for o in obs: o.location.x-=x/2-.05
    text('TINY',1.12,1.35,0); text('KINGDOM',0,1.25,3)
    with inside(group((0,.0,2.02),0,.62)): bigcrown()
    shoot('logo',10,900,40,1.0); i=Image.open(OUT+'logo.png').convert('RGBA'); i=i.crop(bbox(i)); k=min(845/i.width,456/i.height); i=i.resize((int(i.width*k),int(i.height*k)),Image.LANCZOS); u.paste(Image.new('RGBA',(845,456)),(3,3)); u.paste(i,(3+(845-i.width)//2,3+(456-i.height)//2)); u.save(ART+'ui.webp',quality=92,method=6); print('LOGO',flush=True)
    clear(); studio(); at(0,0,0,1,castle); shoot('icon',24,300,40,1.0); i=Image.open(OUT+'icon.png').convert('RGBA'); i=i.crop(bbox(i)); i.thumbnail((180,168),Image.LANCZOS); b=Image.new('RGBA',(192,192),(126,196,222,255)); b.alpha_composite(i,((192-i.width)//2,186-i.height)); 
    m=Image.new('L',(768,768),0); from PIL import ImageDraw; ImageDraw.Draw(m).rounded_rectangle((0,0,767,767),150,fill=255); b.putalpha(m.resize((192,192),Image.LANCZOS)); b.save(ART+'icon.webp',quality=94,method=6)
if __name__=='__main__':
    for k in sys.argv[1:]: globals()[k]()
