extends Node2D

const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
var archive=Archive.new()
var stage=preload("res://theatre.gd").new()
var sound=preload("res://sound.gd").new()
var book
var c
var destination:=Vector2.ZERO
var clock:=0.0
var tick_bank:=0.0
var autosave:=0.0
var speed:=1
var last_input:=0.0
var pending:=""
var foot:=0.0
var joystick:=false
var stick:=Vector2.ZERO
var active_stick:=false
var tutorial:=true
var loaded:=false
var saved_pause:=0
var testing:=false
var sample_times: Array[int]=[]
var sample_begin:=0
var sample_scene:=""
var measured:={}

func _ready():
	add_child(stage)
	add_child(sound)
	book=preload("res://book.gd").new()
	add_child(book)
	book.init(self)
	read_settings()
	book.show_page("Start")
	update_audio()
	loaded=true
	arrange()
	get_viewport().size_changed.connect(arrange)

## Wide phones see more of the valley at the sides instead of black bars.
func arrange():
	var view:=get_viewport().get_visible_rect().size
	stage.margin=Vector2(maxf(0,view.x-1280),maxf(0,view.y-720))*0.5
	stage.position=stage.margin

func settings(write:bool):
	var cfg:=ConfigFile.new()
	if write:
		cfg.set_value("audio","mix",sound.levels)
		cfg.set_value("play","low",stage.low)
		cfg.set_value("play","stick",joystick)
		cfg.set_value("play","tips",tutorial)
		if not testing:
			cfg.save("user://settings.cfg")
	elif cfg.load("user://settings.cfg")==OK:
		var mix=cfg.get_value("audio","mix",{})
		if mix is Dictionary:
			for key in sound.levels:
				if mix.get(key) is float:
					sound.levels[key]=clampf(mix[key],0,1)
		stage.low=cfg.get_value("play","low",false)==true
		joystick=cfg.get_value("play","stick",false)==true
		tutorial=cfg.get_value("play","tips",true)==true
	Engine.max_fps=30 if stage.low else 60

func read_settings():
	settings(false)

func enter(game):
	c=game
	measured.clear()
	sample_begin=0
	stage.reset(c)
	destination=c.player.pos
	clock=0
	tick_bank=0
	autosave=0
	pending=""
	speed=4 if c.world.mode=="Observer" else 1
	book.show_page("")
	update_audio()
	print("TK_ENTER ",c.world.mode," slot=",c.slot," farm=",c.town.level("Farm")," army=",c.realms.army)

func store_game(announce:=false):
	if c and not c.protected and c.slot>=0:
		var ok: bool=archive.save(c,c.slot)
		if announce or not ok:
			book.toast(archive.message)
		if ok:
			print("TK_SAVED slot=",c.slot," farm=",c.town.level("Farm")," army=",c.realms.army)
		autosave=0
		return ok
	return false

func _notification(what):
	if not loaded:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST]:
		store_game()
		saved_pause=int(Time.get_unix_time_from_system())
	elif what==NOTIFICATION_APPLICATION_RESUMED and saved_pause>0:
		if c:
			c.offline(int(Time.get_unix_time_from_system())-saved_pause)
			book.refresh()
		saved_pause=0
	elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
		book.back()

func update_audio():
	var song:="menu"
	var ambient:="day"
	if c:
		song="kingdom"
		if c.town.hour<6 or c.town.hour>=20:
			ambient="night"
		if c.world.place:
			song="road"
		if c.town.season=="Winter":
			song="winter"
		if c.world.regions[c.world.place].biome=="Blight":
			song="ink"
		if book.page in ["Court","Chronicle","Family","Audience","Quests"]:
			song="story"
		if c.battle.active or c.combat.active:
			song="battle" if c.battle.kind!="Boss" else "boss"
		if c.town.weather in ["Rain","Thunder"]:
			ambient="rain"
	sound.scene(song,ambient)

func frame_sample():
	# Android gfxinfo measures the activity, which may exclude our SurfaceView.
	# Take only one bounded sample per scene per session. No user data or telemetry.
	var scene: String="Battle" if c.battle.active else ("Wild" if c.world.place else "Village")
	if measured.has(scene):
		return
	var now:=Time.get_ticks_usec()
	if sample_begin==0 or sample_scene!=scene:
		sample_scene=scene
		sample_times.clear()
		sample_begin=now
		return
	sample_times.append(now-sample_begin)
	sample_begin=now
	if sample_times.size()==60:
		measured[scene]=true
		sample_times.sort()
		print("TK_FRAMES %s count=60 fps=%.2f median_ms=%.2f p95_ms=%.2f"%[
			scene,60000000.0/maxi(1,sample_times.reduce(func(a,b):return a+b,0)),
			sample_times[29]/1000.0,sample_times[56]/1000.0])

func _process(delta):
	if not loaded:
		return
	last_input+=delta
	if last_input>60 and Engine.max_fps!=30:
		Engine.max_fps=30
	var frozen: bool=book.page!=""
	if OS.get_name()=="Android" and c:
		if frozen:
			sample_begin=0
		else:
			frame_sample()
	if c and not frozen:
		autosave+=delta
		if c.battle.active:
			tick_bank+=minf(delta,0.25)
			while tick_bank>=1.0/30:
				c.battle.step(c,1.0/30)
				tick_bank-=1.0/30
			if c.battle.sound!="":
				sound.cue(c.battle.sound)
				c.battle.sound=""
			if not c.battle.active:
				stage.action="Celebrating" if c.battle.result.begins_with("Victory") else "Crying"
				stage.action_time=2
				book.show_page("")
				book.toast(c.battle.result)
				store_game()
		else:
			clock+=delta*speed
			while clock>=5.0:
				clock-=5
				c.advance()
				update_audio()
				if c.town.weather=="Thunder" and c.town.hour%3==0:
					sound.cue("thunder")
				if c.town.hour==0:
					book.toast(c.director.event if c.director.pending else "Day %d  •  %s"%( [c.town.day+1,c.town.weather] ))
			if active_stick:
				destination=(c.player.pos+stick*35).clamp(Vector2(55,392),Vector2(stage.limit-45,596))
			if c.player.pos.distance_to(destination)<4 and pending:
				var amount: int=c.gather(pending)
				book.toast("+%d %s   •   +4 XP"%[amount,pending])
				stage.action="Gathering"
				stage.action_time=1.2
				sound.cue({"wood":"chop","stone":"pick","food":"food"}[pending])
				print("TK_GATHER ",pending)
				pending=""
			if stage.going:
				foot-=delta
				if foot<=0:
					foot=0.35
					sound.cue("step")
		if autosave>45:
			store_game()
		book.hud_update()
	stage.tick(minf(delta,0.08),destination,frozen)

func _input(event):
	if not loaded:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		last_input=0
		Engine.max_fps=30 if stage.low else 60
	if event.is_action_pressed("ui_cancel"):
		book.back()
	if event is InputEventMouseButton and not event.pressed:
		if active_stick:
			active_stick=false
			stick=Vector2.ZERO
			destination=c.player.pos
	elif active_stick and event is InputEventMouseMotion:
		stick=((event.position-stage.position-Vector2(126,497))/58).limit_length()

func _unhandled_input(event):
	if not c or book.page!="":
		return
	if event is InputEventMagnifyGesture:
		stage.desired=clampf(stage.desired*event.factor,1,1.65)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT:
			choose(event.position-stage.position)
		elif event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			stage.desired=clampf(stage.desired+(0.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1),1,1.65)

func choose(point:Vector2):
	if c.battle.active:
		c.battle.target=point.clamp(Vector2(80,310),Vector2(1180,575))
		c.battle.order="Move"
		return
	if joystick and point.distance_to(Vector2(126,497))<78 and c.world.mode!="Observer":
		active_stick=true
		stick=((point-Vector2(126,497))/58).limit_length()
		return
	for i in range(stage.hits.size()-1,-1,-1):
		var hit: Array=stage.hits[i]
		if hit[0].has_point(point):
			match hit[1]:
				"person":
					book.index=hit[2]
					stage.selected=book.index
					book.show_page("Audience")
				"dog": book.show_page("Dante")
				"site": book.show_page("Explore")
				"build":
					book.kind=hit[2]
					book.show_page("Site")
				"gather":
					if c.world.mode=="Observer":
						return
					pending=hit[2]
					destination=stage.ground(point)
					destination.y=474
			return
	if c.world.mode!="Observer":
		pending=""
		destination=stage.ground(point).clamp(Vector2(55,392),Vector2(stage.limit-45,596))
