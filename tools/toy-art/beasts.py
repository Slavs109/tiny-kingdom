"""Animals and monsters of wild.webp, the bear-to-griffin row of folk.webp, and sixteen poses of Dante."""
from people import *
from cast import wings,tail,ORC
def eye(x,y,z,r=.05,c='1d1622'): ball(mat(c,.2),(x,y,z),(r,r*.6,r*1.3)); ball(mat('ffffff',.2),(x+.012,y-r*.5,z+r*.5),r*.28,seg=8)
def quad(body,legs=None,size=(.34,.56,.32),h=.42,lr=.095,belly=None,hoof=None,step=0,neck=None,turn=62,low=0):
    """Body along y, nose towards -y. Returns nothing; heads are added by the caller inside the same group."""
    ball(body,(0,0,h+size[2]*.72-low),size); belly and ball(belly,(0,-.05,h+size[2]*.50-low),(size[0]*.88,size[1]*.86,size[2]*.84))
    for i,(sx,sy) in enumerate(((-1,-1),(1,-1),(-1,1),(1,1))):
        k=step*(1 if i in(0,3) else -1); top=(sx*size[0]*.58,sy*size[1]*.62,h+.10-low); foot=(sx*size[0]*.60,sy*size[1]*.62-k*.26,lr*.9+max(0,k)*.10)
        tube(legs or body,[top,((top[0]+foot[0])/2,(top[1]+foot[1])/2+.01,(top[2]+foot[2])/2),foot],lr*1.08,lr); ball(hoof or legs or body,(foot[0],foot[1]-.03,foot[2]-.01),(lr*1.12,lr*1.35,lr*.9))
def G(turn=62): return inside(group(turn=turn))
BLACK='2b2733'; WHITE='fbf5ea'
def dog_head(at,look=0,mouth=True,shut=False,tilt=0,howl=False):
    with inside(group(at,look,1,(tilt,0))):
        ball(BLACK,(0,.03,0),(.35,.32,.30)); ball(WHITE,(0,-.12,-.09),(.27,.245,.20)); ball(WHITE,(0,-.215,.13),(.065,.13,.20),(-24,0,0))
        ball(WHITE,(0,-.35,-.09),(.15,.17,.115)); ball('1d1622',(0,-.51,-.04),(.055,.04,.045))
        for s in (-1,1):
            with inside(group((s*.22,.05,.22),0,1,(4,s*14))): cone(BLACK,(0,0,-.03),.155,.04,.42,bevel=.04); cone(mat('f0a096',.6),(0,-.052,.0),.105,.022,.32,bevel=.02)
            if shut: tube('1d1622',[(s*.19,-.30,.02),(s*.14,-.335,-.005),(s*.09,-.335,.02)],.014)
            else: eye(s*.155,-.285,.035,.046)
        if howl: ball('7b2e3a',(0,-.42,-.19),(.08,.10,.07))
        elif mouth: ball('ef7d83',(.02,-.43,-.20),(.055,.075,.03),(24,0,0))
def dante(pose='sit',phase=0):
    """Short legs, long body, tall ears, white chest and a red kerchief."""
    with G(56):
        def kerchief(at,t=0):
            with inside(group(at,0,1,(t,0))): ring('d8403c',(0,0,0),.215,.05); prism('d8403c',[(-.18,0),(.18,0),(0,-.27)],.05,(0,-.23,-.02),(-14,0,0),.02); [ball('d8403c',(s*.09,.25,.03),(.09,.05,.06),(0,s*20,0)) for s in (-1,1)]
        def tail_(at,up=1,wag=0): ball(BLACK,at,(.10,.13,.12)); ball(WHITE,(at[0]+wag,at[1]+.10,at[2]+.11*up),(.105,.12,.14),(-28,0,0))
        if pose in('run','walk','bow','leap'):
            k=math.sin(phase*math.tau); q=math.cos(phase*math.tau); lift=.10*abs(q) if pose=='run' else (.16 if pose=='leap' else 0); t=-7*q if pose=='run' else (20 if pose=='bow' else (-12 if pose=='leap' else 0))
            with inside(group((0,0,lift),0,1,(t,0))):
                ball(BLACK,(0,.10,.36),(.27,.47,.25)); ball(WHITE,(0,-.18,.30),(.235,.26,.225)); ball(WHITE,(0,.10,.24),(.215,.40,.17)); tail_((0,.55,.44),1,.05*k)
                for i,(sx,sy) in enumerate(((-1,-.26),(1,-.26),(-1,.40),(1,.40))):
                    if pose=='run': d=(-1 if sy<0 else 1)*(.05+.20*q)
                    elif pose=='leap': d=-.22 if sy<0 else .24
                    elif pose=='bow': d=-.20 if sy<0 else 0
                    else: d=.13*math.sin(phase*math.tau+(0 if i in(0,3) else math.pi))
                    up=max(0,math.cos(phase*math.tau+(0 if i in(0,3) else math.pi)))*.06 if pose=='walk' else .04*abs(d)/.2
                    tube(BLACK if sy>0 else WHITE,[(sx*.15,sy,.26),(sx*.155,sy+d*.6,.16),(sx*.16,sy+d,.07+up)],.085,.075); ball(WHITE,(sx*.16,sy+d-.04,.06+up),(.09,.12,.06))
                kerchief((0,-.33,.52),-22); dog_head((0,-.42,.80),0,True,pose=='bow',-t*.7)
        elif pose in('sit','bark','lick','howl'):
            ball(BLACK,(0,.12,.34),(.27,.29,.34)); ball(WHITE,(0,-.06,.38),(.21,.19,.29)); tail_((0,.40,.16),.7,.10)
            for s in (-1,1): ball(BLACK,(s*.20,.06,.19),(.13,.21,.17)); ball(WHITE,(s*.21,-.14,.06),(.09,.14,.06)); tube(WHITE,[(s*.11,-.16,.36),(s*.115,-.20,.08)],.075); ball(WHITE,(s*.115,-.24,.06),(.085,.11,.06))
            kerchief((0,-.08,.64),-12); dog_head((0,-.13,.93),0,pose!='howl',pose in('bark','lick'),{'bark':-14,'howl':-34}.get(pose,0),pose in('bark','howl'))
            if pose=='lick': ball('ef7d83',(.08,-.56,.86),(.04,.05,.08))
        elif pose in('curl','flop'):
            ball(BLACK,(0,.12,.20),(.32,.42 if pose=='flop' else .34,.21)); ball(WHITE,(.0,-.10,.13),(.26,.28,.13)); tail_((.26,.24,.12) if pose=='curl' else (0,.56,.20),.3)
            for s in (-1,1): ball(WHITE,(s*.16,-.36,.055),(.08,.16,.055))
            kerchief((0,-.20,.22),-50); dog_head((0,-.36,.30),0,False,True,6)
DANTE=[lambda i=i:dante('run',i/4) for i in range(4)]+[lambda i=i:dante('walk',i/4) for i in range(4)]+[lambda:dante('bow'),lambda:dante('sit'),lambda:dante('bark'),lambda:dante('lick'),lambda:dante('curl'),lambda:dante('flop'),lambda:dante('howl'),lambda:dante('leap')]
def cat():
    O='ee9a45'
    with G(50):
        ball(O,(0,.10,.30),(.25,.26,.31)); ball(WHITE,(0,-.08,.32),(.17,.14,.24)); tube(O,[(0,.30,.10),(-.20,.50,.12),(-.34,.42,.38),(-.26,.40,.62)],.075); ball(WHITE,(-.26,.40,.62),.085)
        for s in (-1,1): ball(O,(s*.18,.02,.14),(.11,.18,.13)); tube(O,[(s*.09,-.12,.30),(s*.10,-.16,.07)],.065); ball(WHITE,(s*.10,-.19,.055),(.075,.09,.05))
        ring('d8403c',(0,-.02,.56),.17,.035); ball(gold(),(0,-.21,.52),.05); ball(O,(0,-.06,.80),(.33,.29,.27)); ball(WHITE,(0,-.27,.72),(.15,.11,.09)); ball('ef8f8b',(0,-.375,.755),.03)
        for s in (-1,1): cone(O,(s*.20,-.02,.97),.12,.02,.22,(0,s*16,0)); eye(s*.13,-.31,.83,.045)
        for a in (-1,0,1): box('b8622a',(a*.09,-.17,1.045-.02*abs(a)),(.035,.18,.03),(18,0,0),.012)
def wolf():
    A='7f8798'; D='565d70'
    with G():
        quad(A,D,(.27,.55,.27),.42,.075,'dfe1e6',step=.5); ball(D,(0,.0,.76),(.20,.50,.12)); tube(A,[(0,.50,.62),(0,.80,.52),(0,.98,.36)],.12,.05); [cone(D,(s*.10,-.36+.1*k,.78),.13,.01,.24,(30,s*20,0),.01) for s in (-1,1) for k in range(3)]
        ball(A,(0,-.62,.86),(.27,.27,.24)); ball('dfe1e6',(0,-.72,.76),(.20,.20,.13)); ball(A,(0,-.88,.80),(.11,.20,.09)); ball('1d1622',(0,-1.07,.83),.045); box('6b2632',(0,-.86,.70),(.13,.24,.05)); [cone('ffffff',(s*.05,-.98+.1*k,.75),.022,.002,.07,(180,0,0),0) for s in (-1,1) for k in range(3)]
        for s in (-1,1): cone(D,(s*.17,-.52,1.02),.09,.01,.26,(0,s*10,0),.01); eye(s*.13,-.845,.93,.036,'f2c12e'); box(D,(s*.13,-.85,.995),(.13,.05,.04),(0,s*26,0))
def bones(): 
    B='f3ecd9'; e=group(turn=46)
    with inside(e):
        for s in (-1,1): cyl(B,(s*.13,0,.10),.055,.32); ball(B,(s*.14,-.06,.08),(.12,.18,.08)); tube(B,[(s*.22,0,.78),(s*.38,-.06,.66),(s*.40,-.28,.52)],.055); ball(B,(s*.40,-.30,.50),.09)
        cyl(B,(0,.02,.38),.06,.44); [ring(B,(0,0,z),r,.035,(0,0,0),(1,.8,1)) for z,r in ((.60,.20),(.70,.23),(.80,.22))]; lathe('a93840',[(.23,.86),(.34,.70),(.44,.32),(.36,.36),(.20,.84)],(0,.10,0),scale=(1,.7,1)); lathe('8d6b43',[(.18,.46),(.27,.30),(.20,.32)])
        ball(B,(0,0,1.32),(.44,.41,.38)); box(B,(0,-.22,1.02),(.40,.26,.18),bevel=.07); [ball('241b2c',(s*.16,-.36,1.32),(.105,.07,.12)) for s in (-1,1)]; [ball(mat('ff8a3a',.3,0,3),(s*.16,-.42,1.32),.035) for s in (-1,1)]; cone('241b2c',(0,-.42,1.17),.045,.01,.08,seg=3,bevel=0); [box('241b2c',(x*.08,-.355,1.02),(.02,.02,.12),bevel=.005) for x in (-1.5,-.5,.5,1.5)]
        hat('kettle')
        with inside(group((.40,-.34,.50),-46,1,(0,9))): tool('sword')
def goblin(big=0):
    def x(): [ball('f0d23e',(s*.17,-.47,1.36),(.075,.02,.075)) for s in (-1,1)]
    return person('olive',('4a2a2a','none'),'8a5a35',legs='6b4a34',head=('scarf','b8383a'),hold='dagger',ears=True,tusks=True,angry=True)
def dragon(C='d8413a',W='f0a63a',B='f6cd6d',wing=True):
    with G(58):
        ball(C,(0,.10,.46),(.36,.48,.42)); ball(B,(0,-.14,.44),(.27,.30,.36)); tube(C,[(0,.45,.34),(-.05,.90,.18),(-.22,1.18,.22),(-.32,1.22,.50)],.20,.05); cone(W,(-.32,1.22,.48),.13,.01,.24,seg=4,bevel=0)
        for s in (-1,1): ball(C,(s*.27,.14,.24),(.17,.26,.22)); ball(C,(s*.29,-.10,.08),(.13,.20,.08)); tube(C,[(s*.26,-.24,.62),(s*.34,-.44,.50),(s*.28,-.54,.42)],.085,.07); [cone('fff3d8',(s*.29+.07*k,-.27,.06),.03,.003,.09,(90,0,0),0) for k in (-1,0,1)]
        tube(C,[(0,-.16,.72),(0,-.26,.98),(0,-.30,1.16)],.20,.17); ball(C,(0,-.40,1.34),(.30,.32,.27)); ball(C,(0,-.72,1.27),(.20,.24,.15)); ball(B,(0,-.70,1.15),(.16,.20,.07)); [ball('5c1a22',(s*.08,-.93,1.32),.025) for s in (-1,1)]
        for s in (-1,1): eye(s*.19,-.63,1.44,.052); box('9e2830',(s*.19,-.64,1.53),(.16,.06,.05),(0,s*24,0)); tube('f6ead0',[(s*.17,-.24,1.54),(s*.25,-.05,1.70),(s*.22,.08,1.86)],.065,.012); cone('ffffff',(s*.11,-.84,1.19),.03,.003,.09,(180,0,0),0)
        for k in range(6): cone(W,(0,-.06+.17*k,1.20-.17*k if k<3 else .90-.10*k),.075,.005,.17,(-50,0,0),0)
        if wing:
            for s in (-1,1):
                with inside(group((s*.20,.18,.84),s*-34,1,(-8,s*-8))): prism(W,[(0,0),(s*.40,.66),(s*1.05,.76),(s*.92,.36),(s*1.0,.05),(s*.66,.14),(s*.52,-.14),(s*.30,.02)],.05,bevel=.02); tube(C,[(0,0,0),(s*.40,0,.68),(s*1.06,0,.78)],.055,.03); tube(C,[(s*.40,0,.68),(s*.66,0,.14)],.03); tube(C,[(s*.40,0,.68),(s*1.0,0,.05)],.03)
def horse():
    C='b06a3a'; D='4a2c22'
    with G():
        quad(C,C,(.27,.50,.27),.56,.075,hoof=D,step=.35); tube(C,[(0,-.36,.82),(0,-.52,1.06),(0,-.56,1.22)],.17,.14); ball(C,(0,-.64,1.32),(.17,.24,.18)); ball(C,(0,-.86,1.22),(.13,.18,.13)); ball('e6c8a0',(0,-.96,1.19),(.11,.10,.10)); ball('fff3df',(0,-.80,1.37),(.05,.10,.07))
        for s in (-1,1): eye(s*.145,-.76,1.38,.04); cone(C,(s*.10,-.54,1.44),.06,.01,.17,(0,s*8,0)); ball('6a3226',(s*.05,-1.04,1.22),.02)
        [ball(D,(0,-.50+.055*k,1.50-.10*k),(.075,.12,.11)) for k in range(7)]; ball(D,(0,-.70,1.50),(.08,.11,.07)); tube(D,[(0,.48,.86),(0,.70,.72),(0,.74,.34)],.10,.05)
        ball('2c7f8e',(0,.02,.83),(.285,.24,.24)); ring(gold(),(0,-.21,.77),.245,.02,(90,0,0)); ring(gold(),(0,.25,.77),.235,.02,(90,0,0)); ball('7a4527',(0,.02,1.02),(.17,.21,.07)); ring('7a4527',(0,-.82,1.25),.14,.02,(76,0,0))
def cow():
    with G():
        quad(WHITE,WHITE,(.33,.54,.31),.36,.095,hoof='5a3b34'); [ball('8c4a30',p,r) for p,r in (((.23,.10,.72),(.14,.20,.15)),((-.22,.16,.66),(.14,.19,.16)),((-.24,-.22,.60),(.10,.12,.11)),((.06,.38,.80),(.16,.14,.10)))]
        ball('f0a29a',(0,.22,.32),(.14,.15,.09)); ball(WHITE,(0,-.62,.88),(.25,.24,.24)); ball('8c4a30',(.15,-.62,.96),(.14,.18,.15)); ball('f4b3a8',(0,-.82,.77),(.20,.14,.13)); [ball('a5605a',(s*.07,-.945,.80),.022) for s in (-1,1)]
        for s in (-1,1): eye(s*.14,-.82,.96,.042); ball('8c4a30',(s*.30,-.56,.94),(.12,.05,.07),(0,s*18,0)); tube('eddfbf',[(s*.13,-.56,1.08),(s*.23,-.57,1.16),(s*.22,-.58,1.27)],.045,.012)
        ring('d8403c',(0,-.44,.74),.21,.035,(62,0,0)); cone(gold(),(0,-.62,.50),.085,.05,.12); tube(WHITE,[(0,.52,.78),(0,.64,.60),(0,.64,.38)],.03); ball('8c4a30',(0,.64,.34),(.05,.05,.08))
def sheep():
    F='4a3a3c'
    with G():
        for sx in (-1,1):
            for sy in (-1,1): cyl(F,(sx*.17,sy*.24,.0),.06,.34)
        rng=random.Random(4); ball(WHITE,(0,.05,.52),(.33,.44,.30))
        for i in range(46):
            z=1-2*(i+.5)/46; a=i*2.39996; q=math.sqrt(1-z*z); ball(mat(WHITE,.6,0,0,.1),(math.cos(a)*q*.32,.05+math.sin(a)*q*.44,.53+z*.28),.115+.02*rng.random(),seg=14)
        ball('f0dcc6',(0,-.52,.74),(.18,.20,.19)); [ball(mat(WHITE,.6,0,0,.1),(x*.10,-.44,.92),.10,seg=14) for x in (-1,0,1)]
        for s in (-1,1): eye(s*.095,-.69,.77,.036); ball('f0dcc6',(s*.23,-.46,.76),(.11,.05,.06),(0,s*18,0))
        ball('d98f86',(0,-.72,.69),.028); [ball('2c7f8e',(s*.08,-.60,.53),(.08,.04,.06),(0,s*20,0)) for s in (-1,1)]; ball(gold(),(0,-.63,.49),.05)
def hen():
    C='cf6a35'
    with G(66):
        ball(C,(0,.04,.40),(.26,.33,.27)); ball('f0a045',(0,-.14,.40),(.20,.20,.22)); [ball(c,(x,.36+.02*k,.60+.04*k),(.06,.13,.17),(-34,x*120,0)) for k,(c,x) in enumerate((('2c7f8e',-.10),('8c3a2a',0),('2c7f8e',.10)))]
        ball(C,(0,-.22,.72),(.16,.16,.19)); [ball('e0413a',(0,-.26+.08*k,.93-.02*k),(.04,.06,.075)) for k in range(3)]; cone(gold(),(0,-.35,.74),.06,.005,.14,(90,0,0),0); ball('e0413a',(0,-.36,.62),(.04,.03,.07))
        for s in (-1,1): eye(s*.09,-.345,.79,.034); ball('a84a28',(s*.23,.08,.42),(.06,.22,.16)); cyl(gold(),(s*.10,0,.03),.025,.18); ball(gold(),(s*.10,-.05,.03),(.06,.10,.03))
def ogre(): 
    def x(): [cone('e9dfc8',(s*.52,0,.92),.10,.005,.22,(0,s*30,0),0) for s in (-1,1)]
    return person('olive',('3c2a26','none'),'8a5a35',legs='6b4a34',fur='a07c56',hold='club',wide=1.62,tusks=True,angry=True,bare=True,ears=True,arm='93ab52',extra=x)
def orc():
    def x(): ball('3c2a26',(0,.10,1.86),(.09,.18,.16)); [cone('dfe4ea',(-.50+.08*k,0,.90+.05*k),.05,.004,.17,(0,-34+20*k,0),0) for k in range(3)]
    return person('green',('3c2a26','none'),ORC,legs='5c4032',hold='cleaver',wide=1.42,tusks=True,angry=True,ears=True,arm='7faa46',pads='steel',extra=x)
def deer(doe=False):
    C='c58350'
    with G():
        quad(C,C,(.22,.42,.23),.58,.052,'fbeedb',hoof='4a2c22',step=.3); tube(C,[(0,-.30,.82),(0,-.44,1.04),(0,-.46,1.20)],.125,.10); ball(C,(0,-.52,1.32),(.19,.20,.18)); ball('fbeedb',(0,-.70,1.25),(.11,.12,.09)); ball('1d1622',(0,-.82,1.28),.035); ball('fbeedb',(0,.42,.80),(.09,.10,.12))
        [ball('fbeedb',(s*.185,-.14+.16*k,.86+.035*(k%2)),.032,seg=8) for s in (-1,1) for k in range(4)]
        for s in (-1,1):
            eye(s*.13,-.655,1.37,.042); ball(C,(s*.24,-.46,1.42),(.13,.045,.07),(0,s*-28,0))
            tube('8a6243',[(s*.08,-.46,1.46),(s*.22,-.40,1.66),(s*.34,-.40,1.82),(s*.30,-.42,2.02)],.035,.014); tube('8a6243',[(s*.20,-.40,1.64),(s*.13,-.44,1.84)],.025,.01); tube('8a6243',[(s*.32,-.40,1.80),(s*.46,-.42,1.92)],.025,.01)
        ball('2c7f8e',(0,.02,.80),(.232,.20,.20)); ring(gold(),(0,-.32,.92),.15,.022,(48,0,0))
def bear():
    C='8a5233'
    with G():
        quad(C,C,(.42,.60,.40),.32,.15,step=.3); ball(C,(0,-.24,.80),(.36,.34,.30)); ball(C,(0,-.66,.92),(.34,.30,.30)); ball('c08a5c',(0,-.90,.84),(.18,.18,.14)); ball('1d1622',(0,-1.07,.90),(.065,.04,.045)); ball('6b2632',(0,-.96,.72),(.11,.10,.05)); [cone('fff7e6',(s*.07,-1.0,.76),.025,.003,.08,(180,0,0),0) for s in (-1,1)]
        for s in (-1,1): ball(C,(s*.25,-.58,1.18),.11); ball('c08a5c',(s*.25,-.66,1.18),.06); eye(s*.15,-.90,1.01,.036); box('5c3422',(s*.15,-.91,1.08),(.13,.05,.04),(0,s*22,0))
def rabbit():
    with G(50):
        ball(WHITE,(0,.12,.28),(.25,.30,.27)); ball(WHITE,(0,.42,.24),.11); ball(WHITE,(0,-.12,.62),(.25,.24,.22)); [ball(mat('f2a29b',.6,0,0,.1),(s*.17,-.29,.56),(.045,.02,.03)) for s in (-1,1)]; ball('ef8f8b',(0,-.36,.60),.028)
        for s in (-1,1): ball(WHITE,(s*.19,.02,.13),(.10,.20,.12)); ball(WHITE,(s*.10,-.16,.08),(.07,.11,.07)); eye(s*.12,-.315,.67,.04); tube(WHITE,[(s*.09,-.06,.78),(s*.13,-.02,1.02),(s*(.17 if s<0 else .24),.02,1.18)],.075,.05); tube(mat('f2a29b',.6),[(s*.09,-.125,.84),(s*.13,-.085,1.0),(s*(.165 if s<0 else .22),-.03,1.12)],.035,.02)
        ring('2c7f8e',(0,-.06,.44),.17,.04); [ball('2c7f8e',(s*.07,-.25,.41),(.07,.03,.05),(0,s*24,0)) for s in (-1,1)]
def bird():
    C='3f8fd0'
    with G(66):
        ball(C,(0,.02,.42),(.24,.30,.25)); ball('f7b45c',(0,-.12,.38),(.19,.19,.20)); ball(C,(0,-.20,.72),(.20,.20,.19)); ball('f3e6cf',(0,-.30,.66),(.13,.11,.10)); cone(gold(),(0,-.36,.73),.055,.004,.16,(84,0,0),0); prism('2a6ba6',[(-.08,0),(.08,0),(.12,.34),(-.12,.34)],.05,(0,.28,.40),(-66,0,0),.02)
        for s in (-1,1): eye(s*.105,-.345,.79,.038); ball('2a6ba6',(s*.22,.08,.44),(.05,.23,.13),(16,0,0)); cyl(gold(),(s*.08,0,.03),.02,.18); ball(gold(),(s*.08,-.05,.03),(.05,.09,.025))
def demon():
    def x(): wings('5a2f7d'); tail('9155bd')
    return person('8a4fb8',('2a1d2e','none'),'4b2d63',legs='4b2d63',boots='3a2348',horns=True,ears=True,angry=True,tusks=True,trim='gold',arm='8a4fb8',hold='dagger',wide=1.15,extra=x)
def griffin():
    B='dca24c'
    with G():
        quad(B,B,(.28,.50,.27),.42,.09,hoof='c98a35',step=.3); tube(B,[(0,.46,.66),(0,.74,.66),(0,.86,.92)],.05,.04); ball('2c7f8e',(0,.88,.98),(.08,.10,.12)); ball(WHITE,(0,-.36,.82),(.26,.26,.30)); ball(WHITE,(0,-.48,1.14),(.24,.24,.24)); cone(gold(),(0,-.66,1.13),.10,.01,.26,(104,0,0),.01); [ball('2c7f8e',(0,-.44+.12*k,1.38-.08*k),(.06,.10,.09)) for k in range(4)]
        for s in (-1,1):
            eye(s*.14,-.665,1.21,.04); box('c9b89a',(s*.14,-.67,1.28),(.13,.05,.04),(0,s*22,0))
            for k in range(5):
                a=math.radians(28+k*20); ball(WHITE if k%2 else 'dfeaf0',(s*(.26+.36*math.cos(a)),.14+.06*k,.92+.42*math.sin(a)),(.10,.05,.36),(0,s*(90-math.degrees(a)),0))
        ring('d8403c',(0,-.36,.70),.26,.04,(40,0,0)); ball(gold(),(0,-.62,.68),.06)
CASTB={2:lambda:dante('sit'),3:cat}
WILD={16:wolf,17:bones,18:ogre,19:dragon,20:goblin,21:orc,22:demon,23:lambda:person('fair',('4b3026','short'),'2f6d73',head=('hood','2c7f8e'),masked='c8403e',cape='2c7f8e',hold='sword',angry=True),24:horse,25:cow,26:sheep,27:hen,28:deer,29:bear,30:rabbit,31:bird}
FOLKB={47:griffin}
