extends Control
## A small painted stage at the top of a page: a place, and a few who stand in it and breathe.
var land: Texture2D
var part:=0.42              # how far down the painting the eye rests
var cast: Array=[]          # [picture, where 0..1, how tall 0..1.2, which way it looks, how high off the ground]
var tint:=Color.WHITE
var lift:=0.0                # how much of the bottom is covered by words
var beat:=0.0

func _process(dt):
	if is_visible_in_tree():
		beat+=dt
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
	draw_texture_rect_region(sheet,Rect2(Vector2.ZERO,size),from,tint)
	for i in cast.size():
		var who: Array=cast[i]
		var tex: Texture2D=who[0]
		var h: float=(size.y-lift)*who[2]
		var w:=h*tex.get_width()/tex.get_height()
		var turn: float=who[3] if who.size()>3 else 1.0
		var up: float=who[4] if who.size()>4 else 0.0
		var alive: bool=turn!=0.0
		var foot:=Vector2(size.x*who[1],size.y*0.97-lift-up)
		if alive: draw_texture_rect(preload("res://art/glow.png"),Rect2(foot-Vector2(w*0.42,h*0.09),Vector2(w*0.84,h*0.17)),false,Color(0.1,0.04,0.1,0.55))
		var breath:=1.0+0.016*sin(beat*2.3+i*1.7) if alive else 1.0
		draw_set_transform(foot,0.012*sin(beat*1.3+i) if alive else 0.0,Vector2((2.0-breath)*(1.0 if turn>=0 else -1.0),breath))
		draw_texture_rect(tex,Rect2(-w/2,-h,w,h),false)
	draw_set_transform(Vector2.ZERO)
