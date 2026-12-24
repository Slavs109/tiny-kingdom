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
var doing:=""
var levels:={}
var press:=Vector2.INF
var dragged:=false
var fingers:={}
var spread:=0.0

func _ready():
	add_child(stage)
	stage.game=self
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
	stage.game=self
	levels=c.town.buildings.duplicate()
	doing=""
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
			if stage.hold>0:          # a heavy blow stops everything for a blink
				stage.hold-=delta
			else:
				tick_bank+=minf(delta,0.25)
			while tick_bank>=1.0/30:
				c.battle.step(c,1.0/30)
				tick_bank-=1.0/30
			if c.battle.sound!="":
				sound.cue(c.battle.sound)
				c.battle.sound=""
			if not c.battle.active:
				after_battle()
		else:
			clock+=delta*speed
			while clock>=5.0:
				clock-=5
				c.advance()
				update_audio()
				notice()
				if c.town.weather=="Thunder" and c.town.hour%3==0:
					sound.cue("thunder")
				if c.town.hour==0:
					book.toast(c.director.event if c.director.pending else "Day %d  •  %s"%( [c.town.day+1,c.town.weather] ))
			if active_stick:
				var box: Rect2=stage.bounds()
				destination=(c.player.pos+stick*45).clamp(box.position,box.end)
			if doing!="" and stage.action_time<=0:
				finish_work()
			elif pending!="" and c.player.pos.distance_to(destination)<4:
				arrive()
			if stage.going:
				foot-=delta
				if foot<=0:
					foot=0.31
					sound.cue("step")
		if autosave>45:
			store_game()
		book.hud_update()
	stage.speed=speed
	stage.tick(minf(delta,0.08),destination,frozen and book.page!="Audience" and stage.duel.is_empty())

## Reached the tree, the door, the enemy. Now do what you came for.
func arrive():
	var what:=pending
	pending=""
	if what in ["wood","stone","food"]:
		doing=what
		stage.perform("Working",{"wood":"axe","stone":"pick","food":"basket"}[what],1.86,stage.town.GATHER[what])
	elif what=="enter":
		stage.veil(func():
			stage.inside=true
			stage.smashed.clear()
			c.player.pos=Vector2(210,540)
			c.player.dog=Vector2(140,556)
			destination=c.player.pos
			book.show_page(""))
		sound.cue("open")
	elif what=="leave":
		stage.veil(func():
			stage.inside=false
			c.player.pos=Vector2(760,512)
			c.player.dog=Vector2(690,526)
			destination=c.player.pos
			book.show_page(""))
		sound.cue("close")
	elif what=="foe":
		var r: Dictionary=c.world.regions[c.world.place]
		book.fight("Boss" if r.depth==2 else "Explore")
	elif what.begins_with("urn"):
		doing=what
		stage.perform("Working","",0.5,destination)

func finish_work():
	var what:=doing
	doing=""
	if what.begins_with("urn"):
		var n:=what.trim_prefix("urn").to_int()
		stage.smashed[n]=true
		var at:=Vector2(470+n*106,470+n%2*84)
		for i in 12:
			stage.bit(at-Vector2(0,30),Vector2(randf_range(-190,190),randf_range(-260,-60)),0.6,"wood",9)
		sound.cue("crash")
		var key:="%d.%d.%d"%[c.world.place,c.world.regions[c.world.place].depth,n]
		var seen: Array=c.world.get("urns",[])
		if not key in seen:
			seen.append(key)
			c.world["urns"]=seen
			c.town.gold+=3
			stage.rise("+3 gold",at-Vector2(30,60),Color("ffe27a"),30)
			sound.cue("coin")
		return
	var amount: int=c.gather(what)
	stage.rise("+%d %s"%[amount,what],stage.town.GATHER[what]-Vector2(40,120),Color("fff0b0"),32)
	book.toast("+%d %s   •   +4 XP"%[amount,what])
	sound.cue({"wood":"wood","stone":"stone","food":"food"}[what])
	print("TK_GATHER ",what)

func after_battle():
	var won: bool=c.battle.result.begins_with("Victory")
	print("TK_FIGHT over won=",won)
	book.show_page("")
	book.toast(c.battle.result)
	c.player.pos=Vector2(430,540) if c.world.place else c.player.pos
	c.player.dog=c.player.pos+Vector2(-80,14)
	destination=c.player.pos
	pending=""
	if won:
		stage.perform("Celebrating","",2.2,c.player.pos)
		stage.cheer(c.player.pos,34)
		stage.shout("Victory!")
	else:
		stage.perform("Sad","",2.2,c.player.pos)
	notice()
	store_game()

## Things worth stopping for: a roof finished, a new title, a pet that grew or followed you home.
func notice():
	for kind in c.town.buildings:
		if int(c.town.buildings[kind])>int(levels.get(kind,0)) and stage.over():
			stage.shakes["up"+kind]=stage.elapsed
			stage.cheer(stage.town.plots[kind][0],22)
			stage.rise(kind+" finished!",stage.town.plots[kind][0]-Vector2(70,190),Color("ffe6a0"),32)
			sound.cue("upgrade")
	levels=c.town.buildings.duplicate()
	for key in ["risen","found","grew"]:
		if c.world.has(key):
			var who: String=c.world[key]
			c.world.erase(key)
			match key:
				"risen": stage.shout("Now they call you "+who)
				"found": stage.shout("%s joined you!"%who)
				"grew": stage.shout("%s has grown!"%who)
			stage.cheer(c.player.pos,30)
			sound.cue("achievement")

func _input(event):
	if not loaded:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		last_input=0
		Engine.max_fps=30 if stage.low else 60
	if event.is_action_pressed("ui_cancel"):
		book.back()
	if event is InputEventScreenTouch:
		if event.pressed:
			fingers[event.index]=event.position
		else:
			fingers.erase(event.index)
		spread=0
	elif event is InputEventScreenDrag and fingers.has(event.index):
		fingers[event.index]=event.position
		if fingers.size()==2 and c and book.page=="" and stage.over():
			var two:=fingers.values()
			var wide: float=two[0].distance_to(two[1])
			if spread>0:
				stage.desired=clampf(stage.desired*wide/spread,stage.fit(),1.7)
			spread=wide
			dragged=true
	if event is InputEventMouseButton and not event.pressed:
		if active_stick:
			active_stick=false
			stick=Vector2.ZERO
			destination=c.player.pos
	elif active_stick and event is InputEventMouseMotion:
		stick=((event.position-stage.position-Vector2(126,497))/58).limit_length()

func _unhandled_input(event):
	if not c or book.page!="" or stage.fading!=0:
		return
	if event is InputEventMagnifyGesture:
		stage.desired=clampf(stage.desired*event.factor,stage.fit(),1.7)
	elif event is InputEventMouseMotion and press!=Vector2.INF:
		# Dragging moves the map. A tap walks.
		if not dragged and event.position.distance_to(press)>16:
			dragged=true
		if dragged and stage.over() and not active_stick and fingers.size()<2:
			stage.follow=false
			stage.camera=stage.clamp_view(stage.camera-event.relative/stage.magnify)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				press=event.position
				dragged=false
				if c.battle.active or (joystick and (event.position-stage.position).distance_to(Vector2(126,497))<78):
					choose(event.position-stage.position)
					press=Vector2.INF
			elif press!=Vector2.INF:
				press=Vector2.INF
				if not dragged:
					choose(event.position-stage.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			stage.desired=clampf(stage.desired+(0.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1),stage.fit(),1.7)

func go(to:Vector2, why:String):
	var box: Rect2=stage.bounds()
	destination=to.clamp(box.position,box.end)
	pending=why
	stage.follow=true
	stage.action_time=0
	doing=""

func choose(point:Vector2):
	if c.battle.active:
		c.battle.target=point.clamp(Vector2(80,c.battle.TOP),Vector2(1200,c.battle.LOW))
		c.battle.order="Move"
		stage.bits.append([c.battle.target,Vector2.ZERO,0.35,0.35,"ring",70.0,0.0])
		return
	if joystick and point.distance_to(Vector2(126,497))<78 and c.world.mode!="Observer":
		active_stick=true
		stick=((point-Vector2(126,497))/58).limit_length()
		stage.follow=true
		return
	for i in range(stage.hits.size()-1,-1,-1):
		var hit: Array=stage.hits[i]
		if hit[0].has_point(point):
			if c.world.mode=="Observer" and hit[1] in ["gather","foe","urn","site","leave","chest"]:
				return
			match hit[1]:
				"person": meet(hit[2])
				"dog":
					book.companion="Dante"
					book.show_page("Dante")
				"friend":
					book.companion=stage.friend()
					book.show_page("Dante")
				"site":
					if stage.ROOMS.has(c.world.regions[c.world.place].site):
						go(Vector2(900,456),"enter")
					else:
						book.show_page("Explore")
				"leave": go(Vector2(110,520),"leave")
				"foe": go(Vector2(740,540),"foe")
				"urn": go(Vector2(470+hit[2]*106-46,476+hit[2]%2*84),"urn%d"%hit[2])
				"chest":
					stage.cheer(Vector2(905,500),20)
					sound.cue("coin")
					book.toast("This chest is already yours.")
				"build":
					book.kind=hit[2]
					book.show_page("Site")
				"gather":
					var at: Vector2=stage.town.GATHER[hit[2]]
					go(at+Vector2(-62 if c.player.pos.x<at.x else 62,14),hit[2])
			return
	if c.world.mode!="Observer":
		go(stage.ground(point),"")

## Walk up to somebody and start talking.
func meet(i:int):
	book.index=i
	book.show_page("Audience")
	var f: Dictionary=stage.town.folk[i]
	if c.world.mode!="Observer":
		go(f.at+Vector2(-84 if c.player.pos.x<f.at.x else 84,6),"")
