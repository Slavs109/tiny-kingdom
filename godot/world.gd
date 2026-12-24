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
var vibration:=true
var opening:=false          # tests ask for the opening scene themselves
var fluid:=false            # up to 120 pictures a second on screens that can show them
var buzzed:=0
var stepped:=0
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
var near:={}                # what the action button would use right now
var look_wait:=0.0
var spot:=Vector2.ZERO
var stick_finger:=-1
var act_finger:=-1
var fake_held:=false
const STICK:=Vector2(126,497)
const ACT:=Vector2(1166,512)
var trail:=PackedVector2Array()     # the way round to where we are going
var stuck:=0.0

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
	stage.base=stage.margin
	stage.position=stage.margin

func settings(write:bool):
	var cfg:=ConfigFile.new()
	if write:
		cfg.set_value("audio","mix",sound.levels)
		cfg.set_value("play","low",stage.low)
		cfg.set_value("play","stick",joystick)
		cfg.set_value("play","buzz",vibration)
		cfg.set_value("play","fluid",fluid)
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
		vibration=cfg.get_value("play","buzz",true)==true
		fluid=cfg.get_value("play","fluid",false)==true
		tutorial=cfg.get_value("play","tips",true)==true
	Engine.max_fps=30 if stage.low else (120 if fluid else 60)

## A touch of vibration, never a rattle: at most one every 60 milliseconds.
func buzz(ms:int, strength:float):
	var t:=Time.get_ticks_msec()
	if not vibration or t-buzzed<60:
		return
	buzzed=t
	Input.vibrate_handheld(ms,strength)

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
	trail.clear()
	if stage.over():               # an older save may have left us standing in a wall
		c.player.pos=stage.town.opening(c.player.pos)
		c.player.dog=stage.town.opening(c.player.dog)
	destination=c.player.pos
	clock=0
	tick_bank=0
	autosave=0
	pending=""
	speed=4 if c.world.mode=="Observer" else 1
	book.show_page("")
	update_audio()
	print("TK_ENTER ",c.world.mode," slot=",c.slot," farm=",c.town.level("Farm")," army=",c.realms.army)

## ---- the opening scene

func begin_tale():
	stage.tale={"n":0,"t":0.0}
	book.show_page("Tale")
	print("TK_TALE begin")

## An evening out: a scene of its own, with something to say halfway through.
func begin_date(place:String, i:int):
	var p: Dictionary=c.town.people[i]
	stage.passage(func():
		stage.date={"place":place,"t":0.0,"person":p,"name":p.name,"warm":0.0}
		book.index=i
		book.show_page("Date")
		update_audio()
		print("TK_DATE ",place))

func end_date():
	if stage.date.is_empty() or stage.date.get("over",false) or not stage.passing.is_empty():
		return
	stage.date["over"]=true
	stage.passage(func():
		stage.date={}
		book.show_page("")
		update_audio()
		print("TK_DATE over"))

func next_picture():
	if stage.tale.is_empty() or stage.tale.get("over",false):
		return
	if stage.tale.n>=stage.TALE.size()-1:
		end_tale()
	elif stage.tale.t>0.5:
		stage.tale={"n":stage.tale.n+1,"t":0.0}

## Out of the picture and into the valley, walking up the road from the south.
func end_tale():
	if stage.tale.is_empty() or stage.tale.get("over",false):
		return
	stage.tale["over"]=true
	stage.passage(func():
		stage.tale={}
		c.player.pos=stage.town.opening(Vector2(1275,1215))
		c.player.dog=stage.town.opening(Vector2(1240,1235))
		stage.camera=c.player.pos
		book.show_page("")
		go(Vector2(1235,1010),"")
		print("TK_TALE over"))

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
		if book.page in ["Court","Chronicle","Family","Audience","Quests","Tale","Date","Romance"]:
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
			if stage.hold<=0:          # a heavy blow stops everything for a blink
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
				trail.clear()
			if doing!="" and stage.action_time<=0:
				finish_work()
			elif pending!="" and trail.size()<2 and c.player.pos.distance_to(destination)<5:
				arrive()
			elif act_finger>=0 and doing=="" and near.get("kind","")=="gather" and stage.action_time<=0 and not active_stick:
				act()                     # keep holding to keep working
			look_wait-=delta
			if look_wait<=0:
				look_wait=0.12
				near=nearby()
			if stage.going:            # heard exactly when a foot comes down
				var beat:=floori(stage.puppet.state.get("ruler",{}).get("beat",0.0)/PI)
				if c.player.mount:
					beat=floori(stage.puppet.state.get("mount",{}).get("beat",0.0)/PI*2.0)
				if beat!=stepped:
					stepped=beat
					sound.cue(stage.surface(c.player.pos),0.55)
					stage.tread()
		if autosave>45:
			store_game()
		book.hud_update()
	stage.speed=speed
	var was: Vector2=c.player.pos if c else Vector2.ZERO
	while trail.size()>1 and was.distance_to(trail[0])<7:
		trail.remove_at(0)
	if trail.size()==1:
		destination=trail[0]
		if was.distance_to(destination)<5: trail.clear()
	var step: Vector2=trail[0] if trail.size()>0 else destination
	stage.tick(minf(delta,0.08),step,frozen and not book.page in ["Audience","Tale","Date"] and stage.duel.is_empty())

	# Leaning on a wall is not walking: give up politely, or use what is within arm's reach.
	if c and stage.going and not active_stick and stage.passing.is_empty():
		stuck=stuck+delta if c.player.pos.distance_to(was)<minf(delta,0.08)*30 else 0.0
		if stuck>0.6:
			stuck=0
			trail.clear()
			destination=c.player.pos
			if pending!="" and spot.distance_to(c.player.pos)>150 and pending in ["wood","stone","food","fish"]:
				pending=""
	else:
		stuck=0

## Reached the tree, the door, the enemy. Now do what you came for.
func arrive():
	var what:=pending
	trail.clear()
	pending=""
	if what in ["wood","stone","food","fish"]:
		labor(what,spot)
	elif what=="enter":
		var r: Dictionary=c.world.regions[c.world.place]
		sound.cue("open")
		stage.passage(step_in.bind(clampi(r.depth,0,2)),r.site,"in")
	elif what=="deeper":
		sound.cue("open")
		var r: Dictionary=c.world.regions[c.world.place]
		stage.passage(step_in.bind(clampi(r.depth,0,2)),"Chamber %d"%(r.depth+1),"in")
	elif what=="leave":
		sound.cue("close")
		stage.passage(func():
			stage.inside=false
			place(Vector2(900,464),Vector2(760,522))
			book.show_page(""),"","out")
	elif what=="foe":
		var r: Dictionary=c.world.regions[c.world.place]
		book.fight("Boss" if r.depth==2 else "Explore")
	elif what.begins_with("urn"):
		doing=what
		stage.perform("Working","",0.5,destination)

## Put the ruler and the pets at one spot, already walking to the next.
func place(at:Vector2, to:Vector2):
	c.player.pos=at
	c.player.dog=at+Vector2(-20,8)
	stage.second=at+Vector2(-34,-6)
	destination=to
	trail.clear()
	pending=""
	stage.look("ruler",to.x-at.x)

func step_in(room:int):
	stage.inside=true
	stage.chamber=room
	stage.smashed.clear()
	place(Vector2(72,512),Vector2(290,540))
	book.show_page("")
	update_audio()

func labor(what:String, at:Vector2):
	doing=what
	spot=at
	trail.clear()
	destination=c.player.pos
	pending=""
	stage.follow=true
	stage.perform("Working",{"wood":"axe","stone":"pick","food":"basket","fish":"rod"}[what],1.86,at)

## The nearest thing worth a press: {kind, id, at, tall, say, icon}.
func nearby() -> Dictionary:
	if c.battle.active or stage.linger or c.world.mode=="Observer" or not stage.passing.is_empty() or not stage.duel.is_empty():
		return {}
	var me: Vector2=c.player.pos
	var best:={}
	var least:=1.0
	var all: Array=[]                # [kind, id, where, reach, how tall, word, icon, handicap]
	if stage.over():
		var t=stage.town
		for key in t.GATHER:
			all.append(["gather",key,t.GATHER[key],96,(118 if key=="stone" else 196),{"wood":"Chop","stone":"Mine","food":"Pick"}[key],{"wood":2,"stone":3,"food":1}[key],0.0])
		for i in t.trees.size():
			var tree: Array=t.trees[i]
			if absf(tree[0].x-me.x)<130 and absf(tree[0].y-me.y)<130 and stage.YIELD.has(tree[1]) and stage.grows(tree):
				var gives: String=stage.YIELD[tree[1]]
				all.append(["gather",gives,tree[0],86,(204 if tree[1] in ["oak","pine","apple"] else 96)*tree[2],{"wood":"Chop","stone":"Mine","food":"Pick"}[gives],{"wood":2,"stone":3,"food":1}[gives],0.05])
		for i in t.folk.size():
			if not t.folk[i].inside:
				all.append(["person",i,t.folk[i].at,82,76,"Talk",10,-0.25])
		for i in t.beasts.size():
			all.append(["beast",i,t.beasts[i].at,70,t.beasts[i].size+10,"Pet",12,0.1])
		for kind in t.plots:
			if c.town.level(kind)>0:
				all.append(["build",kind,t.plots[kind][0]+Vector2(0,10),118,24,"Look",5,0.3])
		all.append(["rest",0,t.FIRE,80,60,"Rest",14,0.1])
		var bank:=Vector2(t.river_x(me.y),me.y)
		if absf(bank.x-me.x)<200:
			all.append(["gather","fish",Vector2(bank.x-signf(bank.x-me.x)*70,me.y),205,40,"Fish",1,0.35])
	elif stage.inside:
		if stage.guarded():
			for i in c.battle.waiting(c):
				all.append(["foe",i,c.battle.post(i),270,118,"Fight",6,-0.2])
		elif c.world.regions[c.world.place].cleared:
			all.append(["chest",0,Vector2(905,508),150,132,"Open",0,0.0])
		for i in 4:
			if not stage.smashed.has(i):
				all.append(["urn",i,Vector2(470+i*106,470+i%2*84),105,92,"Smash",6,0.0])
		all.append(["leave",0,Vector2(70,460),165,150,"Leave",9,0.1])
		if stage.deeper():
			all.append(["deeper",0,Vector2(1150,462),190,170,"Go on",7,-0.1])
	else:
		var here: Dictionary=c.world.regions[c.world.place]
		all.append(["site",0,Vector2(900,476),215,30,"Enter" if stage.ROOMS.has(here.site) else "Explore",7,-0.1])
	if not stage.going:
		all.append(["dog",0,c.player.dog,125,78,"Pet",12,0.75])
	for a in all:
		var gap: Vector2=a[2]-me
		gap.y*=1.25
		var d: float=gap.length()/a[3]
		if d<1.0 and d+a[7]<least+0.76:
			var score: float=d+a[7]
			if best.is_empty() or score<best.score:
				best={"kind":a[0],"id":a[1],"at":a[2],"tall":a[4],"say":a[5],"icon":a[6],"score":score}
	return best

## The action button.
func act():
	if not c or book.page!="" or c.battle.active or not stage.passing.is_empty() or doing!="" or stage.action_time>0:
		return
	near=nearby()
	if near.is_empty():
		book.toast("Nothing in reach. Walk up to something.")
		stage.perform("Celebrating","",0.3,c.player.pos)
		return
	print("TK_ACT ",near.kind," ",near.say)
	trail.clear()
	active_stick=false
	stick=Vector2.ZERO
	stage.follow=true
	stage.look("ruler",near.at.x-c.player.pos.x)
	match near.kind:
		"gather": labor(near.id,near.at)
		"person": meet(near.id)
		"beast":
			hearts(near.at)
			sound.cue("tap")
		"dog":
			book.companion="Dante"
			book.show_page("Dante")
		"rest":
			doing="rest"
			destination=c.player.pos
			stage.perform("Eating","",1.8,near.at)
		"build":
			book.kind=near.id
			book.show_page("Site")
		"urn":
			doing="urn%d"%near.id
			destination=c.player.pos
			stage.perform("Working","",0.5,near.at)
		"chest": open_chest()
		"foe":
			var r: Dictionary=c.world.regions[c.world.place]
			book.fight("Boss" if r.depth==2 else "Explore")
		"site": to_site()
		"leave": go(Vector2(74,500),"leave")
		"deeper": go(Vector2(1150,466),"deeper")

func hearts(at:Vector2):
	for i in 6:
		stage.bit(at+Vector2(randf_range(-22,22),-44),Vector2(randf_range(-40,40),randf_range(-120,-60)),randf_range(0.8,1.4),"heart",randf_range(12,19))

func open_chest():
	stage.cheer(Vector2(905,500),20)
	sound.cue("coin")
	book.toast("This chest is already yours.")

func to_site():
	if stage.ROOMS.has(c.world.regions[c.world.place].site):
		go(Vector2(900,456),"enter")
	else:
		book.show_page("Explore")

func finish_work():
	var what:=doing
	doing=""
	if what=="rest":
		c.player.hp=mini(120,c.player.hp+10)
		stage.rise("+10 health",c.player.pos-Vector2(60,120),Color("9ff0b8"),30)
		sound.cue("food")
		return
	if what.begins_with("urn"):
		var n:=what.trim_prefix("urn").to_int()
		stage.smashed[n]=true
		var at:=Vector2(470+n*106,470+n%2*84)
		for i in 12:
			stage.bit(at-Vector2(0,30),Vector2(randf_range(-190,190),randf_range(-260,-60)),0.6,"wood",9)
		sound.cue("crash")
		buzz(30,0.5)
		var key:="%d.%d.%d"%[c.world.place,stage.chamber,n]
		var seen: Array=c.world.get("urns",[])
		if not key in seen:
			seen.append(key)
			c.world["urns"]=seen
			c.town.gold+=3
			stage.rise("+3 gold",at-Vector2(30,60),Color("ffe27a"),30)
			book.fly(0,at-Vector2(0,30),3)
			sound.cue("coin")
		return
	if what=="fish":
		what="food"
	var amount: int=c.gather(what)
	stage.rise("+%d %s"%[amount,what],spot-Vector2(40,120),Color("fff0b0"),32)
	book.fly(["gold","food","wood","stone"].find(what),stage.to_screen(spot-Vector2(0,50)) if stage.over() else spot-Vector2(0,50),amount)
	sound.cue({"wood":"wood","stone":"stone","food":"food"}[what])
	print("TK_GATHER ",what)

func after_battle():
	var won: bool=c.battle.result.begins_with("Victory")
	print("TK_FIGHT over won=",won)
	# Nobody jumps: the ruler goes on from the spot where the last blow fell.
	pending=""
	doing=""
	stage.flow=false
	if c.world.place:
		var box: Rect2=stage.bounds()
		for f in c.battle.fighters:
			if f.role=="ruler":
				c.player.pos=f.at.clamp(box.position,box.end)
			elif f.role=="dog":
				c.player.dog=f.at.clamp(box.position,box.end)
			elif f.role=="pet":
				stage.second=f.at.clamp(box.position,box.end)
		destination=c.player.pos
	else:
		stage.linger=true
		destination=c.player.pos
	book.show_page("")
	book.toast(c.battle.result)
	if won:
		stage.shout("Victory!")
		stage.cheer(stage.middle(),34)
	if stage.linger:
		stage.passage(func():
			stage.linger=false
			stage.home_view()
			destination=c.player.pos
			stage.perform("Celebrating" if won else "Sad","",1.8,c.player.pos))
	else:
		stage.perform("Celebrating" if won else "Sad","",2.0,c.player.pos)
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
		Engine.max_fps=30 if stage.low else (120 if fluid else 60)
	if event.is_action_pressed("ui_cancel"):
		book.back()
	if pads(event):
		get_viewport().set_input_as_handled()
		return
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
				stage.desired=clampf(stage.desired*wide/spread,stage.fit(),2.4)
			spread=wide
			dragged=true

## The joystick and the action button. Each belongs to one finger, so both thumbs work at once.
func pads(event) -> bool:
	# Godot also reports the first finger as a mouse. The real touch is on its way, so drop the copy.
	if event is InputEventMouse and event.device==InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton:
			if event.pressed:
				fake_held=on_pad(event.position)!=""
				return fake_held
			var was:=fake_held
			fake_held=false
			return was
		return fake_held
	var id:=-1
	var down:=false
	var up:=false
	if event is InputEventScreenTouch:
		id=event.index
		down=event.pressed
		up=not event.pressed
	elif event is InputEventScreenDrag:
		id=event.index
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		id=99
		down=event.pressed
		up=not event.pressed
	elif event is InputEventMouseMotion:
		id=99
	else:
		return false
	if down:
		match on_pad(event.position):
			"stick":
				stick_finger=id
				active_stick=true
				pending=""
				stage.follow=true
				push_stick(event.position)
				return true
			"act":
				act_finger=id
				book.press_action()
				act()
				return true
		return false
	if id==stick_finger:
		if up:
			stick_finger=-1
			if active_stick:
				active_stick=false
				destination=c.player.pos if c else destination
			stick=Vector2.ZERO
		else:
			active_stick=true
			push_stick(event.position)
		return true
	if id==act_finger:
		if up: act_finger=-1
		return true
	return false

func push_stick(at:Vector2):
	stick=((book.transform.affine_inverse()*at-STICK)/58).limit_length()

func on_pad(at:Vector2) -> String:
	if not c or book.page!="" or c.battle.active or stage.linger or not stage.passing.is_empty() or c.world.mode=="Observer":
		return ""
	var p: Vector2=book.transform.affine_inverse()*at
	if joystick and p.distance_to(STICK)<92:
		return "stick"
	return "act" if p.distance_to(ACT)<78 else ""

func _unhandled_input(event):
	if not c or book.page!="" or not stage.passing.is_empty() or stage.linger:
		return
	if event is InputEventMagnifyGesture:
		stage.desired=clampf(stage.desired*event.factor,stage.fit(),2.4)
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
				if c.battle.active:
					choose(event.position-stage.position)
					press=Vector2.INF
			elif press!=Vector2.INF:
				press=Vector2.INF
				if not dragged:
					choose(event.position-stage.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			stage.desired=clampf(stage.desired+(0.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1),stage.fit(),2.4)

func go(to:Vector2, why:String):
	var box: Rect2=stage.bounds()
	destination=to.clamp(box.position,box.end)
	trail.clear()
	if stage.over():
		trail=stage.town.path(c.player.pos,destination)
		if trail.size()>0:
			destination=trail[-1]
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
	for i in range(stage.hits.size()-1,-1,-1):
		var hit: Array=stage.hits[i]
		if hit[0].has_point(point):
			if c.world.mode=="Observer" and hit[1] in ["gather","wild","foe","urn","site","leave","deeper","chest"]:
				return
			match hit[1]:
				"person": meet(hit[2])
				"dog":
					book.companion="Dante"
					book.show_page("Dante")
				"friend":
					book.companion=stage.friend()
					book.show_page("Dante")
				"site": to_site()
				"leave": go(Vector2(74,500),"leave")
				"deeper": go(Vector2(1150,466),"deeper")
				"foe": go(Vector2(740,540),"foe")
				"urn": go(Vector2(470+hit[2]*106-46,476+hit[2]%2*84),"urn%d"%hit[2])
				"chest": open_chest()
				"build":
					book.kind=hit[2]
					book.show_page("Site")
				"gather":
					var at: Vector2=stage.town.GATHER[hit[2]]
					spot=at
					go(at+(Vector2(-68 if c.player.pos.x<at.x else 68,12) if hit[2]=="stone" else Vector2(-42 if c.player.pos.x<at.x else 42,12)),hit[2])
				"wild":
					var t: Array=stage.town.trees[hit[2]]
					spot=t[0]
					go(t[0]+Vector2(-1 if c.player.pos.x<t[0].x else 1,0)*({"rocks":66.0,"bush":46.0}.get(t[1],40.0)*maxf(0.8,t[2]))+Vector2(0,10),stage.YIELD[t[1]])
			return
	if c.world.mode!="Observer":
		go(stage.ground(point),"")

## Walk up to somebody and start talking.
func meet(i:int):
	book.index=i
	book.show_page("Audience")
	var f: Dictionary=stage.town.folk[i]
	if c.world.mode!="Observer":
		go(f.at+Vector2(-52 if c.player.pos.x<f.at.x else 52,4),"")
