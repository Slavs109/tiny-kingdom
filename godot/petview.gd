extends Control
## An animal that breathes, wags and wears what you gave it, in front of a picture.
const Puppet=preload("res://puppet.gd")
var land: Texture2D
var tex: Callable
var glow: Texture2D
var wear: Array=[]
var pose:="Idle"
var part:=0.7
var tall:=0.8
var young:=0.0
var gone:=""                 # somewhere else: say where
var font: Font
var puppet=Puppet.new()
var time:=0.0
func _ready(): mouse_filter=Control.MOUSE_FILTER_IGNORE
func _process(dt):
	if not is_visible_in_tree(): return
	time+=dt
	puppet.tick(dt,time)
	queue_redraw()
func _draw():
	var from:=Rect2(Vector2.ZERO,land.get_size())
	var sheet: Texture2D=land
	if land is AtlasTexture:
		from=land.region
		sheet=land.atlas
	var high:=from.size.x*size.y/size.x
	if high<=from.size.y: from=Rect2(from.position+Vector2(0,(from.size.y-high)*part),Vector2(from.size.x,high))
	else:
		var wide:=from.size.y*size.x/size.y
		from=Rect2(from.position+Vector2((from.size.x-wide)*0.5,0),Vector2(wide,from.size.y))
	draw_texture_rect_region(sheet,Rect2(Vector2.ZERO,size),from)
	if gone!="":
		draw_string_outline(font,Vector2(0,size.y*0.62),gone,HORIZONTAL_ALIGNMENT_CENTER,size.x,26,8,Color("442436"))
		draw_string(font,Vector2(0,size.y*0.62),gone,HORIZONTAL_ALIGNMENT_CENTER,size.x,26,Color("fff2c9"))
		return
	var at:=Vector2(size.x/2,size.y*0.95)
	var h:=size.y*tall
	draw_texture_rect(glow,Rect2(at-Vector2(h*0.36,h*0.10),Vector2(h*0.72,h*0.19)),false,Color(0.1,0.04,0.1,0.6))
	puppet.wear=wear
	puppet.draw(self,tex.call(pose),at,h,"pet",pose,1.0,Color.WHITE,0,0,young)
