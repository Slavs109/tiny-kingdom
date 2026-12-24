extends Control
## A small painted stage: a place, and a few who stand in it and breathe. Fills a strip on a page or a whole screen.
var land: Texture2D
var part:=0.42              # how far down the painting the eye rests
var cast: Array=[]          # [picture, where 0..1, how tall 0..1.2, which way it looks, how high off the ground]
var tint:=Color.WHITE
var lift:=0.0                # how much of the bottom is covered by words
var speaker:=-1              # the one who talks stands out a little
var fx:=""                   # "ember", "snow" or "both"
var night:=false
var warm:=false              # an old memory
var enter:=1.0               # 0 to 1: they walk in from the sides
var beat:=0.0

func _process(dt):
	if is_visible_in_tree():
		beat+=dt
		if enter<1.0: enter=minf(1.0,enter+dt*1.5)
		queue_redraw()

func _draw():
	var from:=Rect2(Vector2.ZERO,land.get_size())
	var sheet: Texture2D=land
	if land is AtlasTexture:
		from=land.region
		sheet=land.atlas
	var tall:=from.size.x*size.y/size.x
	if tall<=from.size.y:
		from=Rect2(from.position+Vector2(0,(from.size.y-tall)*part),Vector2(from.size.x,tall))
	else:
		var wide:=from.size.y*size.x/size.y
		from=Rect2(from.position+Vector2((from.size.x-wide)*0.5,0),Vector2(wide,from.size.y))
	var air:=tint
	if night: air*=Color(0.52,0.56,0.86)
	if warm: air*=Color(1.0,0.83,0.62)
	draw_texture_rect_region(sheet,Rect2(Vector2.ZERO,size),from,air)
	for i in cast.size():
		var who: Array=cast[i]
		var tex: Texture2D=who[0]
		var h: float=(size.y-lift)*who[2]
		var w:=h*tex.get_width()/tex.get_height()
		var turn: float=who[3] if who.size()>3 else 1.0
		var up: float=who[4] if who.size()>4 else 0.0
		var alive: bool=turn!=0.0
		var foot:=Vector2(size.x*who[1],size.y*0.97-lift-up)
		var talks:=i==speaker
		if enter<1.0:
			var k:=1.0-(1.0-enter)*(1.0-enter)
			foot.x+=(1.0-k)*size.x*(-0.45 if who[1]<0.5 else 0.45)
			foot.y-=absf(sin(enter*18.0+i))*h*0.05*(1.0-enter)
		if alive: draw_texture_rect(preload("res://art/glow.png"),Rect2(foot-Vector2(w*0.42,h*0.09),Vector2(w*0.84,h*0.17)),false,Color(0.1,0.04,0.1,0.55))
		var breath:=1.0+0.016*sin(beat*2.3+i*1.7) if alive else 1.0
		if talks: breath+=0.018*sin(beat*9.0)
		var grow:=1.05 if talks else 1.0
		draw_set_transform(foot,0.012*sin(beat*1.3+i) if alive else 0.0,Vector2((2.0-breath)*(1.0 if turn>=0 else -1.0),breath)*grow)
		var skin:=Color.WHITE if speaker<0 or talks else Color(0.74,0.72,0.80)
		if warm: skin*=Color(1.0,0.90,0.74)
		draw_texture_rect(tex,Rect2(-w/2,-h,w,h),false,skin)
	draw_set_transform(Vector2.ZERO)
	if fx in ["ember","both"]: drift(46,true)
	if fx in ["snow","both"]: drift(80,false)

func drift(n:int, hot:bool):
	for i in n:
		var a:=fmod(i*0.6180339,1.0)
		var b:=fmod(i*0.7548777,1.0)
		var t:=fposmod(beat*(0.05+0.07*b)+a,1.0)
		var x:=fposmod(b*size.x+sin(beat*0.8+i)*26.0+(beat*-30.0 if not hot else 0.0),size.x)
		var y:=size.y*(1.0-t if hot else t)
		var r:=(2.0+3.0*a)*(1.4 if hot else 1.6)
		if hot:
			draw_texture_rect(preload("res://art/glow.png"),Rect2(Vector2(x,y)-Vector2.ONE*r*3,Vector2.ONE*r*6),false,Color(1,0.46,0.12,0.55*(1.0-t)))
			draw_circle(Vector2(x,y),r*0.5,Color(1,0.86,0.5,1.0-t))
		else: draw_circle(Vector2(x,y),r,Color(1,1,1,0.75))
