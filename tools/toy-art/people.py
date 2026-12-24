"""The people of the valley as painted clay figures. Facing right, one hand forward, so puppet.gd can still bend them."""
from kit import *
SKIN={'fair':'f6c39c','rose':'f2b48c','tan':'d99a68','brown':'9a5f3c','deep':'74452c','green':'7faa46','olive':'93ab52','red':'c9483a'}
def eyes(z,dx=.17,y=-.455,r=.052,angry=False,c='1d1622'):
    for s in (-1,1):
        ball(mat(c,.2),(s*dx,y,z),(r,.03,r*1.45)); ball(mat('ffffff',.2,0,.6),(s*dx+.018,y-.027,z+.03),.014,seg=10)
        if angry: box('3a2430',(s*dx,y-.02,z+.125),(.15,.04,.035),(0,s*24,0))
def cheeks(z,c='ee8f7c'):
    for s in (-1,1): ball(mat(c),(s*.29,-.385,z),(.075,.022,.05),(0,0,s*32))
def hair(c,style):
    if style=='none': return
    if style in ('short','curly','wild'):
        ball(c,(0,.07,1.40),(.52,.50,.46))
        n={'short':5,'curly':9,'wild':7}[style]
        for i in range(n):
            a=(i/(n-1)-.5)*2.5; ball(c,(math.sin(a)*.42,-math.cos(a)*.36,1.58+.04*(i%2)),(.15,.13,.13) if style!='curly' else .16)
        if style=='wild':
            for a in (-60,-20,20,60): cone(c,(math.sin(math.radians(a))*.35,.08,1.66),.13,.01,.26,(0,a,0),.01)
    elif style in ('long','bun','braid'):
        ball(c,(0,.09,1.40),(.54,.50,.48)); 
        for i in range(5): a=(i/4-.5)*2.2; ball(c,(math.sin(a)*.40,-math.cos(a)*.35,1.63),(.16,.13,.11))
        if style=='long': ball(c,(0,.27,1.02),(.42,.25,.46)); [ball(c,(s*.40,.02,1.08),(.13,.16,.32)) for s in (-1,1)]
        if style=='bun': ball(c,(0,.40,1.70),.24); [ball(c,(s*.46,.05,1.20),(.10,.13,.18)) for s in (-1,1)]
        if style=='braid':
            for s in (-1,1):
                for k in range(4): ball(c,(s*(.42+.02*k),-.10,1.12-k*.13),.105-.012*k)
                ball('d9453c',(s*.49,-.10,.63),.05)
def beard(c,size=1):
    ball(c,(0,-.34,1.12),(.32,.17,.22*size)); ball(c,(0,-.36,.98-.07*size),(.20,.13,.24*size)); [ball(c,(s*.10,-.475,1.21),(.12,.05,.05),(0,s*14,0)) for s in (-1,1)]
def crown(z=1.80,r=.30,at=(0,.05)):
    cone(gold(),(*at,z-.09),r,r*1.08,.15,seg=28)
    for i in range(7):
        a=i/7*math.tau; x,y=at[0]+math.cos(a)*r,at[1]+math.sin(a)*r; cone(gold(),(x,y,z+.03),.075,.01,.17,bevel=.01); ball('e8443e' if i%2 else '2f9bd1',(x*1.0,y,z+.21),.035,seg=12)
def hat(kind,c='d9453c'):
    if kind=='crown': crown()
    elif kind=='tiara': ring(gold(),(0,.03,1.72),.40,.03,(-16,0,0)); prism(gold(),star(.12),.05,(0,-.40,1.80),(-16,0,0),.01); ball('2f9bd1',(0,-.44,1.79),.035)
    elif kind=='scarf': ball(c,(0,.09,1.46),(.55,.52,.45)); ring(c,(0,-.02,1.52),.49,.055,(-20,0,0)); cone(c,(0,.52,1.18),.16,.03,.26,(140,0,0),.02)
    elif kind=='straw': cyl(mat('e9bf5b',.6),(0,.04,1.62),.78,.05,(-6,0,0)); lathe(mat('e9bf5b',.6),[(.40,0),(.38,.16),(.28,.26),(0,.29)],(0,.06,1.65),(-6,0,0)); ring(c,(0,.05,1.69),.40,.04,(-6,0,0))
    elif kind=='hood':
        ball(c,(0,.12,1.36),(.58,.54,.56)); ring(c,(0,-.24,1.36),.46,.075,(82,0,0),(1,1.02,1)); cone(c,(0,.40,1.62),.26,.03,.42,(-62,0,0),.03); ball(c,(0,.05,.92),(.45,.36,.16))
    elif kind=='wizard':
        cyl(c,(0,.04,1.60),.76,.05,(-8,0,0)); cone(c,(0,.08,1.62),.46,.16,.46,(-8,0,0)); cone(c,(0,.15,2.04),.18,.03,.34,(-38,0,0)); ring(gold(),(0,.05,1.68),.45,.045,(-8,0,0))
        for a,z in ((-.5,1.84),(.35,1.92)): prism(gold(),star(.075),.04,(a*.6,-.30,z),(-24,0,a*40),.008)
    elif kind=='plume':
        lathe(c,[(.0,.0),(.56,.03),(.60,.10),(.46,.19),(0,.24)],(0,.05,1.62),(-8,6,0)); [ball('f4efe2' if c!='23679b' else 'e0483f',(.40+.06*k,.22+.07*k,1.86+.10*math.sin(k*.8)),(.13-.012*k,.08,.11)) for k in range(6)]; ball(gold(),(.30,-.42,1.74),.055)
    elif kind=='kettle': lathe(steel(),[(.74,.0),(.72,.05),(.48,.10),(.42,.28),(.22,.42),(0,.46)],(0,.04,1.54),(-6,0,0))
    elif kind=='miner': lathe(steel(),[(.56,0),(.55,.05),(.48,.08),(.40,.30),(0,.42)],(0,.05,1.53),(-6,0,0)); cyl(gold(),(0,-.42,1.72),.12,.08,(84,0,0)); cyl(mat('fff2b0',.2,0,3),(0,-.49,1.72),.09,.04,(84,0,0))
    elif kind=='mitre': prism(c,[(-.36,0),(.36,0),(.40,.36),(0,.80),(-.40,.36)],.34,(0,.04,1.62),(-6,0,0),.08); box(gold(),(0,-.15,1.98),(.09,.05,.62),(-6,0,0)); box(gold(),(0,-.13,1.72),(.66,.05,.09),(-6,0,0))
    elif kind=='band': ring(c,(0,.03,1.60),.49,.06,(-10,0,0))
    elif kind in ('helm','greathelm'):
        m=steel() if c!='gold' else gold(); ball(m,(0,.05,1.42),(.55,.54,.53)) if kind=='greathelm' else ball(m,(0,.17,1.47),(.55,.50,.54)); 
        if kind=='greathelm': ball(m,(0,-.10,1.32),(.50,.47,.40)); [box('2b2230',(x*.13,-.565,1.38),(.05,.05,.24)) for x in (-1.5,-.5,.5,1.5)]
        else: ring(m,(0,-.17,1.42),.49,.075,(72,0,0)); prism(m,star(.14),.06,(0,-.40,1.80),(-20,0,0),.01)
        for k in range(6): ball('e0483f' if c!='gold' else 'f7cf52',(0,.12+.11*k,2.02+.10*math.sin(k*.75)-.03*k),(.09,.13,.13))
def tool(kind):
    """Held upright in the forward hand, at the origin."""
    W=mat('a9713b',.5)
    if kind in ('sword','dagger'):
        L=.78 if kind=='sword' else .42; box(steel(),(0,0,.16+L/2),(.12,.045,L),bevel=.02); cone(steel(),(0,0,.16+L),.062,.005,.13,seg=4,bevel=0); box(gold(),(0,0,.13),(.32,.09,.07)); cyl(W,(0,0,-.10),.045,.22); ball(gold(),(0,0,-.13),.065)
    elif kind=='bread': ball(mat('d99545',.5),(0,-.05,.12),(.27,.17,.14)); [box(mat('f3cf8d',.6),(x,-.12,.235),(.035,.18,.03),(0,0,25)) for x in (-.1,0,.1)]; cyl(W,(0,-.05,-.03),.28,.04)
    elif kind=='mug': cyl(W,(0,0,-.08),.15,.30); ring(gold(),(0,0,.0),.155,.018); ring(W,(.20,0,.07),.09,.03,(90,0,0)); [ball('fff8e8',(math.cos(a)*.08,math.sin(a)*.08,.25),.10) for a in (0,2,4)]
    elif kind=='hammer': cyl(W,(0,0,-.25),.045,.75); box(steel(),(0,0,.52),(.42,.22,.22),bevel=.05)
    elif kind=='mallet': cyl(W,(0,0,-.25),.045,.75); cyl(mat('c98d4c',.5),(-.24,0,.52),.17,.48,(0,90,0),.05)
    elif kind=='flowers':
        for i in range(7): a=i*2.4; x,z=math.cos(a)*.16,.22+math.sin(a)*.13; tube('4f9a45',[(0,0,-.12),(x*.5,0,.05),(x,-.02,z)],.018); [ball(['fff5ee','e8504a','b687e0'][i%3],(x+math.cos(k)*.05,-.04,z+math.sin(k)*.05),.036,seg=10) for k in range(0,6)]; ball('f7c83c',(x,-.07,z),.03,seg=10)
    elif kind=='pouch': lathe('c98b3a',[(0,0),(.17,.03),(.21,.15),(.13,.30),(.07,.33),(.13,.40)],(0,0,-.12)); ring('8c3f2c',(0,0,.19),.09,.022); ball(gold(),(0,-.2,.04),.05)
    elif kind=='book': box('b43a36',(0,-.04,.10),(.40,.11,.48),(0,8,0)); box('fff3d6',(.02,-.04,.10),(.38,.075,.44),(0,8,0),.01); prism(gold(),star(.09),.03,(0,-.105,.10),(0,0,0),.005)
    elif kind=='wheat':
        for i in range(7): x=(i-3)*.075; tube(mat('e3b13f',.6),[(0,0,-.25),(x*.5,0,.1),(x*1.6,0,.42)],.018); [ball(mat('f3c74d',.5),(x*1.6+x*.12*k,0,.40+.07*k),(.045,.045,.055),seg=10) for k in range(4)]
        ring('d9453c',(0,0,-.02),.06,.025)
    elif kind=='axe': cyl(W,(0,0,-.35),.045,1.0); prism(steel(),[(0,-.10),(.24,-.21),(.31,0),(.24,.21),(0,.10)],.07,(.02,0,.50))
    elif kind=='bigaxe': cyl(W,(0,0,-.5),.05,1.45); [prism(steel(),[(0,-.12),(s*.28,-.27),(s*.38,0),(s*.28,.27),(0,.12)],.08,(0,0,.72)) for s in (-1,1)]; cone(gold(),(0,0,.92),.07,.01,.18)
    elif kind=='spear': cyl(W,(0,0,-.75),.04,1.75); cone(steel(),(0,0,1.0),.10,.005,.32,seg=4,bevel=0); ring('d9453c',(0,0,.98),.06,.03)
    elif kind=='pick': cyl(W,(0,0,-.35),.045,.95); tube(steel(),[(-.36,0,.42),(-.15,0,.58),(.15,0,.58),(.36,0,.42)],.05)
    elif kind=='staff': cyl(W,(0,0,-.75),.045,1.5); ring(gold(),(0,0,.76),.09,.035); [cone(mat('54c8f0',.1,0,.9),(0,0,.98),.12,.01,s,(r,0,0),0,6) for s,r in ((.26,0),(.20,180))]
    elif kind=='crook': cyl(gold(),(0,0,-.75),.035,1.5); ring(gold(),(0,0,.90),.15,.035,(90,0,0)); ball('2f9bd1',(0,0,.90),.07)
    elif kind=='skullstaff': cyl(mat('5a4038',.6),(0,0,-.75),.045,1.5); ball('f1ead8',(0,-.02,.90),(.17,.17,.16)); box('f1ead8',(0,-.06,.74),(.17,.16,.10)); [ball(mat('3ce0c4',.2,0,3),(s*.065,-.17,.90),.04) for s in (-1,1)]
    elif kind=='club': cone(W,(0,0,-.25),.07,.21,.95,bevel=.08); [cone('e9dfc8',(math.cos(a)*.17,math.sin(a)*.17,.35+.16*(i%3)),.05,.005,.13,(0,90,math.degrees(a)),.0) for i,a in enumerate((0,1.2,2.4,3.6,4.8,5.6))]
    elif kind=='cleaver': cyl(W,(0,0,-.16),.05,.30); box(steel(),(.07,0,.40),(.32,.05,.50),bevel=.03)
    elif kind=='bow': tube(W,[(-.05,0,-.55),(.20,0,-.32),(.26,0,0),(.20,0,.32),(-.05,0,.55)],.035); tube('fff4da',[(-.05,0,-.55),(-.05,0,.55)],.008)
    elif kind=='basket': lathe(mat('b98245',.6),[(0,0),(.20,.0),(.27,.22),(.23,.22),(.18,.05),(0,.05)],(0,0,-.35)); ring(W,(0,0,-.13),.23,.025,(90,0,0)); [ball('e0413a',(math.cos(a)*.11,math.sin(a)*.11,-.12),.10) for a in (0,2.1,4.2)]
def bib(c,prof,flat):
    """An apron that follows the curve of the body."""
    v=[];q=[];n=14
    for i in range(n+1):
        a=-math.pi/2+(i/n-.5)*1.5
        for r,z in prof: v.append((r*math.cos(a),r*math.sin(a)*flat,z))
    k=len(prof)
    for i in range(n):
        for j in range(k-1): q.append((i*k+j,(i+1)*k+j,(i+1)*k+j+1,i*k+j+1))
    me=bpy.data.meshes.new('b'); me.from_pydata(v,[],q); o=add(me,c); t=o.modifiers.new('t','SOLIDIFY'); t.thickness=.035; t.offset=1; s=o.modifiers.new('s','SUBSURF'); s.levels=s.render_levels=1
def shield(c,mark='star'):
    prism(gold(),[(-.30,.34),(.30,.34),(.31,-.02),(0,-.42),(-.31,-.02)],.08,bevel=.03); prism(c,[(-.24,.28),(.24,.28),(.25,-.01),(0,-.33),(-.25,-.01)],.12,bevel=.03); prism(gold(),star(.15,.45,8 if mark=='sun' else 5),.16,(0,0,.02),bevel=.01)
def person(skin='fair',hr=('5b3724','short'),top='2f6f9d',legs='6b4a34',boots='7a4a2c',head=None,hold=None,cape=None,skirt=None,apron=None,bd=None,belt='6a3f26',trim=None,wide=1.0,tall=1.0,arm=None,buckler=None,masked=None,sleeves=None,ears=False,extra=None,angry=False,horns=False,tusks=False,fur=None,bare=False,turn=46,pads=None):
    sk=SKIN.get(skin,skin); e=group(turn=turn)
    with inside(e):
        w=wide
        if skirt: lathe(skirt,[(0,.06),(.44*w,.05),(.46*w,.10),(.34*w,.42),(.24*w,.72),(0,.74)]); trim and ring(trim,(0,0,.11),.455*w,.035); [ball(boots,(s*.14,-.16,.06),(.11,.17,.08)) for s in (-1,1)]
        else:
            for s in (-1,1): cyl(legs,(s*.15*w,0,.10),.125*w**.5,.30,bevel=.04); ball(sk if bare else boots,(s*.16*w,-.06,.09),(.135*w**.5,.20,.105)); (not bare) and cyl(boots,(s*.15*w,0,.10),.135*w**.5,.13,bevel=.03)
        lathe(top,[(0,.30),(.27*w,.31),(.31*w,.42),(.28*w,.66),(.19*w,.86),(0,.90)],scale=(1,.86,1))
        if trim and not skirt: ring(trim,(0,0,.34),.29*w,.03,scale=(1,.86,1))
        if belt: ring(belt,(0,0,.46),.295*w,.045,scale=(1,.88,1)); box(gold(),(0,-.29*w,.46),(.13,.05,.12),bevel=.02)
        if apron: bib(apron,[(.485*w,.13),(.365*w,.42),(.275*w,.72)] if skirt else [(.325*w,.24),(.335*w,.42),(.30*w,.66)],1 if skirt else .86)
        if cape:
            lathe(cape,[(.24,.90),(.36,.74),(.46,.40),(.54,.12),(.50,.10),(.40,.42),(.30,.74),(.20,.88)],(0,.13,0),scale=(1,.72,1)); ball(gold(),(0,-.25,.83),.06)
        if fur: [ball(fur,(math.cos(a)*.30*w,math.sin(a)*.25,.84),.115) for a in [i/11*math.tau for i in range(11)]]
        a=sleeves or top
        for s in (-1,1):
            h=(s*.40*w,-.30,.50) if s>0 else (s*.42*w,-.20,.42)
            tube(arm or a,[(s*.24*w,0,.76),(s*.40*w,-.05,.66),h],.095*w**.5,.085*w**.5); ball(sk if arm!='steel' else steel(),h,.105*w**.4)
            if pads: ball(pads,(s*.31*w,0,.79),(.17,.17,.14))
        ball(sk,(0,0,1.36),(.50,.465,.455)); ball(sk,(0,-.47,1.27),.05)
        if horns: [tube('e8dcc0',[(s*.32,0,1.70),(s*.50,-.02,1.86),(s*.44,-.04,2.06)],.085,.015) for s in (-1,1)]
        if ears: [cone(sk,(s*.44,.02,1.36),.13,.01,.42,(0,s*74,0),.02) for s in (-1,1)]
        elif head not in ('hood','helm','greathelm'): [ball(sk,(s*.49,.02,1.33),(.06,.09,.11)) for s in (-1,1)]
        if head!='greathelm': eyes(1.36,angry=angry); (skin in SKIN and skin not in('green','olive')) and cheeks(1.24,'d9705c' if skin in('brown','deep') else 'f0917c')
        if tusks: tube('4a2a2a',[(-.14,-.46,1.17),(.14,-.46,1.17)],.03); [cone('f6edd6',(s*.13,-.47,1.16),.04,.005,.14,bevel=0) for s in (-1,1)]
        if isinstance(head,tuple): hd,hc=head
        else: hd,hc=head,'d9453c'
        if hd not in ('helm','greathelm','hood'): hair(*hr)
        if hd: hat(hd,hc)
        if hd=='hood': [ball(hr[0],(x*.15,-.40,1.66-.03*abs(x)),(.12,.07,.09)) for x in (-1.6,-.5,.6,1.6)]
        if masked: ball(masked,(0,-.10,1.16),(.47,.42,.20)); ball(masked,(0,-.02,.95),(.36,.30,.12))
        if bd: beard(*bd)
        if hold:
            with inside(group((.40*w,-.34,.50),-turn,1,(0,9 if hold not in('bread','book','pouch','flowers','basket') else 0))): tool(hold)
        if buckler:
            with inside(group((-.30*w,-.44,.52),-14)): shield(*buckler)
        if extra: extra()
    return e
