extends Control
## A portrait of a citizen, drawn from the same parts as the citizen on the map.
const Puppet=preload("res://puppet.gd")
const Looks=preload("res://looks.gd")
var person:={}
var ruler                     # a painted figure instead of a citizen
var bare:=false               # no frame, no wall behind
var whole:=false              # head to toe, or head and shoulders
var alive:=false
var puppet=Puppet.new()
var time:=0.0
func _init():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	clip_contents=true
func _ready():
	set_process(alive)
func _process(dt):
	time+=dt
	puppet.tick(dt,time)
	queue_redraw()
func _draw():
	if not bare: draw_style_box(card(true),Rect2(Vector2.ZERO,size))
	if not alive: puppet.tick(1.0,1.0)
	puppet.manner=""
	var tex=ruler if ruler else Looks.of(person)
	var small: float=1.0 if ruler or person.age>=16 else 1.25
	if whole: puppet.draw(self,tex,Vector2(size.x/2,size.y*0.95),size.y*0.88,"me","Idle",1.0)
	elif ruler: puppet.draw(self,tex,Vector2(size.x*0.49,size.y*1.62),size.y*1.55,"me","Idle",1.0)
	else: puppet.draw(self,tex,Vector2(size.x*0.50,size.y*(1.47 if small==1.0 else 1.55)),size.y*(1.34 if small==1.0 else 1.44),"me","Idle",1.0)      # room for a tall hat
	draw_set_transform(Vector2.ZERO)
	if not bare: draw_style_box(card(false),Rect2(Vector2.ZERO,size))

static var cards:={}
static func card(full:bool) -> StyleBoxFlat:
	if not cards.has(full):
		var b:=StyleBoxFlat.new()
		b.bg_color=Color("a9d3bd")
		b.draw_center=full
		b.border_color=Color("442436")
		b.set_border_width_all(4)
		b.set_corner_radius_all(9)
		cards[full]=b
	return cards[full]
