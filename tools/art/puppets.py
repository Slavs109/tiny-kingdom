"""Paper townsfolk, soldiers and raiders, drawn as separate jointed pieces.

A figure stands on y=0, facing right. Joints are shared so any piece fits any body:
hip (0,-27), shoulders (0,-54), neck (0,-60).  Units are map pixels.
"""
import math
from paper import *
S = 2.4      # drawn larger than the map needs, because battles show figures close up
C = dict(red='#e2483d', blue='#3f7fd6', green='#4fae4d', yellow='#ffcc3e', orange='#f28a2e', purple='#8a55c4', brown='#9a623c', dbrown='#6b4230', cream='#fff1cf', white='#ffffff', grey='#9aa5b5', dgrey='#606b7e', teal='#2fa7a0',
         skin='#ffd2a6', skin2='#d99a6c', pink='#f58ba6', hair='#7a4a2e', dark='#443542', straw='#f2c95c', gold='#ffc83a', steel='#cfd8e4', lime='#9bd04b', navy='#2d4f8f', beige='#e8cf9e', foe='#b04a5f', night='#554a78')
K = dict(
 villager=dict(top='green', leg='brown', hat='tuft', hair='hair'), woman=dict(top='pink', leg='pink', skirt=1, hat='bun', hair='orange', apron='white', tool='basket'),
 farmer=dict(top='cream', leg='blue', hat='straw', skin='skin2', hair='dark', tool='scythe', strap='blue'), lumberjack=dict(top='red', leg='navy', hat='beanie', hatc='green', hair='orange', beard='orange', tool='axe', check=1, wide=1.12),
 miner=dict(top='yellow', leg='dgrey', hat='lamp', hatc='orange', hair='grey', beard='white', tool='pick'), smith=dict(top='beige', leg='dbrown', hat='band', hatc='red', skin='skin2', hair='dark', beard='dark', apron='brown', tool='hammer', wide=1.2),
 builder=dict(top='orange', leg='brown', hat='paperhat', hatc='cream', hair='hair', tool='hammer'), trader=dict(top='purple', leg='dark', hat='turban', hatc='teal', skin='skin2', hair='dark', beard='dark', cape='yellow', tool='satchel'),
 king=dict(top='red', leg='dbrown', hat='crown', hair='white', beard='white', cape='purple', trim=1, tool='scepter', wide=1.15),
 spear0=dict(top='brown', leg='beige', hat='pot', hatc='grey', hair='hair', tool='spear', shield='brown'), spear1=dict(top='blue', leg='dgrey', hat='kettle', hatc='steel', hair='hair', tool='spear', shield='blue', belt='gold'), spear2=dict(top='white', leg='steel', hat='great', hatc='gold', tool='spear', shield='red', belt='gold', cape='red'),
 archer=dict(top='green', leg='brown', hat='hood', hatc='green', hair='orange', tool='bow', quiver=1), knight=dict(top='steel', leg='steel', hat='great', hatc='red', tool='sword', shield='yellow', belt='red', mount='horse'),
 rowan=dict(top='steel', leg='steel', hat='great', hatc='gold', tool='sword', shield='blue', belt='gold', cape='blue', mount='steed'), iris=dict(top='teal', leg='teal', skirt=1, hat='tiara', hair='purple', cape='pink', trim=1, tool='brush'),
 brigand=dict(top='foe', leg='dark', hat='mask', hatc='dark', skin='skin2', hair='dark', tool='club', shield='dgrey', foe=1), slinger=dict(top='night', leg='dgrey', hat='hood', hatc='night', skin='lime', hair='dark', tool='bow', quiver=1, foe=1), rider=dict(top='dbrown', leg='dark', hat='horns', hatc='grey', skin='skin2', beard='orange', tool='axe', shield='foe', mount='boar', foe=1),
 pip=dict(top='teal', leg='brown', hat='cap', hatc='red', hair='orange', tool='book', scarf='yellow'), lark=dict(top='yellow', leg='yellow', skirt=1, hat='tails', hair='hair', scarf='red', patch='pink'), quill=dict(top='brown', leg='brown', skirt=1, hat='tonsure', hair='white', beard='white', tool='book', glasses=1, belt='cream', rope=1),
 wren=dict(top='teal', leg='dbrown', hat='plume', hatc='teal', skin='skin2', hair='dark', tool='bow', quiver=1, cape='green', scarf='orange'), vesper=dict(top='purple', leg='purple', skirt=1, hat='tiara', hair='hair', cape='blue', trim=1, tool='letter'),
 baker=dict(top='white', leg='blue', hat='chef', hair='hair', apron='cream', tool='peel', wide=1.2, scarf='red'), bard=dict(top='purple', leg='green', hat='plume', hatc='purple', hair='yellow', tool='lute', cape='orange', belt='gold'), fisher=dict(top='yellow', leg='navy', hat='oilskin', hatc='yellow', hair='grey', beard='white', tool='rod', wide=1.1),
 granny=dict(top='green', leg='green', skirt=1, hat='kerchief', hatc='pink', hair='white', apron='cream', tool='lantern', glasses=1, patch='yellow'),
 snip=dict(top='dgrey', leg='steel', hat='great', hatc='foe', tool='shears', shield='foe', belt='red', cape='foe', wide=1.2, foe=1), smudge=dict(top='navy', leg='brown', hat='tricorn', hatc='dark', skin='skin2', hair='orange', beard='orange', tool='sword', trim=1, scarf='red', wide=1.25, foe=1), moth=dict(top='beige', leg='beige', skirt=1, hat='moth', hatc='cream', skin='cream', hair='grey', tool='staff', wings='orange', foe=1),
 blot=dict(top='night', leg='dark', hat='blob', hatc='night', skin='night', hair='night', tool='club', foe=1),
 baron=dict(top='dark', leg='foe', hat='top', hatc='dark', skin='lime', hair='dark', beard='dark', cape='foe', tool='sword', trim=1, wide=1.25, foe=1), witch=dict(top='night', leg='night', skirt=1, hat='witch', hatc='purple', skin='lime', hair='white', cape='dark', tool='staff', foe=1),
)
# Bram on his way up: turnips, a borrowed sword, a real one, a coronet. The crown is the king above.
K['king'].update(hair='hair', beard='hair')
K.update(bram0=dict(top='beige', leg='brown', hat='straw', hair='hair', tool='fork', strap='brown', patch='red', belt='cream', rope=1), bram1=dict(top='blue', leg='brown', hat='band', hatc='red', hair='hair', tool='sword', shield='brown', scarf='red'),
 bram2=dict(top='steel', leg='steel', hat='tuft', hair='hair', tool='sword', shield='blue', belt='gold', cape='red', scarf='red'), bram3=dict(top='navy', leg='dbrown', hat='coronet', hair='hair', beard='hair', tool='sword', cape='purple', trim=1, wide=1.08),
 captain0=dict(top='dbrown', leg='dark', hat='horns', hatc='foe', skin='skin2', hair='dark', beard='dark', tool='axe', cape='red', belt='gold', wide=1.25, foe=1), captain1=dict(top='night', leg='dark', hat='hood', hatc='foe', skin='skin', hair='dark', tool='bow', quiver=1, cape='yellow', scarf='yellow', foe=1),
 captain2=dict(top='foe', leg='foe', skirt=1, hat='tricorn', hatc='foe', skin='skin2', hair='dark', tool='sword', cape='dark', belt='gold', trim=1, foe=1))
# the village: four cards for men and four for women, and the same people with white hair
for i, (m, f) in enumerate(((dict(top='green', leg='brown', hat='tuft', hair='hair', belt='gold'), dict(top='red', leg='red', skirt=1, hat='bun', hair='dark', apron='cream')), (dict(top='orange', leg='navy', hat='cap', hatc='brown', hair='dark', skin='skin2', scarf='green'), dict(top='blue', leg='blue', skirt=1, hat='tails', hair='orange', scarf='yellow')),
                            (dict(top='blue', leg='dgrey', hat='tuft', hair='orange', strap='brown'), dict(top='lime', leg='lime', skirt=1, hat='kerchief', hatc='orange', hair='hair', skin='skin2')), (dict(top='purple', leg='dbrown', hat='beanie', hatc='teal', hair='yellow', check=1), dict(top='pink', leg='pink', skirt=1, hat='tails', hair='dark', skin='skin2', patch='yellow')))):
    K[f'folkm{i}'] = m; K[f'folkf{i}'] = f; K[f'oldm{i}'] = dict(m, hair='white', beard='white', tool='stick'); K[f'oldf{i}'] = dict(f, hair='white', glasses=1, tool='stick')
# the great houses: a lord and a lady in each house's colour, and plain soldiers who fight under any banner
for i, (c, m, f) in enumerate((('h_tallow', dict(hat='tuft', hair='yellow', beard='yellow'), dict(hat='tiara', hair='yellow')), ('h_salt', dict(hat='plume', hatc='h_salt', hair='grey'), dict(hat='tails', hair='white')), ('h_brass', dict(hat='horns', hatc='h_brass', hair='dark', beard='dark', skin='skin2'), dict(hat='band', hatc='h_brass', hair='dark', skin='skin2')),
                               ('h_deep', dict(hat='tricorn', hatc='h_deep', hair='white', beard='white'), dict(hat='tiara', hair='dark')), ('h_bell', dict(hat='coronet', hair='orange'), dict(hat='bun', hair='orange')), ('h_ash', dict(hat='great', hatc='h_ash'), dict(hat='hood', hatc='h_ash', hair='grey', skin='skin2')))):
    K[f'lord{i}m'] = dict(m, top=c, leg='dark', cape='dark', trim=1, tool='sword', wide=1.12); K[f'lord{i}f'] = dict(f, top=c, leg=c, skirt=1, cape='dark', trim=1, tool='scepter')
K.update(liege=dict(top='cream', leg='dgrey', hat='kettle', hatc='grey', hair='hair', tool='spear', shield='grey', belt='gold'), liegebow=dict(top='cream', leg='dgrey', hat='hood', hatc='grey', hair='hair', tool='bow', quiver=1), liegehorse=dict(top='cream', leg='steel', hat='great', hatc='grey', tool='sword', shield='grey', mount='horse'))
C.update(h_tallow='#e0a030', h_salt='#3f8f8a', h_brass='#b5782a', h_deep='#34548f', h_bell='#8a4a9a', h_ash='#70798a')
C['yellow'] = '#ffcc3e'
def part(w, h, ox, oy, ink=2.0): return Cut(w, h, ox, oy, S, ink)
def col(d, k, f='skin'): return C[d.get(k, f)]

def leg(d):
    c = part(34, 40, 13, 7); c.round(-6, -5, 12, 26, 5).fill(col(d, 'leg')); c.blob([(-7, 18), (-7, 27), (13, 27), (13, 21), (5, 16)]).fill(C['dbrown'] if d['leg'] != 'dbrown' else C['dark']); return c
def body(d):
    w = d.get('wide', 1); c = part(76, 72, 38, 46); T = C[d['top']]      # origin at the hip
    if d.get('wings'):
        for f, y in ((1, -26), (.7, -4)): c.blob([(-6, y), (-30*f, y-16), (-38*f, y+2), (-24*f, y+16)], .7).fill(C[d['wings']]); c.oval(-25*f, y, 5*f).fill(C['cream'], crease=1); c.oval(-25*f, y, 2*f).flat(INK)
    if d.get('cape'): c.poly((-15*w, -30), (8, -32), (4, 10), (-27*w, 14), (-22*w, 4)).fill(C[d['cape']])
    if d.get('quiver'): c.c.save(); c.c.rotate(-.35); c.round(-19, -34, 10, 24, 3).fill(C['brown']); [c.bar(-17+4*i, -42, -17+4*i, -34, 1.5, C['cream']) for i in range(3)]; c.c.restore()
    if d.get('skirt'): c.blob([(-11*w, -32), (11*w, -32), (15*w, -10), (24*w, 18), (0, 21), (-24*w, 18), (-15*w, -10)], .35).fill(T)
    else: c.blob([(-11*w, -33), (11*w, -33), (16*w, -18), (15*w, 5), (0, 8), (-15*w, 5), (-16*w, -18)], .55).fill(T)
    if d.get('check'):
        for i in range(-2, 3): c.line(i*7, -30, i*7, 4, shade_hex(T, .74), 1.6)
        for y in (-24, -15, -6): c.line(-13*w, y, 13*w, y, shade_hex(T, .74), 1.6)
    if d.get('apron'): c.round(-8*w, -20, 20*w, 30 if d.get('skirt') else 24, 5).fill(C[d['apron']])
    if d.get('skirt'): c.c.set_dash([4, 4]); c.c.new_path(); c.c.move_to(-21*w, 13); c.c.curve_to(-8, 17, 8, 17, 21*w, 13); c.stroke(shade_hex(T, 1.35), 1.6); c.c.set_dash([])
    elif not d.get('check') and not d.get('trim'): c.line(0, -30, 0, -8, shade_hex(T, .78), 1.4); [c.oval(3.5, -25+7*i, 1.2).flat(shade_hex(T, .6)) for i in range(3)]; d.get('mount') or c.round(-12*w, -20, 8, 8, 1.5).stroke(shade_hex(T, .72), 1.4)
    if d.get('patch'): c.c.save(); c.c.translate(9, 4); c.c.rotate(.2); c.round(-5, -5, 10, 10, 1).fill(C[d['patch']], crease=1); c.c.restore()
    if d.get('rope'): c.bar(-14, -8, 14, -8, 2.6, C['cream']); c.bar(9, -8, 11, 7, 2.2, C['cream'])
    if d.get('strap'): c.bar(-7, -32, -6, 0, 3, C[d['strap']]); c.bar(8, -32, 9, 0, 3, C[d['strap']])
    if d.get('trim'): c.round(-3+4, -32, 7, 38, 2).fill(C['white']); [c.oval(4.5, -24+9*i, 1.5).flat(INK) for i in range(3)]
    if not d.get('skirt') and not d.get('trim'): c.round(-15*w, -6, 30*w, 6.5, 2).fill(C['dbrown']); c.round(3, -7.5, 9, 9, 2).fill(C[d.get('belt', 'gold')])
    if d.get('scarf'): c.blob([(-12, -35), (0, -38), (13, -35), (12, -27), (0, -25), (-12, -27)], .6).fill(C[d['scarf']]); c.poly((-9, -29), (-4, -28), (-7, -12), (-15, -14)).fill(C[d['scarf']])
    return c
def arm(d, near=True):
    c = part(30, 40, 14, 9); T = C[d['top']]; c.round(-5.5, -5, 11, 23, 5.5).fill(T if near else shade_hex(T, .85)); c.oval(0, 21, 5.6).fill(col(d, 'skin')); c.round(-6.2, 11, 12.4, 5, 2).fill(shade_hex(T, 1.28 if near else 1.05), crease=1); return c
def shade_hex(h, k): return '#%02x%02x%02x' % tuple(int(255*v) for v in shade(h, k))
def head(d, blink=False):
    c = part(100, 106, 46, 78); sk = col(d, 'skin'); hr = C[d.get('hair', 'hair')]; h, hc = d['hat'], C[d.get('hatc', 'gold')]; ox = 3
    if h == 'bun': c.oval(-21, -28, 9).fill(hr)
    if h in ('hood', 'witch'): c.blob([(-24, -20), (-20, -42), (2, -50), (22, -40), (24, -14), (12, 2), (-16, 3)]).fill(hc if h == 'hood' else hr)
    if h == 'great':
        c.blob([(-21, -20), (-18, -40), (2, -46), (21, -38), (23, -16), (20, 1), (-17, 2)], .7).fill(C['steel']); c.round(-3, -27, 27, 6.5, 2).fill(C['dark'], crease=1); c.bar(12, -44, 12, -1, 3.2, hc); c.bar(-18, -30, -4, -30, 3, hc); [c.oval(3+6*(i % 3), -14+6*(i//3), 1.5).flat(INK) for i in range(6)]
        c.blob([(2, -45), (-6, -60), (-26, -56), (-33, -36), (-22, -42), (-10, -44)]).fill(hc if hc != C['gold'] else C['red']); return c
    if h not in ('hood',): c.oval(-3, -21, 21, 20).fill(hr)
    if d.get('beard') and d['beard'] == 'white': c.blob([(-10, -10), (22, -12), (19, 6), (6, 15), (-7, 7)]).fill(C[d['beard']])
    c.oval(-15, -15, 5, 6).fill(sk); c.blob([(-14, -22), (-8, -36), (8, -38), (20, -28), (21, -13), (10, -1), (-8, -2)]).fill(sk)
    if d.get('beard') and d['beard'] != 'white': c.blob([(-13, -13), (-4, -9), (8, -11), (21, -14), (20, 0), (8, 9), (-6, 5)]).fill(C[d['beard']])
    # face, turned a little toward the viewer
    if h == 'mask': c.blob([(-14, -28), (4, -30), (22, -27), (22, -17), (4, -16), (-13, -18)], .6).fill(C['dark'])
    for x in (3, 15):
        if h == 'mask': c.oval(x, -22, 4, 4.4).flat('#ffffff')
        if blink: c.line(x-3, -21, x+3, -21, INK, 2.2)
        else: c.oval(x, -22, 2.5, 4.2).flat(INK); c.oval(x+.8, -24, .9, 1.2).flat('#ffffff')
        if d.get('foe'): c.line(x-4 if x < 9 else x+4, -31, x+3 if x < 9 else x-3, -28, INK, 2.6)
        elif h not in ('straw', 'lamp'): c.line(x-3, -30, x+3, -30.5, hr if hr != C['white'] else C['grey'], 2.2)
    c.oval(-4, -14, 3.4, 2.4).flat('#f2836b', .55); c.oval(20, -13, 2.4, 2.2).flat('#f2836b', .55)
    c.oval(13, -15.5, 5, 4).fill(shade_hex(sk, .97) if not d.get('foe') else sk, crease=.82)
    if d.get('beard'): c.blob([(0, -10), (9, -13), (20, -10), (15, -6), (9, -9), (4, -6)]).fill(C[d['beard']])
    else: c.c.new_path(); c.c.arc(9, -10, 5, .25, PI-.5); c.stroke(INK, 2)
    # hats
    if h == 'tuft': c.blob([(-20, -22), (-19, -42), (-4, -52), (2, -45), (12, -49), (21, -34), (12, -31), (4, -36), (-6, -30), (-13, -31)]).fill(hr)
    if h == 'bun': c.blob([(-19, -16), (-22, -36), (-4, -47), (16, -42), (20, -29), (6, -36), (-8, -32), (-12, -22)]).fill(hr); c.bar(-21, -36, -14, -40, 4, C['red'])
    if h == 'straw': c.oval(1, -34, 38, 9).fill(hc if d.get('hatc') else C['straw']); c.blob([(-16, -36), (-13, -52), (2, -57), (16, -52), (19, -36), (2, -32)], .6).fill(C['straw']); c.poly((-16.5, -42), (18.5, -42), (19, -36), (2, -33), (-16, -36)).fill(C['red'])
    if h == 'beanie': c.blob([(-21, -31), (-17, -49), (0, -56), (17, -49), (21, -31)], .7).fill(hc); c.round(-23, -37, 46, 9, 4).fill(shade_hex(hc, 1.35)); c.oval(0, -57, 6).fill(C['cream'])
    if h == 'lamp': c.blob([(-20, -32), (-17, -47), (0, -54), (17, -47), (20, -32)], .7).fill(hc); c.round(-24, -36, 50, 7, 3).fill(hc); c.oval(15, -43, 7.5).fill(C['grey']); c.oval(16, -43, 4.6).fill('#fff7b8', crease=1)
    if h == 'band': c.blob([(-18, -26), (-17, -41), (0, -47), (17, -40), (19, -33), (0, -37)], .6).fill(hr); c.poly((-19, -36), (20, -36), (20, -29), (-19, -30)).fill(hc); c.poly((-18, -35), (-31, -41), (-29, -31)).fill(hc)
    if h == 'paperhat': c.poly((-26, -32), (1, -62), (28, -32)).fill('#fdf6df'); c.poly((-28, -31), (30, -31), (24, -41), (-22, -41)).fill('#f3e3b4'); c.line(1, -60, 1, -42, '#c9b27c', 1.6)
    if h == 'turban': c.blob([(-24, -30), (-22, -46), (-4, -57), (17, -50), (23, -32), (0, -27)], .7).fill(hc); c.c.new_path(); c.c.move_to(-22, -34); c.c.curve_to(-6, -36, 8, -46, 12, -54); c.stroke(INK, 1.8); c.c.new_path(); c.c.move_to(-14, -29); c.c.curve_to(4, -31, 18, -38, 20, -46); c.stroke(INK, 1.8); c.oval(5, -38, 5).fill(C['red'])
    if h == 'crown': c.poly((-19, -31), (-23, -54), (-11, -44), (0, -60), (11, -44), (23, -54), (20, -31)).fill(C['gold']); [c.oval(x, y, 3).fill(q) for x, y, q in ((-23, -55, C['blue']), (0, -60, C['red']), (23, -55, C['blue']))]; c.oval(1, -38, 4).fill(C['red'])
    if h in ('pot', 'kettle'): c.blob([(-20, -32), (-17, -48), (0, -55), (17, -48), (20, -32)], .7).fill(hc); c.round(-26, -36, 53, 7, 3.5).fill(hc); h == 'pot' and c.bar(-24, -34, -38, -40, 3, C['dgrey'])
    if h == 'hood': c.blob([(-25, -14), (-23, -40), (0, -57), (21, -42), (22, -31), (8, -38), (-8, -35), (-14, -22), (-13, -6)], .6).fill(hc); c.blob([(-6, -52), (-30, -54), (-22, -40)], .5).fill(hc) if not d.get('foe') else None
    if not d.get('foe') and h == 'hood': c.blob([(-10, -46), (-28, -66), (-30, -50), (-20, -42)], .6).fill(C['red'])
    if h == 'mask': c.blob([(-20, -28), (-17, -46), (0, -52), (17, -45), (21, -31), (0, -35)], .6).fill(C['foe']); c.poly((-18, -34), (-34, -40), (-31, -27)).fill(C['foe'])
    if h == 'horns': c.blob([(-20, -31), (-17, -47), (0, -53), (17, -47), (20, -31)], .7).fill(hc); c.round(-22, -36, 45, 7, 3).fill(C['brown']); c.blob([(-18, -40), (-34, -45), (-34, -62), (-26, -52), (-14, -50)]).fill(C['cream']); c.blob([(17, -40), (33, -45), (33, -62), (26, -52), (13, -50)]).fill(C['cream'])
    if h == 'cap': c.blob([(-21, -30), (-19, -46), (-2, -54), (17, -46), (20, -31)], .7).fill(hc); c.blob([(4, -35), (22, -36), (33, -30), (20, -28), (4, -29)], .5).fill(shade_hex(hc, .85)); c.oval(-1, -54, 3.4).fill(C['yellow'])
    if h == 'tails': [c.blob([(x, -26), (x+q*16, -30), (x+q*22, -14), (x+q*10, -10)], .7).fill(hr) for x, q in ((-16, -1),)]; c.blob([(-20, -18), (-22, -38), (-4, -49), (16, -43), (21, -29), (8, -35), (-8, -33), (-13, -22)]).fill(hr); c.poly((-20, -30), (-28, -38), (-28, -24)).fill(C['red']); c.oval(4, -46, 4).fill(C['pink'])
    if h == 'tonsure': c.blob([(-21, -18), (-23, -34), (-14, -40), (-10, -32), (-13, -20)], .6).fill(hr); c.blob([(12, -36), (20, -38), (23, -28), (19, -26)], .6).fill(hr); c.oval(-2, -43, 5, 2).flat('#ffffff', .5)
    if h == 'plume': c.blob([(-22, -31), (-17, -46), (6, -55), (19, -44), (30, -33), (4, -31)], .5).fill(hc); c.round(-23, -36, 48, 6, 3).fill(shade_hex(hc, .8)); c.blob([(-8, -44), (-24, -66), (-38, -64), (-28, -52), (-14, -40)], .6).fill(C['red'] if hc != C['purple'] else C['yellow']); c.line(-10, -44, -30, -62, '#ffffff', 1.4)
    if h == 'tiara': c.blob([(-19, 2), (-27, -20), (-20, -42), (0, -50), (18, -42), (21, -28), (6, -37), (-10, -32), (-13, -10)], .7).fill(hr); c.poly((-14, -40), (-12, -52), (-5, -45), (2, -58), (9, -46), (16, -52), (17, -39), (2, -42)).fill(C['gold']); c.oval(2, -48, 2.8).fill(C['pink'])
    if h == 'coronet': c.blob([(-20, -18), (-21, -36), (-4, -48), (16, -43), (21, -30), (6, -37), (-10, -33), (-14, -22)], .7).fill(hr); c.poly((-19, -34), (-18, -45), (-9, -40), (1, -50), (11, -41), (20, -46), (21, -35)).fill(C['gold']); c.oval(1, -43, 3).fill(C['blue'])
    if h == 'chef': c.blob([(-19, -36), (-27, -50), (-14, -62), (2, -66), (18, -61), (27, -49), (19, -36)], .8).fill('#ffffff'); c.round(-19, -39, 39, 9, 3).fill('#ffffff'); [c.line(x, -56, x*.8, -42, '#d9dce6', 2) for x in (-10, 1, 12)]
    if h == 'oilskin': c.blob([(-19, -32), (-15, -48), (0, -54), (15, -48), (19, -33)], .7).fill(hc); c.blob([(-38, -20), (-18, -38), (18, -38), (30, -30), (14, -31), (-18, -29)], .5).fill(hc)
    if h == 'kerchief': c.blob([(-23, -8), (-23, -38), (0, -54), (20, -42), (22, -30), (6, -38), (-10, -33), (-14, -14)], .6).fill(hc); [c.oval(x, y, 2.4).flat('#ffffff', .9) for x, y in ((-17, -30), (-8, -43), (6, -46), (-18, -18))]; c.poly((-20, -8), (-32, 2), (-20, 6)).fill(hc)
    if h == 'tricorn': c.blob([(-34, -40), (-14, -58), (6, -60), (24, -52), (34, -38), (16, -32), (-16, -32)], .5).fill(hc); c.c.new_path(); c.c.move_to(-33, -39); c.c.curve_to(-14, -44, 14, -44, 33, -37); c.stroke(C['gold'], 3); c.oval(2, -49, 5).fill('#ffffff'); c.oval(0, -49, 1.2).flat(INK); c.oval(4, -49, 1.2).flat(INK)
    if h == 'moth': c.blob([(-21, -14), (-22, -38), (-2, -50), (18, -42), (21, -29), (4, -36), (-12, -30)], .7).fill(hc); [(c.c.new_path(), c.c.move_to(x, -46), c.c.curve_to(x+q*2, -62, x+q*12, -68, x+q*22, -66), c.stroke(INK, 3.4), c.oval(x+q*22, -66, 4.6).fill(C['orange'])) for x, q in ((-6, -1), (8, 1))]
    if h == 'blob': c.blob([(-23, -8), (-24, -34), (-12, -46), (-6, -60), (4, -47), (18, -52), (23, -30), (22, -6), (10, 4), (4, -2), (-6, 6), (-14, -2)], .7).fill(hc); [c.oval(x, -21, 5, 6.5).flat('#f4efff') or c.oval(x+1, -20, 2, 3).flat(INK) for x in (2, 15)]; c.poly((-2, -8), (4, -12), (8, -8), (12, -12), (19, -8), (12, -3), (4, -3)).flat('#f4efff'); c.oval(-13, -36, 4, 6, .5).flat('#8d80b8')
    if d.get('glasses'): [c.oval(x, -21.5, 6).stroke('#8a5a2c', 2.2) for x in (2, 16)]; c.line(8, -22, 10, -22, '#8a5a2c', 2)
    if h == 'top': c.round(-15, -61, 31, 30, 3).fill(C['dark']); c.poly((-15, -42), (16, -42), (16, -35), (-15, -35)).fill(C['foe']); c.oval(1, -33, 28, 5).fill(C['dark'])
    if h == 'witch': c.blob([(-17, -34), (-12, -50), (-25, -61), (2, -58), (19, -34)], .5).fill(hc); c.oval(1, -33, 31, 6.5).fill(hc); c.star(2, -43, 6).fill(C['yellow'])
    return c
def tool(d):
    t = d.get('tool')
    if not t: return None
    c = part(100, 110, 40, 80); W, G = C['brown'], C['steel']      # held at the origin, pointing up
    if t == 'axe': c.bar(0, 12, 0, -34, 4, W); c.blob([(-2, -36), (16, -42), (21, -28), (16, -16), (-2, -22)], .6).fill(G)
    if t == 'pick': c.bar(0, 12, 0, -34, 4, W); c.blob([(-24, -24), (-10, -37), (10, -37), (24, -24), (8, -30), (-8, -30)], .5).fill(G)
    if t == 'fork': c.bar(0, 32, 0, -34, 4, W); c.c.new_path(); c.c.move_to(-9, -56); c.c.line_to(-9, -40); c.c.line_to(9, -40); c.c.line_to(9, -56); c.c.move_to(0, -34); c.c.line_to(0, -58); c.stroke(INK, 7); c.c.new_path(); c.c.move_to(-9, -56); c.c.line_to(-9, -40); c.c.line_to(9, -40); c.c.line_to(9, -56); c.c.move_to(0, -34); c.c.line_to(0, -58); c.stroke(G, 3.4)
    if t == 'stick': c.bar(0, 26, 0, -10, 4, W); c.c.new_path(); c.c.arc(-5, -10, 5, PI, 0); c.stroke(INK, 7); c.c.new_path(); c.c.arc(-5, -10, 5, PI, 0); c.stroke(W, 3.6)
    if t == 'hammer': c.bar(0, 10, 0, -26, 4, W); c.round(-13, -38, 27, 15, 3).fill(C['dgrey'])
    if t == 'scythe': c.bar(0, 24, 0, -44, 4, W); c.blob([(-2, -46), (24, -44), (36, -26), (20, -35), (-2, -38)], .6).fill(G)
    if t == 'basket': c.c.new_path(); c.c.arc(0, 8, 11, PI, 0); c.stroke(INK, 5); c.c.new_path(); c.c.arc(0, 8, 11, PI, 0); c.stroke(W, 2.5); [c.oval(x, 7, 6).fill(q) for x, q in ((-7, C['red']), (1, C['orange']), (8, C['red']))]; c.poly((-15, 8), (16, 8), (12, 24), (-11, 24)).fill('#c98a4f')
    if t == 'satchel': c.round(-11, 6, 24, 20, 4).fill(C['brown']); c.poly((-11, 7), (13, 7), (1, 18)).fill('#c98a4f'); c.oval(1, 17, 2.6).fill(C['gold'])
    if t == 'scepter': c.bar(0, 18, 0, -26, 4, C['gold']); c.oval(0, -31, 7.5).fill(C['red'])
    if t == 'spear': c.bar(0, 34, 0, -46, 4, W); c.poly((-6, -46), (0, -64), (6, -46)).fill(G)
    if t == 'sword': c.poly((-4.5, -6), (-4.5, -46), (0, -56), (4.5, -46), (4.5, -6)).fill(G); c.line(0, -10, 0, -44, '#a9b4c4', 1.5); c.round(-11, -9, 22, 6, 3).fill(C['gold']); c.bar(0, -3, 0, 8, 4, W); c.oval(0, 11, 3.6).fill(C['gold'])
    if t == 'club': c.blob([(-3, 12), (-8, -30), (0, -40), (9, -30), (3, 12)], .6).fill(W); [c.poly((x, y), (x+(8 if x > 0 else -8), y-3), (x, y-7)).fill(G) for x, y in ((6, -20), (-6, -26), (7, -30))]
    if t == 'bow': c.line(-6, -34, -6, 34, '#fff7e0', 1.8); c.c.new_path(); c.c.move_to(-6, -36); c.c.curve_to(22, -24, 22, 24, -6, 36); c.stroke(INK, 7.5); c.c.new_path(); c.c.move_to(-6, -36); c.c.curve_to(22, -24, 22, 24, -6, 36); c.stroke(W, 4)
    if t == 'book': c.c.save(); c.c.rotate(.15); c.poly((-14, 2), (13, 2), (13, 22), (-14, 22)).fill(C['blue']); c.poly((-11, 4), (12, 4), (12, 19), (-11, 19)).fill('#fff8e4', crease=1); c.line(0, 4, 0, 20, INK, 1.6); [c.line(x, y, x+7, y, '#b3a78f', 1.4) for x in (-9, 3) for y in (8, 12, 16)]; c.c.restore()
    if t == 'letter': c.c.save(); c.c.rotate(-.12); c.poly((-13, 4), (13, 4), (13, 22), (-13, 22)).fill('#fff8e4'); c.poly((-13, 4), (13, 4), (0, 14)).fill('#f3e3b4', crease=1); c.oval(0, 14, 3.6).fill(C['red']); c.c.restore()
    if t == 'peel': c.bar(0, 26, 0, -30, 4, W); c.blob([(-11, -30), (-12, -50), (0, -58), (12, -50), (11, -30)], .5).fill('#e0ad69'); c.oval(0, -44, 9, 6).fill('#e9a24a')
    if t == 'lute': c.c.save(); c.c.rotate(.9); c.bar(0, 2, 0, -40, 5, W); c.blob([(-13, 14), (-8, -2), (8, -2), (13, 14), (0, 27)], .7).fill('#e0953f'); c.oval(0, 11, 4.4).flat(INK); [c.line(x, 20, x*.5, -38, '#fff1cf', .9) for x in (-2, 0, 2)]; c.poly((-5, -38), (5, -38), (7, -48), (-7, -48)).fill(C['dbrown']); c.c.restore()
    if t == 'rod': c.c.new_path(); c.c.move_to(-4, 20); c.c.curve_to(2, -20, 14, -52, 36, -70); c.stroke(INK, 6); c.c.new_path(); c.c.move_to(-4, 20); c.c.curve_to(2, -20, 14, -52, 36, -70); c.stroke(W, 2.8); c.line(36, -70, 38, -28, '#ffffff', 1.4); c.oval(38, -26, 4).fill(C['red'])
    if t == 'lantern': c.c.new_path(); c.c.arc(0, 4, 5, PI, 0); c.stroke(INK, 2.4); c.round(-9, 6, 18, 20, 3).fill('#ffe58a', crease=1); c.poly((-11, 7), (0, 1), (11, 7)).fill(C['dgrey']); c.round(-10, 24, 20, 4, 1.5).fill(C['dgrey']); c.line(0, 7, 0, 24, INK, 1.6)
    if t == 'shears': [(c.c.save(), c.c.rotate(q*.24), c.poly((-3.5, -4), (-5, -54), (0, -66), (5, -52), (3.5, -4)).fill(G), c.oval(q*5, 8, 8).stroke(INK, 7), c.oval(q*5, 8, 8).stroke(C['red'], 3.4), c.c.restore()) for q in (-1, 1)]; c.oval(0, -6, 3).fill(C['gold'])
    if t == 'brush': c.bar(0, 30, 0, -30, 4, C['dbrown']); c.round(-5, -38, 10, 10, 2).fill(C['gold']); c.blob([(-6, -38), (-8, -50), (0, -64), (8, -50), (6, -38)], .6).fill(C['purple']); c.oval(1, -48, 2, 5).flat('#ffffff', .6)
    if t == 'staff': c.bar(0, 34, 0, -34, 4, C['dbrown']); c.blob([(-10, -36), (0, -52), (10, -36), (0, -27)], .8).fill('#7be0c8')
    return c
def shield(d):
    if not d.get('shield'): return None
    c = part(48, 52, 24, 24); q = C[d['shield']]; c.blob([(-16, -18), (0, -21), (16, -18), (15, 4), (0, 21), (-15, 4)], .5).fill(q); c.poly((-2.6, -19), (2.6, -19), (2.6, 17), (-2.6, 17)).fill('#ffffff', line=False, crease=1); c.poly((-15, -5), (15, -5), (15, 0), (-15, 0)).fill('#ffffff', line=False, crease=1); c.oval(0, -2.5, 5).fill(C['gold']); return c
def mount(kind):
    """Body and one leg; origin is the saddle."""
    b = part(150, 110, 68, 62)
    if kind in ('horse', 'steed'):
        Q, mane, cloth = ('#b9794a', C['dbrown'], C['red']) if kind == 'horse' else ('#f6f1ea', '#ffc83a', C['blue']); b.blob([(-44, -6), (-62, 4), (-66, 30), (-54, 22), (-46, 10)]).fill(mane); b.blob([(-46, -8), (-20, -10), (14, -8), (38, -34), (48, -50), (54, -58), (58, -46), (76, -32), (77, -21), (62, -20), (50, -14), (44, 10), (30, 26), (-10, 28), (-40, 24), (-52, 8)], .55).fill(Q)
        b.blob([(20, -14), (30, -36), (44, -56), (50, -50), (42, -32), (32, -8)], .5).fill(mane); b.oval(59, -38, 2.4, 3.4).flat(INK); b.oval(71, -26, 1.6).flat(INK); b.poly((-24, -12), (16, -12), (20, 14), (-28, 14)).fill(cloth); b.poly((-28, 8), (20, 8), (20, 14), (-28, 14)).fill(C['gold'])
    else:
        Q = '#7d5a68'; b.blob([(-46, -6), (-24, -16), (18, -18), (44, -14), (66, 0), (72, 14), (56, 24), (30, 28), (-20, 28), (-46, 20)], .6).fill(Q); b.poly((-30, -14), (-20, -26), (-12, -15), (-2, -28), (6, -16), (16, -28), (22, -16)).fill(C['dark']); b.poly((38, -14), (36, -30), (52, -14)).fill(Q); b.oval(50, -1, 2.6, 3.4).flat(INK); b.line(44, -9, 55, -5, INK, 2.6); b.oval(69, 8, 6.5, 8).fill('#c98d99'); b.oval(70, 6, 1.4).flat(INK); b.blob([(56, 18), (66, 6), (64, 22)], .5).fill(C['cream']); b.poly((-24, -14), (10, -16), (12, 8), (-24, 8)).fill(C['foe'])
    l = part(36, 54, 16, 8); l.round(-7, -5, 14, 36, 6).fill(shade_hex(Q, .93)); l.round(-8, 26, 17, 11, 4).fill(C['dark']); return dict(mbody=b, mleg=l)
def beast(k):
    """Farmyard and forest animals: a body standing on y=0 and one leg that is used for all of them."""
    b = part(110, 96, 50, 78); L = dict(h=16, w=5, col='dark')
    if k == 'sheep':
        b.blob([(-26, -18), (-31, -30), (-23, -41), (-11, -45), (2, -46), (14, -43), (22, -33), (19, -20), (8, -14), (-10, -13)], .95).fill('#fffaf0'); [b.c.new_path() or b.c.arc(x, y, 5, .3, PI) or b.stroke('#d8d3cc', 1.8) for x, y in ((-18, -32), (-6, -36), (6, -32), (-12, -23), (2, -23))]; b.blob([(17, -42), (28, -44), (36, -34), (33, -24), (22, -25)], .7).fill(C['dark']); b.poly((18, -40), (8, -38), (16, -33)).fill(C['dark']); b.oval(27, -36, 3).flat('#ffffff'); b.oval(28, -36, 1.4).flat(INK); b.oval(20, -45, 7, 5).fill('#fffaf0')
    if k == 'cow':
        L = dict(h=20, w=6, col='cream'); b.blob([(-34, -20), (-36, -44), (-20, -49), (18, -48), (26, -40), (24, -18), (-10, -15)], .5).fill('#fffaf0'); b.blob([(-30, -40), (-16, -48), (-8, -38), (-16, -28), (-28, -28)], .8).fill('#8a5a44', False); b.blob([(6, -46), (18, -46), (16, -34), (6, -36)], .8).fill('#8a5a44', False); b.blob([(-34, -20), (-36, -44), (-20, -49), (18, -48), (26, -40), (24, -18), (-10, -15)], .5).stroke(); b.blob([(18, -56), (36, -58), (46, -40), (38, -30), (22, -34)], .6).fill('#8a5a44'); b.oval(41, -36, 8, 6.5).fill('#ffb9b0'); b.oval(42, -37, 1.3).flat(INK); b.oval(31, -47, 2.2, 3).flat(INK); b.poly((18, -56), (8, -56), (16, -49)).fill('#8a5a44'); b.blob([(22, -57), (20, -68), (28, -58)], .4).fill(C['cream']); b.blob([(-36, -42), (-44, -26), (-41, -18), (-38, -28)], .5).fill(C['dbrown']); b.oval(26, -26, 4).fill(C['gold'])
    if k == 'pig':
        L = dict(h=11, w=5.5, col='pink'); b.blob([(-26, -12), (-28, -30), (-12, -37), (12, -36), (22, -26), (20, -10), (-6, -7)], .7).fill('#ff9fb4'); b.blob([(12, -34), (28, -34), (34, -22), (26, -12), (12, -14)], .7).fill('#ff9fb4'); b.oval(34, -21, 5, 6).fill('#ff7d98'); b.oval(35, -22, 1.2).flat(INK); b.oval(24, -26, 1.8, 2.6).flat(INK); b.poly((12, -34), (18, -43), (22, -33)).fill('#ff7d98'); b.c.new_path(); b.c.arc(-30, -27, 4, 0, 4.6); b.stroke(INK, 2.4)
    if k in ('hen', 'duck'):
        L = dict(h=9, w=2.2, col='orange'); q = '#fffaf0' if k == 'duck' else '#d9783c'; b.blob([(-16, -14), (-26, -27), (-12, -24), (2, -26), (8, -38), (17, -40), (20, -30), (14, -14), (0, -7)], .7).fill(q); b.blob([(-10, -18), (4, -22), (6, -14), (-4, -11)], .7).fill(shade_hex(q, .88)); b.oval(14, -34, 1.6, 2.2).flat(INK); (b.poly((19, -36), (28, -32), (19, -30)) if k == 'hen' else b.round(18, -35, 12, 5, 2.4)).fill(C['orange']); k == 'hen' and b.blob([(8, -39), (9, -47), (13, -43), (17, -47), (18, -39)], .6).fill(C['red']); k == 'hen' and b.oval(20, -27, 2.4, 3.6).fill(C['red'], crease=1)
    if k == 'dog':
        L = dict(h=13, w=4.5, col='brown'); q = '#d99a56'; b.blob([(-22, -16), (-24, -28), (-6, -32), (12, -30), (16, -18), (6, -12), (-10, -12)], .6).fill(q); b.blob([(-21, -26), (-32, -40), (-27, -43), (-17, -31)], .6).fill(q); b.blob([(6, -44), (18, -48), (26, -40), (36, -36), (34, -28), (20, -26), (8, -30)], .6).fill(q); b.oval(36, -35, 3).flat(INK); b.oval(23, -39, 1.8, 2.6).flat(INK); b.blob([(6, -46), (0, -34), (6, -28), (12, -38)], .6).fill(C['dbrown']); b.bar(8, -28, 19, -25, 3, C['red']); b.oval(14, -22, 2.6).fill(C['gold'])
    if k == 'cat':
        L = dict(h=11, w=3.6, col='grey'); q = '#9d97a8'; b.blob([(-17, -13), (-18, -23), (-4, -26), (12, -32), (17, -22), (12, -13), (4, -10), (-8, -10)], .6).fill(q); b.blob([(-17, -20), (-27, -34), (-24, -46), (-20, -44), (-21, -34), (-12, -24)], .6).fill(q); [b.line(x, -25, x+1, -19, C['dgrey'], 2) for x in (-9, -3, 3)]; b.poly((8, -34), (8, -46), (15, -40), (21, -40), (28, -46), (28, -32), (18, -24)).fill(q); b.oval(16, -34, 1.6, 2.6).flat('#2c6b3f'); b.oval(24, -34, 1.6, 2.6).flat('#2c6b3f'); b.poly((19, -30), (22, -30), (20.5, -28)).flat('#f58ba6')
    if k == 'deer':
        L = dict(h=26, w=4.2, col='brown'); q = '#c98a52'; b.blob([(-24, -26), (-26, -42), (-8, -46), (12, -46), (18, -34), (12, -24), (-10, -22)], .6).fill(q); [b.oval(x, y, 2).flat('#fff1cf') for x, y in ((-16, -38), (-8, -41), (-12, -32), (-2, -36))]; b.blob([(6, -42), (14, -62), (24, -62), (22, -36)], .5).fill(q); b.blob([(12, -68), (24, -72), (38, -62), (34, -56), (18, -56)], .6).fill(q); b.oval(37, -61, 2.4).flat(INK); b.oval(25, -65, 1.7, 2.6).flat(INK); b.poly((13, -67), (3, -72), (12, -61)).fill(q); [b.bar(x, -70, x-3, -76-5, 1.8, C['cream']) for x in (15, 22)]; b.oval(-26, -40, 4).fill(C['cream'])
    if k in ('wolf', 'boarling'):
        if k == 'wolf':
            L = dict(h=17, w=5, col='dgrey'); q = '#7c8496'; b.blob([(-26, -22), (-42, -20), (-50, -30), (-40, -34), (-26, -36)], .6).fill(q); b.blob([(-28, -20), (-28, -38), (-8, -42), (14, -44), (22, -32), (14, -18), (-10, -16)], .6).fill(q); b.poly((10, -48), (12, -63), (20, -54), (27, -54), (33, -62), (35, -46), (50, -38), (48, -31), (32, -30), (14, -34)).fill(q); b.poly((36, -31), (40, -25), (43, -31)).fill('#ffffff', crease=1); b.oval(50, -38, 3).flat(INK); b.oval(30, -45, 2, 2.6).flat('#ffe14a'); b.line(25, -51, 33, -48, INK, 2.4)
        else:
            L = dict(h=12, w=5.5, col='dbrown'); q = '#7d5a48'; b.blob([(-30, -14), (-32, -32), (-12, -42), (10, -40), (28, -30), (40, -20), (34, -10), (14, -10), (-10, -8)], .6).fill(q); b.poly((-22, -38), (-16, -48), (-10, -41), (-4, -50), (2, -42), (8, -48), (12, -39)).fill('#4a342c'); b.poly((14, -38), (16, -49), (24, -36)).fill(q); b.oval(39, -18, 5, 6).fill('#c98d99'); b.poly((30, -13), (35, -23), (37, -12)).fill('#fffaf0', crease=1); b.oval(24, -28, 1.9, 2.6).flat(INK)
    if k == 'pheasant':
        L = dict(h=9, w=2.2, col='orange'); b.poly((-12, -20), (-52, -34), (-48, -26), (-14, -12)).fill('#c98a42'); [b.line(x, y, x+3, y+6, '#7a4a2e', 2) for x, y in ((-24, -23), (-33, -26), (-42, -29))]; b.blob([(-16, -14), (-16, -26), (0, -28), (8, -34), (16, -22), (10, -10), (-4, -8)], .7).fill('#b5582c'); b.blob([(6, -30), (8, -44), (18, -48), (24, -40), (18, -28)], .7).fill('#2f8f63'); b.oval(18, -41, 4.4, 3.4).fill('#e2483d', crease=1); b.oval(18.6, -42, 1.4, 1.8).flat(INK); b.poly((23, -43), (32, -39), (23, -37)).fill(C['yellow']); b.c.new_path(); b.c.arc(12, -30, 7, .1, 2.2); b.stroke('#ffffff', 3)
    if k == 'fox':
        L = dict(h=12, w=3.8, col='dark'); q = '#ee7a32'; b.blob([(-18, -14), (-34, -18), (-46, -34), (-40, -44), (-30, -36), (-20, -27)], .7).fill(q); b.blob([(-46, -34), (-40, -44), (-34, -38), (-38, -30)], .7).fill('#fffaf0', crease=1); b.blob([(-20, -14), (-20, -26), (-4, -29), (10, -30), (15, -20), (8, -11), (-8, -11)], .6).fill(q); b.poly((4, -36), (6, -51), (15, -42), (21, -42), (28, -51), (29, -34), (42, -27), (24, -20), (8, -24)).fill(q); b.blob([(14, -27), (26, -31), (41, -27), (26, -20), (14, -21)], .5).fill('#fffaf0', crease=1); b.oval(41, -27, 2.6).flat(INK); [b.oval(x, -34, 1.7, 2.6).flat(INK) for x in (15, 25)]
    if k == 'rabbit':
        L = dict(h=8, w=4, col='white'); q = '#f3ece2'; b.oval(-20, -17, 6).fill('#ffffff'); b.blob([(-18, -8), (-20, -22), (-6, -28), (8, -24), (12, -12), (6, -6), (-8, -6)], .8).fill(q); [b.blob([(x, -38), (x-5, -58), (x+1, -66), (x+6, -56), (x+7, -38)], .8).fill(q) and b.oval(x+1.5, -52, 2, 8).flat('#ffb3c4') for x in (7, 16)]; b.blob([(4, -26), (6, -40), (18, -43), (28, -34), (26, -23), (12, -20)], .85).fill(q); b.oval(28, -31, 2).flat('#f58ba6'); b.oval(20, -34, 1.8, 2.8).flat(INK); b.oval(17, -27, 3, 2).flat('#f2836b', .5)
    if k == 'hedgehog':
        L = dict(h=6, w=3.2, col='beige'); q = '#8a6248'; b.poly((-24, -8), (-30, -16), (-24, -18), (-29, -27), (-21, -27), (-22, -37), (-13, -33), (-10, -43), (-3, -36), (4, -43), (7, -34), (16, -35), (15, -25), (20, -18), (14, -8)).fill(q); [b.line(x, y, x-4, y-6, '#5f4030', 2) for x, y in ((-14, -14), (-6, -20), (2, -14), (-12, -25), (4, -27), (-4, -30))]; b.blob([(10, -26), (22, -24), (35, -13), (24, -6), (8, -6), (6, -16)], .7).fill('#f3dcb8'); b.oval(35, -13, 3).flat(INK); b.oval(20, -18, 1.8, 2.6).flat(INK); b.oval(12, -26, 4).fill('#f3dcb8')
    if k == 'owl':
        L = dict(h=6, w=3, col='orange'); q = '#a9764e'; b.blob([(-16, -8), (-19, -28), (-14, -46), (0, -50), (14, -46), (19, -28), (16, -8), (0, -3)], .75).fill(q); b.poly((-15, -43), (-18, -56), (-6, -48)).fill(q); b.poly((15, -43), (18, -56), (6, -48)).fill(q); b.blob([(-10, -8), (-11, -24), (0, -28), (11, -24), (10, -8), (0, -5)], .8).fill('#f0d9b0', crease=1); [b.line(x, y, x+2.5, y+3, '#a9764e', 2) for x, y in ((-6, -20), (0, -20), (5, -20), (-3, -13), (3, -13))]; [b.oval(x, -37, 8).fill('#fffaf0', crease=1) and b.oval(x+.6, -37, 3.6).flat(INK) and b.oval(x+1.8, -38.5, 1.2).flat('#ffffff') for x in (-7, 8)]; b.poly((-2, -33), (4, -33), (1, -27)).fill(C['orange']); b.blob([(-18, -28), (-24, -14), (-15, -10), (-12, -24)], .7).fill(shade_hex(q, .85)); b.blob([(18, -28), (24, -14), (15, -10), (12, -24)], .7).fill(shade_hex(q, .85))
    l = part(24, 44, 12, 5); q = C[L['col']] if k != 'dog' else '#d99a56'; q = '#7c8496' if k == 'wolf' else '#7d5a48' if k == 'boarling' else '#f3ece2' if k == 'rabbit' else '#9d97a8' if k == 'cat' else '#ff9fb4' if k == 'pig' else '#c98a52' if k == 'deer' else q; l.round(-L['w']/1, -3, 2*L['w'], L['h']+4, L['w']*.8).fill(q)
    if k in ('hen', 'duck', 'pheasant'): l.poly((-2, L['h']-1), (8, L['h']+1), (-3, L['h']+1)).fill(C['orange'])
    elif k in ('cow', 'deer', 'pig', 'boarling'): l.round(-L['w'], L['h']-4, 2*L['w'], 5, 1.5).fill(C['dark'], crease=1)
    return dict(mbody=b, mleg=l), L['h']
def wear():
    """What a rival's last defeat left on their head; same origin as the head piece."""
    o = {}
    def n(k): o['w_'+k] = part(100, 106, 46, 78); return o['w_'+k]
    c = n('bandage'); c.poly((-21, -36), (21, -46), (23, -38), (-20, -27)).fill('#fffaf0'); c.poly((-20, -30), (-32, -36), (-30, -24)).fill('#fffaf0'); c.oval(9, -42, 3.4).flat('#e2483d', .8)
    c = n('arrow'); c.bar(-34, -52, 30, -46, 3.4, C['brown']); c.poly((28, -52), (42, -45), (28, -40)).fill(C['steel']); c.poly((-34, -58), (-44, -61), (-38, -52), (-44, -45), (-33, -47)).fill(C['red'])
    c = n('soot'); [c.blob([(x-8, y), (x-3, y-7), (x+6, y-5), (x+8, y+3), (x, y+7)], .8).flat('#2b1c28', .72) for x, y in ((-8, -14), (15, -8), (4, -38), (-15, -30))]; [c.blob([(x, -50), (x-6, -58), (x+1, -64), (x-3, -73), (x+7, -66), (x+3, -58), (x+6, -50)], .7).fill('#b8b4c0') for x in (-10, 8)]
    c = n('icicle'); c.blob([(-25, -38), (-14, -54), (4, -60), (22, -50), (28, -37), (0, -33)], .7).fill('#dff6ff'); [c.poly((x-4, -37), (x+4, -37), (x, -37+h)).fill('#9be4f5') for x, h in ((-19, 17), (-8, 10), (12, 11), (23, 19))]
    c = n('plaster'); [c.c.save() or c.c.translate(x, y) or c.c.rotate(r) or c.round(-10, -4, 20, 8, 4).fill('#f3c9a0') and c.round(-3.5, -4, 7, 8, 1).fill('#fffaf0', crease=1) and c.c.restore() for x, y, r in ((-6, -38, .5), (14, -7, -.4))]; c.poly((22, -40), (32, -50), (27, -36), (36, -40), (28, -30)).fill('#fffaf0')
    c = n('stars'); [c.star(x, y, 8).fill(C['yellow']) for x, y in ((-27, -52), (0, -68), (28, -54))]
    return o
BEASTS = ('sheep', 'cow', 'pig', 'hen', 'duck', 'dog', 'cat', 'deer', 'fox', 'rabbit', 'hedgehog', 'owl', 'wolf', 'boarling', 'pheasant')
def pieces(k):
    d = K[k]; o = dict(leg=leg(d), body=body(d), arm=arm(d), arm2=arm(d, False), head=head(d), blink=head(d, True), tool=tool(d), shield=shield(d)); return {a: b for a, b in o.items() if b is not None}
def pose(k, swing=.5, a1=.6, a2=-.4, tilt=0, facing=1):
    """Assemble one still, for the preview sheet."""
    d = K[k]; Wd, Hd = 260, 260; P = pieces(k); L = []; m = d.get('mount'); by = -34 if m else 0
    if m: M = mount(m); L += [('mleg', M['mleg'], -28, -34, swing), ('mleg', M['mleg'], 24, -34, -swing), ('mbody', M['mbody'], 0, -52, 0), ('mleg', M['mleg'], -38, -34, -swing), ('mleg', M['mleg'], 32, -34, swing)]
    L += [('arm2', P['arm2'], 9, -52+by, a2)]+([('shield', P['shield'], 14, -36+by, 0)] if 'shield' in P else [])+([] if d.get('skirt') and 0 else [('leg', P['leg'], 6, -26+by, -swing), ('leg', P['leg'], -6, -26+by, swing)])+[('body', P['body'], 0, -27+by, 0), ('head', P['head'], 0, -58+by, tilt)]
    if 'tool' in P: L += [('tool', P['tool'], -9-math.sin(a1)*21*-1, -52+by+math.cos(a1)*21, .25)]
    L += [('arm', P['arm'], -9, -52+by, a1)]
    def comp(back):
        o = np.zeros((Hd*2, Wd*2, 4), np.uint8)
        for n, c, x, y, r in L:
            im = c.image(); im = pad(im, 14); im = backing(im, 7) if back else im; q = 2/S; ca, sa = math.cos(-r)*q, math.sin(-r)*q; cx, cy = c.ox*S+14, c.oy*S+14; X, Y = (Wd*.42+x)*2, (Hd-20+y)*2
            M = np.float32([[ca, -sa, X-ca*cx+sa*cy], [sa, ca, Y-sa*cx-ca*cy]]); o = over(o, cv2.warpAffine(im, M, (Wd*2, Hd*2), flags=cv2.INTER_AREA))
        return o
    return over(comp(True), comp(False))
if __name__ == '__main__':
    import sys
    ks = list(K); n = 9; ks += [None]*(-len(ks) % n); blank = np.zeros((520, 520, 4), np.uint8); R = [np.hstack([shadow(pose(k), 5, 6, 4) if k else blank for k in ks[i:i+n]]) for i in range(0, len(ks), n)]
    B = []
    for k in BEASTS:
        q, h = beast(k); im = q['mbody'].image(); l = q['mleg'].image(); o = np.zeros((520, 520, 4), np.uint8); H, W = im.shape[:2]; o[150:150+H, 100:100+W] = im; B.append(over(backing(o, 6), o))
    R.append(np.hstack(B+[blank]*(n-len(B)))); o = np.vstack(R).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite('/tmp/pup.jpg', cv2.resize((o[..., :3]*a+np.array([96, 205, 150])*(1-a)).astype(np.uint8), None, fx=.42, fy=.42, interpolation=cv2.INTER_AREA))
