"""Interface stickers, icons, theatre scenery and the logo."""
import os
from paper import *; from scenery import cloud, G1, G2, G3, G4, BR, shade_h as sh, pine, oak
FONT = os.environ.get('ART_OUT', '/home/claude/art_out')+'/fonts/title.ttf'
R1, B1, GO, CR = '#e2483d', '#3f7fd6', '#ffc83a', '#fff1cf'
# ---- icons: 96 px stickers drawn in a 64-unit box
def I(f):
    c = Cut(72, 72, 36, 36, 1.7, 2.6); f(c); return sticker(c.image(), 4, (1, 3, 2))
def coin(c, x, y, r): c.oval(x, y+3, r).fill('#d9941f', crease=1); c.oval(x, y, r).fill(GO); c.oval(x, y, r*.66).stroke('#d9941f', 2.4); c.star(x, y, r*.42).flat('#fff3b0')
def i_gold(c): coin(c, -10, 10, 15); coin(c, 11, 13, 13); coin(c, 2, -10, 17)
def i_wood(c):
    for x, y in ((-13, 12), (13, 12), (0, -9)): c.poly((x, y+11), (x+12, y+4), (x+12, y-17), (x, y-11)).fill(BR); c.oval(x, y, 12).fill('#f0cf96'); c.oval(x, y, 7).stroke('#c79a5e', 2); c.oval(x, y, 2.6).stroke('#c79a5e', 2)
def i_stone(c): [(c.poly((x, y), (x+24, y), (x+24, y-16), (x, y-16)).fill('#d3d9e2'), c.poly((x, y-16), (x+6, y-22), (x+30, y-22), (x+24, y-16)).fill('#f3f5f9', crease=1), c.poly((x+24, y), (x+30, y-6), (x+30, y-22), (x+24, y-16)).fill('#9aa5b5', crease=1)) for x, y in ((-29, 24), (0, 24), (-15, 3))]
def i_food(c): c.blob([(-26, 12), (-20, -8), (0, -16), (20, -10), (27, 8), (18, 20), (-16, 21)], .6).fill('#e9a24a'); [c.line(x, -8, x+8, 4, '#fff1cf', 4) for x in (-15, -3, 9)]; c.line(-22, 12, 20, 14, '#c77f2e', 2)
def i_iron(c): [c.poly((x-17, y), (x+17, y), (x+11, y-14), (x-11, y-14)).fill('#8fa0bd') and c.poly((x-11, y-14), (x+11, y-14), (x+9, y-18), (x-9, y-18)).fill('#c4d0e6', crease=1) for x, y in ((-15, 22), (17, 22), (1, 3))]
def i_army(c): c.blob([(-22, -22), (0, -27), (22, -22), (20, 6), (0, 28), (-20, 6)], .5).fill(B1); c.poly((-3.5, -25), (3.5, -25), (3.5, 23), (-3.5, 23)).fill('#ffffff', False, 1); c.poly((-21, -6), (21, -6), (21, 1), (-21, 1)).fill('#ffffff', False, 1); c.oval(0, -2, 7).fill(GO); c.blob([(-22, -22), (0, -27), (22, -22), (20, 6), (0, 28), (-20, 6)], .5).stroke(INK, 2.6)
def i_land(c): c.oval(0, 20, 27, 8).fill(G1); c.bar(-12, 20, -12, -28, 3.6, BR); c.poly((-10, -28), (25, -18), (-10, -5)).fill(R1); c.oval(-12, -29, 3.6).fill(GO)
def i_gear(c): p = [(q*math.cos(PI*k/16+.1), q*math.sin(PI*k/16+.1)) for k in range(32) for q in [28 if k % 4 < 2 else 20]]; c.poly(*p).fill('#9aa5b5'); c.oval(0, 0, 9).fill(CR, crease=1)
def i_trophy(c): [c.oval(s*19, -12, 8).stroke(INK, 7.5) and c.oval(s*19, -12, 8).stroke(GO, 3.4) for s in (-1, 1)]; c.poly((-19, -26), (19, -26), (13, 4), (4, 10), (4, 17), (-4, 17), (-4, 10), (-13, 4)).fill(GO); c.poly((-14, 26), (14, 26), (10, 16), (-10, 16)).fill(BR); c.star(0, -11, 8).fill('#ffffff', crease=1)
def i_scroll(c): c.poly((-17, -22), (17, -22), (17, 22), (-17, 22)).fill(CR); [c.line(-10, y, w, y, '#a9713a', 3) for y, w in ((-10, 10), (-1, 10), (8, 3))]; [c.round(-23, y, 46, 9, 4.5).fill('#f0cf96') for y in (-28, 19)]; c.oval(12, 10, 6).fill(R1)
def i_build(c): c.c.save(); c.c.rotate(.6); c.bar(0, 28, 0, -10, 6, BR); c.round(-19, -27, 38, 18, 4).fill('#8a93a3'); c.c.restore()
def i_sword(c):
    for s in (-1, 1): c.c.save(); c.c.rotate(s*.72); c.poly((-5, 12), (-5, -22), (0, -31), (5, -22), (5, 12)).fill('#dbe4f0'); c.round(-12, 11, 24, 6, 3).fill(GO); c.bar(0, 19, 0, 27, 5, BR); c.c.restore()
def i_music(c): c.bar(-9, 17, -9, -20, 4, B1); c.bar(17, 11, 17, -26, 4, B1); c.poly((-11, -22), (19, -29), (19, -18), (-11, -11)).fill(B1); c.oval(-16, 18, 9, 7).fill(B1); c.oval(10, 12, 9, 7).fill(B1)
def i_leaf(c): c.c.save(); c.c.translate(0, 27); c.c.scale(.62, .62); oak(c, G1, .82); c.c.restore()
def i_sfx(c): c.poly((-24, -8), (-12, -8), (4, -22), (4, 22), (-12, 8), (-24, 8)).fill('#f28a2e'); [c.c.new_path() or c.c.arc(4, 0, r, -.7, .7) or c.stroke(INK, 5.4) for r in (13, 23)]
def i_haptic(c): c.round(-13, -26, 26, 52, 5).fill('#5b5168'); c.round(-9, -20, 18, 34, 2).fill('#7fe0f0', crease=1); [c.line(s*x, -8+q, s*x, 8-q, INK, 4) for s in (-1, 1) for x, q in ((20, 0), (28, 3))]
def i_star(c): c.star(0, 1, 30, .5).fill(GO)
def i_lock(c): c.c.new_path(); c.c.arc(0, -6, 13, PI, 0); c.stroke(INK, 11); c.c.new_path(); c.c.arc(0, -6, 13, PI, 0); c.stroke('#b9c0cc', 5.5); c.round(-20, -6, 40, 32, 5).fill(GO); c.oval(0, 7, 4.6).flat(INK); c.line(0, 8, 0, 16, INK, 5)
def i_home(c): c.poly((-20, 24), (20, 24), (20, -2), (0, -22), (-20, -2)).fill(CR); c.poly((-28, 1), (0, -28), (28, 1), (22, 6), (0, -15), (-22, 6)).fill(R1); c.round(-7, 6, 14, 18, 3).fill(BR)
def i_chest(c): c.round(-27, -4, 54, 28, 3).fill('#c07f49'); c.c.new_path(); c.c.move_to(-27, -4); c.c.curve_to(-27, -30, 27, -30, 27, -4); c.c.close_path(); c.fill('#d99a56'); [c.poly((x-3.5, 24), (x+3.5, 24), (x+3.5, -20), (x-3.5, -20)).fill(GO, crease=1) for x in (-17, 17)]; c.round(-6, -8, 12, 13, 3).fill(GO)
def i_people(c):
    for x, y, m in ((-14, 0, G2), (14, 0, B1), (0, 6, R1)): c.blob([(x-13, y+20), (x-11, y+2), (x, y-3), (x+11, y+2), (x+13, y+20)], .5).fill(m); c.oval(x, y-11, 10).fill('#ffd2a6'); c.oval(x-3, y-11, 1.5).flat(INK); c.oval(x+4, y-11, 1.5).flat(INK)
def i_mood(c): c.oval(0, 0, 27).fill('#ffd24a'); [c.oval(x, -6, 3, 5).flat(INK) for x in (-9, 9)]; c.c.new_path(); c.c.arc(0, 2, 13, .35, PI-.35); c.stroke(INK, 3.4)
def i_book(c): c.poly((-28, -18), (0, -12), (28, -18), (28, 18), (0, 25), (-28, 18)).fill(B1); c.poly((-24, -21), (0, -15), (0, 20), (-24, 14)).fill('#ffffff'); c.poly((24, -21), (0, -15), (0, 20), (24, 14)).fill(CR); [c.line(s*6, y, s*19, y-3, '#a9afc0', 2.6) for s in (-1, 1) for y in (-6, 2, 10)]
def i_caravan(c): c.blob([(-26, 2), (-22, -20), (0, -26), (22, -20), (26, 2)], .5).fill(CR); c.poly((-28, 0), (28, 0), (25, 13), (-25, 13)).fill('#d99a56'); [(c.oval(x, 17, 10).fill('#a5683c'), c.oval(x, 17, 4.5).fill('#ecc88d', crease=1)) for x in (-15, 15)]
def i_scales(c): c.bar(0, 24, 0, -22, 4, GO); c.bar(-22, -17, 22, -17, 4, GO); c.poly((-14, 27), (14, 27), (8, 20), (-8, 20)).fill(GO); [(c.line(x, -16, x-9, 4), c.line(x, -16, x+9, 4), c.c.new_path(), c.c.arc(x, 3, 11, 0, PI), c.c.close_path(), c.fill('#f28a2e')) for x in (-21, 21)]
def i_spear(c): c.bar(-20, 24, 12, -12, 5, BR); c.poly((6, -14), (26, -27), (15, -5)).fill('#dbe4f0')
def i_bow(c): c.line(-12, -26, -12, 26, CR, 3); c.c.new_path(); c.c.move_to(-12, -27); c.c.curve_to(22, -18, 22, 18, -12, 27); c.stroke(INK, 10); c.c.new_path(); c.c.move_to(-12, -27); c.c.curve_to(22, -18, 22, 18, -12, 27); c.stroke(BR, 5); c.bar(-22, 0, 22, 0, 3, BR); c.poly((20, -6), (30, 0), (20, 6)).fill('#dbe4f0')
def i_horse(c): c.blob([(-20, 26), (-16, -4), (-6, -22), (2, -30), (8, -20), (26, -4), (24, 8), (12, 6), (4, 10), (10, 26)], .55).fill('#b9794a'); c.blob([(-22, 22), (-20, -6), (-6, -26), (0, -24), (-10, -4), (-14, 22)], .5).fill('#6b4230'); c.oval(7, -9, 2.6, 3.6).flat(INK)
def i_shield(c): c.blob([(-22, -22), (0, -27), (22, -22), (20, 6), (0, 28), (-20, 6)], .5).fill('#9aa5b5'); c.blob([(-14, -15), (0, -18), (14, -15), (12, 3), (0, 18), (-12, 3)], .5).fill('#dbe4f0')
def i_boom(c): c.star(0, 0, 31, .55, 9).fill('#f28a2e'); c.star(0, 0, 19, .55, 8).fill('#ffe27a', False, 1)
def i_heart(c): c.blob([(0, 25), (-26, 0), (-20, -20), (-6, -19), (0, -9), (6, -19), (20, -20), (26, 0)], .7).fill('#ef5d6c')
def i_auto(c): [c.poly((x, -18), (x+22, 0), (x, 18)).fill(G2) for x in (-22, 0)]
def i_bubble(c): c.blob([(-26, -4), (-20, -22), (0, -26), (20, -22), (26, -4), (18, 13), (0, 15), (-8, 14), (-16, 26), (-16, 12)], .6).fill('#ffffff'); c.bar(0, -16, 0, -4, 4, R1); c.oval(0, 6, 3.4).fill(R1)
def i_flask(c): c.poly((-7, -26), (7, -26), (7, -8), (22, 18), (15, 26), (-15, 26), (-22, 18), (-7, -8)).fill('#dff3fb'); c.poly((-13, 5), (13, 5), (20, 18), (14, 24), (-14, 24), (-20, 18)).fill('#8a55c4', False); c.poly((-7, -26), (7, -26), (7, -8), (22, 18), (15, 26), (-15, 26), (-22, 18), (-7, -8)).stroke(); c.round(-10, -30, 20, 7, 2).fill(BR)
def i_fire(c): c.blob([(-20, 18), (-24, -8), (-11, -8), (-5, -32), (9, -18), (17, -24), (22, 6), (8, 24), (-10, 25)], .7).fill('#f2602e', crease=1); c.blob([(-8, 18), (-10, 0), (1, -12), (10, 2), (7, 18)], .7).fill('#ffd24a', False, 1)
def i_snow(c): [c.line(-25*math.cos(a), -25*math.sin(a), 25*math.cos(a), 25*math.sin(a), INK, 10) for a in (0, PI/3, 2*PI/3)]; [c.line(-25*math.cos(a), -25*math.sin(a), 25*math.cos(a), 25*math.sin(a), '#9be4f5', 5) for a in (0, PI/3, 2*PI/3)]; [c.oval(17*math.cos(a), 17*math.sin(a), 4.4).fill('#ffffff') for a in [k*PI/3 for k in range(6)]]; c.oval(0, 0, 6).fill('#ffffff')
def i_bolt(c): c.poly((6, -30), (-18, 4), (-3, 3), (-9, 30), (20, -8), (4, -6), (16, -30)).fill('#ffe14a')
def i_page(c): c.poly((-19, -25), (17, -27), (21, 24), (-16, 26)).fill(CR); [c.line(-10, y, 11, y-1, '#b59a6a', 3) for y in (-13, -3, 7)]; c.star(4, 17, 6).fill(GO, crease=1)
def i_mana(c): c.blob([(0, -30), (17, -2), (14, 20), (0, 27), (-14, 20), (-17, -2)], .8).fill('#7a5be0'); c.oval(-6, 6, 4, 8, .3).flat('#ffffff', .8)
def i_down(c): c.poly((-9, -26), (9, -26), (9, 0), (22, 0), (0, 27), (-22, 0), (-9, 0)).fill('#8a55c4')
def i_hero(c): c.blob([(-22, -4), (-19, -24), (0, -31), (19, -24), (22, -4), (18, 22), (-18, 22)], .5).fill('#cfd8e4'); c.poly((-14, -8), (18, -8), (18, 1), (-14, 1)).fill('#3b2b33', crease=1); c.bar(2, -28, 2, 20, 4, GO); c.blob([(-2, -28), (-10, -36), (-28, -30), (-30, -10), (-18, -20)], .6).fill(R1)
def i_paw(c): c.blob([(-16, 14), (-10, -2), (10, -2), (16, 14), (6, 22), (-6, 22)], .9).fill('#f28a2e'); [c.oval(x, y, 6.6, 8).fill('#f28a2e') for x, y in ((-21, -5), (-8, -18), (8, -18), (21, -5))]
def i_dust(c): c.poly((0, -30), (6, -7), (28, 0), (6, 7), (0, 30), (-6, 7), (-28, 0), (-6, -7)).fill('#7fe0f0'); [c.poly((x, y-8), (x+2.4, y-2.4), (x+8, y), (x+2.4, y+2.4), (x, y+8), (x-2.4, y+2.4), (x-8, y), (x-2.4, y-2.4)).fill('#ffffff', crease=1) for x, y in ((19, -19), (-19, 19))]
def i_crown(c): c.poly((-23, 20), (-28, -16), (-12, -2), (0, -26), (12, -2), (28, -16), (23, 20)).fill(GO); [c.oval(x, y, 4.4).fill(q) for x, y, q in ((-28, -18, B1), (0, -28, R1), (28, -18, B1))]; c.oval(0, 9, 5).fill(R1)
def i_tower(c): c.poly((-15, 27), (15, 27), (12, -12), (-12, -12)).fill('#d3d9e2'); c.poly((-18, -12), (18, -12), (18, -20), (-18, -20)).fill('#f3f5f9'); c.poly((-20, -20), (0, -34), (20, -20)).fill('#8a55c4'); c.round(-5, 12, 10, 15, 4).fill('#5a4152', crease=1); c.round(-4, -6, 8, 10, 3).fill('#ffe27a', crease=1)
def i_gift(c): c.poly((-22, 26), (22, 26), (22, -4), (-22, -4)).fill(R1); c.poly((-26, -4), (26, -4), (26, -14), (-26, -14)).fill(R1); c.poly((-5, 26), (5, 26), (5, -14), (-5, -14)).fill(GO, crease=1); [c.blob([(0, -14), (s*8, -28), (s*22, -26), (s*16, -15)], .7).fill(GO) for s in (-1, 1)]
def i_hammer(c): i_build(c)
def i_armour(c): c.blob([(-20, -22), (-8, -18), (0, -14), (8, -18), (20, -22), (25, -6), (16, 0), (15, 24), (-15, 24), (-16, 0), (-25, -6)], .4).fill('#b9c7da'); c.line(0, -12, 0, 22, INK, 2.4); c.star(0, 5, 8).fill(GO, crease=1)
def i_map(c): c.poly((-28, -20), (-9, -26), (9, -20), (28, -26), (28, 20), (9, 26), (-9, 20), (-28, 26)).fill(CR); c.poly((-9, -26), (9, -20), (9, 26), (-9, 20)).fill('#e8cf9e', crease=1); [c.oval(x, y, 2.2).flat(R1) for x, y in ((-20, 10), (-13, 3), (-4, 4), (4, -2))]; c.line(12, -12, 22, -3, R1, 5); c.line(22, -12, 12, -3, R1, 5)
def i_bag(c): c.blob([(-20, 24), (-26, 4), (-10, -14), (10, -14), (26, 4), (20, 24)], .6).fill('#c07f49'); c.poly((-14, -26), (0, -20), (14, -26), (10, -12), (-10, -12)).fill('#c07f49'); c.bar(-12, -13, 12, -13, 5, GO); c.star(0, 8, 9).fill(GO, crease=1)
def i_rival(c): c.blob([(-24, -14), (-16, -28), (16, -28), (24, -14), (18, 16), (0, 28), (-18, 16)], .6).fill('#b04a5f'); [c.line(s*16, -14, s*4, -7, INK, 5) for s in (-1, 1)]; [c.oval(s*10, -3, 4.4, 5).fill('#ffffff', crease=1) and c.oval(s*9, -2, 1.8).flat(INK) for s in (-1, 1)]; c.c.new_path(); c.c.arc(0, 20, 9, PI+.4, -.4); c.stroke(INK, 4)
def i_family(c): [(c.blob([(x-9*z, y+20*z), (x-7*z, y+4*z), (x+7*z, y+4*z), (x+9*z, y+20*z)], .5).fill(q), c.oval(x, y-3*z, 8*z).fill('#ffd2a6')) for x, y, z, q in ((-14, -6, 1.25, B1), (14, -4, 1.2, R1), (1, 12, .75, GO))]
def i_medal(c): c.poly((-14, -30), (-2, -30), (6, -4), (-6, -2)).fill(B1); c.poly((14, -30), (2, -30), (-6, -4), (6, -2)).fill(R1); c.oval(0, 11, 17).fill(GO); c.star(0, 11, 9).fill('#fff1a8', crease=1)
def i_sun(c): [c.poly((15*math.cos(a-.2), 15*math.sin(a-.2)), (30*math.cos(a), 30*math.sin(a)), (15*math.cos(a+.2), 15*math.sin(a+.2))).fill('#ffb52e') for a in [q*PI/4 for q in range(8)]]; c.oval(0, 0, 17).fill('#ffd84a')
def puffy(c, q, y=0): c.blob([(-26, 4+y), (-22, -12+y), (-8, -20+y), (8, -18+y), (22, -10+y), (27, 4+y), (18, 10+y), (-18, 10+y)], .8).fill(q)
def i_rain(c): puffy(c, '#b9c6da', -4); [c.line(x, 13, x-5, 25, '#4f93e0', 4) for x in (-12, 2, 16)]
def i_fog(c): puffy(c, '#dfe5ee', -8); [c.line(x, y, x+w, y, '#a9b5c8', 5) for x, y, w in ((-22, 10, 40), (-14, 20, 38))]
def i_wind(c): [(c.c.new_path(), c.c.move_to(-26, y), c.c.line_to(x, y), c.c.arc(x, y-r, r, PI/2, -PI*.9) if 0 else c.c.arc_negative(x, y-r, r, PI/2, -PI*.8), c.stroke(INK, 9), c.c.new_path(), c.c.move_to(-26, y), c.c.line_to(x, y), c.c.arc_negative(x, y-r, r, PI/2, -PI*.8), c.stroke('#dff1fb', 4.6)) for x, y, r in ((10, -4, 8), (16, 12, 7))]
def i_moon(c): c.blob([(6, -27), (-14, -20), (-24, 0), (-14, 20), (6, 27), (16, 24), (0, 12), (-4, 0), (0, -12), (16, -24)], .8).fill('#ffe58a')
def i_letter(c): c.poly((-27, -17), (27, -17), (27, 19), (-27, 19)).fill(CR); c.poly((-27, -17), (0, 5), (27, -17)).fill('#e8cf9e', crease=1); c.oval(0, 5, 7).fill(R1)
def i_banner(c): c.bar(-20, 29, -20, -28, 5, BR); c.poly((-18, -27), (26, -27), (17, -8), (26, 11), (-18, 11)).fill('#8a4a9a'); c.star(1, -8, 9).fill(GO, crease=1)
def i_ring(c): c.oval(0, 8, 18).stroke(INK, 11); c.oval(0, 8, 18).stroke(GO, 6); c.poly((-11, -14), (0, -4), (11, -14), (6, -23), (-6, -23)).fill('#8fe0f5')
def i_handshake(c): c.poly((-30, -10), (-16, -16), (4, 4), (-8, 14)).fill(B1); c.poly((30, -10), (16, -16), (-4, 4), (8, 14)).fill(R1); c.blob([(-13, -6), (0, -13), (13, -6), (12, 7), (0, 13), (-12, 7)], .7).fill('#ffd2a6'); [c.line(x, -3, x-3, 6, INK, 1.8) for x in (-3, 3, 9)]
def i_candle(c): c.round(-8, -6, 16, 28, 2).fill('#fff1cf'); c.blob([(-6, -7), (-7, -17), (0, -29), (7, -17), (6, -7)], .8).fill('#f28a2e'); c.oval(0, -13, 3, 5).flat('#ffe27a'); c.round(-17, 20, 34, 7, 3).fill(GO)
def i_heron(c): c.line(-2, 10, -4, 29, INK, 3); c.line(4, 10, 6, 29, INK, 3); c.blob([(-22, 4), (-10, -6), (8, -4), (12, 6), (2, 14), (-12, 12)], .7).fill('#dfe9f2'); c.c.new_path(); c.c.move_to(8, 0); c.c.curve_to(20, -8, -4, -14, 8, -24); c.stroke(INK, 9); c.c.new_path(); c.c.move_to(8, 0); c.c.curve_to(20, -8, -4, -14, 8, -24); c.stroke('#dfe9f2', 5); c.poly((8, -29), (29, -22), (8, -19)).fill('#f28a2e'); c.oval(9, -25, 1.5).flat(INK)
def i_beetle(c): [c.line(s*10, y, s*25, y+d, INK, 3.4) for s in (-1, 1) for y, d in ((-6, -7), (4, 2), (13, 10))]; c.oval(0, -18, 9, 7).fill('#5b3a22'); c.blob([(-15, -8), (0, -15), (15, -8), (16, 10), (0, 26), (-16, 10)], .8).fill('#e0a94a'); c.line(0, -13, 0, 25, INK, 2.4); [c.oval(s*7, y, 2.6).flat('#5b3a22') for s in (-1, 1) for y in (-2, 10)]
def i_whale(c): c.blob([(-24, 4), (-14, -12), (8, -14), (22, -2), (20, 12), (-6, 17), (-20, 14)], .7).fill('#5f86c9'); c.poly((-20, 6), (-31, -6), (-25, -14), (-19, -5), (-11, -10), (-13, 2)).fill('#5f86c9'); c.blob([(0, 12), (12, 8), (20, 9), (16, 14), (-2, 16)], .6).fill('#dfe9f2', crease=1); c.oval(13, 0, 2).flat(INK); [c.line(5, -16, 5+d, -28, '#8fd6f5', 3.4) for d in (-7, 0, 7)]
def i_bell(c): c.blob([(-20, 16), (-13, 4), (-12, -14), (0, -25), (12, -14), (13, 4), (20, 16)], .5).fill(GO); c.round(-23, 13, 46, 7, 3).fill(GO); c.oval(0, 23, 5).fill('#b5782a'); c.oval(0, -27, 4).stroke(INK, 3)
def i_castle(c): c.poly((-24, 26), (24, 26), (24, -8), (-24, -8)).fill('#d3d9e2'); [c.poly((x-8, -4), (x+8, -4), (x+8, -20), (x+4, -20), (x+4, -15), (x-4, -15), (x-4, -20), (x-8, -20)).fill('#d3d9e2') for x in (-20, 0, 20)]; c.round(-7, 8, 14, 18, 6).fill('#5a4152', crease=1)
def i_target(c): [c.oval(0, 0, r).fill(q, crease=1) for r, q in ((27, R1), (19, CR), (11, R1), (4, GO))]
def blade(c, fill, w=8): c.c.save(); c.c.rotate(.7); c.poly((-w/2, 6), (-w/2, -24), (0, -34), (w/2, -24), (w/2, 6)).fill(fill); c.round(-12, 5, 24, 6, 3).fill(GO); c.bar(0, 12, 0, 24, 5, BR); c.oval(0, 28, 4).fill(GO)
def i_it_0_0(c): c.c.save(); c.c.rotate(.6); c.bar(0, 30, 0, -10, 5, BR); [c.bar(x, -10, x, -30, 3.6, '#cfd8e4') for x in (-10, 0, 10)]; c.bar(-11, -10, 11, -10, 4.4, '#cfd8e4'); c.c.restore(); c.blob([(10, 14), (22, 10), (26, 20), (18, 29), (9, 24)], .8).fill('#e9b3d0')
def i_it_0_1(c): blade(c, '#dbe4f0', 7); c.c.restore(); c.poly((-28, -26), (-6, -26), (-6, -10), (-28, -10)).fill(CR); c.poly((-28, -26), (-17, -17), (-6, -26)).fill('#e8cf9e', crease=1)
def i_it_0_2(c): blade(c, '#fff1cf', 11); c.blob([(-6, -27), (-7, -34), (0, -42), (7, -34), (6, -27)], .8).fill('#f2602e'); c.oval(0, -31, 2.6, 4).flat('#ffd24a'); c.c.restore()
def i_it_0_3(c): c.c.save(); c.c.rotate(.6); c.blob([(0, 28), (-9, 8), (-13, -14), (0, -34), (13, -14), (9, 8)], .7).fill('#bfe9f7'); c.line(0, 28, 0, -26, '#5fb4d4', 3); [c.line(0, y, s*9, y-7, '#ffffff', 2) for y in (0, -9, 9) for s in (-1, 1)]; c.c.restore(); [c.oval(x, y, 2.6).flat('#ffffff') for x, y in ((-20, -12), (-14, -24), (22, 14))]
def i_it_0_4(c): c.c.save(); c.c.rotate(.6); c.bar(0, 30, 0, -8, 6, BR); c.round(-20, -28, 40, 21, 5).fill('#7a5be0'); c.poly((3, -27), (-7, -17), (0, -17), (-4, -8), (8, -19), (1, -19), (6, -27)).fill('#ffe14a', crease=1); c.c.restore()
def i_it_0_5(c): blade(c, '#f58ba6', 6); [c.poly((s*3, y), (s*11, y-5), (s*3, y-8)).fill(G1) for y, s in ((-4, 1), (-13, -1), (-20, 1))]; c.c.restore(); c.oval(-16, 15, 8).fill(R1); c.oval(-16, 15, 3).flat('#8f1f2b')
def i_it_0_6(c): c.bar(8, 28, 8, 0, 6, BR); c.blob([(8, 2), (-14, 0), (-26, -14), (-16, -28), (-16, -14), (-4, -8), (14, -12), (12, 0)], .7).fill('#dbe4f0'); c.oval(17, -21, 8).fill('#ffe27a'); c.oval(20, -23, 6).flat('#ffffff', .4)
def i_it_0_7(c): c.c.save(); c.c.rotate(.7); c.poly((-6, 16), (-6, -26), (6, -26), (6, 16), (0, 31)).fill('#3f7fd6'); c.poly((-3, 22), (3, 22), (0, 31)).fill(INK, crease=1); c.round(-7, -31, 14, 8, 2).fill(GO); c.c.restore(); c.star(-15, 12, 11).fill(GO); [c.line(-20-i*4, 20+i*4, -26-i*3, 27+i*2, '#ffe27a', 3) for i in (0,)]
def shirt(c, q): c.blob([(-20, -22), (-8, -18), (0, -14), (8, -18), (20, -22), (27, -5), (17, 1), (16, 25), (-16, 25), (-17, 1), (-27, -5)], .4).fill(q)
def i_it_1_0(c): shirt(c, '#c98a4f'); c.round(-13, 2, 11, 10, 1).fill(B1); c.round(3, 10, 10, 10, 1).fill(R1); c.round(3, -9, 9, 9, 1).fill(G1)
def i_it_1_1(c): shirt(c, '#e0ad69'); [c.oval(x, y, 2).flat('#a9713a') for x, y in ((-9, -5), (4, -8), (10, 3), (-4, 6), (-10, 15), (6, 17))]; c.line(0, -13, 0, 24, INK, 2)
def i_it_1_2(c): shirt(c, '#b9c7da'); c.c.new_path(); c.c.move_to(-14, 2); c.c.curve_to(-6, 10, 6, 10, 14, 2); c.stroke('#7f8fa8', 3); c.line(0, -12, 0, 6, '#7f8fa8', 3); c.oval(0, 15, 4).fill(GO)
def i_it_1_3(c): shirt(c, '#6fae5a'); [c.poly((x-3, y), (x+3, y), (x, y-9)).fill('#8a55c4') for x, y in ((-10, -4), (0, -2), (10, -4), (-6, 10), (6, 10), (0, 22))]
def i_it_1_4(c): c.blob([(-10, -26), (10, -26), (24, 24), (0, 20), (-24, 24)], .4).fill('#a9764e'); [c.blob([(x-5, y), (x, y+9), (x+5, y)], .6).fill('#f0d9b0', crease=1) for x, y in ((-6, -10), (6, -10), (-11, 2), (0, 2), (11, 2), (-14, 14), (14, 14), (0, 12))]; c.oval(0, -23, 5).fill(GO)
def i_it_1_5(c): c.blob([(-10, -26), (10, -26), (25, 22), (0, 27), (-25, 22)], .4).fill('#9be4f5'); c.blob([(-17, -20), (0, -27), (17, -20), (14, -11), (0, -14), (-14, -11)], .8).fill('#ffffff'); [c.line(-9*math.cos(a), 6-9*math.sin(a), 9*math.cos(a), 6+9*math.sin(a), '#ffffff', 3) for a in (0, PI/3, 2*PI/3)]
def i_it_1_6(c): shirt(c, '#ffd86b'); c.oval(0, 3, 8).fill('#ffffff', crease=1); [c.line(10*math.cos(a), 3+10*math.sin(a), 15*math.cos(a), 3+15*math.sin(a), '#f28a2e', 3) for a in [k*PI/4 for k in range(8)]]
def i_it_1_7(c): shirt(c, '#d8432f'); [c.blob([(x-6, y), (x, y+9), (x+6, y)], .6).fill('#f2703a', crease=1) for x, y in ((-7, -9), (7, -9), (-12, 0), (0, 0), (12, 0), (-7, 9), (7, 9), (0, 17))]
def i_it_2_0(c): c.oval(0, 0, 24).fill('#4fae4d'); c.oval(0, 0, 16).stroke('#3a8a3c', 3); [c.oval(x, y, 3.6).fill('#2d5f2c', crease=1) for x in (-6, 6) for y in (-6, 6)]; c.line(-6, -6, 6, 6, CR, 3)
def i_it_2_1(c): c.blob([(-7, -20), (7, -20), (8, -8), (22, 8), (17, 26), (-17, 26), (-22, 8), (-8, -8)], .6).fill('#cfe3f5'); c.round(-7, -31, 14, 12, 3).fill('#c98a4f'); c.poly((5, -4), (-9, 11), (0, 11), (-4, 23), (10, 6), (1, 6)).fill('#ffe14a')
def i_it_2_2(c): c.poly((-20, -8), (20, -8), (25, 25), (-25, 25)).fill('#5b5168'); c.round(-15, -17, 30, 11, 3).fill('#7a5be0'); c.c.save(); c.c.translate(6, -10); c.c.rotate(.5); c.blob([(0, 2), (-6, -8), (0, -20), (7, -8)], .7).fill('#ffffff'); c.c.restore(); c.oval(-10, 10, 3, 6, .3).flat('#ffffff', .4)
def i_it_2_3(c): c.blob([(-26, -2), (-8, -14), (20, -14), (26, -4), (20, 12), (-2, 14), (-10, 4), (-26, 6)], .6).fill('#ffc83a'); c.oval(11, 0, 6.5).fill(INK, crease=1); c.blob([(-8, -14), (-14, -26), (-4, -30), (2, -16)], .7).fill(B1); c.oval(-6, -26, 1.4).flat('#ffffff')
def i_it_2_4(c): c.poly((-17, -22), (17, -22), (3, 0), (17, 22), (-17, 22), (-3, 0)).fill('#dff3fa'); c.poly((-11, -18), (11, -18), (0, -3)).fill('#f2c95c', crease=1); c.poly((-5, 19), (5, 19), (0, 12)).fill('#f2c95c', crease=1); [c.round(-21, y, 42, 7, 3).fill(BR) for y in (-29, 22)]
def i_it_2_5(c): c.oval(0, 8, 21, 19).stroke(INK, 10); c.oval(0, 8, 21, 19).stroke('#b98a5a', 6); [(c.round(x-3, y-2, 6, 9, 2).fill(CR), c.blob([(x-10, y), (x-6, y-10), (x+6, y-10), (x+10, y)], .7).fill(R1), c.oval(x-2, y-6, 1.8).flat('#ffffff')) for x, y in ((-15, -10), (15, -10), (0, -17))]
def i_it_2_6(c): c.poly((-22, 18), (-27, -13), (-12, -2), (0, -22), (12, -2), (27, -13), (22, 18)).fill('#b98a5a'); c.line(-10, 16, -4, 4, INK, 2.4); c.line(-4, 4, -9, -1, INK, 2.4); [c.oval(x, y, 3.6).fill(q) for x, y, q in ((-27, -15, G1), (0, -24, '#9aa5b5'), (27, -15, G1))]
def i_it_2_7(c): c.oval(0, 0, 26).fill(GO); c.oval(0, 0, 19).fill('#fffaf0', crease=1); c.poly((0, -17), (6, 0), (-6, 0)).fill(R1); c.poly((0, 17), (6, 0), (-6, 0)).fill('#9aa5b5'); c.oval(0, 0, 2.6).flat(INK)
def i_it_2_8(c): c.c.save(); c.c.rotate(.5); c.blob([(0, 30), (-11, 10), (-13, -14), (0, -32), (13, -14), (11, 10)], .7).fill('#f28a2e'); c.blob([(0, 12), (-6, 0), (-7, -14), (0, -26), (7, -14), (6, 0)], .7).fill('#ffd24a', False, 1); c.line(0, 30, 0, -22, '#b04a1f', 2.6); c.c.restore()
def i_it_2_9(c): c.poly((-23, -8), (23, -8), (19, 22), (-19, 22)).fill(R1); c.oval(0, -9, 24, 9).fill(CR); [c.line(x, -2, x+5, 21, '#ffffff', 2.4) for x in (-15, -5, 5, 15)]; c.bar(-24, -30, -5, -12, 4, BR); c.bar(24, -30, 5, -12, 4, BR); [c.oval(x, -11, 4).fill('#ffffff') for x in (-5, 5)]
ICONS = {k[2:]: v for k, v in list(globals().items()) if k.startswith('i_')}
# ---- frames, 2 px per dp with a 6 dp margin
def F(w, h, f, edge=2.4, sh_=(2, 5, 4)):
    c = Cut(w, h, 0, 0, 2, 1.6); f(c, w, h); im = pad(c.image(), 12); return shadow(over(backing(im, int(edge*2)), im), *sh_, .34)
def panel(c, w, h):
    c.round(3, 3, w-6, h-6, 9).fill('#fdf0cf', crease=1); c.c.set_dash([5, 5]); c.round(9, 9, w-18, h-18, 6).stroke('#e6c88f', 1.8); c.c.set_dash([])
    for x, y, r in ((13, 13, -PI/4), (w-13, 13, PI/4), (13, h-13, PI/4), (w-13, h-13, -PI/4)): c.c.save(); c.c.translate(x, y); c.c.rotate(r); c.poly((-17, -5.5), (17, -5.5), (15.5, -2), (17, 1.5), (15.5, 5.5), (-17, 5.5), (-15.5, 2), (-17, -1.5)).fill('#7fc4e8' if x == y or x+y > w else '#ff9fbc', False, .93); c.c.restore()
def kraft(c, w, h): c.round(2, 2, w-4, h-4, 7).fill('#d9a25f', crease=.92, dx=0, dy=-3); [c.line(8, y, w-8, y, '#cf9651', 1.6) for y in range(9, h-6, 6)]
def chip(c, w, h): c.round(2, 2, w-4, h-4, 7).fill('#54405c', crease=.86, dx=0, dy=-3)
def btn(col): return lambda c, w, h: c.round(2, 2, w-4, h-4, 9).fill(col, crease=.74, dx=0, dy=-4.5) and c.round(7, 5.5, w-14, 4.5, 2.2).flat('#ffffff', .30)
def rnd(col): return lambda c, w, h: c.oval(w/2, h/2, w/2-2).fill(col, crease=.76, dx=0, dy=-4) and c.oval(w/2, h/2, w/2-6).stroke(sh(col, 1.3), 1.6)
def ribbon(c, w, h): [c.poly((a, 13), (b, 13), (b, h-2), (a, h-2), (n, h/2+5)).fill('#a92f2f', crease=1) for a, b, n in ((3, 40, 14), (w-3, w-40, w-14))]; c.poly((40, h-2), (28, h-8), (40, h-8)).fill('#6e1f28', crease=1); c.poly((w-40, h-2), (w-28, h-8), (w-40, h-8)).fill('#6e1f28', crease=1); c.round(28, 2, w-56, h-10, 4).fill(R1, crease=.84, dx=0, dy=-4); c.line(34, 7, w-34, 7, '#ff8d7f', 1.6)
def slot(c, w, h): c.round(2, 2, w-4, h-4, 8).fill('#8fd6ee', crease=1); [c.line(-10+i*14, h+6, 24+i*14, -6, '#a5e0f4', 5) for i in range(int(w/14)+1)] if 0 else None
FRAMES = dict(panel=(132, 132, panel), wood=(120, 64, kraft), chip=(72, 30, chip), ribbon=(230, 46, ribbon), slot=(74, 74, slot), round=(58, 58, rnd('#fdf0cf')), roundg=(58, 58, rnd('#4fae4d')), roundr=(58, 58, rnd(R1)), roundb=(58, 58, rnd(B1)), **{'btn_'+k: (96, 44, btn(v)) for k, v in dict(green='#4fae4d', red=R1, blue=B1, gray='#a9a3b3', amber='#f5a52e', purple='#8a55c4').items()})
# ---- theatre: wide strips that tile sideways, and the curtain
def strip(name):
    W = 1440
    if name == 'hills1': c = Cut(W, 420, 0, 420, 1, 3.4); base, amp, col, d = 250, 70, '#a9d8ef', None
    if name == 'hills2': c = Cut(W, 360, 0, 360, 1, 3.4); base, amp, col, d = 170, 48, '#97d866', 1
    if name == 'hills3': c = Cut(W, 260, 0, 260, 1, 3.4); base, amp, col, d = 88, 20, '#6cbb47', 2
    f = lambda x: -(base+amp*math.sin(2*PI*x/W*2+.6)+amp*.45*math.sin(2*PI*x/W*5+2)); c.poly((-20, 20), *[(x, f(x)) for x in range(-20, W+21, 12)], (W+20, 20)).fill(col, crease=1)
    r = random.Random(3)
    if d == 1: [(c.c.save(), c.c.translate(x+o, f(x)+16), (pine if i % 3 else oak)(c, G4 if i % 3 else G2, .8), c.c.restore()) for i, x in enumerate(range(60, W, 118)) for o in (0,)]
    if d: [c.line(x, y, x+q, y-13, sh(col, .84), 4) for x, y, q in [(r.uniform(10, W-10), r.uniform(-base+30, -8), r.choice((-5, 0, 5))) for _ in range(60)]]
    im = c.image(); im = np.hstack([im[:, -24:], im, im[:, :24]]); w = over(backing(im, 6), im); return w[:, 24:-24]
def curtain():
    w, h = 300, 1000; c = Cut(w, h, 0, 0, 1, 3)
    for i in range(6): x = i*50; c.poly((x, -9), (x+50, -9), (x+50, h-26+(i % 2)*12), (x+25, h-8), (x, h-26+(i % 2)*12)).fill('#c8342f' if i % 2 else '#e2483d', crease=.8, dx=-12, dy=0)
    im = pad(c.image(), 10); return shadow(over(backing(im, 5), im), 6, 6, 5, .34)
def valance():
    w, h = 720, 130; c = Cut(w, h, 0, 0, 1, 3); n = 8
    for i in range(n): x = w/n*i; c.c.new_path(); c.c.move_to(x, -9); c.c.line_to(x+w/n, -9); c.c.line_to(x+w/n, 54); c.c.curve_to(x+w/n*.8, 118, x+w/n*.2, 118, x, 54); c.c.close_path(); c.fill('#e2483d', crease=.84); c.line(x+8, 66, x+w/n-8, 66, GO, 6)
    im = c.image(); im = pad(im, 10); return shadow(over(backing(im, 5), im), 4, 7, 5, .34)
def boards():
    w, h = 720, 340; c = Cut(w, h, 0, 0, 1, 3)
    for i in range(6): y = i*(30+i*9); y2 = (i+1)*(30+(i+1)*9); c.poly((-9, y), (w+9, y), (w+9, y2), (-9, y2)).fill('#e6b273' if i % 2 else '#dca662', crease=.95); [c.line(x, y+3, x, y2-3, '#b98350', 3) for x in range(60+(i % 2)*90, w, 180)]
    return c.image()
def sun():
    c = Cut(300, 300, 150, 150, 1, 3.4); c.star(0, 0, 138, .74, 16).fill('#ffb52e'); c.oval(0, 0, 92).fill('#ffd24a'); [c.oval(x, -12, 7, 13).flat(INK) for x in (-28, 28)]; c.c.new_path(); c.c.arc(0, 14, 34, .3, PI-.3); c.stroke(INK, 6); [c.oval(x, 20, 13, 9).flat('#f58b5a', .7) for x in (-52, 52)]; return sticker(c.image(), 6, (4, 7, 5))
def logo():
    """Each letter is its own scrap of coloured card."""
    from PIL import Image, ImageDraw, ImageFont
    W, H = 1000, 640; o = np.zeros((H, W, 4), np.uint8); cols = [R1, '#ffc83a', B1, '#4fae4d', '#f28a2e', '#8a55c4', '#2fa7a0']
    def word(t, size, cx, y, tr, k0):
        nonlocal o; f = ImageFont.truetype(FONT, size); ws = [f.getlength(ch)+size*.045 for ch in t]; x = cx-sum(ws)/2
        for i, ch in enumerate(t):
            S = int(size*1.7); m = Image.new('L', (S, S), 0); ImageDraw.Draw(m).text((S/2, S/2), ch, 255, f, anchor='mm'); a = np.array(m); col = np.zeros((S, S, 4), np.uint8); r_, g_, b_ = rgb(cols[(i+k0) % 7]); ker = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (13, 13)); ink = cv2.dilate(a, ker)
            r2, g2, b2 = rgb(INK); col[..., :3] = [int(b2*255), int(g2*255), int(r2*255)]; col[..., 3] = ink; top = np.zeros_like(col); top[..., :3] = [int(b_*255), int(g_*255), int(r_*255)]; top[..., 3] = a; lo = top.copy(); lo[..., :3] = (lo[..., :3]*.78).astype(np.uint8); M = np.float32([[1, 0, -size*.03], [0, 1, -size*.045]]); hi = top.copy(); hi[..., 3] = np.minimum(cv2.warpAffine(a, M, (S, S)), a)
            im = grain(over(over(col, lo), hi)); im = pad(im, 16); im = over(backing(im, 11), im); rot = tr[i % len(tr)]; h, w = im.shape[:2]; R = cv2.getRotationMatrix2D((w/2, h/2), rot, 1); im = cv2.warpAffine(im, R, (w, h), flags=cv2.INTER_CUBIC); im = shadow(im, 5, 9, 6, .4)
            px_, py_ = int(x+ws[i]/2-w/2), int(y-h/2+(8 if i % 2 else -8)); T = np.zeros_like(o); l, u = max(0, px_), max(0, py_); r, d = min(W, px_+w), min(H, py_+h); T[u:d, l:r] = im[u-py_:d-py_, l-px_:r-px_]; o = over(o, T); x += ws[i]
    word('TINY', 176, 500, 236, (7, -5, 6, -8), 0); word('KINGDOM', 186, 500, 440, (-7, 5, -4, 6, -5, 4, -8), 2)
    c = Cut(230, 150, 115, 110, 1, 4); c.poly((-78, 28), (-94, -62), (-44, -20), (0, -88), (44, -20), (94, -62), (78, 28)).fill(GO); [c.oval(x, y, 11).fill(q) for x, y, q in ((-94, -64, B1), (0, -90, R1), (94, -64, B1))]; [c.oval(x, 6, 9).fill(q) for x, q in ((-40, '#4fae4d'), (0, R1), (40, '#8a55c4'))]; k = sticker(c.image(), 9, (4, 8, 5)); h, w = k.shape[:2]; T = np.zeros_like(o); T[22:22+h, 500-w//2:500-w//2+w] = k; o = over(T, o); return o
if __name__ == '__main__':
    A = [I(f) for f in ICONS.values()]; s = 150; R = [np.hstack([cv2.copyMakeBorder(a, 0, s-a.shape[0], 0, s-a.shape[1], cv2.BORDER_CONSTANT, value=(0,)*4) for a in A[i:i+12]]) for i in range(0, len(A), 12)]; w = 12*s; R = [np.pad(r, ((0, 0), (0, w-r.shape[1]), (0, 0))) for r in R]
    fr = [F(*v) for v in FRAMES.values()]; row, x = [], 0
    def rows(L, w):
        out, row, x = [], [], 0
        for im in L:
            if x+im.shape[1] > w: out.append(row); row, x = [], 0
            row.append(im); x += im.shape[1]
        out.append(row); return [np.pad(np.hstack([np.pad(i, ((0, max(j.shape[0] for j in r)-i.shape[0]), (0, 0), (0, 0))) for i in r]), ((0, 0), (0, w-sum(i.shape[1] for i in r)), (0, 0))) for r in out]
    o = np.vstack(R+rows(fr, w)+rows([logo(), sun(), cv2.resize(curtain(), None, fx=.5, fy=.5)], w)).astype(np.float32); a = o[..., 3:]/255; cv2.imwrite('/tmp/ui.jpg', (o[..., :3]*a+np.array([200, 170, 120])*(1-a)).astype(np.uint8))
