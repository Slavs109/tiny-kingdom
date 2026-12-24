extends Node2D
## Everything that must stay readable in the dark: balloons, bubbles, prizes. The stage writes down what it wants, and this
## sheet draws it above the night.
const INK=Color("39243c")
const PAPER=Color("fff6dd")
var s
var queue: Array=[]
func _draw():
	modulate.a=1.0-s.cover()
	for q in queue: callv(q[0],q[1])

func word(text:String, at:Vector2, size:int, color:=PAPER, a:=1.0):
	draw_string_outline(s.art.TITLE,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,maxi(4,size/3),Color(INK,a))
	draw_string(s.art.TITLE,at,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color,a))

func picture(what:String, at:Vector2, size:float, a:=1.0):
	draw_texture_rect(s.art.mark(what),Rect2(at-Vector2.ONE*size/2,Vector2.ONE*size),false,Color(1,1,1,a))

func star(at:Vector2, r:float):
	draw_circle(at,r*1.2,INK,true,-1,true)
	draw_circle(at,r,Color("ffd15c"),true,-1,true)
	picture("star",at,r*1.6)

func count(n:int, at:Vector2, k:float):
	draw_circle(at,15*k,INK,true,-1,true)
	draw_circle(at,12.5*k,Color("e8564f"),true,-1,true)
	word(str(n),at+Vector2(-5.5,7)*k,int(19*k))

func balloon(at:Vector2, what:String, r:float, edge:Color, ring:float):
	draw_colored_polygon(PackedVector2Array([at+Vector2(-r*0.45,r*0.72),at+Vector2(r*0.45,r*0.72),at+Vector2(0,r*1.5)]),edge)
	draw_circle(at,r*1.12,edge,true,-1,true)
	draw_circle(at,r*0.96,Color("fff2c9"),true,-1,true)
	if ring>=0:
		draw_arc(at,r*1.0,-PI/2,-PI/2+TAU*ring,36,Color("5fd39a") if ring>0.5 else (Color("ffc858") if ring>0.25 else Color("f2604c")),r*0.2,true)
	picture(what,at,r*1.44)

func pin(edge:Vector2, dir:Vector2, what:String, left:float):
	draw_colored_polygon(PackedVector2Array([edge+dir*44,edge+dir.rotated(1.9)*22,edge+dir.rotated(-1.9)*22]),INK)
	draw_circle(edge,29,INK,true,-1,true)
	draw_circle(edge,25,Color("fff2c9"),true,-1,true)
	draw_arc(edge,26,-PI/2,-PI/2+TAU*left,32,Color("5fd39a") if left>0.5 else Color("f2604c"),5,true)
	picture(what,edge,36)

func prize(at:Vector2, what:String, n:int, t:float):
	at.y-=70*(1-exp(-t*3.4))
	var k:=clampf(t/0.16,0,1)*(1.0+0.5*maxf(0,1-t*5))
	var a:=clampf((1.7-t)*2.6,0,1)
	draw_circle(at,35*k,Color(INK,a),true,-1,true)
	draw_circle(at,31*k,Color(Color("fff2c9"),a),true,-1,true)
	picture(what,at,48*k,a)
	if n>0: word("+%d"%n,at+Vector2(26,28),26,Color("ffe27a"),a)

static func pop(age:float, life:float) -> float:
	var k:=clampf(age/0.24,0,1)
	k=1.0+2.2*pow(k-1,3)+1.2*pow(k-1,2) if k<1 else 1.0
	return maxf(0,(life-age)/0.18) if age>life-0.18 else k

## Thoughts in pictures, in a cloud of paper.
func think(at:Vector2, signs:Array, age:float, life:float):
	var k:=pop(age,life)
	if k<=0.02: return
	var w:=signs.size()*44.0+16
	at.x=clampf(at.x,w/2+8-s.margin.x,1272+s.margin.x-w/2)
	draw_set_transform(at,0,Vector2.ONE*k)
	draw_style_box(s.bubble_box(),Rect2(-w/2,-70,w,54))
	draw_colored_polygon(PackedVector2Array([Vector2(-10,-18),Vector2(11,-18),Vector2(0,0)]),PAPER)
	draw_polyline(PackedVector2Array([Vector2(-10,-17),Vector2(0,0),Vector2(11,-17)]),INK,3,true)
	for i in signs.size(): draw_texture_rect(s.art.mark(signs[i]),Rect2(-w/2+11+i*44,-63,40,40),false)
	draw_set_transform(Vector2.ZERO)

## A paper speech bubble that pops open, writes itself out and folds away.
func speech(at:Vector2, text:String, age:float, life:float):
	var k:=pop(age,life)
	if k<=0.02: return
	var f=s.art.TEXT
	var full: Vector2=f.get_multiline_string_size(text,HORIZONTAL_ALIGNMENT_CENTER,250,20)
	var box:=Rect2(Vector2(-full.x/2-15,-full.y-32),full+Vector2(30,18))
	at.x=clampf(at.x,box.size.x/2+8-s.margin.x,1272+s.margin.x-box.size.x/2)
	at.y=maxf(at.y,box.size.y+(158 if at.x>930 else 122))
	draw_set_transform(at,0,Vector2.ONE*k)
	draw_style_box(s.bubble_box(),box)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-17),Vector2(13,-17),Vector2(-2,2)]),PAPER)
	draw_polyline(PackedVector2Array([Vector2(-11,-15),Vector2(-2,2),Vector2(13,-15)]),INK,3,true)
	var shown:=text.left(int(age*46))
	draw_multiline_string(f,box.position+Vector2(15,9+f.get_ascent(20)),shown,HORIZONTAL_ALIGNMENT_CENTER if shown.length()==text.length() else HORIZONTAL_ALIGNMENT_LEFT,250 if full.x>240 else full.x+1,20,-1,INK)
	draw_set_transform(Vector2.ZERO)
