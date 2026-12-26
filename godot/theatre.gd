extends Node2D
## Draws the whole world on one canvas: the town from above, the wilds, the dungeons and the fights.
## Things are sorted by where their feet are, stand on real shadows and take the light of the place.
const INK=Color("39243c")
const PAPER=Color("fff6dd")
var art=preload("res://art.gd").new()
var puppet=preload("res://puppet.gd").new()
var spatial
const SpatialArt=preload("res://kingdom_3d.gd")
var spatial_art:=true

var town=preload("res://town_map.gd").new()
const Pets=preload("res://pets.gd")
const Estate=preload("res://estate.gd")
const Tasks=preload("res://tasks.gd")
const Rooms=preload("res://rooms.gd")
const VFX=preload("res://vfx_budget.gd")
const NOBODY:=Vector2(-99999,-99999)       # there is no ruler standing in the town
var c
var elapsed:=0.0
var camera:=Vector2(640,360)
var magnify:=1.0
var desired:=1.0
var follow:=true
var center:=Vector2(640,360)
var facing:={}
var going:=false
var dog_run:=false
var reduced_motion:=false
var low:=false:
	set(value):
		low=value
		VFX.trim(bits,low)
var action_time:=0.0
var action:=""
var tool:=""
var target:=Vector2.ZERO
var struck:=false
var hits: Array=[]
var selected:=-1
var speed:=1.0
var margin:=Vector2.ZERO
var light:=0.0
var frame_time:=0.0
var game
var glow:Node2D
var lamps: Array=[]
var bits: Array=[]          # particles: [pos, velocity, life, full life, kind, size, spin]
var marks: Array=[]         # rising words
var shakes:={}
var shake:=0.0
var hold:=0.0
var slow:=0.0              # the last blow of a fight is seen at a third of the speed
var kick:=0.0              # the picture jumps at a heavy blow
var zoomed:=1.0            # how close the fight is watched, and where the eye rests
var gaze:=Vector2(640,430)
var last_fell:=Vector2.INF
var ghosts: Array=[]       # where the ruler was a moment ago, while he dodges
var glide:={}
var guide:={}              # where the goal of the moment is
var parlor:={}             # the building we are looking around in
var iris:=Vector2.INF      # where on the map the light closes
var aim_at:=Vector2.INF    # the camera is on its way there
var drift_v:=Vector2.ZERO  # and slides on a little after a push
var grab:={}               # what the hand from above is holding
var lens:=""               # which layer lies over the town
var stray:={}              # where the pets are off to
var gloom:SubViewport      # the dark, with holes in it where there is light
var gloom_draw:Node2D
var gloom_paper:ColorRect
var sky                    # what has to be readable in the dark
var gloom_rect:Sprite2D
const LENSES:=["mood","food","health","wear","wealth"]
var date:={}               # an evening out, while it lasts
var tale:={}               # the opening scene, while it plays
const TALE=[["The Cinder Queen took every crown there was.",5.6],["You left with a patched shirt and a good stick.",5.6],
	["Then someone small decided you were his.",6.4],["Past the last hill lay a valley nobody had claimed.",6.0]]
var mill_turn:=0.0
var fetch:={}
var inside:=false
var chest:=0.0
var passing:={}             # a walk through a door: see passage()
var base:=Vector2.ZERO
var chamber:=0
var flow:=false             # the fight began where everybody already stood
var linger:=false           # the fight is over, but its last picture stays until the light closes
var banner:=""
var banner_time:=0.0
var glory:=0.0
var ambient:=Color.WHITE
var second:=Vector2.ZERO
var second_run:=false
var was_fight:=false
var smashed:={}
const Champion=preload("res://champion.gd")
const ROOMS={"Cave":"cavern","Dragon lair":"cavern","Dungeon":"crypt","Old keep":"crypt","Buried vault":"crypt","Ruins":"crypt","Lost temple":"temple","Sunken city":"temple","Fey court":"temple"}
const LIGHT={"Volcano":Color(1.0,0.80,0.74),"Blight":Color(0.93,0.79,0.96),"Magic woods":Color(0.96,0.87,1.0),"Swamp":Color(0.84,0.94,0.90),"Desert":Color(1.0,0.96,0.86),"Snowlands":Color(0.90,0.96,1.0),"Mountains":Color(0.90,0.96,1.0)}
const FLOOR=430.0
## Creatures that are not the size of a person.
const BULK={16:0.98,18:1.0,20:0.9,21:1.35,22:0.9,46:1.6}
const NEAR=1.85          # how much closer the side views stand than the town
const YIELD={"oak":"wood","pine":"wood","rocks":"stone","apple":"food","bush":"food"}

## The landscape lies on a sheet of its own behind everything, so that a shader can move its water, leaves and grass.
const SHORES={"Grasslands":[Vector4(0.55,0.355,0.85,0.460),Vector4(),Vector4()],"Forest":[Vector4(),Vector4(0.762,0.46,0.804,0.565),Vector4()],
	"Desert":[Vector4(0.48,0.425,0.83,0.490),Vector4(),Vector4()],"Magic woods":[Vector4(),Vector4(0.605,0.43,0.660,0.61),Vector4()],
	"Islands":[Vector4(0.13,0.475,1.0,0.655),Vector4(0.160,0.39,0.220,0.54),Vector4(0.695,0.315,0.730,0.42)],"Swamp":[Vector4(0.18,0.44,1.0,0.60),Vector4(),Vector4()]}
var land:Node2D
var sheet_of:="?"

func lay(tex:Texture2D, rect:Rect2, tint:=Color.WHITE, from:=Rect2()):
	var real: Texture2D=tex.atlas if tex is AtlasTexture else tex
	if from.size==Vector2.ZERO: from=tex.region if tex is AtlasTexture else Rect2(Vector2.ZERO,tex.get_size())
	RenderingServer.canvas_item_add_texture_rect_region(land.get_canvas_item(),rect,real.get_rid(),from,tint)

func scene_of(key:String):
	var look:=key+str(low)+str(spatial_art)+str(snappedf(wind(),0.25))
	if look==sheet_of: return
	sheet_of=look
	var mat: ShaderMaterial=land.material
	mat.set_shader_parameter("town",key=="town")
	mat.set_shader_parameter("rich",not low)
	mat.set_shader_parameter("earthy",spatial_art and key=="town")
	mat.set_shader_parameter("gale",clampf(snappedf(wind(),0.25),0.75,1.75))
	if key!="town":
		var tex=art.backdrop(key)
		var f:=Vector4(0,0,1,1)
		if tex is AtlasTexture:
			var whole: Vector2=tex.atlas.get_size()
			f=Vector4(tex.region.position.x/whole.x,tex.region.position.y/whole.y,tex.region.size.x/whole.x,tex.region.size.y/whole.y)
		var shore: Array=SHORES.get(key,[Vector4(),Vector4(),Vector4()])
		mat.set_shader_parameter("frame",f)
		mat.set_shader_parameter("pool",shore[0])
		mat.set_shader_parameter("fall_a",shore[1])
		mat.set_shader_parameter("fall_b",shore[2])
		mat.set_shader_parameter("hot",key=="Volcano")

func _ready():
	spatial=SpatialArt.new()
	add_child(spatial)
	land=Node2D.new()
	land.show_behind_parent=true
	land.material=ShaderMaterial.new()
	land.material.shader=preload("res://land.gdshader")
	add_child(land)
	glow=Node2D.new()
	var add:=CanvasItemMaterial.new()
	add.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	glow.material=add
	glow.z_index=1
	add_child(glow)
	glow.draw.connect(draw_lamps)
	gloom=SubViewport.new()
	gloom.size=Vector2i(320,180)
	gloom.transparent_bg=false
	gloom.disable_3d=true
	gloom.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(gloom)
	gloom_paper=ColorRect.new()
	gloom_paper.size=Vector2(320,180)
	gloom.add_child(gloom_paper)
	gloom_draw=Node2D.new()
	gloom_draw.material=add
	gloom.add_child(gloom_draw)
	gloom_draw.draw.connect(draw_gloom)
	gloom_rect=Sprite2D.new()
	gloom_rect.texture=gloom.get_texture()
	gloom_rect.centered=false
	var times:=CanvasItemMaterial.new()
	times.blend_mode=CanvasItemMaterial.BLEND_MODE_MUL
	gloom_rect.material=times
	gloom_rect.visible=false
	add_child(gloom_rect)
	sky=preload("res://sky.gd").new()
	sky.s=self
	sky.z_index=2
	add_child(sky)

func over() -> bool:
	return c!=null and not c.battle.active and not linger and c.world.place==0 and date.is_empty() and parlor.is_empty()

func ground(at:Vector2) -> Vector2:
	return (at-center)/magnify+camera

func to_screen(at:Vector2) -> Vector2:
	return (at-camera)*magnify+center

func fit() -> float:
	return maxf((1280+margin.x*2)/town.SIZE.x,(720+margin.y*2)/town.SIZE.y)

func reset(world):
	c=world
	facing.clear()
	puppet.forget()
	bits.clear()
	marks.clear()
	fetch={}
	tale={}
	date={}
	parlor={}
	grab={}
	stray={}
	aim_at=Vector2.INF
	drift_v=Vector2.ZERO
	iris=Vector2.INF
	guide={}
	inside=false
	flow=false
	linger=false
	passing={}
	scale=Vector2.ONE
	position=base
	if c:
		chamber=clampi(c.world.regions[c.world.place].depth,0,2)
		inside=c.battle.active and indoors()
	smashed.clear()
	hits.clear()
	action_time=0
	light=0
	follow=true
	banner_time=0
	was_fight=false
	if c:
		town.reset(c)
		home_view()
		second=c.player.dog+Vector2(-60,20)
	else:
		camera=center
		magnify=1

func home_view():
	follow=true
	if over():
		desired=1.45 if c.town.bare else 1.35
		magnify=desired
		follow=false
		camera=clamp_view(Vector2(1240,1040))
	else:
		desired=1.0
		magnify=1.0
		camera=center

func clamp_view(at:Vector2) -> Vector2:
	var half:=(Vector2(640,360)+margin)/magnify
	return Vector2(clampf(at.x,minf(half.x,town.SIZE.x/2),maxf(town.SIZE.x-half.x,town.SIZE.x/2)),clampf(at.y,minf(half.y-60/magnify,town.SIZE.y/2),maxf(town.SIZE.y-half.y+90/magnify,town.SIZE.y/2)))

func bounds() -> Rect2:
	return Rect2(Vector2(50,130),town.SIZE-Vector2(100,170)) if over() else Rect2(Vector2(70,FLOOR+18),Vector2(1140,150))

## ---- what happens over time

func look(key, dx:float):
	if absf(dx)>3:
		facing[key]=signf(dx)

func perform(pose:String, with:String, seconds:float, at:Vector2):
	action=pose
	tool=with
	action_time=seconds
	target=at
	struck=false

## The light closes around somebody, the scene changes in the dark, and it opens again around them.
const CLOSE:=0.62
const OPEN:=0.80
func passage(then:Callable, title:="", way:=""):
	if not passing.is_empty():
		return
	passing={"t":0.0,"then":then,"title":title,"way":way,"hold":0.85 if title!="" else 0.18,"done":false,"at":middle()}

## Where to look: the ruler's chest, on screen.
func middle() -> Vector2:
	if c==null or not date.is_empty():
		return center
	if c.battle.active or linger:
		return (c.battle.fighters[0].at if c.battle.fighters else center)-Vector2(0,56)
	if iris!=Vector2.INF and over(): return to_screen(iris)
	if over() or not parlor.is_empty(): return center
	return c.player.pos-Vector2(0,62)

## The hour as a running number, so that light changes with the minutes and not in jumps.
func clock() -> float:
	return fposmod(c.town.hour+(clampf(game.clock/game.HOUR,0,1) if game else 0.0),24.0)

## 0 by day, 1 in the small hours.
func dusk() -> float:
	var h:=clock()
	if h>=6.5 and h<17.5: return 0.0
	if h>=17.5 and h<21.0: return smoothstep(17.5,21.0,h)
	if h>=4.0 and h<6.5: return 1.0-smoothstep(4.0,6.5,h)
	return 1.0

func fly_to(at:Vector2, close:=0.0):
	aim_at=at
	drift_v=Vector2.ZERO
	if close>0: desired=close

func rng_f(a:float, b:float) -> float:
	return randf_range(a,b)

## Something was made or earned: its picture hops up, with how many.
var prizes: Array=[]
func reward(what:String, n:int, at:Vector2):
	prizes.append([what,n,at,0.0])
	if game: game.sound.cue("pop",0.7)

func ease_in(k:float) -> float:
	return k*k*(3-2*k)

## 0 open, 1 closed.
func cover() -> float:
	if passing.is_empty():
		return 0.0
	if passing.t<CLOSE:
		return ease_in(passing.t/CLOSE)
	if passing.t<CLOSE+passing.hold:
		return 1.0
	return 1.0-ease_in(clampf((passing.t-CLOSE-passing.hold)/OPEN,0,1))

func pass_on(dt:float):
	follow_fight(dt)
	if passing.is_empty():
		view_from(1.0,center)
		return
	passing.t+=dt
	if passing.t>=CLOSE and not passing.done:
		passing.done=true
		passing.way=""
		if passing.then.is_valid():
			passing.then.call()
	if passing.t<CLOSE or passing.done:
		var to:=middle()
		passing.at=to if passing.t>=CLOSE else passing.at.lerp(to,1-exp(-8*dt))
	if passing.t>=CLOSE+passing.hold+OPEN:
		passing={}
		view_from(1.0,center)
		return
	# Lean in while it closes, settle back while it opens.
	var z:=1.0+0.34*cover() if passing.t<CLOSE else (1.0 if passing.t<CLOSE+passing.hold else 1.0+0.22*cover())
	view_from(z,passing.at)

## The camera of a fight: close when it is one against one, wide when armies meet, always on the ruler and his nearest trouble.
func follow_fight(dt:float):
	var want:=1.0
	var to:=Vector2(640,430)
	if c and c.battle.active and c.battle.fighters and (c.battle.time>0.5 or flow):
		var me: Vector2=c.battle.fighters[0].at
		var from:=me.x
		var till:=me.x
		var near:=Vector2.INF
		for f in c.battle.fighters:
			if f.hp<=0 or f.side==0: continue
			from=minf(from,f.at.x)
			till=maxf(till,f.at.x)
			if near==Vector2.INF or f.at.distance_to(me)<near.distance_to(me): near=f.at
		want=clampf(930.0/(till-from+470.0),1.0,1.26)
		to=me*0.6+(near if near!=Vector2.INF else me)*0.4-Vector2(0,60)
		if c.battle.fighters[0].has("ending") and last_fell!=Vector2.INF:
			want=1.36
			to=last_fell*0.6+me*0.4-Vector2(0,60)
	zoomed=lerpf(zoomed,want,1-exp(-(3.0 if want>1.3 else 1.8)*dt))
	if absf(zoomed-1.0)<0.001: zoomed=1.0
	gaze=gaze.lerp(to,1-exp(-3.2*dt))

func view_from(z:float, at:Vector2):
	var near:=1.0 if reduced_motion else zoomed+kick
	var eye:=center
	if near>1.0005:
		eye=((center-gaze*near)/(1.0-near)).clamp(-margin,center*2+margin)
	scale=Vector2.ONE*z*near
	position=base+eye*(1-near)*z+at*(1-z)

## How fast the battle is reckoned right now.
func pace() -> float:
	return 0.30 if slow>0 else 1.0

func draw_passage():
	var k:=cover()
	var at: Vector2=passing.at
	var far:=center.length()+margin.length()+240
	var hole:=far*pow(1.0-k,1.7)
	var dark:=Color(0.09,0.045,0.10)
	if hole<4:
		draw_rect(Rect2(-margin-Vector2(60,60),Vector2(1280,720)+margin*2+Vector2(120,120)),dark)
	else:
		var wide:=far*2.4
		draw_arc(at,hole+wide/2,0,TAU,72,dark,wide)
		for i in 7:                      # a soft edge, warm on the inside
			draw_arc(at,hole-5-i*9,0,TAU,72,Color(dark.lerp(Color(0.55,0.24,0.10),i/9.0),0.62-i*0.085),10.5)
	if passing.title!="" and passing.t>CLOSE:
		var t: float=passing.t-CLOSE
		var a:=clampf(t/0.3,0,1)*clampf((passing.hold+0.25-t)/0.3,0,1)
		var w: float=art.TITLE.get_string_size(passing.title,HORIZONTAL_ALIGNMENT_LEFT,-1,54).x
		word(passing.title,Vector2(640-w/2,372-10*(1-a)),54,Color("ffe6a0"),a)
		draw_line(Vector2(640-w*0.5*a,396),Vector2(640+w*0.5*a,396),Color(0.88,0.62,0.26,a),4,true)

func shout(text:String):
	banner=text
	banner_time=2.4

func cheer(at:Vector2, n:=26):
	for i in n:
		bit(at+Vector2(0,-60),Vector2(randf_range(-210,210),randf_range(-330,-90)),randf_range(0.8,1.6),"paper",randf_range(5,10))

func shout_small(text:String, at:Vector2):
	rise(text,at+Vector2(-90,-140),Color("ffd23f"),42)

func bit(at:Vector2, v:Vector2, life:float, kind:String, size:=8.0):
	add_bit([at,v,life,life,kind,size,randf()*6.0])

## One admission path for all particles, including authored paper effects.
func add_bit(particle:Array):
	VFX.push(bits,particle,low)

## What the ruler just said, in a bubble of their own.
var own_line:=["",99.0]
func voice(text:String):
	own_line=[text,0.0]

func rise(text:String, at:Vector2, color:=PAPER, size:=26):
	marks.append([text,at,0.0,color,size])

func tick(dt:float, destination:Vector2, frozen:bool):
	if hold>0:                 # the blow lands: the whole picture catches its breath
		hold-=dt
		dt*=0.06
	elif slow>0:
		slow-=dt
		dt*=0.42
	kick=maxf(0,kick-dt*0.5)
	elapsed+=dt
	puppet.tick(dt,elapsed)
	banner_time=maxf(0,banner_time-dt)
	glory=maxf(0,glory-dt)
	shake=move_toward(shake,0,dt*26)
	pass_on(dt)
	frame_time+=dt
	if frozen and frame_time<0.066:
		return
	frame_time=0
	if not tale.is_empty():
		tale.t+=dt
		if tale.t>=TALE[tale.n][1] and game and not tale.get("over",false): game.next_picture()
		queue_redraw()
		glow.queue_redraw()
		return
	if not date.is_empty():
		date.t+=dt
		date.warm=maxf(0,date.warm-dt)
		drift(dt)
		queue_redraw()
		glow.queue_redraw()
		return
	mill_turn+=dt*0.62*wind()
	drift(dt)
	own_line[1]+=dt
	if c==null:
		queue_redraw()
		return
	var fight: bool=c.battle.active or linger
	if fight and not was_fight:
		puppet.forget_soldiers()
		glide.clear()
		ghosts.clear()
		last_fell=Vector2.INF
		slow=0
		shout({"Boss":c.battle.fighters.filter(func(f):return f.side==1)[0].name if c.battle.kind=="Boss" else "","Nemesis":"Corvin Vale","Ember":"The Cinder Queen","Siege":"Siege!","Ambush":"Ambush!","Civil war":"For the crown!","Patrol":"A patrol!","Duel":c.combat.enemy+"!","Raid":"To the gate!","Tale":c.battle.fighters.filter(func(f):return f.side==1)[0].name if c.battle.kind=="Tale" else ""}.get(c.battle.kind,"Chamber %d"%(c.world.regions[c.world.place].depth+1)))
	was_fight=fight
	if fight:
		read_battle()
	elif not frozen:
		if over():
			going=false
			by_hand(dt)
			wander(dt)
			Tasks.settle(c,town)
			town.held=grab.get("i",-1) if grab.get("kind","")=="person" else -1
			town.tick(dt,c,speed,selected,NOBODY)
			for two in town.pairs:
				var a: Vector2=town.folk[two[0]].at
				if two[2]>2: bit(a+Vector2(0,-70),Vector2(0,-60),1.0,"heart",13)
			town.pairs.clear()
		elif parlor.is_empty(): walk(dt,destination)
	light=move_toward(light,dusk()*0.86,dt*0.6)
	if not parlor.is_empty() and not frozen: Rooms.tick(parlor,dt,c,self)
	for i in range(prizes.size()-1,-1,-1):
		prizes[i][3]+=dt
		if prizes[i][3]>1.7: prizes.remove_at(i)
	if over():
		var aim: float=desired
		if selected>=0 and selected<town.folk.size():
			aim=2.1
			camera=camera.lerp(town.folk[selected].at-Vector2(0,34),1-exp(-5.5*dt))
			aim_at=Vector2.INF
		elif aim_at!=Vector2.INF:
			camera=camera.lerp(aim_at,1-exp(-4.5*dt))
			if camera.distance_to(clamp_view(aim_at))<4: aim_at=Vector2.INF
		elif drift_v!=Vector2.ZERO:
			camera+=drift_v*dt
			drift_v=drift_v*exp(-4.2*dt)
			if drift_v.length()<8: drift_v=Vector2.ZERO
		magnify=lerpf(magnify,clampf(aim,fit(),2.4),1-exp(-5*dt))
		camera=clamp_view(camera)
	else:
		magnify=lerpf(magnify,1.0,1-exp(-6*dt))
		camera=camera.lerp(center,1-exp(-6*dt))
	queue_redraw()
	glow.queue_redraw()
	shade_night()

## Chopping, mining and mending done by nobody anyone can see.
func by_hand(dt:float):
	if action_time<=0: return
	var beat:=fmod(action_time,0.62)
	action_time=maxf(0,action_time-dt)
	if tool in ["axe","pick","hammer","basket","rod"] and beat>0.26 and beat-dt<=0.26: blow()

## The pets have the run of the place. They look for children, warm stones and people with bread.
func wander(dt:float):
	var p: Dictionary=c.player
	var asleep: bool=c.town.hour>=22 or c.town.hour<6
	for who in ["dog","friend"]:
		if who=="friend" and friend()=="": continue
		var at: Vector2=p.dog if who=="dog" else second
		var s: Dictionary=stray.get(who,{"to":at,"wait":1.0,"run":false})
		stray[who]=s
		var pace:=74.0
		if who=="dog" and not fetch.is_empty():
			if fetch.stage=="throw": p.pos=p.dog+Vector2(-66*facing.get("dog",1.0),6)
			s.to=play_fetch(dt)
			s.wait=0.0
			pace=290.0
		elif s.wait>0:
			s.wait-=dt
			if s.wait<=0:
				var to: Vector2=town.FIRE+Vector2(randf_range(-90,90),randf_range(20,60))
				if not asleep and town.folk.size()>0 and randf()<0.75:
					var f: Dictionary=town.folk[randi()%town.folk.size()]
					if not f.inside: to=f.at+Vector2(randf_range(-60,60),randf_range(6,24))
				s.to=town.opening(to)
				s.run=randf()<0.3
		if not at.is_finite() or at.x<30 or at.y<110: at=town.FIRE+Vector2(60,40)
		var on: bool=at.distance_to(s.to)>5
		if on:
			look(who,s.to.x-at.x)
			at=town.clear(at.move_toward(s.to,dt*pace*(1.9 if s.run else 1.0)),8.0)
			s["stuck"]=s.get("stuck",0.0)+dt
			if s.stuck>14: 
				s.to=at
				s.stuck=0.0
		elif s.wait<=0 and fetch.is_empty():
			s["stuck"]=0.0
			s.wait=randf_range(8,16) if asleep else randf_range(2.5,8)
		if who=="dog":
			p.dog=at
			dog_run=on
		else:
			second=at
			second_run=on

func walk(dt:float, destination:Vector2):
	var p: Dictionary=c.player
	var foot: Vector2=p.pos
	going=foot.distance_to(destination)>2 and action_time<=0
	if going:
		p.pos=foot.move_toward(destination,((230 if p.mount else 150) if over() else (330 if p.mount else 215))*dt)
		look("ruler",destination.x-foot.x)
		p.pos=town.clear(p.pos) if over() else around(p.pos)
	if action_time>0:
		var beat:=fmod(action_time,0.62)
		action_time=maxf(0,action_time-dt)
		if tool in ["axe","pick","hammer","basket","rod"]:
			look("ruler",target.x-p.pos.x)
			if beat>0.26 and beat-dt<=0.26:
				blow()
	companions(dt)

## Jars and the chest are in the way too.
func around(at:Vector2) -> Vector2:
	if not inside or c.battle.active:
		return at
	var things: Array=[]
	for i in 4:
		if not smashed.has(i): things.append([Vector2(470+i*106,470+i%2*84),Vector2(38,17)])
	if c.world.regions[c.world.place].cleared: things.append([Vector2(905,506),Vector2(74,22)])
	for t in things:
		var k: Vector2=(at-t[0])/t[1]
		if k.length()<1.0:
			at=t[0]+(k.normalized() if k.length()>0.01 else Vector2(0,1))*t[1]
	var box:=bounds()
	return at.clamp(box.position,box.end)

## What is underfoot, by ear.
func surface(at:Vector2) -> String:
	if c.world.place:
		if inside: return "step_stone"
		var biome: String=c.world.regions[c.world.place].biome
		return "step_snow" if biome=="Snowlands" else ("step" if biome in ["Desert","Volcano","Blight"] else "step_grass")
	if town.lift(at)>2.0: return "step_wood"
	if ((at-Vector2(1280,930))/Vector2(170,86)).length()<1.0 and c.town.buildings.size()>=3: return "step_stone"
	if c.town.season=="Winter": return "step_snow"
	return "step" if town.road_near(at,34) else "step_grass"

## A small scuff where the foot came down.
func tread():
	if low: return
	var under:=surface(c.player.pos)
	if under in ["step_wood","step_stone"]: return
	var k:=0.62 if over() else 1.0
	var at: Vector2=c.player.pos+Vector2(-8*facing.get("ruler",1.0),0)*k
	bit(at,Vector2(-26*facing.get("ruler",1.0),-10)*k,0.32,"dust",(9 if under=="step_grass" else 14)*k)

## The tool lands: chips fly, the tree shudders.
func blow():
	if not game:
		return
	var kind: String={"axe":"wood","pick":"stone","basket":"leaf","hammer":"dust"}.get(tool,"dust")
	if tool=="rod":
		add_bit([target,Vector2.ZERO,0.5,0.5,"ring",54.0,0.0])
		return
	shakes[target]=elapsed
	var at:=target+Vector2(0,-34)
	for i in 7:
		bit(at,Vector2(randf_range(-150,150),randf_range(-230,-60)),randf_range(0.35,0.7),kind,randf_range(5,10))
	if tool in ["axe","pick","hammer"]:
		hold=0.055
		shake=maxf(shake,2.2)
	game.buzz(26 if tool!="basket" else 12,0.55 if tool!="basket" else 0.25)
	game.sound.cue({"axe":"chop","pick":"pick","basket":"food","hammer":"build"}.get(tool,"wood"))

func companions(dt:float):
	var p: Dictionary=c.player
	var side: float=facing.get("ruler",1.0)
	var near: float=0.62 if over() else 1.0
	var seek: Vector2=p.pos+Vector2(-76*side,14)*near
	var pace:=262.0*(0.78 if over() else 1.0)
	if not fetch.is_empty():
		seek=play_fetch(dt)
		pace=360.0*near
	elif p.dante=="Sleeping" and not going and p.pos.distance_to(p.dog)<200:
		seek=p.dog
	dog_run=p.dog.distance_to(seek)>6
	if dog_run:
		look("dog",seek.x-p.dog.x)
		p.dog=p.dog.move_toward(seek,dt*minf(pace*(1.4 if p.mount else 1.0),maxf(80,p.dog.distance_to(seek)*4)))
		if over() and p.dog.distance_to(p.pos)<230: p.dog=town.clear(p.dog,8.0)
	elif fetch.is_empty():
		facing["dog"]=side
	var other:=friend()
	if other!="":
		var to: Vector2=p.pos+Vector2(-134*side,-16)*near
		second_run=second.distance_to(to)>8
		if second_run:
			look("friend",to.x-second.x)
			second=second.move_toward(to,dt*minf(250,maxf(70,second.distance_to(to)*3)))
			if over() and second.distance_to(p.pos)<260: second=town.clear(second,9.0)

func friend() -> String:
	var all:=Pets.party(c)
	return all[1] if all.size()>1 else ""

## Throw, chase, grab, bring back, wag. Each part ends where the next begins.
func play_fetch(dt:float) -> Vector2:
	fetch.t+=dt
	var p: Dictionary=c.player
	match fetch.stage:
		"throw":
			if fetch.t>0.34:
				fetch.stage="fly"
				fetch.t=0.0
				fetch.from=p.pos+Vector2(20*facing.get("ruler",1.0),-50)
				if game: game.sound.cue("arrow")
			return p.dog
		"fly":
			var k:=minf(1.0,fetch.t/0.85)
			fetch.ball=fetch.from.lerp(fetch.to,k)-Vector2(0,sin(k*PI)*150)
			if k>=1.0:
				fetch.stage="roll"
				fetch.t=0.0
				for i in 5: bit(fetch.to,Vector2(randf_range(-70,70),randf_range(-80,-20)),0.4,"dust",8)
			return fetch.to if fetch.t>0.12 else p.dog
		"roll":
			fetch.ball=fetch.to-Vector2(0,absf(sin(fetch.t*9))*22*exp(-fetch.t*3))
			if p.dog.distance_to(fetch.to)<9 or fetch.t>2.6:      # something in the way: he reaches for it
				fetch.stage="back"
				fetch.t=0.0
				if game: game.sound.cue("bark")
			return fetch.to
		"back":
			var goal: Vector2=p.pos+Vector2((38 if over() else 56)*facing.get("ruler",1.0),8)
			fetch.ball=p.dog+Vector2(26*facing.get("dog",1.0),-24)*dog_size()/85.0*(1.0 if over() else NEAR)
			if p.dog.distance_to(goal)<9 or fetch.t>2.6:
				fetch.stage="wag"
				fetch.t=0.0
				if game: game.sound.cue("achievement")
				rise("Bond +5",p.dog+Vector2(-40,-84),Color("ff9fb4"),28)
				for i in 9: bit(p.dog+Vector2(randf_range(-26,26),-46),Vector2(randf_range(-40,40),randf_range(-120,-60)),randf_range(0.9,1.5),"heart",randf_range(13,21))
			return goal
		"wag":
			fetch.ball=p.dog+Vector2(34*facing.get("dog",1.0),-6)
			if fetch.t>1.7:
				fetch={}
			return p.dog
	fetch={}
	return p.dog

func start_fetch():
	var side: float=facing.get("ruler",1.0)
	var box:=bounds()
	if not box.has_point(c.player.pos+Vector2((180 if over() else 270)*side,20)):
		side=-side
	facing["ruler"]=side
	fetch={"stage":"throw","t":0.0,"from":c.player.pos,"to":(c.player.pos+Vector2((180 if over() else 270)*side,26)).clamp(box.position,box.end),"ball":c.player.pos}
	perform("Working","ball",0.62,c.player.pos+Vector2(100*side,0))
	follow=true

func start_treat(name:String):
	perform("Working","bone",0.6,c.player.pos+Vector2(60,0))
	var at: Vector2=c.player.dog if name=="Dante" else second
	rise("Bond +5",at+Vector2(-40,-84),Color("ff9fb4"),28)
	for i in 8: bit(at+Vector2(randf_range(-22,22),-46),Vector2(randf_range(-40,40),randf_range(-120,-60)),randf_range(0.9,1.5),"heart",randf_range(13,20))

func dog_size() -> float:
	return town.ADULT*Pets.BESIDE.Dante*Pets.SCALE[Pets.stage(c,"Dante")]

func drift(dt:float):
	for i in range(bits.size()-1,-1,-1):
		var b: Array=bits[i]
		b[2]-=dt
		if b[2]<=0:
			bits.remove_at(i)
			continue
		b[0]+=b[1]*dt
		if VFX.essential(b[4]): continue
		match b[4]:
			"heart","ember","smoke","note": b[1].x+=sin(elapsed*5+b[6])*40*dt
			"dust": b[1]*=1-4*dt
			"spark","star": b[1]*=1-2.5*dt
			_: b[1].y+=620*dt
	for i in range(marks.size()-1,-1,-1):
		marks[i][2]+=dt*(1.9 if c and c.battle.active and marks[i][0].begins_with("-") else 1.0)
		if marks[i][2]>1.5:
			marks.remove_at(i)

var bolts: Array=[]
func read_battle():
	var me: Dictionary=c.battle.fighters[0]
	for e in c.battle.events:
		var at: Vector2=e[1]
		match e[0]:
			"hit":
				if e[4]: spell("explosion",at+Vector2(0,-62),92.0,0.24)
				var mine: bool=e[6]==me.id
				var big: bool=e[4]
				var way: Vector2=e[5] if e[5]!=Vector2.ZERO else Vector2(1 if e[3] else -1,0)
				var spot:=at+Vector2(0,-46)
				rise("-%d"%e[2],at+Vector2(randf_range(-40,30)+way.x*24,-92-randf()*40),Color("ff9a86") if e[3]==0 else (Color("ffd23f") if big else Color("fff0b0")),44 if big else 29)
				add_bit([spot,Vector2.ZERO,0.20,0.20,"flash",134.0 if big else 78.0,randf()*3])
				for i in (13 if big else 7): bit(spot,way*randf_range(120,520 if big else 330)+Vector2(randf_range(-70,70),randf_range(-250,70)),randf_range(0.18,0.42),"spark",randf_range(4,9))
				if big:
					add_bit([spot,Vector2.ZERO,0.32,0.32,"ring",125.0,0.0])
					for i in 6: bit(at,way*randf_range(60,240)+Vector2(0,randf_range(-50,-5)),randf_range(0.35,0.7),"dust",randf_range(12,22))
					kick=maxf(kick,0.045)
				shake=maxf(shake,11.0 if big and (mine or e[3]==1) else (6.0 if mine else 3.0))
				hold=maxf(hold,0.10 if big else 0.04)
				if game:
					game.sound.cue("hitbig" if big else "hit",0.55 if big else 0.42)
					if mine or big: game.buzz(60 if mine and big else (38 if big else 24),0.95 if big else 0.45)
			"block":
				for i in 9: bit(at+Vector2(0,-50),Vector2(randf_range(-240,240),randf_range(-240,20)),randf_range(0.15,0.32),"spark",randf_range(4,7))
				rise("Blocked",at+Vector2(-34,-108),Color("cfe6ff"),24)
				shake=maxf(shake,4)
				if game:
					game.buzz(26,0.5)
					game.sound.cue("block",0.7)
			"parry":
				spell("sparkles",at-Vector2(0,60),130.0,0.45)
				add_bit([at+Vector2(0,-52),Vector2.ZERO,0.42,0.42,"ring",190.0,0.0])
				add_bit([at+Vector2(0,-52),Vector2.ZERO,0.18,0.18,"flash",112.0,1.0])
				for i in 18: bit(at+Vector2(0,-52),Vector2.from_angle(randf()*TAU)*randf_range(160,480),randf_range(0.25,0.5),"spark",randf_range(5,9))
				rise("Perfect block!",at+Vector2(-86,-124),Color("9fe8ff"),36)
				hold=maxf(hold,0.12)
				slow=maxf(slow,0.34)
				kick=maxf(kick,0.06)
				shake=maxf(shake,7)
				if game:
					game.buzz(70,1.0)
					game.sound.cue("parry",0.8)
			"miss":
				rise("Missed",at+Vector2(-30,-104),Color(1,0.95,0.84,0.9),23)
			"quake":
				shake=maxf(shake,13)
				kick=maxf(kick,0.05)
				hold=maxf(hold,0.06)
				add_bit([at,Vector2.ZERO,0.45,0.45,"wave",e[2]*1.35,0.0])
				for i in 18:
					var out:=Vector2.from_angle(i/18.0*TAU)*Vector2(1,0.42)
					bit(at+out*e[2]*0.6,out*randf_range(120,260)-Vector2(0,30),randf_range(0.4,0.8),"dust",randf_range(16,30))
				for i in 7: bit(at+Vector2(randf_range(-50,50),-4),Vector2(randf_range(-150,150),randf_range(-380,-160)),randf_range(0.5,0.9),"stone",randf_range(8,16))
				if game: game.buzz(80,1.0)
			"meteor":
				spell("explosion",at-Vector2(0,34),230.0,0.45)
				shake=maxf(shake,9)
				add_bit([at,Vector2.ZERO,0.45,0.45,"wave",e[2]*1.3,0.0])
				add_bit([at-Vector2(0,20),Vector2.ZERO,0.26,0.26,"flash",170.0,2.0])
				for i in 15: bit(at+Vector2(randf_range(-40,40),-8),Vector2(randf_range(-190,190),randf_range(-330,-70)),randf_range(0.4,0.9),"ember",randf_range(9,20))
				for i in 4: bit(at,Vector2(randf_range(-60,60),randf_range(-90,-30)),randf_range(0.7,1.2),"smoke",randf_range(20,34))
			"splash":
				if e[2]:
					for i in (14 if e[3] else 8): bit(at,Vector2(randf_range(-210,210),randf_range(-230,120)),randf_range(0.25,0.6),"star" if e[3] else "ember",randf_range(7,14))
					add_bit([at,Vector2.ZERO,0.28,0.28,"ring",110.0 if e[3] else 72.0,0.0])
			"whirl":
				add_bit([at-Vector2(0,40),Vector2.ZERO,0.5,0.5,"wave",210.0,0.0])
				shout_small("Royal fury!" if not b_duel() else "Fury!",at)
				hold=maxf(hold,0.08)
				if game:
					game.sound.cue("spell",0.8)
					game.buzz(70,1.0)
			"fall":
				last_fell=at
				for i in 6: bit(at+Vector2(randf_range(-22,22),-30),Vector2(randf_range(-130,130),randf_range(-190,-40)),randf_range(0.4,0.8),"smoke",randf_range(10,18))
			"end":
				slow=0.75
				hold=maxf(hold,0.14)
				kick=0.08
			"cast":
				spell("magic_orb",at-Vector2(0,62),120.0,0.6)
				for i in 14: bit(at+Vector2(randf_range(-30,30),0),Vector2(randf_range(-20,20),randf_range(-210,-90)),randf_range(0.5,0.9),"star",randf_range(8,15))
			"heal":
				spell("holy_cross",at-Vector2(0,56),130.0,0.8)
				if game: game.sound.cue("heal",0.6)
				for i in 12: bit(at+Vector2(randf_range(-32,32),-30),Vector2(randf_range(-20,20),randf_range(-120,-50)),randf_range(0.7,1.2),"heart",randf_range(12,18))
			"dust","push":
				for i in 8: bit(at+Vector2(randf_range(-20,20),-4),Vector2(randf_range(-150,60),randf_range(-40,-5)),randf_range(0.35,0.7),"dust",randf_range(10,20))
			"fire":
				spell("explosion",at-Vector2(0,40),150.0,0.45)
				if game: game.sound.cue("fire",0.55)
				for i in 16: bit(at+Vector2(randf_range(-26,26),-10),Vector2(randf_range(-30,30),randf_range(-190,-60)),randf_range(0.4,0.9),"ember",randf_range(8,17))
			"frost":
				spell("ice_burst",at-Vector2(0,44),160.0,0.8)
				for i in 16: bit(at+Vector2(randf_range(-30,30),randf_range(-80,0)),Vector2(randf_range(-60,60),randf_range(-90,20)),randf_range(0.4,0.9),"star",randf_range(6,12))
				add_bit([at-Vector2(0,40),Vector2.ZERO,0.4,0.4,"ring",120.0,0.0])
				if game: game.sound.cue("frost",0.8)
				rise("Frozen",at+Vector2(-34,-110),Color("a8ecff"),28)
			"bolt":
				spell("lightning",at-Vector2(0,70),190.0,0.4)
				bolts.append([at,elapsed])
				if game: game.sound.cue("bolt",0.6)
				add_bit([at-Vector2(0,30),Vector2.ZERO,0.22,0.22,"flash",150.0,1.0])
				shake=maxf(shake,8)
			"burst":
				add_bit([at+Vector2(0,-40),Vector2.ZERO,0.3,0.3,"ring",130.0,0.0])
			"ward":
				add_bit([at+Vector2(0,-50),Vector2.ZERO,0.8,0.8,"ring",170.0,0.0])
			"stun":
				rise("?!",at+Vector2(-12,-112),Color("ffe27a"),34)
			"cheer":
				cheer(at,14)
			"shout":
				rise(str(e[2])+"!",at+Vector2(-40,-92),Color("ffe9a8"),30)
			"leap":
				for i in 6: bit(at,Vector2(randf_range(-60,60),randf_range(-60,-10)),0.5,"dust",12)
	c.battle.events.clear()

## A painted effect of the paper-craft pack: jumps up, holds, fades. Does nothing in the painted look.
func spell(name:String, at:Vector2, size:float, life:=0.4):
	if Paper.on: add_bit([at,Vector2.ZERO,life,life,"fx:"+name,size,0.0])

## ---- drawing

func sprite(tex, at:Vector2, size:Vector2, tilt:=0.0, tint:=Color.WHITE, flip:=1.0):
	draw_set_transform(at,tilt,Vector2(flip,1))
	draw_texture_rect(tex,Rect2(Vector2(-size.x/2,-size.y),size),false,tint)
	draw_set_transform(Vector2.ZERO)

func shade(at:Vector2, w:float, k:=0.42):
	# Soft, darkest right under the feet, leaning a little away from the sun.
	draw_texture_rect(art.GLOW,Rect2(at-Vector2(w*0.92,w*0.30),Vector2(w*2.05,w*0.66)),false,Color(0.09,0.04,0.10,k))
	draw_texture_rect(art.GLOW,Rect2(at-Vector2(w*0.55,w*0.17),Vector2(w*1.1,w*0.34)),false,Color(0.09,0.04,0.10,k))

func word(s:String, point:Vector2, size:int, color:=Color("fff3ce"), alpha:=1.0):
	var f=art.TITLE
	draw_string_outline(f,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,7,Color(0.2,0.1,0.17,alpha))
	draw_string(f,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(color,alpha))

func lamp(at:Vector2, size:float, color:Color):
	lamps.append([at,size,color])

func draw_lamps():
	# Lamps are added on top of everything, so the closing dark has to put them out itself.
	var hole:=INF
	if not passing.is_empty():
		hole=(center.length()+margin.length()+240)*pow(1.0-cover(),1.7)
	for l in lamps:
		if hole<INF:
			var lit:=clampf((hole-l[0].distance_to(passing.at))/70.0,0,1)
			if lit<=0: continue
			l[2].a*=lit
			l[1]=minf(l[1],maxf(8,hole-l[0].distance_to(passing.at)))
		glow.draw_texture_rect(art.GLOW,Rect2(l[0]-Vector2.ONE*l[1],Vector2.ONE*l[1]*2),false,l[2])

const TWO_HANDS=["bread","logs","stone","sack","book"]
const HANGS=["lantern","apples","basket","purse","egg"]
const Looks=preload("res://looks.gd")
const Paper=preload("res://papercraft.gd")

## Goods in one hand or two, hanging or held up, wherever the arms have got to.
func carried(key:String, size:float, turn:float):
	var side:=signf(turn)
	if key=="umbrella":
		var grip: Vector2=puppet.hand
		var top:=grip+Vector2(-size*0.16*side,-size*0.70)
		draw_line(grip+Vector2(0,size*0.05),top,INK,size*0.045,true)
		var hue: Color=[Color("b43538"),Color("2f7f86"),Color("d29a35"),Color("6d5490"),Color("4d7a3d")][absi(puppet.tex_id)%5]*Color(ambient,1)
		var rim:=PackedVector2Array()
		for i in 13: rim.append(top+Vector2(-cos(i/12.0*PI)*size*0.46,-sin(i/12.0*PI)*size*0.30+size*0.10))
		for i in 7: rim.append(top+Vector2(size*(0.46-0.92*i/6.0),size*(0.10-(0.05 if i%2 else 0.0))))
		draw_colored_polygon(rim,hue)
		rim.append(rim[0])
		draw_polyline(rim,INK,size*0.034,true)
		for i in [-1,0,1]: draw_line(top+Vector2(0,-size*0.20),top+Vector2(i*size*0.17,size*0.08),Color(INK,0.45),1.6*size/64,true)
		return
	var tex=art.icon({"logs":2,"stone":3}[key]) if key in ["logs","stone"] else (art.tool(key) if key in ["sack","basket","egg","wheat"] else art.good(key))
	if key in TWO_HANDS:
		var mid: Vector2=(puppet.hand+puppet.near_hand)*0.5 if puppet.near_hand.distance_to(puppet.hand)<size else puppet.hand
		var w: float=size*{"bread":0.40,"logs":0.48,"stone":0.42,"sack":0.50,"book":0.34}[key]
		draw_set_transform(mid+Vector2(size*0.05*side,-w*0.12),0.03*sin(elapsed*3.0),Vector2(side,1))
		draw_texture_rect(tex,Rect2(-Vector2.ONE*w*0.5,Vector2.ONE*w),false,ambient)
	elif key in HANGS:
		var w: float=size*{"lantern":0.32,"apples":0.42,"basket":0.44,"purse":0.28,"egg":0.24}[key]
		draw_set_transform(puppet.hand,0.12*sin(elapsed*2.3+puppet.tex_id%7),Vector2(side,1))
		draw_texture_rect(tex,Rect2(Vector2(-w*0.5,-w*(0.10 if key!="lantern" else 0.02)),Vector2.ONE*w),false,ambient)
		if key=="lantern": lantern(size)
	else:
		var w: float=size*{"mug":0.30,"flowers":0.42,"ring":0.17,"wheat":0.46}.get(key,0.34)
		draw_set_transform(puppet.hand,puppet.arm*side*0.2,Vector2(side,1))
		draw_texture_rect(tex,Rect2(Vector2(-w*(0.5 if key!="mug" else 0.30),-w*(0.86 if key!="mug" else 0.62)),Vector2.ONE*w),false,ambient)
	draw_set_transform(Vector2.ZERO)

func lantern(size:float):
	lamp(puppet.hand+Vector2(0,size*0.16),size*(1.5+0.06*sin(elapsed*7)),Color(1,0.70,0.28,(0.30+0.55*light)*(1.0 if c==null or Moments.kind(c)!="festival" else 0.10)))

func held(key:String, size:float, turn:float):
	## Something in the working hand, swinging with the arm.
	if key in TWO_HANDS or key in HANGS or key in ["mug","flowers","ring","umbrella","wheat"]:
		carried(key,size,turn)
		return
	var tex=art.tool(key)
	var angle: float=puppet.arm*signf(turn)+0.36      # the flip below mirrors the turn as well
	var grip: Vector2=puppet.hand
	if key=="stick" and absf(puppet.arm)<0.3:   # stood upright beside him, clear of his face
		angle=0.10
		grip.x+=size*0.07*signf(turn)
	draw_set_transform(grip,angle,Vector2(signf(turn),1))
	var k:=size*(0.62 if key in ["ball","bone","basket","sack"] else 0.74)
	if key in ["ball","bone"]: k=size*0.27
	draw_texture_rect(tex,Rect2(Vector2(-k*0.5,-k*(0.84 if key not in ["ball","bone","basket","sack"] else 0.6)),Vector2.ONE*k),false,ambient)
	draw_set_transform(Vector2.ZERO)

## How high off the ground the next figure is. Its shadow stays below.
var hover:=0.0
var crowd:=false             # many small people at once: draw them the cheaper way
func actor(tex, at:Vector2, size:float, key, pose:String, tint:=Color.WHITE, swing:=0.0, hurt:=0.0, baby:=0.0, with:=""):
	var turn: float=facing.get(key,1.0)
	shade(at,size*0.34*clampf(1.0-hover/size*0.6,0.4,1.0),0.42*tint.a)
	at.y-=hover
	var paint:=ambient*tint
	if hurt>0:
		paint=Color(1.9,1.35,1.25)
	puppet.manner=with
	if c and key is String and key in ["dog","friend"]: puppet.wear=c.Kennel.worn(c,"Dante" if key=="dog" else friend())
	if crowd and key is String and key.begins_with("p"):
		if (puppet.beat_+key.hash())%puppet.period==0 or not puppet.replay(self,key,at):
			puppet.reel=[]
			puppet.thrift=true
			puppet.draw(self,tex,at,size,key,pose,turn,paint,swing,hurt,baby)
			puppet.thrift=false
			puppet.tape[key]=[at,puppet.beat_,puppet.reel,puppet.hand,puppet.near_hand,puppet.arm,puppet.tex_id,puppet.holds]
			puppet.reel=null
	else: puppet.draw(self,tex,at,size,key,pose,turn,paint,swing,hurt,baby)
	puppet.wear=[]
	if with!="" and not puppet.holds: held(with,size,turn)
	elif with=="lantern": lantern(size)

func dante(at:Vector2, size:float, pose:String, key:="dog", swing:=0.0, hurt:=0.0):
	var young: float=[1.0,0.45,0.0,0.0][Pets.stage(c,"Dante")] if c else 1.0
	var tex=art.dog(pose,elapsed)
	actor(tex,at,size,key,pose,Color.WHITE,swing,hurt,young)

func _draw():
	spatial.active=spatial_art and c!=null and not c.battle.active and not linger and c.world.place==0 and parlor.is_empty() and tale.is_empty() and date.is_empty()
	spatial.low=low
	spatial.reduced=reduced_motion
	RenderingServer.canvas_item_clear(land.get_canvas_item())
	hits.clear()
	lamps.clear()
	sky.queue.clear()
	sky.queue_redraw()
	ambient=Color.WHITE
	var jolt:=Vector2.ZERO if reduced_motion else Vector2(sin(elapsed*91),cos(elapsed*73))*shake
	draw_set_transform(Vector2.ZERO)
	if not c:
		draw_title()
	elif not tale.is_empty():
		draw_tale()
		if not passing.is_empty(): draw_passage()
		return
	elif not parlor.is_empty():
		Rooms.draw(parlor,c,self)
		draw_prizes()
		if banner_time>0 and selected<0: draw_banner()
		if not passing.is_empty(): draw_passage()
		return
	elif not date.is_empty():
		draw_date()
		if not passing.is_empty(): draw_passage()
		return
	elif c.battle.active or linger:
		draw_fight(jolt)
	elif c.world.place==0:
		draw_town()
	else:
		draw_wild()
	draw_marks()
	draw_prizes()
	if c and game and guide.has("at") and over() and game.book.page=="" and passing.is_empty() and action_time<=0:
		beacon()
	if c and game and not over() and game.near and game.near.kind!="dog" and game.book.page=="" and passing.is_empty() and action_time<=0 and not c.battle.active and not linger:
		pointer(game.near)
	if banner_time>0 and selected<0:
		draw_banner()
	if not passing.is_empty():
		draw_passage()

func draw_title():
	backdrop("Grasslands",sin(elapsed*0.14)*6,Vector2.ZERO)
	living_air("Grasslands")
	facing["him"]=1.0
	facing["her"]=-1.0
	actor(art.outfit(0,"Patched shirt"),Vector2(252,588),232,"him","Idle")
	held("stick",232,1)
	shade(Vector2(395,600),34)
	puppet.manner=""
	puppet.draw(self,art.dog("Idle",elapsed),Vector2(395,600),96,"pup","Idle",1.0,Color.WHITE,0,0,1.0)
	actor(art.outfit(1,"Patched shirt"),Vector2(1010,590),228,"her","Idle")
	sprite(art.part("logo"),Vector2(645,316+sin(elapsed*1.7)*6),Vector2(495,267),sin(elapsed)*0.02)

## The goal of the moment, marked in the world, or an arrow at the edge of the screen that points the way.
func beacon():
	var at:=to_screen(guide.at)
	var view:=Rect2(-margin.x+110,130,1060+margin.x*2,440)
	var gold:=Color("ffd15c")
	if view.has_point(at-Vector2(0,40)):
		if guide.get("tap",false):
			for i in 2:
				var k:=fposmod(elapsed*0.8+i*0.5,1.0)
				draw_arc(at-Vector2(0,66)*magnify,(12+58*k)*magnify,0,TAU,40,Color(1,0.97,0.8,1.0-k),7*(1-k)+2,true)
		else:
			draw_set_transform(at,0,Vector2(1,0.42))
			draw_arc(Vector2.ZERO,(46+5*sin(elapsed*4))*magnify,0,TAU,40,Color(gold,0.75),5,true)
		draw_set_transform(at-Vector2(0,guide.get("tall",100)*magnify+34+12*absf(sin(elapsed*3.2))))
		for part in [[INK,1.32],[gold,1.0]]:
			var z: float=part[1]
			draw_colored_polygon(PackedVector2Array([Vector2(-10,-44)*z,Vector2(10,-44)*z,Vector2(10,-20)*z,Vector2(24,-20)*z,Vector2(0,6)*z,Vector2(-24,-20)*z,Vector2(-10,-20)*z]) if z==1.0 else PackedVector2Array([Vector2(-16,-50),Vector2(16,-50),Vector2(16,-26),Vector2(35,-26),Vector2(0,14),Vector2(-35,-26),Vector2(-16,-26)]),part[0])
		draw_set_transform(Vector2.ZERO)
		return
	var edge:=at.clamp(view.position,view.end)
	var way:=(at-edge).angle()
	draw_circle(edge,31,INK,true,-1,true)
	draw_circle(edge,27,gold,true,-1,true)
	draw_set_transform(edge+Vector2.from_angle(way)*(4+4*sin(elapsed*5)),way)
	draw_colored_polygon(PackedVector2Array([Vector2(-11,-7),Vector2(1,-7),Vector2(1,-15),Vector2(17,0),Vector2(1,15),Vector2(1,7),Vector2(-11,7)]),INK)
	draw_set_transform(Vector2.ZERO)

## ---- the opening scene: four pictures, one line each

func draw_tale():
	var n: int=tale.n
	var t: float=tale.t
	var long: float=TALE[n][1]
	var full:=Rect2(-margin-Vector2(60,60),Vector2(1280,720)+margin*2+Vector2(120,120))
	var me=art.outfit(c.court.state.portrait,"Patched shirt")
	match n:
		0:
			backdrop("Blight",-t*7,Vector2(sin(elapsed*31),cos(elapsed*27))*(2.0 if t>1.6 and t<3.4 else 0.0))
			living_air("Blight")
			ambient=Color(0.55,0.38,0.52)
			for i in 6:
				facing["run%d"%i]=-1.0
				actor(art.frame([10,37,4,39,35,9][i]),Vector2(1330-t*(150+i*9)-i*105,560+i%3*34),136,"run%d"%i,"Running")
			ambient=Color(1,0.86,0.84)
			facing["queen"]=-1.0
			puppet.manner=""
			puppet.draw(self,art.frame(19),Vector2(960-t*62,392-34*sin(t*1.5)),372,"queen","Casting",-1.0,Color(1,0.9,0.86))
			lamp(Vector2(850-t*62,250),230+40*sin(elapsed*13),Color(1,0.36,0.10,0.55))
			motes(40,Color(1,0.5,0.15,0.95),-120,5.0,true)
		1:
			backdrop("Snowlands",-t*9,Vector2.ZERO)
			living_air("Snowlands")
			ambient=Color(0.92,0.95,1.0)
			facing["me"]=1.0
			actor(me,Vector2(250+t*78,592),196,"me","Walking")
			held("stick",196,1)
			weather_fx("Snow",0.10)
		2:
			backdrop("Forest",-t*4,Vector2.ZERO)
			ambient=Color(0.86,0.86,1.0)
			facing["me"]=1.0
			sprite(art.piece("campfire"),Vector2(640,612),Vector2(118,118),0,ambient)
			flame(Vector2(640,596),30)
			actor(me,Vector2(500,596),196,"me","Sad" if t<3.6 else "Celebrating" if t<4.6 else "Idle")
			var k:=clampf((t-1.0)/2.2,0,1)
			facing["pup"]=-1.0
			puppet.manner=""
			puppet.draw(self,art.dog("Running" if k<1 else "Idle",3.0),Vector2(lerpf(1340,742,k*(2-k)),616),112,"pup","Running" if k<1 else "Playing" if t<4.4 else "Idle",-1.0,ambient,0,0,1.0)
			if t>3.4:
				for i in 5:
					var h:=fposmod((t-3.4)*0.42+i*0.21,1.0)
					sprite(art.icon(12),Vector2(660+i*26+10*sin(t*3+i),520-150*h),Vector2.ONE*(34-10*h),0,Color(1,1,1,minf(1,(1-h)*2)))
			weather_fx("Rain",0.22)
		3:
			backdrop("Grasslands",-t*5,Vector2.ZERO)
			living_air("Grasslands")
			ambient=Color(1.0,0.96,0.88)
			lamp(Vector2(980,330),300,Color(1,0.76,0.36,0.34))
			var x:=minf(300+t*92,600)
			var on:=x<600
			facing["me"]=1.0
			facing["pup"]=1.0
			puppet.manner=""
			puppet.draw(self,art.dog("Running" if on else "Idle",3.0),Vector2(x+128,612),104,"pup","Walking" if on else "Idle",1.0,ambient,0,0,1.0)
			actor(me,Vector2(x,594),196,"me","Walking" if on else "Idle")
			held("stick",196,1)
	# from dark to dark
	var veil_:=1.0-clampf(t/0.6,0,1)*clampf((long-t)/0.5,0,1)
	if n==TALE.size()-1: veil_=1.0-clampf(t/0.6,0,1)
	draw_rect(full,Color(0.07,0.035,0.08,veil_))
	draw_rect(Rect2(full.position,Vector2(full.size.x,60+margin.y+78)),Color(0.07,0.035,0.08))
	draw_rect(Rect2(full.position.x,622,full.size.x,full.end.y-622),Color(0.07,0.035,0.08))
	if game and is_instance_valid(game.book.tale_line):
		game.book.tale_line.text=(["A small life begins far from the throne.","You own a little farm and a handful of seeds.","Dante is your first companion.","Harvest your crops, earn a living, and grow from there."][n] if c.world.get("farmstead",false)==true else TALE[n][0])
		game.book.tale_line.modulate.a=clampf((t-0.5)/0.7,0,1)*(clampf((long-t)/0.4,0,1) if n<TALE.size()-1 else 1.0)

## ---- evenings out, the proposal and the wedding

func stars(n:int):
	for i in n:
		var at:=Vector2(fposmod(i*173.7,1280+margin.x*2)-margin.x,fposmod(i*97.3,330)-margin.y)
		var a:=0.35+0.65*absf(sin(elapsed*(0.6+0.2*(i%5))+i))
		draw_circle(at,1.2+(i%4)*0.7,Color(1,0.97,0.82,a),true,-1,true)

func string_of_lights(y:float, dip:float):
	var left:=-margin.x
	var wide:=1280+margin.x*2
	var last:=Vector2(left,y)
	for i in range(1,41):
		var x:=left+wide*i/40.0
		var at:=Vector2(x,y+dip*absf(sin(i*PI/10))+3*sin(elapsed*1.2+i*0.4))
		draw_line(last,at,INK,3,true)
		if i%2==1:
			var hue: Color=[Color("ffd36b"),Color("ff9f6b"),Color("9fe0c2"),Color("ffb3c6")][(i/2)%4]
			draw_circle(at+Vector2(0,11),9,INK,true,-1,true)
			draw_circle(at+Vector2(0,11),7,hue,true,-1,true)
			lamp(at+Vector2(0,11),62+6*sin(elapsed*2+i),Color(hue,0.42))
		last=at

func sky_night():
	var full:=Rect2(-margin-Vector2(60,60),Vector2(1280,720)+margin*2+Vector2(120,120))
	draw_rect(full,Color(0.08,0.07,0.24,0.52))
	stars(70)

func draw_date():
	var t: float=date.t
	var me=art.ruler(c)
	var you: Dictionary=Looks.of(date.person)
	var a:=Vector2(520,600)
	var b:=Vector2(700,600)
	var pose:="Talking" if date.get("said",false) else "Idle"
	var close: bool=date.get("close",false)
	facing["dme"]=1.0
	facing["dyou"]=-1.0
	match date.place:
		"river":
			backdrop("Islands",-t*9,Vector2.ZERO)
			living_air("Islands")
			ambient=Color(1.0,0.90,0.80)
			lamp(Vector2(980,250),340,Color(1,0.70,0.36,0.30))
			var on: bool=t<4.0 or date.has("done")
			var bob: float=minf(t,4.0)*16+maxf(0,t-float(date.get("done",t)))*22
			facing["dyou"]=1.0 if on else -1.0
			actor(me,a+Vector2(bob-40,0),204,"dme","Walking" if on else "Idle")
			actor(you,b+Vector2(bob-40,4),204,"dyou","Walking" if on else pose)
		"fire":
			backdrop("Forest",0,Vector2.ZERO)
			sky_night()
			ambient=Color(0.98,0.84,0.78)
			sprite(art.piece("campfire"),Vector2(610,606),Vector2(122,122),0,ambient)
			flame(Vector2(610,588),32)
			lamp(Vector2(610,540),330+18*sin(elapsed*9),Color(1,0.55,0.2,0.5))
			actor(me,Vector2(445,584),204,"dme","Sitting")
			actor(you,Vector2(775,584),204,"dyou","Sitting",Color.WHITE,0,0,0,"mug")
			motes(16,Color(1,0.6,0.2,0.9),-70,3.6,true)
		"stars":
			backdrop("Grasslands",0,Vector2.ZERO)
			sky_night()
			ambient=Color(0.70,0.72,1.0)
			var fall:=fmod(t,5.2)
			if fall<0.7:
				var from:=Vector2(980-fall*520,60+fall*210)
				draw_line(from,from+Vector2(120,-48),Color(1,1,0.9,0.8*(1-fall/0.7)),4,true)
			facing["dyou"]=1.0
			lamp(Vector2(600,520),260,Color(0.6,0.7,1,0.22))
			actor(me,Vector2(550,606),204,"dme","Sitting")
			actor(you,Vector2(690,610),204,"dyou","Sitting")
		"dance":
			backdrop("Grasslands",0,Vector2.ZERO)
			sky_night()
			ambient=Color(1.0,0.90,0.84)
			sprite(art.house("Tavern"),Vector2(1010,566),Vector2(420,420),0,ambient)
			lamp(Vector2(1010,430),260,Color(1,0.7,0.3,0.4))
			string_of_lights(66,54)
			guests(6,Vector2(120,560),true)
			var sway:=26*sin(elapsed*1.6)
			facing["dme"]=1.0 if sin(elapsed*0.8)>0 else -1.0
			facing["dyou"]=-facing["dme"]
			actor(me,Vector2(560+sway,606),204,"dme","Dancing")
			actor(you,Vector2(710+sway,610),204,"dyou","Dancing")
		"proposal":
			backdrop("Grasslands",0,Vector2.ZERO)
			living_air("Grasslands")
			ambient=Color(1.0,0.88,0.80)
			lamp(Vector2(640,360),420,Color(1,0.72,0.45,0.14))
			for i in 7: sprite(art.part("flowers"),Vector2(330+i*104,640+i%2*14),Vector2(76,76),0,ambient)
			var up: bool=t>4.2
			if up:
				actor(me,Vector2(578,604),204,"dme","Embrace")
				actor(you,Vector2(662,606),204,"dyou","Embrace")
			else:
				actor(me,Vector2(540,606),204,"dme","Kneeling")
				if t>0.8:
					var glint:=Vector2(606,520)
					sprite(art.good("ring"),glint,Vector2(50,50),0)
					sprite(art.tool("star"),glint-Vector2(-14,34),Vector2.ONE*(20+9*sin(elapsed*6)),elapsed*2)
				actor(you,Vector2(706,606),204,"dyou","Idle" if t<2.6 else "Celebrating")
			close=up
		"wedding":
			backdrop("Grasslands",0,Vector2.ZERO)
			living_air("Grasslands")
			ambient=Color(1.0,0.96,0.90)
			lamp(Vector2(640,330),460,Color(1,0.84,0.5,0.12))
			string_of_lights(40,46)
			arch(Vector2(640,560))
			guests(10,Vector2(70,520),t>5.0)
			var k:=ease_in(clampf(t/3.0,0,1))
			var kiss: bool=t>5.0
			if kiss:
				actor(me,Vector2(598,604),204,"dme","Embrace")
				actor(you,Vector2(682,606),204,"dyou","Embrace")
			else:
				actor(me,Vector2(lerpf(260,560,k),604),204,"dme","Walking" if k<1 else "Idle")
				facing["dyou"]=-1.0
				actor(you,Vector2(lerpf(1020,720,k),606),204,"dyou","Walking" if k<1 else "Idle",Color.WHITE,0,0,0,"flowers")
			var pup=art.dog("Idle" if not kiss else "Celebrating",elapsed)
			puppet.manner=""
			puppet.draw(self,pup,Vector2(860,632),92,"wpup","Idle" if not kiss else "Playing",-1.0,ambient,0,0,1.0)
			for i in 46:
				var at:=Vector2(fposmod(i*211.3+30*sin(elapsed+i),1280+margin.x*2)-margin.x,fposmod(i*83.1+elapsed*(46+i%5*11),760+margin.y*2)-margin.y-20)
				draw_set_transform(at,elapsed*1.3+i,Vector2(1,0.5+0.5*sin(elapsed*2+i)))
				draw_circle(Vector2.ZERO,6.5,[Color("ffc9d6"),Color("fff1d0"),Color("ff9fb4")][i%3],true,-1,true)
			draw_set_transform(Vector2.ZERO)
			close=kiss
	if (close or date.warm>0) and int(elapsed*30)%7==0:
		bit(Vector2(randf_range(560,740),440),Vector2(randf_range(-40,40),randf_range(-120,-60)),1.5,"heart",randf_range(20,32))
	draw_marks()
	if banner_time>0: draw_banner()
	if date.place in ["fire","stars"]: weather_fx("Clear",0.16)

## Neighbours who came to watch.
func guests(n:int, at:Vector2, merry:bool):
	var shown:=0
	for i in c.town.people.size():
		var p: Dictionary=c.town.people[i]
		if p.name==date.name or shown>=n: continue
		var right:=shown%2==1
		var x: float=(1280-at.x-shown/2*92) if right else (at.x+shown/2*92)
		facing["g%d"%shown]=-1.0 if right else 1.0
		var size:=150.0 if p.age>=16 else 104.0
		actor(Looks.of(p),Vector2(x,at.y+(shown/2)%2*26),size,"g%d"%shown,(["Celebrating","Dancing","Waving"][shown%3]) if merry else "Idle",Color(0.94,0.90,0.94))
		shown+=1

func arch(at:Vector2):
	for w in [[INK,26.0],[Color("8a5a3c"),17.0]]:
		draw_line(at+Vector2(-150,30),at+Vector2(-150,-230),w[0],w[1],true)
		draw_line(at+Vector2(150,30),at+Vector2(150,-230),w[0],w[1],true)
		draw_arc(at+Vector2(0,-230),150,PI,TAU,40,w[0],w[1],true)
	for i in 21:
		var k:=i/20.0
		var spot:=at+Vector2(0,-230)+Vector2.from_angle(PI+PI*k)*150
		sprite(art.part("flowers" if i%2 else "bush"),spot+Vector2(0,30),Vector2(62,62),0.1*sin(elapsed+i),ambient)
	for side in [-1,1]:
		sprite(art.part("flowers"),at+Vector2(150*side,44),Vector2(100,100),0,ambient)

func pointer(n:Dictionary):
	var at: Vector2=to_screen(n.at) if over() else n.at
	var k:=magnify if over() else 1.0
	draw_set_transform(at,0,Vector2(1,0.42))
	draw_arc(Vector2.ZERO,(44+4*sin(elapsed*5))*k,0,TAU,20 if low else 40,Color(1,0.95,0.7,0.85),5,true)
	draw_set_transform(at-Vector2(0,(n.tall+9*absf(sin(elapsed*4)))*k),0,Vector2.ONE)
	draw_colored_polygon(PackedVector2Array([Vector2(-19,-20),Vector2(19,-20),Vector2(0,8)]),INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-12,-16),Vector2(12,-16),Vector2(0,2)]),Color("ffd15c"))
	draw_set_transform(Vector2.ZERO)

func draw_banner():
	var t:=2.4-banner_time
	var k:=clampf(t/0.28,0,1)
	k=1.0+(1.0-k)*(1.0-k)*1.6 if t<0.28 else 1.0
	var a:=clampf(banner_time/0.4,0,1)*clampf(t/0.12,0,1)
	var width: float=art.TITLE.get_string_size(banner,HORIZONTAL_ALIGNMENT_LEFT,-1,56).x
	draw_set_transform(Vector2(640,236),0,Vector2.ONE*k)
	draw_rect(Rect2(-width/2-60,-52,width+120,76),Color(0.17,0.08,0.17,0.62*a))
	word(banner,Vector2(-width/2,4),56,Color("ffe6a0"),a)
	draw_set_transform(Vector2.ZERO)

func draw_marks():
	var m:=over()
	for b in bits:
		var at: Vector2=to_screen(b[0]) if m else b[0]
		var k: float=b[2]/b[3]
		var s: float=b[5]*(magnify if m else 1.0)
		if b[4].begins_with("fx:"):
			var grow:=s*(0.55+0.45*sin(minf(1.0,(1.0-k)*2.4)*PI*0.5))
			sprite(Paper.tile(b[4].substr(3)),at+Vector2(0,grow*0.5),Vector2.ONE*grow,0,Color(1,1,1,minf(1,k*2.2)))
			continue
		if Paper.on and b[4]=="smoke" and s>=9.0*(magnify if m else 1.0):
			sprite(Paper.tile("smoke"),at+Vector2(0,s*(1.9-k)),Vector2.ONE*s*2*(1.9-k),sin(b[6])*0.3,Color(1,1,1,0.75*k))
			continue
		match b[4]:
			"heart": sprite(art.icon(12),at,Vector2.ONE*s*(0.6+0.4*k),sin(elapsed*4+b[6])*0.2,Color(1,1,1,minf(1,k*2)))
			"star": sprite(art.tool("star"),at,Vector2.ONE*s*k*1.6,elapsed*4+b[6],Color(1,1,1,k))
			"flash":
				if not reduced_motion: sprite(art.part("boom"),at+Vector2(0,s*0.5),Vector2.ONE*s*(1.35-0.6*k),b[6]*0.1,Color(1,1,1,minf(1,k*1.8)))
				else: draw_arc(at,s*0.35,0,TAU,24,Color(1,0.95,0.7,k*0.75),maxf(2,s*0.035),true)
			"wave":          # runs out over the ground
				draw_set_transform(at,0,Vector2(1,0.42))
				draw_arc(Vector2.ZERO,s*(1.05-k*0.9),0,TAU,24 if low else 48,Color(1,0.93,0.74,k*0.85),16*k+2,true)
				draw_set_transform(Vector2.ZERO)
			"ring":
				draw_arc(at,s*(1.15-k)*0.9,0,TAU,20 if low else 40,Color(1,0.95,0.7,k),9*k+1,true)
			"drop":
				draw_line(at,at-Vector2(b[1].x*0.03,s*1.6),Color(0.45,0.78,1,minf(1,k*2)),s*0.6,true)
			"dust": draw_texture_rect(art.GLOW,Rect2(at-Vector2.ONE*s*(1.7-k),Vector2.ONE*s*2*(1.7-k)),false,Color(0.86,0.75,0.60,0.55*k))
			"smoke": draw_texture_rect(art.GLOW,Rect2(at-Vector2.ONE*s*(1.9-k),Vector2.ONE*s*2*(1.9-k)),false,Color(0.93,0.91,0.93,0.5*k))
			"ember": draw_texture_rect(art.GLOW,Rect2(at-Vector2.ONE*s,Vector2.ONE*s*2),false,Color(1,0.5+0.4*k,0.15,k))
			"spark": draw_line(at,at-b[1]*0.045,Color(1,0.93,0.6,k),s*0.5,true)
			"paper": draw_set_transform(at,elapsed*6+b[6],Vector2(1,sin(elapsed*9+b[6])))
		if b[4]=="paper":
			draw_rect(Rect2(-s/2,-s/2,s,s),[Color("e8564f"),Color("ffd15c"),Color("4fb3bf"),Color("8a6fd0")][int(b[6]*9)%4])
			draw_set_transform(Vector2.ZERO)
		elif b[4]=="leaf":
			draw_set_transform(at,elapsed*3+b[6],Vector2(1,0.5))
			var tone: Color=([Color("d9702c"),Color("c4482b"),Color("e2a13a")][int(b[6]*7)%3] if c and c.town.season=="Autumn" else Color("7fae3c"))
			draw_circle(Vector2.ZERO,s*0.55,Color(tone.darkened(light*0.6),minf(1,k*2)),true,-1,true)
			draw_set_transform(Vector2.ZERO)
		elif b[4] in ["wood","stone","coin"]:
			draw_set_transform(at,elapsed*8+b[6])
			draw_rect(Rect2(-s/2-1.5,-s/3-1.5,s+3,s*0.66+3),INK)
			draw_rect(Rect2(-s/2,-s/3,s,s*0.66),{"wood":Color("e0a868"),"stone":Color("b9bfd0"),"coin":Color("ffd15c")}[b[4]])
			draw_set_transform(Vector2.ZERO)
	for r in marks:
		var at: Vector2=to_screen(r[1]) if m else r[1]
		var t: float=r[2]
		var pop:=1.0+0.7*maxf(0,1-t*7)
		sky.queue.append(["word",[r[0],at-Vector2(0,54*(1-exp(-t*3))),int(r[4]*pop),r[3],clampf((1.5-t)*2.4,0,1)]])
	draw_set_transform(Vector2.ZERO)

## ---- the town

func draw_town():
	var m:=Transform2D(0.0,Vector2.ONE*magnify,0.0,center-camera*magnify)
	var view:=Rect2(camera-(Vector2(640,360)+margin)/magnify,(Vector2(1280,720)+margin*2)/magnify)
	var near:=view.grow(150)
	var season: String=c.town.season
	ambient={"Winter":Color(0.90,0.95,1.0),"Autumn":Color(1.0,0.94,0.86)}.get(season,Color.WHITE)
	scene_of("town")
	RenderingServer.canvas_item_add_set_transform(land.get_canvas_item(),m)
	draw_set_transform_matrix(m)
	var soil: Color={"Winter":Color(0.86,0.90,0.98),"Autumn":Color(1.12,0.92,0.72),"Summer":Color(1.04,1.0,0.9)}.get(season,Color.WHITE)
	var grown:=clampf((c.town.buildings.size()+c.town.projects.size())/5.0,0,1)
	lay(preload("res://art/meadow.webp"),Rect2(Vector2.ZERO,town.SIZE),soil)
	if grown>0:
		lay(preload("res://art/town.webp"),Rect2(Vector2.ZERO,town.SIZE),Color(soil,grown))
	# The land goes on past the edge of the painting, mirrored, so no screen ever sees the end of it.
	var edge=preload("res://art/town.webp") if grown>0.5 else preload("res://art/meadow.webp")
	lay(edge,Rect2(0,town.SIZE.y,town.SIZE.x,-240),soil,Rect2(0,town.SIZE.y-240,town.SIZE.x,240))
	lay(edge,Rect2(0,-240,town.SIZE.x,-240),soil,Rect2(0,0,town.SIZE.x,240))
	if season=="Winter":
		draw_rect(Rect2(-400,-240,town.SIZE.x+800,town.SIZE.y+480),Color(0.90,0.95,1.0,0.68))
	river(view)
	field()
	draw_set_transform(Vector2.ZERO)
	var line: Array=[]
	for i in town.trees.size():
		var t: Array=town.trees[i]
		if near.has_point(t[0]) and grows(t):
			line.append([t[0].y,i,"tree"])
	crowd=magnify<1.7 and selected<0
	puppet.period=3 if magnify<0.95 or low else 2
	var n:=1000
	for kind in town.plots:
		var working: bool=c.town.projects.any(func(q):return q.kind==kind)
		var foot: Vector2=town.plots[kind][0]
		var wide_: float=town.house_size(kind,c.town.level(kind))
		if (c.town.level(kind)>0 or working) and view.intersects(Rect2(foot-Vector2(wide_*0.72,wide_*1.15),Vector2(wide_*1.44,wide_*1.3))):
			line.append([town.DECK.x-20 if kind=="Bridge" else town.plots[kind][0].y,n,"house",kind])
			n+=1
	for i in mini(town.homes.size(),c.town.level("House")-1):
		line.append([town.homes[i][0].y,n,"cottage",i])
		n+=1
	for key in town.GATHER:
		line.append([town.GATHER[key].y,n,"gather",key])
		n+=1
	if c.town.level("Farm")>0:
		for side in town.fence():
			var parts:=maxi(1,roundi(side[0].distance_to(side[1])/40))
			for i in parts:
				var a: Vector2=side[0].lerp(side[1],float(i)/parts)
				var b: Vector2=side[0].lerp(side[1],float(i+1)/parts)
				line.append([maxf(a.y,b.y),n,"rail",a,b])
				n+=1
	for w in Wonders.pieces(c):
		if near.grow(180).has_point(w[2]):
			line.append([w[2].y,n,"wonder",w])
			n+=1
	for q in moment_line(): line.append([q[0],n,"moment",q[1],q[2],q[3]]); n+=1
	line.append([town.FIRE.y,n,"fire"])
	if grown>=0.6:
		line.append([958.0,n+1,"well"])
	n+=2
	var folk_in:=view.grow_individual(50,20,50,90)
	for i in town.folk.size():
		var f: Dictionary=town.folk[i]
		if not f.inside and folk_in.has_point(f.at):
			line.append([f.at.y,n,"person",i])
		n+=1
	for i in town.beasts.size():
		if near.has_point(town.beasts[i].at):
			line.append([town.beasts[i].at.y,n,"beast",i])
		n+=1
	var p: Dictionary=c.player
	line.append([p.dog.y,n+1,"dog"])
	if c.town.buildings.size()>0: line.append([town.BOARD.y,n+3,"board"])
	cart_at=cart_spot()
	if cart_at!=Vector2.INF: line.append([cart_at.y,n+4,"cart"])
	for t in Tasks.list(c):
		if t.at!=Vector2.ZERO:
			line.append([t.at.y+(3.0 if t.type in ["repair","fire"] else 0.0),n+5,"task",t.id])
			n+=1
	n+=6
	if friend()!="":
		line.append([second.y,n+2,"friend"])
	line.sort()
	for item in line:
		match item[2]:
			"tree": tree(m,item[1],season)
			"house": house(m,item[3])
			"cottage": cottage(m,item[3])
			"wonder": wonder(m,item[3])
			"moment": moment(m,item[3],item[4],item[5])
			"gather": source(m,item[3],season)
			"fire": fire(m)
			"rail": rail(m,item[3],item[4])
			"well": well(m)
			"person": person(m,item[3])
			"beast": beast(m,item[3])
			"board": board(m)
			"cart": caravan(m)
			"task": task(m,Tasks.find(c,item[3]))
			"dog": pup(stands(m,p.dog),dog_size()*magnify)
			"friend": buddy(stands(m,second),magnify)
	crowd=false
	draw_set_transform_matrix(m)
	if not low:
		clouds_below(view)
	draw_set_transform(Vector2.ZERO)
	flyers(m,view)
	if not fetch.is_empty() and fetch.stage!="throw":
		var at: Vector2=m*fetch.ball
		sprite(art.tool("ball"),at+Vector2(0,13)*magnify,Vector2.ONE*15*magnify,fetch.t*9)
	if action_time>0 and tool!="": hand_tool(m)
	if lens!="": overlay(m)
	if Moments.kind(c)=="festival" or Moments.kind(c)=="wedding": garlands(m)
	weather_fx(c.town.weather if Moments.kind(c)!="storm" else "Storm",0.0)
	if not grab.is_empty(): carried_up(m)
	pins(m)
	for t in town.talks:
		if t.age>0 and not town.folk[t.who].inside and selected<0:
			var f: Dictionary=town.folk[t.who]
			var on: Vector2=m*f.at
			if on.y<150 or on.y>640 or on.x<-margin.x or on.x>1280+margin.x: continue
			if t.has("signs"): think(m*(f.at-Vector2(0,72)),t.signs,t.age,t.life)
			else: speech(m*(f.at-Vector2(0,70)),t.text,t.age,t.life)
	if own_line[1]<1.7 and selected>=0:
		speech(Vector2(640,560),own_line[0],own_line[1]+0.3,1.9)
	if magnify<0.82:
		names(m)

func river(view:Rect2):
	for i in (16 if low else 44):
		var y:=fposmod(i*173.0+elapsed*46,1800.0)-20
		if y<view.position.y-20 or y>view.end.y+20:
			continue
		var x:=town.river_x(y)+62*sin(i*2.4)
		var w:=13+7*sin(elapsed*2+i)
		draw_line(Vector2(x-w,y),Vector2(x+w,y+2*sin(elapsed*3+i)),Color(0.88,1,1,0.34+0.3*sin(elapsed*2.2+i*1.7)),3,true)
	# Now and then a fish.
	var turn:=fmod(elapsed,7.0)
	if turn<0.9:
		var at:=Vector2(town.river_x(700+int(elapsed/7)%5*170),700+int(elapsed/7)%5*170)
		var k:=turn/0.9
		draw_set_transform(Vector2.ZERO)
		var q:=to_screen(at+Vector2(-40+80*k,-sin(k*PI)*54))
		draw_set_transform(q,-1.0+2.0*k,Vector2.ONE*magnify)
		draw_colored_polygon(PackedVector2Array([Vector2(-15,0),Vector2(-4,-8),Vector2(10,-5),Vector2(16,0),Vector2(10,5),Vector2(-4,8)]),Color("ff9a5c"))
		draw_colored_polygon(PackedVector2Array([Vector2(-13,0),Vector2(-25,-8),Vector2(-25,8)]),Color("e0703f"))
		draw_set_transform_matrix(Transform2D(0.0,Vector2.ONE*magnify,0.0,center-camera*magnify))

## Six beds, each with a crop of its own that grows before your eyes.
func bed_rect(i:int) -> Rect2:
	var f: Rect2=town.FIELD
	return Rect2(f.position+Vector2(i%3*f.size.x/3,i/3*f.size.y/2)+Vector2(5,5),Vector2(f.size.x/3-10,f.size.y/2-10))

func field():
	if c.town.level("Farm")==0:
		return
	# grazed grass shows
	for i in 2 if town.wide else 1:
		var pen: Rect2=[town.PEN,town.PEN2][i]
		draw_rect(pen,Color(0.62,0.47,0.24,0.62*(1.0-Estate.st(c).grass[i]/100.0)))
	var m:=Transform2D(0.0,Vector2.ONE*magnify,0.0,center-camera*magnify)
	for i in Estate.plots(c):
		var b: Dictionary=Estate.st(c).fields[i]
		var r:=bed_rect(i)
		draw_rect(r.grow(4),Color("5e3d22"))
		var soil:=Color("b98650").lerp(Color("8a5a34"),b.soil/100.0)
		draw_rect(r,(soil.darkened(0.28) if b.wet>0 else soil) if c.town.season!="Winter" else soil.lerp(Color("cdd3e0"),0.55))
		for q in 3: draw_line(Vector2(r.position.x+4,r.position.y+26+q*38),Vector2(r.end.x-4,r.position.y+26+q*38),Color(0.30,0.17,0.10,0.55),5,true)
		if b.crop!="":
			var k: float=b.age/(Estate.CROPS[b.crop][0]*24.0)
			var step_:=0 if k<0.35 else (1 if k<1.0 else 2)
			var size:=34.0+20.0*clampf(k,0,1)
			for q in 6:
				puppet.sway(self,art.plant(b.crop,step_),Vector2(r.position.x+16+q%3*28,r.position.y+36+q/3*54),Vector2(size,size),1.8*sin(elapsed*1.7+q+i),ambient)
		draw_set_transform_matrix(m)
		var on:=m*r
		hits.append([on,"field",i])

func stands(m:Transform2D, at:Vector2) -> Vector2:
	return m*(at-Vector2(0,town.lift(at)))

## Whatever hides the player goes see-through while he is behind it.
func veil(at:Vector2, wide:float, tall:float) -> Color:
	if over(): return Color(ambient,1.0)
	var p: Vector2=c.player.pos
	var k:=minf(minf(at.y-p.y,wide+14-absf(p.x-at.x)),tall-(at.y-p.y))
	return Color(ambient,1.0-0.58*clampf(k/26.0,0,1))

## One stretch of fence, sorted by its foot like everybody else.
func rail(m:Transform2D, a:Vector2, b:Vector2):
	var p:=m*a
	var q:=m*b
	var k:=magnify
	for off in [-20,-10]:
		draw_line(p+Vector2(0,off*k),q+Vector2(0,off*k),INK,8*k,true)
		draw_line(p+Vector2(0,off*k),q+Vector2(0,off*k),Color("c58c4f")*ambient,4.6*k,true)
	for e in [p,q]:
		draw_line(e,e-Vector2(0,28)*k,INK,10*k,true)
		draw_line(e,e-Vector2(0,27)*k,Color("a8713c")*ambient,5.6*k,true)

## Draw an actual orthographic 3D render into the existing sorted canvas.
## The foot anchor is invariant: no map, selection or navigation changes.
func spatial_tile(tex:Texture2D, at:Vector2, size:float, tint:Color, turn:=1.0, tilt:=0.0):
	var extent:=size*1.78
	draw_set_transform(at,tilt,Vector2(turn,1))
	draw_texture_rect(tex,Rect2(-extent*0.5,-extent*0.76,extent,extent),false,tint)
	draw_set_transform(Vector2.ZERO)

func tree(m:Transform2D, i:int, season:String):
	var t: Array=town.trees[i]
	var kind: String=t[1]
	if season=="Autumn" and kind=="oak": kind="autumn"
	if season=="Winter" and kind=="bush": kind="snow"
	var at: Vector2=m*t[0]
	var look=Paper.tile("cherry_tree") if Paper.on and season=="Spring" and kind=="apple" else art.part(kind)
	var size: float={"oak":236.0,"autumn":236.0,"pine":252.0,"apple":190.0,"flowers":72.0,"grass":84.0}.get(kind,112.0)*t[2]*magnify
	shade(at,size*0.36,0.34)
	var bend: float=(sin(elapsed*1.15+t[0].x*0.011+t[0].y*0.006)*0.026+shiver(t[0]))*size
	var paint: Color=veil(t[0],size/magnify*0.36,size/magnify*0.9) if size>150*magnify else ambient
	var model: Texture2D=spatial.prop(kind)
	if model:
		spatial_tile(model,at,size,paint,1.0 if i%2 else -1.0,0.0 if reduced_motion else bend/maxf(size,1.0))
	else:
		puppet.sway(self,look,at+Vector2(0,size*0.07),Vector2(size,size),bend,paint,1.0 if i%2 else -1.0)
	if YIELD.has(t[1]):
		hits.append([Rect2(at-Vector2(size*0.30,size*0.86),Vector2(size*0.60,size*0.90)),"wild",i])
	if season=="Autumn" and not low and i%9==0 and randf()<0.012:
		add_bit([t[0]+Vector2(randf_range(-50,50),-110),Vector2(randf_range(-30,10),20),1.8,1.8,"leaf",9.0,randf()*6])

## Wild growth stands until its plot is built on.
func grows(t:Array) -> bool:
	return not town.cleared.has(t[0]) and (t[3]=="" or (not c.town.buildings.has(t[3]) and not c.town.projects.any(func(q):return q.kind==t[3])))

func shiver(at:Vector2) -> float:
	var t: float=elapsed-shakes.get(at,-9.0)
	return sin(t*42)*0.05*exp(-t*7) if t<0.8 else 0.0

func source(m:Transform2D, key:String, season:String):
	var at: Vector2=town.GATHER[key]
	var pt: Vector2=m*at
	var size: Vector2=Vector2.ONE*{"wood":226.0,"stone":126.0,"food":186.0}[key]*magnify
	shade(pt,size.x*0.38,0.36)
	var kind: String={"wood":"autumn" if season=="Autumn" else "oak","stone":"rocks","food":"apple"}[key]
	var bend:=(0.0 if key=="stone" else sin(elapsed*1.3+at.x)*0.028)*size.x+shiver(at)*size.x
	var model: Texture2D=spatial.prop(kind)
	var paint: Color=ambient if key=="stone" else veil(at,size.x/magnify*0.4,size.y/magnify*0.9)
	if model:
		spatial_tile(model,pt,size.x,paint,1.0,0.0 if reduced_motion else bend/maxf(size.x,1.0))
	else:
		puppet.sway(self,art.part(kind),pt+Vector2(0,size.y*0.06),size,bend,paint)
	var bob:=pt-Vector2(0,size.y*0.92+sin(elapsed*2.4+at.x)*5)
	if light<0.4: balloon(bob+Vector2(0,8)*magnify,{"wood":"wood","stone":"stone","food":"food"}[key],19*magnify)
	hits.append([Rect2(pt-Vector2(size.x/2,size.y*1.25),Vector2(size.x,size.y*1.28)),"gather",key])

func house(m:Transform2D, kind:String):
	var at: Vector2=town.plots[kind][0]
	var pt: Vector2=m*at
	var rank: int=c.town.level(kind)
	var full: float=town.house_size(kind,rank)*magnify
	var size:=full
	var picture=art.stage_of(kind,rank)
	var job:={}
	for q in c.town.projects:
		if q.kind==kind: job=q
	if not job.is_empty():
		var done: float=1.0-float(job.remaining)/job.hours
		picture=art.house("Frame")
		size=full*(0.62+0.38*done)
	var pop:=1.0
	if shakes.has("up"+kind):
		var t: float=elapsed-shakes["up"+kind]
		pop=1.0+0.22*exp(-t*5)*sin(t*16)
	shade(pt+Vector2(0,-4)*magnify,size*0.5,0.40)
	var paint:=ambient if kind in ["Bridge","Gate"] else veil(at,size/magnify*0.42,size/magnify*0.86)
	if job.is_empty() or rank>0: finery(kind,rank,pt,size,paint,true)
	if job.is_empty(): machinery(kind,pt,size,paint,true)
	draw_set_transform(pt,0,Vector2(2.0-pop,pop))
	var model: Texture2D=spatial.prop(kind) if job.is_empty() and rank==1 else null
	if model:
		draw_texture_rect(model,Rect2(-size*0.89,-size*1.3528,size*1.78,size*1.78),false,paint)
	else:
		draw_texture_rect(picture,Rect2(Vector2(-size/2,-size*0.93),Vector2.ONE*size),false,paint)
	draw_set_transform(Vector2.ZERO)
	if job.is_empty():
		machinery(kind,pt,size,paint,false)
		finery(kind,rank,pt,size,paint,false)
	if not job.is_empty():
		crane(pt+Vector2(-88,2)*magnify,magnify,int(at.x))
		var w:=94*magnify
		var bar:=Rect2(pt+Vector2(-w/2,16*magnify),Vector2(w,13*magnify))
		draw_rect(bar.grow(3),INK)
		draw_rect(Rect2(bar.position,Vector2(w*(1.0-float(job.remaining)/job.hours),bar.size.y)),Color("ffd15c"))
		if randf()<0.05 and not low:
			bit(at+Vector2(randf_range(-60,60),randf_range(-60,-10)),Vector2(0,-14),0.8,"dust",13)
	else:
		if kind in ["House","Bakery","Forge","Tavern","Mill"] and not low and randf()<0.035:
			add_bit([at+Vector2(38,-168),Vector2(9,-34),2.2,2.2,"smoke",9.0,randf()*6])
		var how:=Estate.state(c,kind)
		if light>0.1 and (how=="open" or kind=="House"):
			lamp(pt+Vector2(0,-size*0.24),size*0.52,Color(1.0,0.66,0.26,light*0.72))
		if Estate.wear(c,kind)>=60 and not kind in ["Bridge","Wall","Gate"]: cracks(pt,size)
		if how=="broken": balloon(pt-Vector2(0,size*0.80),"lock",24*magnify,Color("b43538"))
	hits.append([Rect2(pt-Vector2(size*0.44,size*0.86),Vector2(size*0.88,size*0.86)),"build",kind])

const Moments=preload("res://moments.gd")
## What a special day puts into the town: [how far down, what, where, how big]
func moment_line() -> Array:
	var out:=[]
	var n:=Moments.now(c)
	match n.get("kind",""):
		"festival":
			var what: String=Moments.FEAST[n.ref][2]
			var s: Vector2=Moments.SQUARE+Vector2(0,40)
			if what=="table":
				for i in 2: out.append([s.y+i*34,"table",s+Vector2(-62+i*124,i*34),150.0])
			elif what=="lantern":
				for i in 5: out.append([s.y-60+i%2*70,"lantern",s+Vector2(-190+i*95,-60+i%2*70),44.0])
			else: out.append([s.y,what,s,230.0 if what=="maypole" else 120.0])
			out.append([s.y-150,"stall",s+Vector2(-112,-150),122.0])
			out.append([s.y-150,"stall",s+Vector2(124,-150),122.0])
		"wedding":
			var at:=Moments.altar(c)
			out.append([at.y-4,"arch",at-Vector2(0,4),150.0])
			out.append([at.y+40,"table",at+Vector2(150,40),120.0])
		"storm":
			for d in n.drifts:
				if d[1]>0 and town.plots.has(d[0]):
					var at: Vector2=town.plots[d[0]][0]
					out.append([at.y+3,"drift",at,d])
		"siege":
			var at: Vector2=Moments.CAMP
			for i in 4: out.append([at.y-14+i%2*18,"tent",at+Vector2([-330,-160,170,340][i],-14+i%2*18),124.0])
			out.append([at.y-20,"siegeflag",at+Vector2(-60,-20),130.0])
			out.append([at.y+4,"campfire",at+Vector2(10,4),50.0])
			for i in mini(9,3+c.realms.realms[n.n].army/5): out.append([at.y-30+i*7%47,"soldier",at+Vector2(-280+i*70,-30+i*7%47),i])
	return out

func moment(m:Transform2D, what:String, at:Vector2, big):
	var pt:=m*at
	var k:=magnify
	match what:
		"soldier":
			var i: int=big
			var step:=sin(elapsed*0.5+i*1.9)
			facing["raid%d"%i]=signf(step) if absf(step)>0.3 else facing.get("raid%d"%i,1.0)
			actor(art.frame([40,13,41][i%3]),pt+Vector2(step*26,0)*k,74*k,"raid%d"%i,"Walking" if absf(cos(elapsed*0.5+i*1.9))>0.35 else "Ready",Color(1.0,0.80,0.80))
			return
		"campfire":
			sprite(art.piece("campfire"),pt,Vector2.ONE*56*k,0,ambient)
			flame(pt-Vector2(0,8)*k,15*k)
			lamp(pt,150*k,Color(1,0.5,0.2,0.5))
			return
		"arch":
			var r:=54.0*k
			for coat in [[INK,11.0],[Color("a06a44"),7.0]]:
				for side in [-1,1]: draw_line(pt+Vector2(side*r,0),pt+Vector2(side*r,-66*k),coat[0],coat[1]*k,true)
				draw_arc(pt-Vector2(0,66*k),r,PI,TAU,30,coat[0],coat[1]*k,true)
			for i in 11: sprite(art.part("flowers" if i%2 else "bush"),pt-Vector2(0,66*k)+Vector2.from_angle(PI+PI*i/10.0)*r+Vector2(0,13*k),Vector2.ONE*28*k,0,ambient)
			hits.append([Rect2(pt-Vector2(80,140)*k,Vector2(160,150)*k),"moment",0])
			return
		"drift":
			var house_: String=big[0]
			var w: float=town.house_size(house_,c.town.level(house_))*0.62
			var left: int=big[1]
			var s: float=w*(0.62+0.38*left/4.0)*k
			var shake_: float=2.5*sin(elapsed*50)*exp(-(elapsed-shakes.get("drift"+house_,-9.0))*9)
			sprite(art.fair("snowpile"),pt+Vector2(shake_,6*k),Vector2.ONE*s,0,ambient)
			balloon(pt-Vector2(0,w*0.72*k),"hammer",22*k,INK,left/4.0)
			hits.append([Rect2(pt-Vector2(w*0.6,w*0.95)*k,Vector2(w*1.2,w*1.05)*k),"drift",house_])
			return
	var size_: float=big*k
	if what!="lantern": shade(pt,size_*0.40,0.4)
	var lift_:=0.0
	if what=="lantern":
		lift_=(26+7*sin(elapsed*1.4+at.x))*k
		lamp(pt-Vector2(0,lift_+size_*0.5),size_*1.9,Color(1,0.60,0.24,0.10+0.12*light))
	if what=="maypole": puppet.sway(self,art.fair(what),pt+Vector2(0,8*k),Vector2.ONE*size_,3.0*sin(elapsed*1.6),ambient)
	else: sprite(art.fair(what),pt+Vector2(0,6*k-lift_),Vector2.ONE*size_,0,ambient)
	if what=="stall" and light>0.1: lamp(pt-Vector2(0,size_*0.5),size_*0.7,Color(1,0.62,0.28,light*0.32))
	hits.append([Rect2(pt-Vector2(size_*0.45,size_*0.9),Vector2(size_*0.9,size_*0.95)),"moment",0])

## Flags and lights on strings over the square, and petals or paper in the air.
func garlands(m:Transform2D):
	var mid: Vector2=Moments.spot(c)
	var wed:=Moments.kind(c)=="wedding"
	var poles: Array[Vector2]=[Vector2(-168,-116),Vector2(172,-116),Vector2(-196,72),Vector2(188,72)]
	if wed: poles=[Vector2(-170,-50),Vector2(170,-50)]
	var tones:=[Color("e8564f"),Color("ffd15c"),Color("4fb3bf"),Color("8a6fd0")] if not wed else [Color("fff3ea"),Color("ffc9d6"),Color("fff3ea"),Color("f6b7c6")]
	var k:=magnify
	for i in range(0,poles.size(),2):
		var a: Vector2=m*(mid+poles[i])
		var b: Vector2=m*(mid+poles[i+1])
		for q in [a,b]:
			draw_line(q,q-Vector2(0,122*k),INK,8*k,true)
			draw_line(q,q-Vector2(0,121*k),Color("a06a44")*Color(ambient,1),4.6*k,true)
		var last:=a-Vector2(0,120*k)
		var n:=16
		for j in range(1,n+1):
			var u:=float(j)/n
			var at:=(a-Vector2(0,120*k)).lerp(b-Vector2(0,120*k),u)+Vector2(0,(sin(u*PI)*38+2*sin(elapsed*2+j))*k)
			draw_line(last,at,INK,2.4*k,true)
			var mid_:=(last+at)*0.5
			var tone: Color=tones[j%4]*Color(ambient,1)
			if light>0.35 and j%2: 
				draw_circle(mid_+Vector2(0,6*k),6*k,INK,true,-1,true)
				draw_circle(mid_+Vector2(0,6*k),4.4*k,Color("ffe6a0"),true,-1,true)
				lamp(mid_+Vector2(0,6*k),40*k,Color(1,0.72,0.36,0.17*light))
			else: draw_colored_polygon(PackedVector2Array([last+Vector2(2*k,0),at-Vector2(2*k,0),mid_+Vector2(3*k*sin(elapsed*3+j),19*k)]),tone)
			last=at
	if randf()<puppet.step_dt*(9 if not low else 3):
		add_bit([mid+Vector2(randf_range(-300,300),randf_range(-260,-120)),Vector2(randf_range(-20,20),randf_range(24,46)),3.2,3.2,"paper" if not wed else "heart",randf_range(6,10) if not wed else randf_range(9,14),randf()])

const Wonders=preload("res://wonders.gd")
## A great work. Bigger than anything else in the valley, and never quite still.
func wonder(m:Transform2D, w:Array):
	var kind: String=w[0]
	var at: Vector2=w[2]
	var pt: Vector2=m*at
	var size: float=w[3]*magnify
	var pop:=1.0
	if shakes.has("up"+kind):
		var t: float=elapsed-shakes["up"+kind]
		pop=1.0+0.16*exp(-t*4)*sin(t*14)
	var wall:=kind=="Great wall"
	if not wall: shade(pt-Vector2(0,size*0.03),size*0.46,0.42)
	var paint:=ambient if wall else veil(at,w[3]*0.40,w[3]*0.80)
	draw_set_transform(pt,0,Vector2(2.0-pop,pop))
	draw_texture_rect(art.wonder(kind,w[1]),Rect2(Vector2(-size/2,-size*0.93),Vector2.ONE*size),false,paint)
	draw_set_transform(Vector2.ZERO)
	if w[1]<3:
		if not wall: crane(pt+Vector2(-w[3]*0.42,4)*magnify,magnify*1.25,int(at.x))
		if randf()<0.04 and not low: bit(at+Vector2(randf_range(-80,80),randf_range(-120,-10)),Vector2(0,-14),0.8,"dust",15)
	else:
		match kind:
			"Cathedral":
				if light>0.1:
					for x in [-0.28,0.0,0.28]: lamp(pt+Vector2(x*size,-size*0.34),size*0.20,[Color(0.5,0.8,1,light*0.7),Color(1,0.7,0.5,light*0.8),Color(0.5,0.8,1,light*0.7)][int(x*4+1.5)%3])
				for i in 3:       # doves about the towers
					var a:=elapsed*(0.5+i*0.07)+i*2.1
					var d:=pt+Vector2(cos(a)*size*0.40,-size*0.86+sin(a*2.0)*size*0.05+i*9*magnify)
					var flap:=sin(elapsed*11+i)*4*magnify
					draw_polyline(PackedVector2Array([d+Vector2(-7*magnify,-flap),d,d+Vector2(7*magnify,-flap)]),Color(1,1,1,0.95)*Color(ambient,1),2.6*magnify,true)
			"Lighthouse harbor":
				var top:=pt+Vector2(-size*0.219,-size*0.78)
				lamp(top,size*(0.12+0.02*sin(elapsed*3)),Color(1,0.86,0.45,0.35+0.6*light))
				if light>0.05:
					var turn:=sin(elapsed*0.7)
					for side in [-1.0,1.0]:
						var out:=Vector2(side*size*1.5*turn,size*0.10)
						draw_primitive(PackedVector2Array([top-Vector2(0,5*magnify),top+out-Vector2(0,size*0.14),top+out+Vector2(0,size*0.14),top+Vector2(0,5*magnify)]),PackedColorArray([Color(1,0.94,0.66,0.55*light),Color(1,0.94,0.66,0),Color(1,0.94,0.66,0),Color(1,0.94,0.66,0.55*light)]),PackedVector2Array())
			"Observatory":
				if light>0.1:
					for x in [-0.165,0.165]: lamp(pt+Vector2(x*size,-size*0.12),size*0.15,Color(0.5,0.8,1,light*0.8))
					if fmod(elapsed,3.4)<0.03 and not low: add_bit([at+Vector2(w[3]*0.30,-w[3]*0.84),Vector2(randf_range(-20,20),-60),1.4,1.4,"star",13.0,randf()*6])
			"Colossus":
				var g:=fmod(elapsed,4.2)/0.7
				if g<1: sprite(art.tool("star"),pt+Vector2(size*(0.12-0.2*g),-size*(0.78-0.5*g)),Vector2.ONE*size*0.13*sin(g*PI),g*3)
			"Great wall":
				if light>0.1:
					for x in [-0.46,0.0]: lamp(pt+Vector2(x*size,-size*0.40),size*0.17,Color(1,0.6,0.25,light*0.7))
	if not wall: hits.append([Rect2(pt-Vector2(size*0.40,size*0.80),Vector2(size*0.80,size*0.80)),"wonder",kind])
	elif w[1]>0: hits.append([Rect2(pt-Vector2(size*0.5,size*0.42),Vector2(size,size*0.42)),"wonder",kind])

## What a building gathers around itself as it grows. [from level, what, across, down, how big, behind?]
const FINERY=[[2,"bush",-0.47,0.02,0.26,true],[2,"barrel",0.44,0.03,0.17,false],[3,"lamp",-0.40,0.05,0.42,false],[3,"flowers",0.36,0.07,0.20,false],
	[4,"pave",0.0,0.03,1.0,true],[4,"lamp",0.42,0.05,0.42,false],[5,"banner",-0.52,-0.02,0.46,true],[5,"banner",0.52,-0.02,0.46,true],[6,"flowers",-0.30,0.08,0.20,false],
	[7,"fount",-0.60,0.10,0.24,false],[8,"brazier",0.60,0.07,0.24,false],[9,"bunting",0.0,-0.02,1.04,false]]
const SPAN=[[2,"lamp",-0.46,-0.02,0.20,false],[2,"lamp",0.46,-0.02,0.20,false],[3,"flowers",-0.52,0.04,0.11,false],[3,"flowers",0.52,0.04,0.11,false],[5,"banner",-0.40,-0.42,0.22,true],[5,"banner",0.40,-0.42,0.22,true]]
const BARE=["Gate","Wall","Bridge","Quarry","Mine"]
func finery(kind:String, rank:int, pt:Vector2, size:float, paint:Color, behind:bool):
	for f in (SPAN if kind=="Bridge" else FINERY):
		if rank<f[0] or f[5]!=behind: continue
		if kind in BARE and kind!="Bridge" and f[1] in ["pave","flowers","bush"]: continue
		if kind=="Gate" and absf(f[2])<0.4: continue
		var at:=pt+Vector2(f[2],f[3])*size
		var w: float=f[4]*size
		match f[1]:
			"pave":
				draw_set_transform(pt+Vector2(0,size*0.035),0,Vector2(1,0.26))
				draw_circle(Vector2.ZERO,size*0.54,Color("8d8478")*Color(ambient,1),true,-1,true)
				draw_circle(Vector2.ZERO,size*0.52,Color("cbbfa9")*Color(ambient,1),true,-1,true)
				for i in 3: draw_arc(Vector2.ZERO,size*(0.26+i*0.12),0,TAU,40,Color("a89d8a")*Color(ambient,1),size*0.010,true)
				for i in 14: draw_line(Vector2.from_angle(i*TAU/14)*size*0.26,Vector2.from_angle(i*TAU/14)*size*0.52,Color("a89d8a")*Color(ambient,1),size*0.010,true)
				draw_set_transform(Vector2.ZERO)
			"lamp":
				shade(at,w*0.16,0.3)
				draw_line(at,at-Vector2(0,w),INK,size*0.026,true)
				draw_line(at-Vector2(0,size*0.008),at-Vector2(0,w),Color("6b5a4e")*Color(ambient,1),size*0.013,true)
				sprite(art.good("lantern"),at-Vector2(0,w*0.72),Vector2.ONE*w*0.46,0,paint)
				if light>0.05: lamp(at-Vector2(0,w*0.92),size*0.42,Color(1,0.72,0.32,0.9*light))
			"banner":
				draw_line(at,at-Vector2(0,w*1.05),INK,size*0.024,true)
				draw_line(at,at-Vector2(0,w*1.05),Color("d8a640")*Color(ambient,1),size*0.012,true)
				puppet.sway(self,art.part("flag"),at+Vector2(w*0.28,-w*0.52),Vector2(w*0.58,w*0.52),size*0.018*sin(elapsed*3.6+f[2]*9),paint)
			"fount":
				for ring in [[0.50,INK],[0.46,Color("b9b0a4")],[0.37,Color("5b7f9a")],[0.34,Color("63c3e6")]]:
					draw_set_transform(at-Vector2(0,w*0.10),0,Vector2(1,0.46))
					draw_circle(Vector2.ZERO,w*ring[0],ring[1]*(Color.WHITE if ring[0]==0.50 else Color(ambient,1)),true,-1,true)
				draw_set_transform(Vector2.ZERO)
				draw_line(at-Vector2(0,w*0.08),at-Vector2(0,w*0.62),INK,w*0.17,true)
				draw_line(at-Vector2(0,w*0.10),at-Vector2(0,w*0.60),Color("cfc6b8")*Color(ambient,1),w*0.10,true)
				for i in 8:
					var k:=fposmod(elapsed*0.9+i*0.125,1.0)
					var side:=-1.0 if i%2 else 1.0
					draw_circle(at+Vector2(side*w*0.34*k,-w*0.64-w*0.30*k+w*0.80*k*k),w*0.040*(1.2-k*0.5),Color(0.72,0.92,1,0.95)*Color(ambient,1),true,-1,true)
			"bunting":
				var last:=at+Vector2(-w*0.5,-size*0.45)
				for i in range(1,13):
					var k:=i/12.0
					var next:=at+Vector2(w*(k-0.5),-size*0.45+size*0.13*sin(k*PI)+size*0.006*sin(elapsed*2.4+i))
					draw_line(last,next,INK,size*0.010,true)
					var mid:=(last+next)*0.5
					var half:=size*0.034
					var swing_:=size*0.010*sin(elapsed*3.1+i*0.8)
					draw_colored_polygon(PackedVector2Array([mid+Vector2(-half*1.25,-1),mid+Vector2(half*1.25,-1),mid+Vector2(swing_,half*2.5)]),INK)
					draw_colored_polygon(PackedVector2Array([mid+Vector2(-half*0.85,2),mid+Vector2(half*0.85,2),mid+Vector2(swing_,half*1.8)]),[Color("d8443f"),Color("f3c04b"),Color("3f9c8f"),Color("fff0c8")][i%4]*Color(ambient,1))
					last=next
			"bush","flowers":
				puppet.sway(self,art.part(f[1]),at+Vector2(0,w*0.08),Vector2(w,w),size*0.006*sin(elapsed*1.4+f[2]*7),paint)
			_:
				shade(at,w*0.4,0.3)
				sprite(art.piece(f[1]),at+Vector2(0,w*0.06),Vector2(w,w),0,paint)
				if f[1]=="brazier": flame(at-Vector2(0,w*0.52),w*0.20)

## How hard the wind blows: gently always, in gusts, and hard in a storm.
func wind() -> float:
	return {"Thunder":2.2,"Rain":1.5,"Fog":0.4,"Snow":0.8}.get(c.town.weather if c else "",1.0)*(1.0+0.35*sin(elapsed*0.37)+0.2*sin(elapsed*1.13))

## Everything on a building that turns, swings, waves or burns.
func machinery(kind:String, pt:Vector2, size:float, paint:Color, under:bool):
	if Paper.house(kind): return          # those are drawn in one piece
	var unit:=size/254.0
	var origin:=pt+Vector2(-size*0.5,-size*0.93)-Vector2(unit,unit)
	var sheet=preload("res://art/homes_parts.webp")
	var blow:=wind()
	var n:=0
	for p in art.Move.PARTS.get(kind,[]):
		n+=1
		if p[11]!=under: continue
		draw_set_transform(Vector2.ZERO)
		var hub: Vector2=origin+Vector2(p[6],p[7])*unit
		var region:=Rect2(p[0],p[1],p[2],p[3])
		var spot:=Rect2(Vector2(p[4]-p[6],p[5]-p[7])*unit,Vector2(p[2],p[3])*unit)
		var phase:=n*1.7+kind.length()
		match p[8]:
			"spin":
				var speed: float=p[10]
				if under: draw_circle(hub,minf(spot.size.x,spot.size.y)*0.52,Color(0.20,0.13,0.10,paint.a)*Color(ambient,1),true,-1,true)
				draw_set_transform(hub,mill_turn if kind=="Mill" else (elapsed*speed if kind!="Sawmill" or p[7]>162 else elapsed*speed*(0.35+0.65*smoothstep(-0.3,0.3,sin(elapsed*0.8)))))
				draw_texture_rect_region(sheet,spot,region,paint)
			"swing","nod":
				var push: float=p[9]*(0.35+0.65*blow) if p[8]=="swing" and kind!="Mine" else p[9]
				if kind in ["Church","School"]: push=p[9]*(1.0 if c.town.hour in [6,12,18] else 0.12)
				draw_set_transform(hub,deg_to_rad(push*(sin(elapsed*p[10]+phase)+0.35*sin(elapsed*p[10]*2.3+phase))))
				draw_texture_rect_region(sheet,spot,region,paint)
				if kind=="Mine" : lamp(hub+Vector2(0,26*unit),size*0.30,Color(1,0.72,0.3,0.45+0.1*sin(elapsed*9)))
			"flag","line","hang": cloth(sheet,hub,spot,region,p,paint,phase,blow,unit)
			"clock":
				var hour: float=c.town.hour+(clampf(game.clock/game.HOUR,0,1) if game else 0.0)
				for h in [[hour/12.0*TAU,0.52,3.4],[hour*TAU,0.80,2.2]]:
					draw_line(hub,hub+Vector2.UP.rotated(h[0])*p[9]*h[1]*unit,Color(INK,paint.a),h[2]*unit,true)
				draw_circle(hub,1.8*unit,Color("8a5a2b"),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	if under: return
	match kind:
		"Sawmill":           # water pouring over the wheel
			var bed:=[Vector2(66,122),Vector2(84,129),Vector2(94,146),Vector2(99,170),Vector2(102,194),Vector2(92,204),Vector2(84,228)]
			for i in 15:
				var t:=fposmod(elapsed*0.85+i*0.381,1.0)
				var side:=(i%5-2)*4.2
				var line:=PackedVector2Array()
				for k in 4:
					var q:=clampf(t+k*0.030,0,1)*(bed.size()-1.001)
					line.append(origin+(bed[int(q)].lerp(bed[int(q)+1],fmod(q,1.0))+Vector2(side*(0.5+0.5*minf(q,1.6)),0))*unit)
				draw_polyline(line,Color(0.93,1,1,0.80*sin(t*PI)*paint.a),(1.6+i%3*0.6)*unit,true)
			for i in 6:
				var t:=fposmod(elapsed*1.6+i*0.17,1.0)
				draw_circle(origin+Vector2(84+(i-2.5)*7*(0.6+t),227-9*sin(t*PI))*unit,(3.4-2.4*t)*unit,Color(0.95,1,1,0.75*(1-t)*paint.a),true,-1,true)
			if not low and randf()<0.05 and sin(elapsed*0.8)>0.3: bit(ground(origin+Vector2(186,158)*unit),Vector2(randf_range(-30,30),-40),0.5,"wood",3.5)
		"Forge":
			var heart:=origin+Vector2(168,187)*unit
			flame(heart,size*0.055)
			flame(heart+Vector2(-13,1)*unit,size*0.036)
			flame(heart+Vector2(13,1)*unit,size*0.036)
		"Mage tower":
			var star:=origin+Vector2(123,17)*unit
			var glint:=0.5+0.5*sin(elapsed*2.1)
			draw_line(star-Vector2(0,17*glint)*unit,star+Vector2(0,17*glint)*unit,Color(1,1,0.8,0.8*glint),2*unit,true)
			draw_line(star-Vector2(17*glint,0)*unit,star+Vector2(17*glint,0)*unit,Color(1,1,0.8,0.8*glint),2*unit,true)
			if not low and randf()<0.06: bit(ground(star+Vector2(randf_range(-60,60),randf_range(20,150))*unit),Vector2(0,-16),1.2,"star",7)
		"Mine":
			if not low and randf()<0.03: bit(ground(origin+Vector2(randf_range(100,150),randf_range(165,178))*unit),Vector2.ZERO,0.6,"star",9)

## Flags, bunting and hanging things: a strip of cloth cut into slices, each a little behind the last.
func cloth(sheet:Texture2D, hub:Vector2, spot:Rect2, region:Rect2, p:Array, paint:Color, phase:float, blow:float, unit:float):
	var pts:=PackedVector2Array()
	var uvs:=PackedVector2Array()
	var order:=PackedInt32Array()
	var whole:=sheet.get_size()
	const N:=7
	for i in N+1:
		var k:=float(i)/N
		if p[8]=="hang":         # held at the top
			var off:=Vector2(p[9]*k*k*sin(elapsed*p[10]*(0.6+0.4*blow)+phase-k*1.2)*unit,0)
			for side in 2:
				pts.append(hub+spot.position+off+Vector2(spot.size.x*side,spot.size.y*k))
				uvs.append((region.position+Vector2(region.size.x*side,region.size.y*k))/whole)
		else:
			var free: float=(k if p[9]>0 else 1.0-k) if p[8]=="flag" else sin(k*PI)
			var beat: float=elapsed*p[10]*(0.55+0.45*blow)+phase-(k if p[9]>0 else 1.0-k)*4.2
			var wave: float=sin(beat)*free*(3.4*minf(blow,1.8) if p[8]=="flag" else p[9]*blow)*unit
			var pull: float=cos(beat)*free*1.6*unit*signf(p[9])
			for side in 2:
				pts.append(hub+spot.position+Vector2(spot.size.x*k-pull,spot.size.y*side+wave))
				uvs.append((region.position+Vector2(region.size.x*k,region.size.y*side))/whole)
		if i<N: order.append_array([i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(),order,pts,PackedColorArray([paint]),uvs,PackedInt32Array(),PackedFloat32Array(),sheet.get_rid())

func cottage(m:Transform2D, i:int):
	var at: Vector2=town.homes[i][0]
	var pt: Vector2=m*at
	var size:=(238+8*(i%3))*magnify
	shade(pt,size*0.48,0.40)
	draw_set_transform(pt,0,Vector2(-1 if i%2 else 1,1))
	draw_texture_rect(art.stage_of("House",c.town.level("House")-i-1),Rect2(Vector2(-size/2,-size*0.93),Vector2.ONE*size),false,veil(at,size/magnify*0.42,size/magnify*0.86))
	draw_set_transform(Vector2.ZERO)
	if not low and randf()<0.02:
		add_bit([at+Vector2(-34 if i%2 else 34,-150),Vector2(9,-34),2.0,2.0,"smoke",8.0,randf()*6])
	if light>0.2:
		lamp(pt+Vector2(0,-size*0.24),size*0.5,Color(1.0,0.66,0.26,light*0.7))
	hits.append([Rect2(pt-Vector2(size*0.44,size*0.86),Vector2(size*0.88,size*0.86)),"build","House"])

func fire(m:Transform2D):
	var pt: Vector2=m*town.FIRE
	shade(pt,40*magnify)
	sprite(art.piece("campfire"),pt+Vector2(0,8)*magnify,Vector2.ONE*70*magnify,0,ambient)
	flame(pt-Vector2(0,1)*magnify,22*magnify)

## A flame is three licking tongues and a pool of light.
func flame(at:Vector2, size:float):
	for k in 3:
		var w: float=size*[0.62,0.44,0.24][k]
		var h: float=size*([1.55,1.12,0.66][k]+0.2*sin(elapsed*11+k*2.1+at.x))
		var tip:=at+Vector2(size*0.16*sin(elapsed*7+k+at.x),-h)
		draw_colored_polygon(PackedVector2Array([at+Vector2(-w*0.55,0),at+Vector2(-w*0.72,-h*0.32),at+Vector2(-w*0.28,-h*0.62),tip,at+Vector2(w*0.36,-h*0.6),at+Vector2(w*0.72,-h*0.30),at+Vector2(w*0.55,0)]),[Color("e8482a"),Color("ff9a2e"),Color("ffe98a")][k])
	lamp(at-Vector2(0,size*0.6),size*(4.6+0.35*sin(elapsed*9+at.x)),Color(1.0,0.55,0.20,0.40+0.3*light))
	if not low and randf()<0.05:
		add_bit([ground(at) if over() else at,Vector2(randf_range(-12,12),-70),0.9,0.9,"ember",4.0,randf()*6])

func well(m:Transform2D):
	var pt:=m*Vector2(1280,950)
	shade(pt,58*magnify)
	if Paper.on:
		sprite(Paper.tile("fountain"),pt+Vector2(0,30)*magnify,Vector2.ONE*150*magnify,0,ambient)
		return
	for ring in [[66,0,INK],[62,0,Color("9b9184")],[66,13,INK],[62,13,Color("d8cfbf")],[49,13,INK],[45,13,Color("45b4d2")],[30,13,Color("7fd6e6")]]:
		draw_set_transform(pt-Vector2(0,ring[1])*magnify,0,Vector2(magnify,magnify*0.46))
		draw_circle(Vector2.ZERO,ring[0],ring[2],true,-1,true)
	draw_set_transform(pt,0,Vector2.ONE*magnify)
	draw_rect(Rect2(-9,-52,18,42),INK)
	draw_rect(Rect2(-6,-49,12,37),Color("d8cfbf"))
	draw_set_transform(Vector2.ZERO)
	for i in 9:
		var a:=i*TAU/9+elapsed*0.4
		var t:=fmod(elapsed*1.1+i*0.31,1.0)
		var d:=pt+Vector2(cos(a)*34*t,-52+sin(a)*13*t+44*t*t-70*t*(1-t))*magnify
		draw_circle(d,(4.4-2*t)*magnify,Color(0.86,0.98,1,0.85),true,-1,true)

func crane(foot:Vector2, k:float, n:int):
	var top:=foot+Vector2(0,-150)*k
	var turn:=0.7+0.3*sin(elapsed*0.8+n)
	var tip:=top+Vector2(104*turn,-12)*k
	var tail:=top+Vector2(-34*turn,6)*k
	var load_at:=tip+Vector2(3*sin(elapsed*1.6+n),(46+20*sin(elapsed*0.6+n)))*k
	for pass_ in [[INK,1.0],[Color("c58c4f"),0.0]]:
		var extra: float=pass_[1]*5*k
		draw_line(foot,top,pass_[0],9*k+extra,true)
		draw_line(tail,tip,pass_[0],7*k+extra,true)
		if extra:
			draw_line(tip,load_at,INK,2.5*k,true)
		draw_rect(Rect2(load_at-Vector2(16*k+extra/2,extra/2),Vector2(32*k+extra,15*k+extra)),pass_[0])

func person(m:Transform2D, i:int):
	var f: Dictionary=town.folk[i]
	var p: Dictionary=c.town.people[i]
	var pt: Vector2=stands(m,f.at)
	var size: float=town.ADULT*clampf(0.42+p.age*0.036,0.5,1.0)*(0.95 if p.age>65 else 1.0)*magnify
	var key: String="p"+p.name
	facing[key]=f.face
	var pose: String=f.pose
	var with: String=f.hold
	var swing:=0.0
	if pose=="Working" and f.path.is_empty() and with in ["axe","pick","hammer","hoe","broom","basket","rod"]:
		# A few strokes, then a breather. Nobody works like a clock.
		var t: float=elapsed*(0.72+0.03*(i%7))+i*0.37
		if fmod(t,6.0)<4.4: swing=fmod(t,1.0)
		else: pose="Idle"
		if with in ["axe","pick","hammer","hoe"] and swing>0.52 and swing<0.55 and not low:
			for k in 3: bit(f.at+Vector2(25*f.face,-16),Vector2(randf_range(-60,60),randf_range(-120,-40)),0.4,{"axe":"wood","pick":"stone","hoe":"leaf"}.get(with,"spark"),6)
	if f.gest!="": pose=f.gest
	puppet.going=f.speed*magnify/size
	# Keep distinctive professions, costumes, tools and gestures on the original rig
	# until their corresponding 3D models have been authored.
	var model: Texture2D=spatial.figure(int(Looks.genes(p)[1]),pose) if with=="" and p.job in ["Settler","Farmer"] and p.age>=16 and p.age<58 and not p.get("festive",false) else null
	if model:
		shade(pt,size*0.34,0.42)
		spatial_tile(model,pt,size,ambient,float(f.face))
	else:
		actor(Looks.of(p),pt,size,key,pose,Color.WHITE,swing,0,0.35 if p.age<8 else 0.0,with)
	if f.get("heart",0.0)>0:
		var h: float=f.heart
		sprite(art.icon(12),pt+Vector2(6*sin(elapsed*5),-size*(1.12+0.22*(1.0-h))),Vector2.ONE*size*0.30,0,Color(1,1,1,minf(1,h*2)))
	if grab.get("kind","")=="person" and grab.i==i: return
	if lens=="": needs(p,pt-Vector2(0,size*1.12),23*magnify)
	hits.append([Rect2(pt-Vector2(size*0.5,size*1.05),Vector2(size,size*1.1)),"person",i])

func beast(m:Transform2D, i:int):
	var b: Dictionary=town.beasts[i]
	facing["b"+b.id]=b.face
	var pt:=stands(m,b.at)
	var a: Dictionary=Estate.animal(c,b.id.trim_prefix("a").to_int()) if b.id.begins_with("a") else {}
	if a and Tasks.list(c).any(func(t):return t.type=="stray" and t.ref==str(a.id)): return
	var hide=Paper.coated(art.beast(b.art),a.get("coat",0))
	actor(hide,pt,b.size*magnify,"b"+b.id,b.pose,Paper.hide(hide,Estate.COATS[a.coat]) if a else Color.WHITE,0,0,clampf(1.6-1.6*Estate.size(a),0,1) if a else 0.0)
	var tall: float=b.size*magnify
	if a:
		if a.ready: balloon(pt-Vector2(0,tall*1.05),Estate.KINDS[a.kind][2],16*magnify)
		elif a.due>=0: balloon(pt-Vector2(0,tall*1.05),"baby",15*magnify)
		elif a.fed<30: balloon(pt-Vector2(0,tall*1.05),"grass",15*magnify)
		hits.append([Rect2(pt-Vector2(tall*0.55,tall*1.05),Vector2(tall*1.1,tall*1.1)),"animal",a.id])

## A picture in a round balloon, bobbing.
func balloon(at:Vector2, what:String, r:float, edge:=INK, ring:=-1.0):
	at.y-=r*0.9+r*0.14*sin(elapsed*2.6+at.x)
	sky.queue.append(["balloon",[at,what,r,edge,ring]])

func needs(p:Dictionary, at:Vector2, r:float):
	var n:=Estate.need(c,p)
	if n=="" or selected>=0: return
	var beat:=fmod(elapsed+absi(hash(p.name))%40*0.1,4.0)
	if beat<2.4: sky.queue.append(["picture",[n,at-Vector2(0,r*0.5+3*sin(elapsed*3)),r,minf(1,minf(beat,2.4-beat)*4)]])

func think(at:Vector2, signs:Array, age:float, life:float):
	sky.queue.append(["think",[at,signs,age,life]])

func draw_prizes():
	for q in prizes: sky.queue.append(["prize",[to_screen(q[2]) if over() else q[2],q[0],q[1],q[3]]])

## The tool swings by itself: nobody is holding it, except you.
func hand_tool(m:Transform2D):
	var t:=1.0-fmod(action_time,0.62)/0.62
	var turn: float=-1.15+1.9*puppet.strike(t) if tool in ["axe","pick","hammer","hoe"] else 0.2*sin(elapsed*9)
	var at: Vector2=m*(target+Vector2(-44,-30))
	draw_set_transform(at,turn,Vector2.ONE*magnify)
	draw_texture_rect(art.tool(tool) if tool in art.TOOLS else art.mark(tool),Rect2(-30,-70,60,60),false)
	draw_set_transform(Vector2.ZERO)

func board(m:Transform2D):
	var pt: Vector2=m*town.BOARD
	var size:=116*magnify
	shade(pt,size*0.42,0.4)
	sprite(art.station("notice"),pt+Vector2(0,4)*magnify,Vector2.ONE*size,0,ambient)
	var n: int=Tasks.list(c).size()+c.quests.quests.filter(func(q):return q.status=="Open").size()
	if n>0:
		var at:=pt+Vector2(size*0.42,-size*0.92)
		sky.queue.append(["count",[n,at,magnify]])
	hits.append([Rect2(pt-Vector2(size*0.5,size),Vector2(size,size*1.05)),"board",0])

## The caravan comes up the south road before seven and leaves by it after eight in the evening.
var cart_at:=Vector2.INF
var cart_road:=PackedVector2Array()
var cart_way:=1.0
func cart_spot() -> Vector2:
	var s: Dictionary=Estate.st(c).caravan
	if s.is_empty() or s.day!=c.town.day: return Vector2.INF
	if Estate.caravan_here(c): return town.CART
	var h: float=c.town.hour+(clampf(game.clock/game.HOUR,0,1) if game else 0.0)
	var k:=-1.0
	if h>=5.0 and h<7.0: k=(h-5.0)/2.0
	elif h>=20.0 and h<22.0: k=1.0-(h-20.0)/2.0
	if k<0: return Vector2.INF
	if cart_road.is_empty(): cart_road=PackedVector2Array([Vector2(1275,1700)])+PackedVector2Array([Vector2(1275,1560)])+town.path(Vector2(1275,1560),town.CART)
	var all:=0.0
	for i in cart_road.size()-1: all+=cart_road[i].distance_to(cart_road[i+1])
	var left:=all*k
	for i in cart_road.size()-1:
		var d:=cart_road[i].distance_to(cart_road[i+1])
		if left<=d:
			var dx:=(cart_road[i+1].x-cart_road[i].x)*(1.0 if h<12 else -1.0)
			if absf(dx)>8: cart_way=signf(dx)
			return cart_road[i].lerp(cart_road[i+1],left/maxf(d,0.01))
		left-=d
	return town.CART

func caravan(m:Transform2D):
	var pt: Vector2=m*cart_at
	if not Estate.caravan_here(c):      # on the road
		var step:=sin(elapsed*9.0)
		facing["mule"]=cart_way
		facing["trader"]=cart_way
		shade(pt,70*magnify,0.4)
		sprite(art.mark("cart"),pt+Vector2(0,10-absf(step)*2.5)*magnify,Vector2.ONE*132*magnify,0.02*step,ambient)
		actor(art.frame(24),pt+Vector2(96*cart_way,4)*magnify,96*magnify,"mule","Walking")
		actor(art.trader(),pt+Vector2(-86*cart_way,6)*magnify,66*magnify,"trader","Walking")
		return
	facing["mule"]=1.0
	actor(art.frame(24),pt+Vector2(96,4)*magnify,96*magnify,"mule","Idle" if fmod(elapsed,9)<6 else "Eating")
	shade(pt,70*magnify,0.4)
	sprite(art.mark("cart"),pt+Vector2(0,10)*magnify,Vector2.ONE*132*magnify,0,ambient)
	facing["trader"]=-1.0
	actor(art.trader(),pt+Vector2(-86,6)*magnify,66*magnify,"trader","Waving" if fmod(elapsed,6)<1.6 else "Idle")
	balloon(pt-Vector2(0,122)*magnify,Estate.st(c).caravan.want[int(elapsed/2)%2],24*magnify,Color("b07a1e"))
	hits.append([Rect2(pt-Vector2(110,130)*magnify,Vector2(240,142)*magnify),"caravan",0])

## A job waiting in the world.
func task(m:Transform2D, t:Dictionary):
	if t.is_empty() or (not grab.is_empty() and grab.get("id",-1)==t.id): return
	var pt: Vector2=stands(m,t.at)
	var k:=magnify
	var ring: float=float(t.left)/maxf(1,t.all)
	match t.type:
		"crate":
			shade(pt,30*k,0.45)
			sprite(art.mark("box"),pt+Vector2(0,6)*k,Vector2.ONE*(58+2*sin(elapsed*4))*k,0,ambient)
			balloon(pt-Vector2(0,56)*k,t.icon,24*k,INK,ring)
			hits.append([Rect2(pt-Vector2(44,100)*k,Vector2(88,112)*k),"task",t.id])
		"repair":
			var tall: float=town.house_size(t.ref,c.town.level(t.ref))*k
			cracks(pt,tall)
			if not low and randf()<0.05: bit(t.at+Vector2(randf_range(-60,60),-tall/k*0.5),Vector2(0,40),0.5,"dust",10)
			balloon(pt-Vector2(0,tall*0.86),"hammer",30*k,Color("b43538"),ring)
			hits.append([Rect2(pt-Vector2(tall*0.44,tall*1.2),Vector2(tall*0.88,tall*1.2)),"task",t.id])
		"fire":
			var tall: float=town.house_size(t.ref,c.town.level(t.ref))*k
			var left: float=1.0-float(t.step)/t.need
			for i in 5: flame(pt+Vector2((-0.30+i*0.15)*tall,-(0.30+0.22*(i%2))*tall),tall*0.13*(0.4+0.6*left))
			if randf()<0.25: bit(t.at+Vector2(randf_range(-60,60),-tall/k*0.7),Vector2(randf_range(-10,30),-60),1.6,"smoke",17)
			balloon(pt-Vector2(0,tall*0.92),"water",32*k,Color("d2381f"),ring)
			hits.append([Rect2(pt-Vector2(tall*0.44,tall*1.2),Vector2(tall*0.88,tall*1.2)),"task",t.id])
		"stray":
			var a:=Estate.animal(c,t.ref.to_int())
			if a.is_empty(): return
			facing["lost"]=signf(sin(elapsed*0.6))
			var tall: float=Estate.KINDS[a.kind][6]*Estate.size(a)*k
			var hide=Paper.coated(art.beast(Estate.KINDS[a.kind][5]),a.coat)
			actor(hide,pt,tall,"lost","Idle" if fmod(elapsed,5)<3 else "Sad",Paper.hide(hide,Estate.COATS[a.coat]))
			balloon(pt-Vector2(0,tall*1.02),"home",26*k,INK,ring)
			hits.append([Rect2(pt-Vector2(tall*0.6,tall*1.5),Vector2(tall*1.2,tall*1.6)),"task",t.id])
		"fox":
			var way: Vector2=t.at.lerp(t.to,clampf(1.0-ring+0.05*sin(elapsed),0,1))
			var on: Vector2=stands(m,way)
			facing["fox"]=signf(t.to.x-t.at.x+0.1)
			actor(art.beast(16),on,46*k,"fox","Walking",Color(1.25,0.78,0.52))
			for e in 2: lamp(on+Vector2(13+e*5,-31)*k,9*k,Color(1,0.9,0.3,0.9*light))
			balloon(on-Vector2(0,48)*k,"fox",24*k,Color("b43538"),ring)
			hits.append([Rect2(on-Vector2(46,100)*k,Vector2(92,112)*k),"task",t.id])
		"child":
			var p:=Tasks.person(c,t.who)
			if p.is_empty(): return
			facing["hid"]=1.0
			var peek:=0.5+0.5*sin(elapsed*1.3)
			actor(Looks.of(p),pt+Vector2(8*peek,4)*k,38*k,"hid","Waving" if peek>0.6 else "Idle")
			sprite(art.part("bush"),pt+Vector2(0,14)*k,Vector2(84,76)*k,0,ambient)
			if fmod(elapsed,3.0)<1.2: balloon(pt-Vector2(-6,46)*k,"star",13*k)
			hits.append([Rect2(pt-Vector2(48,80)*k,Vector2(96,96)*k),"task",t.id])
		"quarrel":
			for side in 2:
				var p:=Tasks.person(c,[t.who,t.other][side])
				if p.is_empty(): continue
				facing["row%d"%side]=1.0 if side==0 else -1.0
				actor(Looks.of(p),pt+Vector2(-30+side*60,0)*k,town.ADULT*k,"row%d"%side,"Working" if int(elapsed*0.8+side)%2 else "Talking",Color.WHITE,fmod(elapsed*1.2+side*0.5,1.0))
			balloon(pt-Vector2(0,74)*k,"angry",27*k,Color("b43538"),ring)
			hits.append([Rect2(pt-Vector2(70,130)*k,Vector2(140,142)*k),"task",t.id])
		"thief":
			var p:=Tasks.person(c,t.who)
			if p.is_empty(): return
			var x:=42*sin(elapsed*0.7)
			facing["thief"]=signf(cos(elapsed*0.7))
			actor(Looks.of(p),pt+Vector2(x,0)*k,town.ADULT*0.96*k,"thief","Walking",Color(0.55,0.55,0.75),0,0,0,"sack")
			balloon(pt+Vector2(x,-70)*k,"charm",25*k,Color("b43538"),ring)
			hits.append([Rect2(pt+Vector2(x-48,-124)*k,Vector2(96,136)*k),"task",t.id])

func cracks(pt:Vector2, tall:float):
	for i in 3:
		var at:=pt+Vector2((-0.24+i*0.22)*tall,-(0.34+0.12*(i%2))*tall)
		draw_polyline(PackedVector2Array([at,at+Vector2(0.03,0.05)*tall,at+Vector2(-0.01,0.09)*tall,at+Vector2(0.035,0.15)*tall]),INK,0.014*tall,true)

## Where a held thing should go, and the thing itself, up in the air under the finger.
func carried_up(m:Transform2D):
	var at: Vector2=m*grab.at
	var k:=magnify
	var goal:=Vector2.INF
	match grab.kind:
		"crate","stray": goal=Tasks.find(c,grab.id).get("to",Vector2.INF)
	if goal!=Vector2.INF:
		var g: Vector2=m*goal
		draw_set_transform(g,0,Vector2(1,0.45))
		draw_circle(Vector2.ZERO,(62+6*sin(elapsed*5))*k,Color(0.45,1,0.6,0.28),true,-1,true)
		draw_arc(Vector2.ZERO,(62+6*sin(elapsed*5))*k,0,TAU,44,Color("9ff0b8"),6,true)
		draw_set_transform(Vector2.ZERO)
		var way:=g-at
		for i in 7:
			var q:=fposmod(elapsed*0.6+i/7.0,1.0)
			draw_circle(at+way*q,5*k*(1-absf(q-0.5)),Color(1,1,1,0.75),true,-1,true)
	shade(at+Vector2(0,6)*k,30*k,0.35)
	match grab.kind:
		"crate": sprite(art.mark("box"),at-Vector2(0,26)*k,Vector2.ONE*70*k,0.09*sin(elapsed*7),Color.WHITE)
		"stray":
			var a:=Estate.animal(c,Tasks.find(c,grab.id).get("ref","0").to_int())
			if a:
				var hide=Paper.coated(art.beast(Estate.KINDS[a.kind][5]),a.coat)
				actor(hide,at-Vector2(0,26)*k,Estate.KINDS[a.kind][6]*Estate.size(a)*k,"lost","Celebrating",Paper.hide(hide,Estate.COATS[a.coat]))
		"person":
			var p: Dictionary=c.town.people[grab.i]
			actor(Looks.of(p),at-Vector2(0,30)*k,town.ADULT*1.1*k,"p"+p.name,"Celebrating")
			for kind in town.plots:            # buildings that could give them a trade light up
				if c.town.level(kind)>0 and preload("res://works.gd").HANDS.has(kind):
					var q: Vector2=m*town.plots[kind][0]
					draw_set_transform(q+Vector2(0,8)*k,0,Vector2(1,0.4))
					draw_arc(Vector2.ZERO,92*k,0,TAU,44,Color("9ff0b8") if grab.at.distance_to(town.plots[kind][0]-Vector2(0,60))<130 else Color(1,0.95,0.7,0.6),6,true)
					draw_set_transform(Vector2.ZERO)

## Jobs that are out of sight have an arrow at the edge of the screen.
func pins(m:Transform2D):
	if selected>=0 or (game and game.book.page!=""): return
	var view:=Rect2(-margin.x+64,120,1152+margin.x*2,470)
	for t in Tasks.list(c):
		if t.at==Vector2.ZERO or t.type=="order": continue
		var at: Vector2=m*t.at
		if view.grow(40).has_point(at): continue
		var edge:=at.clamp(view.position,view.end)
		var dir:=(at-edge).normalized()
		sky.queue.append(["pin",[edge,dir,{"crate":"box"}.get(t.type,t.icon),float(t.left)/maxf(1,t.all)]])
		hits.append([Rect2(edge-Vector2(36,36),Vector2(72,72)),"goto",t.id])

## A coloured layer over the town: red where it hurts, green where it is well.
func overlay(m:Transform2D):
	draw_rect(Rect2(-margin-Vector2(12,12),Vector2(1280,720)+margin*2+Vector2(24,24)),Color(0.10,0.07,0.16,0.42))
	if lens=="wear":
		for kind in town.plots:
			if c.town.level(kind)==0 or kind=="Bridge": continue
			var w:=Estate.wear(c,kind)/100.0
			var q: Vector2=m*(town.plots[kind][0]-Vector2(0,90))
			blob(q,105*magnify,1.0-w)
			balloon(q+Vector2(0,20)*magnify,"hammer" if w>0.5 else "home",22*magnify)
		return
	for i in town.folk.size():
		var f: Dictionary=town.folk[i]
		var p: Dictionary=c.town.people[i]
		var v: float={"mood":p.happiness/100.0,"food":1.0-p.hunger/100.0,"health":p.health/100.0,"wealth":clampf(p.wealth/80.0,0,1)}[lens]
		var q: Vector2=m*(f.at-Vector2(0,30))
		blob(q,62*magnify,v)
		var face: String="low" if v<0.35 else ("fine" if v<0.65 else "happy")
		if lens!="mood" and v<0.45: face={"food":"stew","health":"sick","wealth":"coin"}[lens]
		draw_texture_rect(art.mark(face),Rect2(q-Vector2(15,15)*magnify,Vector2(30,30)*magnify),false)

func blob(at:Vector2, r:float, v:float):
	var hue:=Color("f2604c").lerp(Color("ffd15c"),clampf(v*2,0,1)) if v<0.5 else Color("ffd15c").lerp(Color("5fd39a"),clampf(v*2-1,0,1))
	draw_texture_rect(art.GLOW,Rect2(at-Vector2.ONE*r*1.5,Vector2.ONE*r*3),false,Color(hue,0.9))

## Real dark: a small picture of the light, spread over the whole screen and multiplied with it.
func draw_gloom():
	var full:=Rect2(-margin,Vector2(1280,720)+margin*2)
	var k:=Vector2(gloom.size)/full.size
	gloom_paper.color=tint_of
	gloom_draw.draw_set_transform(-full.position*k,0,k)
	for l in lamps:
		if l[1]<14: continue
		var hue:=Color(1.0,0.86,0.66).lerp(Color(l[2],1),0.25)
		gloom_draw.draw_texture_rect(art.GLOW,Rect2(l[0]-Vector2.ONE*l[1]*1.75,Vector2.ONE*l[1]*3.5),false,Color(hue,clampf(l[2].a*1.6,0,0.95)))

func shade_night():
	var on: bool=c!=null and light>0.02 and tale.is_empty() and date.is_empty() and not c.battle.active and not linger and c.world.place==0
	gloom_rect.visible=on
	gloom.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on: return
	var full:=Rect2(-margin,Vector2(1280,720)+margin*2)
	gloom_rect.position=full.position
	gloom_rect.scale=full.size/Vector2(gloom.size)
	var deep:=Color(0.25,0.28,0.56) if parlor.is_empty() else Color(0.70,0.62,0.78)
	if c.town.weather in ["Rain","Thunder","Fog"]: deep=deep.darkened(0.15)
	tint_of=Color.WHITE.lerp(deep,clampf(light/0.86,0,1))
	gloom_draw.queue_redraw()
var tint_of:=Color.WHITE

func ruler(pt:Vector2, size:float):
	var p: Dictionary=c.player
	var blade: String=art.BLADES[p.gear[0]]
	var busy:=action_time>0
	var pose: String=action if busy else ("Riding" if p.mount else ("Running" if going else "Idle"))
	if selected>=0 and not going: pose="Listening"
	var swing:=0.0
	if busy and pose=="Working":
		swing=1.0-fmod(action_time,0.62)/0.62
	if p.mount and over():
		facing["mount"]=facing.get("ruler",1.0)
		actor(art.frame(24),pt,size*1.62,"mount","Running" if going else "Idle")
		pt.y-=size*0.74
	var plain: bool=p.gear[1] in ["Patched shirt","Founder's mantle"]
	var with:=tool if busy and tool!="" else (blade if plain or blade=="sun" else "")
	if with=="ball" and not fetch.is_empty() and fetch.stage!="throw": with=""
	if going and not busy: with=""          # hands free while walking
	actor(art.ruler(c),pt,size,"ruler",pose,art.COLORS[p.color],swing,0,0,with)
	if with=="sun":
		lamp(puppet.hand-Vector2(0,size*0.24),size*0.6,Color(1,0.7,0.25,0.5))

func pup(pt:Vector2, size:float):
	if c.Kennel.away(c,"Dante"): return
	var p: Dictionary=c.player
	var pose: String="Running" if dog_run else ("Sleeping" if (c.town.hour>=22 or c.town.hour<6) and selected<0 else ("Playing" if not fetch.is_empty() else "Idle"))
	if not fetch.is_empty() and fetch.stage=="wag": pose="Celebrating"
	if elapsed<stunt[1] and stunt[0]=="Dante": pose=stunt[2]
	dante(pt,size,pose)
	if pose=="Sleeping":
		word("z",pt+Vector2(12+4*sin(elapsed*2),-size*0.8-6*sin(elapsed*2)),int(22*magnify))
	hits.append([Rect2(pt-Vector2(size*0.55,size),Vector2(size*1.1,size*1.05)),"dog",0])

## A trick being shown: [who, until when, how]
var stunt:=["",0.0,""]
func buddy(pt:Vector2, k:float):
	var name:=friend()
	if c.Kennel.away(c,name): return
	var s:=Pets.stage(c,name)
	var size: float=town.ADULT*Pets.BESIDE[name]*Pets.SCALE[s]*k
	actor(art.frame(Pets.KINDS[name].art),pt,size,"friend",stunt[2] if elapsed<stunt[1] and stunt[0]==name else ("Running" if second_run else "Idle"),Color.WHITE,0,0,[1.0,0.45,0.0,0.0][s])
	hits.append([Rect2(pt-Vector2(size*0.5,size),Vector2(size,size)),"friend",0])

func clouds_below(view:Rect2):
	for i in 5:
		var at:=Vector2(fposmod(i*731.0+elapsed*16,3300.0)-370,150+i*371%1600)
		if view.grow(420).has_point(at):
			draw_texture_rect(art.GLOW,Rect2(at-Vector2(330,170),Vector2(660,340)),false,Color(0.06,0.11,0.24,0.20))
			draw_texture_rect(art.GLOW,Rect2(at-Vector2(80,120),Vector2(520,300)),false,Color(0.06,0.11,0.24,0.18))

func flyers(m:Transform2D, view:Rect2):
	if low or c.town.weather in ["Rain","Thunder"]:
		return
	if light<0.3:
		for i in 7:
			var at:=Vector2(520+i*233+70*sin(elapsed*0.5+i),520+(i*317)%1000+60*cos(elapsed*0.7+i))
			sprite(art.part("fly"),m*at,Vector2((10+11*absf(sin(elapsed*11+i))),19)*magnify)
		# A flock crosses now and then, high enough to throw a shadow.
		var t:=fmod(elapsed,24.0)
		if t<13:
			for i in 6:
				var at:=Vector2(-200+t*230-absf(i-2.5)*44,view.position.y+view.size.y*0.3+(i-2.5)*46+30*sin(t))
				var wing:=11*sin(elapsed*9+i)
				var q:=m*at
				draw_polyline(PackedVector2Array([q+Vector2(-17,-wing)*magnify,q,q+Vector2(17,-wing)*magnify]),INK,5*magnify,true)
				draw_polyline(PackedVector2Array([q+Vector2(-16,-wing)*magnify,q,q+Vector2(16,-wing)*magnify]),PAPER,2.4*magnify,true)
	else:
		for i in 26:
			var at:=Vector2(view.position.x+fposmod(i*197.0+30*sin(elapsed*0.6+i),view.size.x),view.position.y+fposmod(i*131.0+24*cos(elapsed*0.8+i),view.size.y))
			lamp(m*at,(7+3*sin(elapsed*3+i))*magnify,Color(0.85,1,0.45,0.8*light*(0.5+0.5*sin(elapsed*2.1+i*1.9))))

func names(m:Transform2D):
	for kind in town.plots:
		if c.town.level(kind):
			var w: float=art.TITLE.get_string_size(kind,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
			word(kind,m*(town.plots[kind][0]+Vector2(0,34))-Vector2(w/2,0),19)

func speech(at:Vector2, text:String, age:float, life:float):
	sky.queue.append(["speech",[at,text,age,life]])

var paper_box:StyleBoxFlat
func bubble_box() -> StyleBoxFlat:
	if not paper_box:
		paper_box=StyleBoxFlat.new()
		paper_box.bg_color=PAPER
		paper_box.border_color=INK
		paper_box.set_border_width_all(3)
		paper_box.set_corner_radius_all(17)
		paper_box.shadow_color=Color(0.1,0.04,0.1,0.28)
		paper_box.shadow_size=4
		paper_box.shadow_offset=Vector2(0,4)
	return paper_box

## ---- side views: wilds, dungeons, fights

## A fight that happens somewhere else than on the map: a hero's duel, a tale.
func arena() -> String:
	if not (c.battle.active or linger) or c.battle.fighters.is_empty(): return ""
	return Champion.place(c.battle) if c.battle.kind=="Duel" else c.battle.fighters[0].get("land","")

func indoors() -> bool:
	if arena()!="": return arena() in ["crypt","cavern","temple"]
	if c.world.place==0:
		return false
	if c.battle.active or linger:
		return c.battle.kind in ["Explore","Boss"] and ROOMS.has(c.world.regions[c.world.place].site)
	return inside

func backdrop(biome:String, shift:float, jolt:Vector2):
	var tex=art.backdrop(biome)
	var tall:=1.0+margin.y*2/720
	var size:=Vector2(1410,740)*tall
	var at:=Vector2(-12+shift-(size.x-1410)/2,732+margin.y-size.y)+jolt*0.5
	# Wide screens zoom the painting a little, so its edges stay out of sight, and never mirror it.
	var need:=(1280+margin.x*2+40)/size.x
	if need>1:
		size*=need
		at=Vector2(640-size.x/2+shift*0.4,732+margin.y-size.y+(need-1)*170)+jolt*0.5
	scene_of(biome)
	lay(tex,Rect2(at,size))

func room(kind:String, jolt:Vector2):
	var tex=art.room(kind)
	var need:=maxf(1.0,(1280+margin.x*2+40)/1410)
	var size:=Vector2(1410,740)*need
	draw_texture_rect(tex,Rect2(Vector2(640-size.x/2,410-402*need)+jolt*0.5,size),false)
	draw_rect(Rect2(Vector2(-margin.x-30,408+338*need),Vector2(1340+margin.x*2,200)),Color("241a2c"))

func depth(y:float) -> float:
	return 0.84+clampf((y-FLOOR)/160.0,0,1)*0.34

## Things standing on the ground of a wild place. [piece or plant, x, foot y, size]; the last ones stand in front of everybody.
func scenery(biome:String) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=c.world.seed+c.world.place*77
	var kinds: Array={"Forest":["oak","bush","shroom","flowers"],"Mountains":["rock","pine","snow"],"Snowlands":["pine","snow","rock"],"Volcano":["ember","rock","ember"],"Desert":["rock","grass","bones"],"Magic woods":["shroom","crystal","flowers"],"Islands":["bush","rocks","flowers"],"Swamp":["lily","shroom","bush"],"Blight":["skull","ember","broken"]}.get(biome,["oak","bush","flowers"])
	var out: Array=[]
	for i in 7:
		out.append([kinds[i%kinds.size()],-30+i*225+rng.randf_range(-50,50),FLOOR+rng.randf_range(2,16),rng.randf_range(84,130)])
	for i in 7:
		out.append([kinds[(i+1)%kinds.size()],-90+i*250+rng.randf_range(-40,40),742+rng.randf_range(0,24),rng.randf_range(150,205)])
	return out

func furniture(kind:String, boss:bool) -> Array:
	var rng:=RandomNumberGenerator.new()
	rng.seed=c.world.seed+c.world.place*31+chamber
	var out: Array=[]
	var sets: Dictionary={"crypt":[["coffin","barrel","crate","statue","broken","urn"],["bones","skull","crate","broken"]],"cavern":[["crystal","rock","shroom","bones","barrel","crystal"],["rock","crystal","skull","shroom"]],"temple":[["statue","pillar","altar","broken","urn","crystal"],["lily","broken","pillar","urn"]]}
	for i in 8:
		out.append([sets[kind][0][rng.randi_range(0,5)],215+i*158+rng.randf_range(-24,24),FLOOR+rng.randf_range(0,10),rng.randf_range(112,150)])
	if boss:
		out.append(["throne",1105,FLOOR+4,215])
		out.append(["gold",985,FLOOR+14,150])
		out.append(["gold",1215,FLOOR+18,160])
	for i in 6:
		out.append([sets[kind][1][rng.randi_range(0,3)],-120+i*300+rng.randf_range(-40,40),748+rng.randf_range(0,16),rng.randf_range(160,215)])
	return out

func put(item:Array, jolt:Vector2, tint:Color):
	var key: String=item[0]
	var at:=Vector2(item[1],item[2])+jolt
	var size:=Vector2.ONE*float(item[3])
	if item[2]<700:
		shade(at,size.x*0.40,0.5)
	if key in art.PIECES:
		sprite(art.piece(key),at+Vector2(0,3),size,0,tint)
		if key in ["crystal","ember","shroom"]:
			lamp(at-Vector2(0,size.y*0.45),size.x*(0.95+0.08*sin(elapsed*1.8+at.x)),{"crystal":Color(0.3,0.6,1,0.34),"ember":Color(1,0.4,0.12,0.38),"shroom":Color(0.2,0.9,0.85,0.30)}[key])
	else:
		puppet.sway(self,art.part(key),at+Vector2(0,size.y*0.09),size,sin(elapsed*1.3+at.x)*size.x*0.03,tint)

func set_scene(jolt:Vector2) -> Array:
	## Paints what is behind the actors and returns what must go in front of them.
	var r: Dictionary=c.world.regions[c.world.place]
	var front: Array=[]
	var duel:=arena()!=""
	if indoors():
		var kind: String=ROOMS[r.site] if not duel else arena()
		room(kind,jolt)
		ambient={"crypt":Color(0.90,0.84,0.95),"cavern":Color(0.92,0.84,0.90),"temple":Color(0.80,0.96,0.94)}[kind]
		var tint: Color=ambient*Color(0.86,0.84,0.90)
		var spare:=int(margin.x/292)+1
		for i in range(-spare,5+spare):
			var x:=-65+62+98+i*292+146
			if kind!="cavern" and i%2:
				puppet.sway(self,art.piece("banner"),Vector2(x-146,300)+jolt,Vector2(104,150),4*sin(elapsed*1.1+i),tint)
			elif kind=="crypt":
				sprite(art.piece("bars"),Vector2(x-146,FLOOR-18)+jolt,Vector2(150,190),0,tint)
			var hang=art.piece("chain" if i%2 else "web") if kind!="cavern" else art.piece("stal")
			draw_set_transform(Vector2(x+(40 if kind=="cavern" else 0),0)+jolt-Vector2(0,margin.y),0.05*sin(elapsed*1.3+i) if i%2 else 0.0)
			draw_texture_rect(hang,Rect2(-75,-8,150,150 if kind!="cavern" else 190),false,tint)
			draw_set_transform(Vector2.ZERO)
			sprite(art.piece("torch"),Vector2(x,300)+jolt,Vector2(92,92),0,tint)
			flame(Vector2(x,243)+jolt,24)
			lamp(Vector2(x,FLOOR+40),230,Color(1,0.5,0.2,0.16))
		if deeper() and not duel:
			# The way on, open and lit.
			sprite(art.piece("door"),Vector2(1150,FLOOR+8)+jolt,Vector2(176,200),0,tint)
			lamp(Vector2(1150,FLOOR-70),120+10*sin(elapsed*3),Color(1,0.66,0.28,0.5))
		if true:
			sprite(art.piece("door"),Vector2(66-margin.x*0.6,FLOOR+6)+jolt,Vector2(176,196),0,tint)
		for item in furniture(kind,chamber==2 and not duel):
			if item[2]<700: put(item,jolt,tint)
			else: front.append(item)
	else:
		var biome: String=r.biome if not duel else arena()
		backdrop(biome,0,jolt)
		ambient=LIGHT.get(biome,Color.WHITE)
		living_air(biome)
		for item in scenery(biome):
			if item[2]<700: put(item,jolt,ambient*Color(0.93,0.93,0.95))
			else: front.append(item)
	return front

func in_front(front:Array, jolt:Vector2):
	# Dark, large and near: these put the fighters inside the picture.
	for item in front:
		put(item,jolt*1.6,ambient*Color(0.50,0.44,0.54))
	var far:=Rect2(-margin.x-40,640,1360+margin.x*2,120+margin.y)
	draw_texture_rect(art.GLOW,Rect2(far.position-Vector2(200,40),far.size+Vector2(400,320)),false,Color(0.08,0.04,0.10,0.5))

## The air of each place: what drifts through it.
func living_air(biome:String):
	var span:=1280+margin.x*2
	if biome in ["Grasslands","Forest","Desert","Mountains","Islands"]:
		for i in 4:
			var x:=fposmod(elapsed*(5+i*1.7)+i*431,span+320)-160-margin.x
			sprite(art.part("cloud"),Vector2(x,92+i*27),Vector2(150+i*16,120+i*10),0,Color(1,1,1,0.42))
		var t:=fmod(elapsed,17.0)
		for i in 5:
			var at:=Vector2(-margin.x-60+t*120-absf(i-2)*34,150+(i-2)*19+14*sin(t*1.3))
			var wing:=8*sin(elapsed*9+i)
			draw_polyline(PackedVector2Array([at+Vector2(-13,-wing),at,at+Vector2(13,-wing)]),Color(0.2,0.12,0.2,0.8),3,true)
	match biome:
		"Grasslands":
			for i in 12:
				var pos:=Vector2(819+fmod(41*i+elapsed*8,254),289+(i*17)%27)
				draw_line(pos,pos+Vector2(12+sin(i+elapsed)*6,0),Color(1,1,0.9,0.21+sin(elapsed*2.3+i)*0.19),1.5,true)
		"Volcano":
			lamp(Vector2(520,120),330+22*sin(elapsed*2.2),Color(1,0.34,0.10,0.34))
			lamp(Vector2(640,560),620,Color(1,0.28,0.10,0.10+0.03*sin(elapsed*1.7)))
			motes(46,Color(1,0.55,0.18,0.9),-70,4.2,true)
		"Snowlands","Mountains": motes(70,Color(1,1,1,0.85),46,4.0,false)
		"Magic woods":
			motes(34,Color(1,0.72,0.92,0.95),30,5.5,false)
			motes(16,Color(0.75,0.95,1,0.9),-16,5.0,true)
		"Forest": motes(24,Color(1,1,0.62,0.7),-12,4.0,true)
		"Swamp":
			motes(24,Color(0.72,1,0.55,0.85),-9,5.5,true)
			mist(Color(0.75,0.9,0.86,0.16))
		"Blight":
			motes(36,Color(0.86,0.45,1,0.85),-34,4.6,true)
			mist(Color(0.62,0.40,0.72,0.17))
		"Desert": mist(Color(1,0.88,0.62,0.13))
		"Islands": motes(16,Color(1,1,1,0.6),-10,3.0,true)

func motes(n:int, color:Color, fall:float, size:float, shine:bool):
	var span:=1280+margin.x*2
	for i in (n/3 if low else n):
		var at:=Vector2(fposmod(i*197.3+elapsed*13+22*sin(elapsed+i),span)-margin.x,fposmod(i*91.7+elapsed*fall*(0.6+0.1*(i%7)),720+margin.y*2)-margin.y)
		var s:=size*(0.6+0.13*(i%6))
		if shine:
			lamp(at,s*2.6,Color(color,color.a*(0.5+0.5*sin(elapsed*2.4+i))))
		else:
			draw_circle(at,s*0.6,color,true,-1,true)

func mist(color:Color):
	for i in 6:
		var x:=fposmod(i*310.0+elapsed*(11+i),1980.0+margin.x*2)-350-margin.x
		draw_texture_rect(art.GLOW,Rect2(Vector2(x-330,390+i%3*56),Vector2(660,150)),false,color)

func draw_wild():
	var front:=set_scene(Vector2.ZERO)
	var r: Dictionary=c.world.regions[c.world.place]
	var line: Array=[]
	var p: Dictionary=c.player
	if inside:
		if guarded():
			for i in c.battle.waiting(c):
				line.append([c.battle.post(i).y,i,"foe",i])
		elif r.cleared:
			line.append([508.0,40,"chest"])
		for i in 4:
			line.append([470.0+i%2*84,50+i,"urn",i])
	else:
		line.append([FLOOR+20,60,"mouth"])
		for i in 3:
			line.append([478.0+i*37,70+i,"wild",i])
	line.append([p.pos.y+0.2,90,"ruler"])
	line.append([p.dog.y,91,"dog"])
	if friend()!="": line.append([second.y,92,"friend"])
	line.sort()
	for item in line:
		match item[2]:
			"ruler": through_door(p)
			"dog": pup(p.dog,dog_size()*NEAR*depth(p.dog.y)*(1.0-0.45*going_in()))
			"friend": buddy(second,NEAR*depth(second.y))
			"mouth": landmark(r)
			"foe":
				var code: int=19 if r.depth==2 and item[3]==0 else [16,17,18,20,21,22,23,46][(r.enemy+item[3])%8]
				var at: Vector2=c.battle.post(item[3])
				facing["foe%d"%item[3]]=-1.0
				var size: float=(250.0 if code==19 else 116.0*BULK.get(code,1.0))*depth(at.y)
				actor(art.frame(code),at,size,"foe%d"%item[3],"Idle" if fmod(elapsed+item[3]*1.7,5.0)<3.9 else "Working")
				hits.append([Rect2(at-Vector2(size*0.5,size),Vector2(size,size*1.05)),"foe",0])
			"chest":
				var at:=Vector2(905,item[0])
				shade(at,56)
				sprite(art.part("chest"),at,Vector2.ONE*124,0,ambient)
				lamp(at-Vector2(0,60),130+14*sin(elapsed*3),Color(1,0.8,0.3,0.4))
				hits.append([Rect2(at-Vector2(62,124),Vector2(124,130)),"chest",0])
			"urn":
				if smashed.has(item[3]): continue
				var at:=Vector2(470+item[3]*106,item[0])
				shade(at,24)
				sprite(art.piece("urn"),at+Vector2(0,2),Vector2.ONE*88,0,ambient)
				hits.append([Rect2(at-Vector2(34,62),Vector2(68,70)),"urn",item[3]])
			"wild": passer(r,item[3],item[0])
	if inside:
		hits.append([Rect2(-margin.x,FLOOR-200,170+margin.x*0.4,210),"leave",0])
		if deeper():
			hits.append([Rect2(1062,FLOOR-196,176,210),"deeper",0])
		motes(26,Color(1,0.86,0.6,0.5),-6,2.6,true)
	if not fetch.is_empty() and fetch.stage!="throw":
		sprite(art.tool("ball"),fetch.ball+Vector2(0,13),Vector2.ONE*29,fetch.t*9)
	in_front(front,Vector2.ZERO)

## Creatures still hold this chamber.
func guarded() -> bool:
	var r: Dictionary=c.world.regions[c.world.place]
	return not r.cleared and chamber==r.depth

## This chamber is won and there is another behind it.
func deeper() -> bool:
	var r: Dictionary=c.world.regions[c.world.place]
	return inside and not c.battle.active and not r.cleared and chamber<r.depth

func going_in() -> float:
	return cover() if not passing.is_empty() and passing.way!="" else 0.0

## Stepping into a doorway: a little further off, a little darker, then gone.
func through_door(p:Dictionary):
	var k:=going_in()
	var was:=ambient
	ambient=ambient.lerp(Color(0.10,0.05,0.10),k)
	ruler(p.pos-Vector2(0,20*k),122*depth(p.pos.y)*(1.0-0.36*k))
	ambient=was

func landmark(r:Dictionary):
	var house_kind: String={"Village":"House","Cave":"Mine","Ruins":"Gate","Dungeon":"Gate","Lost temple":"Church","Old keep":"Castle","Dragon lair":"Mine","Buried vault":"Quarry","Fey court":"Mage tower","Sunken city":"Port"}[r.site]
	var at:=Vector2(900,FLOOR+22)
	shade(at,150,0.5)
	var stand:=at+Vector2(0,14-272*0.07)
	machinery(house_kind,stand,272,ambient,true)
	sprite(art.still(house_kind),at+Vector2(0,14),Vector2.ONE*272,0,ambient)
	machinery(house_kind,stand,272,ambient,false)
	if ROOMS.has(r.site):
		lamp(at-Vector2(0,66),90+8*sin(elapsed*3),Color(1,0.5,0.2,0.42))
	var s: String=r.site+("  •  cleared" if r.cleared else "  •  %d of 3 cleared"%r.depth)
	var w: float=art.TITLE.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,26).x
	word(s,Vector2(900-w/2,at.y-262+4*sin(elapsed*2)),26)
	hits.append([Rect2(at-Vector2(120,250),Vector2(240,264)),"site",0])

## One or two creatures that belong in this land, going about their business in the distance.
func passer(r:Dictionary, i:int, y:float):
	var code: int={"Forest":[28,30,28],"Mountains":[28,31,28],"Snowlands":[28,30,30],"Desert":[24,27,30],"Islands":[31,27,31],"Magic woods":[28,30,31],"Swamp":[31,30,31]}.get(r.biome,[-1,-1,-1])[i]
	if code<0 or i>1:
		return
	var cycle:=fmod(elapsed*0.05+i*0.43,1.0)
	var at:=Vector2(330+i*210+110*sin(cycle*TAU),y)
	facing["wild%d"%i]=signf(cos(cycle*TAU))
	actor(art.frame(code),at,town.ADULT*NEAR*{24:1.65,27:0.38,28:1.45,30:0.33,31:0.45}.get(code,1.0)*depth(y),"wild%d"%i,"Walking" if absf(cos(cycle*TAU))>0.35 else "Eating")

func draw_fight(jolt:Vector2):
	var b=c.battle
	var front:=set_scene(jolt)
	var rush:=pow(1.0-clampf(b.time/0.8,0,1),2)*430.0
	var line: Array=[]
	for i in b.fighters.size():
		line.append([b.fighters[i].at.y+(20 if i==0 else 0),i])
	line.sort()
	var part: float=clampf(game.tick_bank,0.0,1.0/30) if game else 0.0
	for f in b.fighters:
		if f.hp>0 and f.has("zones"): warning(f,part,jolt)
	for item in line:
		var f: Dictionary=b.fighters[item[1]]
		if f.hp<=0 and f.fall<=0:
			continue
		# Whoever was already standing here does not walk on again.
		var enter:=0.0 if flow and f.role in ["ruler","dog","pet","foe","boss"] else rush
		var key: String={"ruler":"ruler","dog":"dog","pet":"friend"}.get(f.role,"war%d"%f.id)
		var turn: float=f.get("face",1.0 if f.side==0 else -1.0)
		facing[key]=turn
		# Battles are reckoned thirty times a second; what is seen glides between those moments.
		var speed: Vector2=f.get("vel",Vector2.ZERO)+f.get("knock",Vector2.ZERO)
		var ahead: Vector2=f.at+speed*part
		var seen: Vector2=glide.get(f.id,ahead)
		seen=ahead if seen.distance_to(ahead)>150 else seen.lerp(ahead,1.0-exp(-puppet.step_dt*34.0))
		glide[f.id]=seen
		var at: Vector2=seen+jolt+Vector2(enter*(-1 if f.side==0 else 1),0)
		var k:=depth(seen.y)
		var size:=float(250 if f.role=="boss" else 116*BULK.get(f.art,1.0))*k
		var swing:=phase(f,part)
		var style: String=f.get("style","")
		var brisk: float=f.get("vel",Vector2.ZERO).length()
		var pose: String="Running" if brisk>150 or enter>4 else ("Walking" if brisk>14 else "Ready")
		var tex=art.frame(f.art)
		var with:=""
		var young:=0.0
		if f.role=="ruler":
			size=122*k
			if b.kind=="Duel": tex=art.frame(f.art)
			else:
				tex=art.ruler(c)
				var blade: String=art.BLADES[c.player.gear[0]]
				if c.player.gear[1] in ["Patched shirt","Founder's mantle"] or not blade in ["stick","oak","iron"]: with=blade
			if b.guarding or (b.order=="Hold" and swing<=0): pose="Blocking"
			if f.has("ending") and f.hp>0 and f.ending>0.35: pose="Celebrating"
		if f.role=="pet":
			var s:=Pets.stage(c,f.name)
			size=town.ADULT*NEAR*Pets.BESIDE[f.name]*Pets.SCALE[s]*k
			young=[1.0,0.45,0.0,0.0][s]
		if f.type=="Magic" and swing>0 and swing<0.7: pose="Casting"
		if f.get("stun",0.0)>0: pose="Staggered"
		var tint:=Color.WHITE
		if f.get("hidden",0.0)>0: tint=Color(0.72,0.86,1.0,0.36)
		if f.get("strong",0.0)>0: size*=1.16
		if f.get("strong",0.0)>0 or f.get("venom",0.0)>0: lamp(at-Vector2(0,size*0.45),size*0.8,Color(1,0.4,0.2,0.4) if f.has("strong") else Color(0.4,1,0.3,0.4))
		hover=0.0
		if swing>0 and f.hp>0:
			match style:
				"pounce","rush":
					pose="Crouched" if swing<0.31 else ("Leaping" if swing<0.56 else pose)
					if swing>0.31 and swing<0.56 and style=="pounce": hover=sin((swing-0.31)/0.25*PI)*size*0.42
				"slam":
					if swing>0.30 and swing<0.50: hover=sin(clampf((swing-0.30)/0.20,0,1)*PI*0.93)*size*0.34
				"spin":
					if swing>0.2 and swing<0.55: hover=sin((swing-0.2)/0.35*PI)*size*0.17
				"whirl": facing[key]=signf(cos(swing*TAU*3.0))*turn
		if f.get("dash",0.0)>0:
			pose="Dodging"
			# He leaves himself behind for a moment.
			ghosts.append([at,elapsed])
		if f.role=="ruler":
			for i in range(ghosts.size()-1,-1,-1):
				var age: float=(elapsed-ghosts[i][1])/0.24
				if age>=1.0 or age<0:
					ghosts.remove_at(i)
				elif i%2==0:
					puppet.manner=with
					puppet.style=style
					puppet.draw(self,tex,ghosts[i][0],size,key,"Dodging",turn,Color(0.62,0.86,1.0,0.38*(1.0-age)))
			if f.get("fury",0.0)>=100 and f.hp>0:
				lamp(at-Vector2(0,size*0.45),size*(0.86+0.08*sin(elapsed*9)),Color(1,0.72,0.2,0.55))
				if randf()<puppet.step_dt*16: bit(at+Vector2(randf_range(-26,26),-8),Vector2(randf_range(-14,14),randf_range(-150,-70)),0.7,"ember",9)
		if f.hp<=0:
			var gone: float=1.3-f.fall
			pose="Fallen"
			if gone<0.44: hover=sin(gone/0.44*PI)*size*0.36
			elif not shakes.has("down%d"%f.id):
				shakes["down%d"%f.id]=elapsed
				shake=maxf(shake,5.0 if f.role!="boss" else 14.0)
				for i in 10: bit(at+Vector2(randf_range(-30,30),-4),Vector2(randf_range(-170,170),randf_range(-60,-6)),randf_range(0.35,0.8),"dust",randf_range(12,24))
			tint=Color(1,1,1,clampf(f.fall/0.34,0,1))
		elif f.speed>0 and brisk>120 and randf()<puppet.step_dt*7.0:
			bit(at+Vector2(-turn*size*0.12,-3),Vector2(-turn*randf_range(20,70),randf_range(-34,-8)),randf_range(0.3,0.55),"dust",randf_range(6,12))
		puppet.style=style if swing>0 else ""
		if f.name in ["Cavalry","Rider"]:
			facing[key+"h"]=facing[key]
			actor(art.frame(24),at,size*1.05,key+"h",{"Walking":"Walking","Running":"Running","Fallen":"Fallen"}.get(pose,"Idle"),tint)
			hover+=size*0.42
			if pose!="Fallen": pose="Riding"
		if f.name=="Ballista":
			shade(at,50)
			sprite(art.part("siege"),at-Vector2(turn*14*sin(clampf((swing-0.5)*4,0,1)*PI),0),Vector2.ONE*128*k,-0.05*sin(clampf((swing-0.5)*4,0,1)*PI),ambient*tint)
		elif f.role=="keep":
			shade(at,90)
			sprite(art.house("Castle"),at+Vector2(0,8),Vector2.ONE*226*k,0,(Color(1.6,1.3,1.2) if f.hurt>0 else ambient)*tint)
		elif f.role=="dog":
			dante(at,dog_size()*NEAR*k,{"Ready":"Idle","Dodging":"Running"}.get(pose,pose) if swing<=0 or f.hp<=0 else "Playing",key,swing,f.hurt)
		else:
			actor(tex,at,size,key,pose,tint,swing,f.hurt,young,with)
		puppet.style=""
		var body:=at-Vector2(0,hover)
		hover=0.0
		if f.reach<=100 and f.hp>0 and swing>0.36 and swing<0.80:
			slash(body,size,facing[key] if style!="whirl" else turn,style,swing,f)
		if f.hp>0 and f.side==1 and swing>0 and swing<0.5: tell(f,body,size,swing,b)
		if f.role=="ruler" and b.guarding and f.hp>0: shield(body,size,turn,b.guard_time)
		if f.get("stun",0.0)>0 and f.hp>0:
			for i in 3:
				var a:=elapsed*5.0+i*TAU/3
				sprite(art.tool("star"),body+Vector2(cos(a)*size*0.24,-size*0.98+sin(a)*size*0.07+9),Vector2.ONE*19)
		if f.role=="ruler" and b.ward>0:
			draw_arc(at-Vector2(0,size*0.42),size*0.6+4*sin(elapsed*6),0,TAU,40,Color(1,0.9,0.5,0.75),5,true)
		if f.burn>0 and f.hp>0:
			lamp(at-Vector2(0,size*0.4),size*0.6,Color(1,0.4,0.1,0.5))
			if randf()<puppet.step_dt*14: bit(at+Vector2(randf_range(-20,20),-size*0.4),Vector2(randf_range(-14,14),randf_range(-120,-50)),0.55,"ember",10)
		if f.hp>0 and enter<4 and not f.role in ["boss","nemesis"] and f.hp<f.max and f.role!="ruler":
			health(at-Vector2(0,size*1.04),f,size)
	for m in b.missiles:
		missile(m,b,jolt)
	for i in range(bolts.size()-1,-1,-1):
		var age: float=(elapsed-bolts[i][1])/0.26
		if age>=1 or age<0:
			bolts.remove_at(i)
			continue
		var zig:=PackedVector2Array()
		for s in 8: zig.append(Vector2(bolts[i][0].x+(sin(s*7.3+bolts[i][1]*50)*34 if s<7 else 0.0),lerpf(-margin.y-20,bolts[i][0].y-20,s/7.0)))
		draw_polyline(zig,Color(1,0.9,0.4,0.6*(1-age)),16*(1-age)+2,true)
		draw_polyline(zig,Color(1,1,0.92,1-age),6*(1-age)+1,true)
	in_front(front,jolt)
	if not indoors() and c.world.regions[c.world.place].biome in ["Grasslands","Forest","Mountains","Islands","Swamp"]:
		weather_fx(c.town.weather,0.0)

## One blow as a number from 0 to 1. It always lands at a half, however long it took to draw back.
func phase(f:Dictionary, part:float) -> float:
	if f.swing<=0: return 0.0
	var length: float=f.get("len",0.5)
	var due: float=f.get("wind",0.25)
	var gone: float=length-f.swing+part
	return clampf(0.5*gone/due if gone<due else 0.5+0.5*(gone-due)/maxf(0.01,length-due),0.001,1.0)

## The ground shows where the blow is going to land, and fills up until it does.
func warning(f:Dictionary, part:float, jolt:Vector2):
	var t:=clampf(phase(f,part)*2.0,0,1)
	for z in f.zones:
		var r: float=z[1]
		draw_set_transform(z[0]+jolt,0,Vector2(1,0.476))
		draw_circle(Vector2.ZERO,r,Color(0.86,0.16,0.08,0.20+0.10*t),true,-1,true)
		draw_circle(Vector2.ZERO,r*t,Color(1.0,0.34,0.10,0.34),true,-1,true)
		draw_arc(Vector2.ZERO,r,0,TAU,48,Color(1.0,0.80,0.42,0.65+0.3*sin(elapsed*18)),5,true)
		draw_set_transform(Vector2.ZERO)
		if f.get("style","")=="rain" and t>0.55:
			var down:=(t-0.55)/0.45
			var ball: Vector2=z[0]+jolt+Vector2(210,-620)*(1.0-down)
			for i in 6:
				draw_texture_rect(art.GLOW,Rect2(ball+Vector2(13,-38)*i-Vector2.ONE*(46-i*6),Vector2.ONE*(92-i*12)),false,Color(1,0.60-i*0.05,0.16,0.85-i*0.12))
			draw_circle(ball,15,Color("fff1b8"),true,-1,true)

## An enemy about to strike the ruler gives himself away.
func tell(f:Dictionary, at:Vector2, size:float, t:float, b):
	if not f.has("blow") or f.blow[0] is String or f.blow[0]!=b.fighters[0].id: return
	if f.get("wind",0.25)<0.29 or f.reach>100 and f.role!="boss": return
	var pop:=clampf(t/0.08,0,1)
	var top:=at-Vector2(0,size*1.12+14*pop)
	draw_circle(top,17*pop,INK,true,-1,true)
	draw_circle(top,13.5*pop,Color("e8432f") if t<0.32 else Color("ffd23f"),true,-1,true)
	if pop>0.6: word("!",top+Vector2(-4,10),27,PAPER if t<0.32 else Color("7a1f14"))
	if t>0.32:       # now is the moment to raise the guard
		sprite(art.tool("star"),at+Vector2(size*0.30*facing.get("war%d"%f.id,-1.0),-size*0.55),Vector2.ONE*size*0.42*sin((t-0.32)/0.18*PI),elapsed*7)

func shield(at:Vector2, size:float, turn:float, since:float):
	var fresh:=clampf(1.0-since/0.22,0,1)
	var mid:=at+Vector2(turn*size*0.12,-size*0.43)
	var a:=0.0 if turn>0 else PI
	var tone:=Color(0.62,0.86,1.0).lerp(Color(1,0.96,0.72),fresh)
	if Paper.on: sprite(Paper.tile("shield"),mid+Vector2(turn*size*0.22,size*0.27),Vector2.ONE*size*(0.52+0.08*fresh),0,Color(1,1,1,0.94),turn)
	for i in 3:
		draw_arc(mid,size*(0.50+0.035*i)+7*fresh,a-1.05+i*0.12,a+1.05-i*0.12,22,Color(tone,(0.85-i*0.26)*(0.75+0.25*fresh)),7-i*1.6,true)

func b_duel() -> bool: return c.battle.kind=="Duel"

## The path a blade just took: a bright crescent that thins as it goes, a different one for every stroke.
func slash(at:Vector2, size:float, turn:float, style:String, swing:float, f:Dictionary):
	var t:=(swing-0.40)/0.26
	if style in ["pounce","dart"]:       # three claws
		if t<=0 or t>=1: return
		for i in 3:
			var from:=at+Vector2(turn*size*(0.34+i*0.09),-size*0.66)
			var to:=from+Vector2(-turn*size*0.16,size*0.42*minf(1,t*2.4))
			draw_line(from,to,Color(1,0.96,0.88,0.95*(1-t)),6*(1-t)+1,true)
		return
	var tone: Color=Color("ffb59a")
	if f.role=="ruler" and b_duel(): tone=Color("d9ecff")
	elif f.role=="ruler": tone={"stick":Color("ffe0a8"),"oak":Color("ffd98a"),"iron":Color("a9dcff"),"sun":Color("ffb52e"),"frost":Color("8fe3ff"),"flame":Color("ff8a3c"),"storm":Color("ffe96b"),"moon":Color("cdb8ff"),"royal":Color("ffe28a"),"thorn":Color("a8dd7a")}.get(art.BLADES[c.player.gear[0]],Color("d9ecff"))
	elif f.side==0: tone=Color("d9ecff")
	if style=="thrust":
		if t<=0 or t>=1: return
		var y:=at.y-size*0.42
		draw_colored_polygon(PackedVector2Array([Vector2(at.x+turn*size*0.2,y-6*(1-t)),Vector2(at.x+turn*size*(0.7+0.5*minf(1,t*3)),y),Vector2(at.x+turn*size*0.2,y+6*(1-t))]),Color(1,1,0.92,0.9*(1-t)))
		return
	if style in ["whirl","spin"]:
		var big: float=168.0 if style=="whirl" else size*0.86
		t=(swing-0.36)/(0.44 if style=="whirl" else 0.32)
		if t<=0 or t>=1: return
		var turnings:=2.2 if style=="whirl" else 0.75
		ribbon(at-Vector2(0,size*0.40),Vector2(big,big*0.40),-2.2+t*TAU*turnings,2.9,turn,size*0.30*(1-t*0.6),tone,1-t)
		return
	if t<=0 or t>=1: return
	var spot:=at+Vector2(size*0.36*turn,-size*0.44)
	if Paper.on:
		var hot: bool=f.side==1 or f.role=="ruler" and art.BLADES[c.player.gear[0]] in ["sun","flame"]
		var wide:=size*(1.25 if style in ["cleave","slam","sweep"] else 1.0)*(0.8+0.3*t)
		draw_set_transform(spot+Vector2(size*0.12*turn,0),(-0.5+0.9*t)*turn*(-1.0 if style=="up" else 1.0),Vector2(turn,-1.0 if style=="up" else 1.0))
		draw_texture_rect(Paper.tile("fire_slash" if hot else "water_slash"),Rect2(-Vector2.ONE*wide*0.5,Vector2.ONE*wide),false,Color(1,1,1,minf(1,(1-t)*1.8)))
		draw_set_transform(Vector2.ZERO)
		return
	var r:=size*(0.56 if f.role=="ruler" else 0.50)
	if style in ["cleave","slam","sweep"]: r=size*0.66
	if style=="up":
		ribbon(spot,Vector2(r,r),1.2-3.0*sqrt(t),-1.9*(1-t*0.35),turn,r*0.34*(1-t),tone,1-t)
	else:
		ribbon(spot,Vector2(r,r),-2.0+3.0*sqrt(t),1.9*(1-t*0.35),turn,r*0.34*(1-t),tone,1-t)

## A curved ribbon that ends at angle `a` and trails back over `tail`.
func ribbon(at:Vector2, r:Vector2, a:float, tail:float, turn:float, thick:float, tone:Color, k:float):
	if thick<1.5: return
	for coat in 2:
		var out:=PackedVector2Array()
		var back:=PackedVector2Array()
		var inks:=PackedColorArray()
		var inks2:=PackedColorArray()
		var wide:=thick*(1.7 if coat==0 else 0.8)
		for i in 15:
			var u:=i/14.0                      # 0 at the thin tail, 1 at the blade
			var q:=a-tail*(1.0-u)
			var w:=wide*sin(minf(1.0,u*1.12)*PI*0.62)
			var dir:=Vector2(cos(q)*turn,sin(q))
			var edge:=dir*r
			out.append(at+edge*(1.0+w*0.5/r.x))
			back.append(at+edge*(1.0-w*0.5/r.x))
			var ink:=Color(tone,0.45*k*u) if coat==0 else Color(Color(1,1,0.95).lerp(tone,(1-u)*0.7),0.95*k*u)
			inks.append(ink)
			inks2.append(ink)
		for i in 14:
			draw_primitive(PackedVector2Array([out[i],out[i+1],back[i+1],back[i]]),PackedColorArray([inks[i],inks[i+1],inks2[i+1],inks2[i]]),PackedVector2Array())

func health(at:Vector2, f:Dictionary, size:float):
	var w:=clampf(size*0.62,54,132)
	var key:="hp%d"%f.id
	var shown: float=lerpf(shakes.get(key,float(f.hp)),f.hp,0.14)
	shakes[key]=shown
	var r:=Rect2(at-Vector2(w/2,0),Vector2(w,9))
	draw_rect(r.grow(3),INK)
	draw_rect(r,Color("6b4358"))
	draw_rect(Rect2(r.position,Vector2(w*clampf(shown/f.max,0,1),9)),Color("fff0b8"))
	draw_rect(Rect2(r.position,Vector2(w*clampf(float(f.hp)/f.max,0,1),9)),Color("5fd39a") if f.side==0 else Color("f2604c"))

func missile(m:Dictionary, b, jolt:Vector2):
	var end:=Vector2(m.from.x+30,m.from.y)
	for foe in b.fighters:
		if foe.id==m.to: end=foe.at-Vector2(0,48)
	var way: Vector2=(end-m.from).normalized()
	var fast:=760.0 if m.get("star",false) else 560.0
	var at: Vector2=m.from+way*(clampf(game.tick_bank,0.0,1.0/30) if game else 0.0)*fast+jolt
	# Arrows and spells fly in a bow, and turn with it.
	if m.has("start") and not m.get("star",false):
		var all: float=maxf(1.0,m.start.distance_to(end))
		var u:=clampf(m.from.distance_to(end)/all,0,1)
		var high:=minf(all*0.20,86.0)*(1.0 if not m.magic else 0.45)
		at.y-=4.0*u*(1.0-u)*high
		way=(way*all+Vector2(0,4.0*(1.0-2.0*u)*high)).normalized()
	if m.get("star",false):
		for i in 9:
			draw_texture_rect(art.GLOW,Rect2(at-way*i*21-Vector2.ONE*(36-i*3.4),Vector2.ONE*(72-i*6.8)),false,Color(1,0.86-i*0.03,0.45+i*0.05,0.75-i*0.08))
		sprite(art.tool("star"),at+Vector2(0,26),Vector2.ONE*52,elapsed*9)
		lamp(at,110,Color(1,0.85,0.4,0.6))
	elif m.magic:
		var hot: bool=m.damage>=17
		var tone:=Color(1,0.62,0.20) if hot else Color(0.55,0.82,1)
		for i in 8:
			var off:=way.orthogonal()*sin(elapsed*22-i*0.8)*i*1.6
			draw_texture_rect(art.GLOW,Rect2(at-way*i*14+off-Vector2.ONE*(31-i*3.2),Vector2.ONE*(62-i*6.4)),false,Color(tone,0.8-i*0.09))
		draw_circle(at,11+2*sin(elapsed*30),Color(1,1,0.94),true,-1,true)
		lamp(at,90,Color(tone,0.6))
		if randf()<puppet.step_dt*30: bit(at,Vector2(randf_range(-40,40),randf_range(-50,30)),0.4,"ember" if hot else "star",8)
	else:
		draw_set_transform(at,way.angle())
		for i in 3: draw_line(Vector2(-50-i*24,(i-1)*4),Vector2(-30-i*14,(i-1)*4),Color(1,1,1,0.42-i*0.1),2.5,true)
		draw_line(Vector2(-34,0),Vector2(2,0),INK,7,true)
		draw_line(Vector2(-33,0),Vector2(0,0),Color("d9a566"),3.4,true)
		draw_colored_polygon(PackedVector2Array([Vector2(-34,0),Vector2(-42,-7),Vector2(-28,0),Vector2(-42,7)]),Color("e8564f"))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-8),Vector2(17,0),Vector2(0,8)]),INK)
		draw_colored_polygon(PackedVector2Array([Vector2(1,-4),Vector2(12,0),Vector2(1,4)]),Color("dfe7ee"))
		draw_set_transform(Vector2.ZERO)

func weather_fx(weather:String, night:=-1.0):
	var full:=Rect2(-margin-Vector2(12,12),Vector2(1280,720)+margin*2+Vector2(24,24))
	var dark:=light if night<0 else night
	if dark>0.01:
		draw_rect(full,Color(0.07,0.08,0.28,dark*0.78))
	if weather=="Fog":
		for i in 7:
			var x:=fposmod(i*330.0+elapsed*(9+i),full.size.x+900)-450-margin.x
			draw_texture_rect(art.GLOW,Rect2(Vector2(x-430,60+i*88),Vector2(860,330)),false,Color(0.92,0.95,0.98,0.26))
	if weather=="Storm":
		draw_rect(full,Color(0.80,0.88,1.0,0.13+0.04*sin(elapsed*0.9)))
		for i in 5:
			var x:=fposmod(-elapsed*(330+i*70)+i*517.0,full.size.x+1200)-600-margin.x
			draw_texture_rect(art.GLOW,Rect2(Vector2(x-520,i*150-60),Vector2(1040,240)),false,Color(0.95,0.97,1.0,0.30))
		for i in (90 if low else 230):
			var v:=1.0+float(i%5)*0.28
			var pt:=Vector2(fposmod(i*145.3-elapsed*430*v,full.size.x)-margin.x,fposmod(i*47.9+elapsed*190*v+18*sin(elapsed*2+i),full.size.y)-margin.y)
			draw_line(pt,pt+Vector2(13,-6)*v,Color(1,1,1,0.95),3.0+i%3,true)
	if weather in ["Rain","Snow","Thunder"]:
		var snow:=weather=="Snow"
		if not snow:
			draw_rect(full,Color(0.10,0.16,0.30,0.14))
		for i in (47 if low else 128):
			var pt:=Vector2(fposmod(i*145.3-elapsed*(20 if snow else 90)+(14*sin(elapsed+i) if snow else 0.0),full.size.x)-margin.x,fposmod(i*47.9+elapsed*(63+i%5*9 if snow else 620),full.size.y)-margin.y)
			if snow:
				draw_circle(pt,2.2+i%3,Color(1,1,1,0.9),true,-1,true)
			else:
				draw_line(pt,pt+Vector2(-3,19),Color(0.80,0.90,1,0.5),2)
				if i%4==0:
					draw_arc(pt+Vector2(40,60),5*fmod(elapsed*3+i,1.0)+2,0,TAU,10,Color(0.85,0.95,1,0.35),1.5)
		if weather=="Thunder" and fmod(elapsed,9.0)<0.14:
			draw_rect(full,Color(1,1,1,0.33))
