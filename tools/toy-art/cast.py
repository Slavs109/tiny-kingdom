"""Which figure stands in which frame of cast.webp, folk.webp and wear.webp."""
from people import *
P=person
def lantern(): box('7b4a2b',(-.1,.36,.72),(.46,.24,.42),bevel=.07); cyl('3d8a8a',(-.36,.38,.98),.11,.52,(0,90,0),.04)
def quiver(): cyl('7b4a2b',(-.18,.32,.55),.10,.50,(0,-14,0)); [cone('e8504a',(-.30+.06*k,.32,1.06),.03,.03,.14,(0,-14,0)) for k in range(3)]
def wings(c): [prism(c,[(0,0),(s*.35,.46),(s*.92,.50),(s*.74,.18),(s*.80,-.10),(s*.50,-.02),(s*.40,-.26)],.06,(s*.16,.30,.78),(0,0,s*-16),.02) for s in (-1,1)]
def tail(c): tube(c,[(0,.22,.35),(-.18,.50,.16),(-.50,.52,.22),(-.62,.45,.45)],.075,.03); cone(c,(-.62,.45,.42),.09,.005,.18,bevel=0)
def demon(): wings('6d3a94'); tail('8a4fb8')
ORC='4c4350'
CAST={
0:lambda:P('fair',('6b3f26','short'),'2a4f9c',head='crown',cape='c5343a',fur='fff6e6',hold='sword',trim='gold'),
1:lambda:P('brown',('2a1d24','bun'),'1f7f92',skirt='1f7f92',head='tiara',trim='gold',apron='fff1d2',belt='gold'),
4:lambda:P('fair',('6b4028','long'),'f7ecd8',skirt='c43e42',head=('scarf','fff3dc'),apron='fffaf0',hold='bread'),
5:lambda:P('rose',('c9562b','short'),'f7ecd8',head=None,bd=('c9562b',1),apron='fff6e6',hold='mug',wide=1.28,belt='2f7c86'),
6:lambda:P('deep',('2b1c1c','bun'),'8a5634',arm='74452c',apron='6b4128',hold='hammer',bd=('2b1c1c',.8),wide=1.22),
7:lambda:P('brown',('33211f','braid'),'8f4a7e',skirt='8f4a7e',head=('scarf','b6679f'),trim='gold',hold='flowers'),
8:lambda:P('fair',('5a3826','short'),'74407f',head=('plume','74407f'),cape='8d4f9c',fur='f3dcb0',hold='pouch',wide=1.36),
9:lambda:P('fair',('f4f1ea','short'),'2c4f8e',skirt='2c4f8e',bd=('f7f4ee',1.5),trim='gold',hold='book'),
10:lambda:P('fair',('edc255','braid'),'fff1d8',skirt='cf4a45',head=('straw','d9453c'),apron='fffaf0',hold='wheat'),
11:lambda:P('rose',('5e3a26','wild'),'7d8f3c',bd=('5e3a26',1),cape='a5552f',hold='axe',extra=lantern,wide=1.12),
12:lambda:P('fair',None or ('5e3a26','short'),'b8333a',legs='8f98a8',boots='steel',arm='steel',head='greathelm',cape='b8333a',hold='sword',buckler=('c8383c',)),
# The archer of the valley: teal and rust, a feathered cap and a long braid.
13:lambda:P('fair',('b5502f','braid'),'2d8a8c',head=('plume','e0a63c'),cape='77466f',hold='bow',ears=True,extra=quiver),
14:lambda:P('fair',('f4f1ea','short'),'35549f',skirt='35549f',head=('wizard','35549f'),bd=('f7f4ee',1.7),trim='gold',hold='staff'),
15:lambda:P('rose',('33222f','short'),'54407c',head=('hood','6a4f98'),masked='7d61ac',cape='6a4f98',hold='dagger',angry=True)}
FOLK={
32:lambda:P('fair',('5b3724','wild'),'2a6f96',head='crown',cape='1f7f92',trim='gold'),
33:lambda:P('fair',('f0c558','long'),'cf4044',skirt='cf4044',head='tiara',trim='gold',apron='fff1d2',belt='gold'),
34:lambda:P('fair',('6b4028','short'),'f3e6cb',legs='86603f',head=('scarf','ecd9ac'),bare=True),
35:lambda:P('rose',('d8d5d8','bun'),'3f8276',skirt='a94c4a',head=('scarf','f3e6cb'),hold='basket',cape='3f8276'),
36:lambda:P('rose',('d5672c','short'),'33767c',head='miner',bd=('d5672c',1.6),hold='pick',wide=1.2,extra=lantern),
37:lambda:P('fair',('6b4028','short'),'f3e6cb',apron='8a5a35',head=('band','fff3dc'),bd=('6b4028',.45),hold='mallet'),
38:lambda:P('fair',('f4f1ea','short'),'fff8e8',skirt='fff8e8',head=('mitre','fff8e8'),trim='gold',apron='2c7f8e',hold='crook'),
39:lambda:P('fair',('8a4a2c','curly'),'b83a40',head=('plume','c8403e'),cape='c8403e',trim='gold',hold='book'),
40:lambda:P('fair',('4b3026','short'),'2c5c9c',head=('plume','23679b'),trim='gold',hold='sword',boots='7a4a2c'),
41:lambda:P('rose',('4b3026','short'),'2c5c9c',head='kettle',hold='spear',masked=None,cape=None,trim='gold'),
42:lambda:P('rose',('5a3728','wild'),'8b8f9e',bd=('5a3728',1.2),cape='a8353a',fur='cdb086',arm='steel',legs='7b8290',boots='steel',hold='bigaxe',wide=1.32,angry=True),
43:lambda:P('fair',('e7bd55','short'),'f0e8dc',legs='c9cfdb',boots='gold',arm='steel',head=('helm','gold'),cape='c5343a',buckler=('fff3d2','sun'),pads='gold',hold='sword'),
44:lambda:P('c9c3b0',('dedbe2','long'),'5b2f49',skirt='5b2f49',head=('hood','75324a'),bd=('dedbe2',1.6),hold='skullstaff',angry=True),
45:lambda:P('fair',('d5d8e2','short'),'3c3844',head=('hood','4a4553'),masked='c5343a',hold='dagger',cape='4a4553',angry=True),
46:lambda:P('rose',('d3572a','wild'),'4b7f7c',bd=('d3572a',1.8),fur='c9a878',arm='f2b48c',hold='club',wide=1.62,angry=True,bare=True)}
# wear.webp: seven outfits for each of two rulers
def ruler(k,skin,h):
    knight=dict(legs='8f98a8',boots='steel',arm='steel')
    return [lambda:P(skin,h,'f0e2c4',legs='8a6240',boots='9b7350',bare=True,head=('scarf','e3cc98') if k==0 else ('band','d9793f'),extra=lambda:box('6f9d8c',(-.12,-.262,.62),(.14,.05,.14),(6,12,0),.02)),
        lambda:P(skin,h,'8a6a45',head=('hood','a8683a'),cape='a8683a',hold='sword'),
        lambda:P(skin,h,'8f99aa',arm='steel',head='kettle',trim='gold',belt='6a3f26',hold='sword',extra=lambda:prism('c8403e',[(-.17,0),(.17,0),(.15,.5),(-.15,.5)],.05,(0,-.28,.33),(-5,0,0),.02)),
        lambda:P(skin,h,'c5343a',head='greathelm',cape='c5343a',hold='sword',buckler=('c8383c',),**knight),
        lambda:P(skin,h,'b54a2a',legs='6b3a2c',pads='gold',head=('band','b54a2a'),cape='8c2f2c',hold='sword',trim='gold',extra=lambda:[cone('f0a63a',(0,.44-.05*i,.36+.2*i),.09,.005,.16,(-60,0,0),0) for i in range(3)]),
        lambda:P(skin,h,'2f5f93',head='tiara',cape='1f7f92',trim='gold'),
        lambda:P(skin,h,'2a4f9c' if k==0 else '1f7f92',head='crown',cape='c5343a',fur='fff6e6',trim='gold',hold='sword',**({} if k==0 else dict(skirt='1f7f92')))]
WEAR={k*8+i:f for k,(s,h) in enumerate((('fair',('6b3f26','short')),('brown',('2a1d24','curly')))) for i,f in enumerate(ruler(k,s,h))}
