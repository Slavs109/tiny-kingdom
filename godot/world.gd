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
var reduced_motion:=false
var contrast:=false
var layout_index:=0
# Actions at the large, lower and upper pads respectively.
const LAYOUTS=[["strike","guard","dodge"],["strike","dodge","guard"],["guard","strike","dodge"],["guard","dodge","strike"],["dodge","strike","guard"],["dodge","guard","strike"]]
var frame_limit:=0            # up to 120 pictures a second on screens that can show them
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
## One hour of the town, in seconds. A day takes five minutes; it used to take two. Before the first village stands it is quicker.
var HOUR:=12.5
const Estate=preload("res://estate.gd")
const Tasks=preload("res://tasks.gd")
const Rooms=preload("res://rooms.gd")
var held:=0.0               # how long a finger has rested on something
var under: Array=[]         # what it rests on
var push:=Vector2.ZERO
const STICK:=Vector2(126,497)
const ACT:=Vector2(1166,512)
## In battle the right thumb has three pads. [where, how big]
const PADS={"strike":[Vector2(1150,522),74.0],"guard":[Vector2(996,588),52.0],"dodge":[Vector2(1016,462),47.0]}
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

## 0 decides for itself, 1 everything, 2 the light version.
var graphics:=0
var gauge:=false             # show how fast it runs
var tired:=false             # it was too slow for a while: the light version, until the next start
var clock_:=[]               # how long the last pictures took
var auto_limit:=0

static func screen_limit(hz:float) -> int:
	if hz>=119: return 120
	if hz>0 and hz<55: return 30
	return 60

static func sustainable(limit:int, fps:float) -> int:
	if fps<43: return 30
	if limit==120 and fps<90: return 60
	return limit

func active_limit() -> int:
	if graphics==2: return 30
	if frame_limit: return frame_limit
	if not auto_limit: auto_limit=screen_limit(DisplayServer.screen_get_refresh_rate())
	return auto_limit

func apply_graphics():
	stage.reduced_motion=reduced_motion
	stage.low=graphics==2 or (graphics==0 and tired)
	Engine.max_fps=active_limit()

## Two ways to draw the same world: as painted, or with the paper-craft pack.
const Paper=preload("res://papercraft.gd")
func dress_world(paper:bool):
	print("TK_LOOK ","paper" if paper else "painted")
	if Paper.on==paper: return
	Paper.on=paper
	if not paper: Paper.forget()
	stage.puppet.tape.clear()

## Every picture is timed. Auto gives up some extras when the phone cannot keep up.
var watch:=0.0
func measure(dt:float):
	clock_.append(dt)
	if clock_.size()>90: clock_.pop_front()
	watch+=dt
	if watch<5.0 or clock_.size()<90: return
	watch=0.0
	if testing or last_input>60 or graphics==2: return
	var fps:=rate()
	if graphics==0 and fps<43: tired=true
	if frame_limit==0: auto_limit=sustainable(active_limit(),fps)
	apply_graphics()
	clock_.clear()

func rate() -> float:
	var sum:=0.0
	for q in clock_: sum+=q
	return clock_.size()/maxf(0.001,sum)

func settings(write:bool):
	var cfg:=ConfigFile.new()
	if write:
		cfg.set_value("audio","mix",sound.levels)
		cfg.set_value("play","graphics",graphics)
		cfg.set_value("play","gauge",gauge)
		cfg.set_value("play","style","paper" if Paper.on else "painted")
		cfg.set_value("play","spatial_art",stage.spatial_art)
		cfg.set_value("play","stick",joystick)
		cfg.set_value("play","buzz",vibration)
		cfg.set_value("play","fps",frame_limit)
		cfg.set_value("play","reduce_motion",reduced_motion)
		cfg.set_value("play","contrast",contrast)
		cfg.set_value("play","pad_layout",layout_index)
		cfg.set_value("play","tips",tutorial)
		if not testing:
			cfg.save("user://settings.cfg")
	elif cfg.load("user://settings.cfg")==OK:
		var mix=cfg.get_value("audio","mix",{})
		if mix is Dictionary:
			for key in sound.levels:
				if mix.get(key) is float:
					sound.levels[key]=clampf(mix[key],0,1)
		graphics=clampi(int(cfg.get_value("play","graphics",2 if cfg.get_value("play","low",false)==true else 0)),0,2)
		gauge=cfg.get_value("play","gauge",false)==true
		stage.spatial_art=cfg.get_value("play","spatial_art",true)==true
		dress_world(not (cfg.get_value("play","style","paper") is String and cfg.get_value("play","style","paper")=="painted"))       # the owner's paper craft, unless somebody chose otherwise
		joystick=cfg.get_value("play","stick",false)==true
		vibration=cfg.get_value("play","buzz",true)==true
		var cap=cfg.get_value("play","fps",120 if cfg.get_value("play","fluid",false)==true else 0)
		frame_limit=cap if cap in [30,60,120] else 0
		contrast=cfg.get_value("play","contrast",false)==true
		var saved_layout=cfg.get_value("play","pad_layout",0)
		layout_index=saved_layout if saved_layout is int and saved_layout in range(LAYOUTS.size()) else 0
		reduced_motion=cfg.get_value("play","reduce_motion",false)==true
		tutorial=cfg.get_value("play","tips",true)==true
	else: dress_world(true)
	apply_graphics()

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
		c.player.dog=stage.town.opening(Vector2(1240,1235))
		stage.camera=Vector2(1275,1330)
		stage.aim_at=Vector2(1160,1080)
		book.show_page("")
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
		if c and not stage.parlor.is_empty() and book.page=="": leave_room()
		else: book.back()

func update_audio():
	var song:="menu"
	var ambient:="day"
	if c:
		var here: Dictionary=c.world.regions[c.world.place]
		var late: bool=c.town.hour<6 or c.town.hour>=21
		var special: String=book.Moments.kind(c) if c.world.place==0 else ""
		# Every season has its tune, and every other day the old one comes back.
		song={"Spring":"spring","Summer":"summer","Autumn":"autumn","Winter":"winter"}[c.town.season] if c.town.day%3!=2 else "kingdom"
		if late: song="night"
		ambient="night" if c.town.hour<6 or c.town.hour>=20 else ("town" if c.world.place==0 and c.town.people.size()>=5 else "day")
		if c.world.place:
			song="wild" if here.biome in ["Forest","Swamp","Magic woods","Mountains"] else "road"
			if here.biome=="Snowlands": song="winter"
			if here.biome=="Blight": song="ink"
			if stage.inside:
				song="deep"
				ambient="cave"
		if special in ["festival","wedding"]: song="feast"
		if special in ["storm","siege"]: song="storm"
		if not stage.parlor.is_empty():
			song="cozy"
			ambient="hearth"
		if book.page in ["Court","Chronicle","Family","Audience","Quests","Tale","Date","Romance","Scene","Saga"]:
			song="story"
		if book.page=="Revel": song="feast" if book.party[0]!="lights" else "night"
		if c.battle.active:
			song="battle" if not c.battle.kind in ["Boss","Ember","Nemesis","Tale","Raid"] else "boss"
		if c.town.weather in ["Rain","Thunder"] and ambient!="cave":
			ambient="rain"
		if special=="storm" and stage.parlor.is_empty(): ambient="storm"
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
	measure(delta)
	book.gauge()
	if last_input>60 and Engine.max_fps!=30:
		Engine.max_fps=30
	var frozen: bool=book.page!="" or book.placing!=""
	if OS.get_name()=="Android" and c:
		if frozen:
			sample_begin=0
		else:
			frame_sample()
	if c and not frozen:
		autosave+=delta
		if c.battle.active:
			if stage.hold<=0:          # a heavy blow stops everything for a blink
				tick_bank+=minf(delta,0.25)*stage.pace()*c.battle.turn().speed
			while tick_bank>=1.0/30:
				c.battle.step(c,1.0/30)
				tick_bank-=1.0/30
			if c.battle.sound!="":
				sound.cue(c.battle.sound)
				c.battle.sound=""
			if not c.battle.active:
				after_battle()
		else:
			HOUR=6.0 if c.town.bare else 12.5
			clock+=delta*speed
			while clock>=HOUR:
				clock-=HOUR
				c.advance()
				update_audio()
				notice()
				herald()
				if c.town.weather=="Thunder" and c.town.hour%3==0:
					sound.cue("thunder")
				if c.town.hour==0:
					book.toast(c.director.event if c.director.pending else "Day %d  •  %s"%( [c.town.day+1,c.town.weather] ))
			if stage.over():
				if active_stick:
					stage.aim_at=Vector2.INF
					stage.camera=stage.clamp_view(stage.camera+stick*delta*620.0/stage.magnify)
				hold_on(delta)
			elif active_stick:
				var box: Rect2=stage.bounds()
				destination=(c.player.pos+stick*45).clamp(box.position,box.end)
				trail.clear()
			if doing!="" and stage.action_time<=0:
				finish_work()
			elif stage.over() or not stage.parlor.is_empty(): pass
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
		listen-=delta
		if listen<=0:
			listen=0.6
			story()
		if autosave>45 and book.page=="":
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
	stage.tick(minf(delta,0.08),step,frozen and not book.page in ["Audience","Tale","Date"])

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
	stage.perform("Working",{"wood":"axe","stone":"pick","food":"basket","fish":"rod"}[what],1.24 if stage.over() else 1.86,at)

## The nearest thing worth a press: {kind, id, at, tall, say, icon}.
func nearby() -> Dictionary:
	if not stage.parlor.is_empty(): return Rooms.near(stage.parlor,c) if c.world.mode!="Observer" and stage.passing.is_empty() else {}
	if stage.over(): return {}
	if c.battle.active or stage.linger or c.world.mode=="Observer" or not stage.passing.is_empty():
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

## The ruler has reached what he was sent to, or stands beside it.
func room_do(go:Array):
	var r: Dictionary=stage.parlor
	if r.is_empty(): return
	match go[0]:
		"out": leave_room()
		"mend":
			r.me.act="hammer"
			r.me.busy=0.8
			mend(r.kind)
		"person":
			for a in r.folk:
				if a.i==go[1]: r.me.face=1.0 if a.at.x>r.me.at.x else -1.0
			meet(go[1])
		"station":
			var f: Array=Rooms.ROOMS[r.kind][1][go[1]]
			if absf(f[1]-r.me.at.x)>8: r.me.face=signf(f[1]-r.me.at.x)
			r.me.act=f[3]
			r.me.busy=1.0
			match Rooms.help(r,go[1],c,stage):
				"made": sound.cue("achievement",0.5)
				"done": sound.cue({"hammer":"anvil","mine":"stone","saw":"wood","read":"open","write":"open","gaze":"spell","pray":"chime"}.get(f[3],"build"),0.6)
				"short": book.toast("The stores have nothing to make here.")
			buzz(14,0.3)

## Send him over there.
func room_go(go:Array, at:Vector2):
	var me: Dictionary=stage.parlor.me
	me.to=at.clamp(Rooms.FLOOR_.position,Rooms.FLOOR_.end)
	me.go=go
	if me.at.distance_to(me.to)<8: me.to=me.at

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
	if not stage.parlor.is_empty():
		room_do([near.kind,near.id])
		return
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
	if what.begins_with("task"):
		worked(what.trim_prefix("task").to_int())
		return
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

var practice_source=null

func practice():
	if not c or practice_source or c.battle.active or c.combat.active or c.world.mode=="Observer": return
	if not store_game():
		book.toast("Save to an available slot before practice.")
		return
	var drill=archive.restore(c.slot,false)
	if not drill:
		book.toast(archive.message)
		return
	practice_source=c
	drill.slot=-1
	drill.protected=true
	drill.player.hp=120
	drill.town.stock.mana=100
	drill.battle.begin(drill,"Patrol")
	enter(drill)
	book.toast("Practice • Supplies and injuries reset after the fight.")

func leave_practice():
	if not practice_source: return
	var original=practice_source
	practice_source=null
	enter(original)
	book.toast("Practice over. Your kingdom is unchanged.")

func after_battle():
	if practice_source:
		leave_practice()
		return
	var won: bool=c.battle.result.begins_with("Victory")
	print("TK_FIGHT over won=",won)
	# Nobody jumps: the ruler goes on from the spot where the last blow fell.
	pending=""
	doing=""
	stage.flow=false
	var duel: bool=c.battle.kind=="Duel"
	if c.world.place and not duel:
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
			if not duel: stage.perform("Celebrating" if won else "Sad","",1.8,c.player.pos)
			lid())
	else:
		stage.perform("Celebrating" if won else "Sad","",2.0,c.player.pos)
		if not book.Loot.st(c).chest.is_empty(): get_tree().create_timer(1.5).timeout.connect(lid)
	notice()
	store_game()

## ---- the long story breaks in when nothing else is going on
var listen:=3.0
var telling:=true
func story():
	if (testing and not opening) or not telling or book.page!="" or c.battle.active or c.combat.active or stage.linger or not stage.passing.is_empty(): return
	if not stage.parlor.is_empty() or not stage.date.is_empty() or not stage.tale.is_empty() or doing!="" or not fingers.is_empty() or active_stick: return
	if last_input<2.0: return          # never under somebody's thumb
	var id: String=book.Saga.due(c)
	if id!="": tell(id)

func tell(id:String):
	stage.passage(func(): book.tell_scene(id))

## An old memory, looked at again. It changes nothing.
func remember(n:int):
	stage.passage(func():
		book.tell_scene("ember%d"%n)
		book.act_.answers=[]
		book.act_["again"]=true)

func scene_done(id:String, next:String):
	if next=="again":
		stage.passage(func(): book.show_page("Saga"))
		return
	if next!="":
		stage.passage(func():
			book.show_page("")
			book.start_fight({"queen":"Ember","tale":"Tale"}.get(next,"Nemesis"),false))
		return
	stage.passage(func():
		if id in ["queen_lost","epilogue"] and c.world.place!=0:
			c.travel(0)
			enter_place()
		book.show_page("")
		notice()
		update_audio()
		store_game())

## The last road. Nobody takes it by accident.
func walk_to_pass():
	if not book.Saga.ready(c) or c.battle.active: return
	stage.passage(func():
		book.Saga.open_pass(c)
		enter_place()
		book.tell_scene("pass"),"Ember Pass")

func enter_place():
	stage.inside=false
	stage.home_view()
	trail.clear()
	destination=c.player.pos
	pending=""
	doing=""

## Things worth stopping for: a roof finished, a new title, a pet that grew or followed you home.
## The warden's chest waits until the cheering is over. A chest found in a save opens as well.
func lid():
	if c and not c.battle.active and book.page=="" and not book.Loot.st(c).chest.is_empty(): book.show_page("Chest")

## A part of a great work is done: go and look at it.
func raised(kind:String):
	book.show_page("")
	if c.world.place!=0:
		book.toast(kind+": "+book.Wonders.PARTS[book.Wonders.stage(c,kind)-1])
		return
	stage.town.settle(c)
	var at: Vector2=book.Wonders.PLACE[kind][0]
	stage.fly_to(at-Vector2(0,90))
	stage.shakes["up"+kind]=stage.elapsed+0.3
	stage.cheer(at,40)
	stage.shout(kind if book.Wonders.done(c,kind) else kind+": "+book.Wonders.PARTS[book.Wonders.stage(c,kind)-1].to_lower())
	sound.cue("achievement")
	if book.Wonders.done(c,kind): sound.cue("cheer",0.8)
	buzz(60,0.7)
	store_game()

## The bell at noon, and the first sound of a special day.
var heard:=""
func herald():
	if c.world.place!=0 or book.page!="": return
	var kind: String=book.Moments.kind(c)
	if kind!=heard:
		heard=kind
		if kind!="": sound.cue({"festival":"cheer","wedding":"bell","siege":"warhorn","storm":"thunder"}[kind],0.7)
	elif c.town.hour==12 and c.town.level("Church")>0: sound.cue("bell",0.45 if c.Wonders.done(c,"Cathedral") else 0.22)

## Over to where it is happening, with what can be done about it.
func to_moment(fly:=true):
	var M=book.Moments
	var n: Dictionary=M.now(c)
	if n.is_empty(): return
	var at: Vector2=M.spot(c)
	if at.x<0:
		for d in n.drifts:
			if d[1]>0:
				at=stage.town.plots[d[0]][0]
				break
	if fly: stage.fly_to(at-Vector2(0,60))
	if c.world.mode=="Observer": return
	var all:=[]
	for q in M.choices(c): all.append([q[0],q[1],moment_act.bind(q[2])])
	if all.is_empty():
		book.toast("Tap the snow on the roofs to clear it" if n.kind=="storm" else "You have done it all. Enjoy the evening.")
		return
	# While the view is still on its way there, the choices wait at the edge.
	book.wheel(M.title(c),func():return stage.to_screen(at-Vector2(0,120)).clamp(Vector2(260,250),Vector2(1020,560)) if stage.aim_at!=Vector2.INF else stage.to_screen(at-Vector2(0,120)),all)

func moment_act(what:String):
	var M=book.Moments
	var n: Dictionary=M.now(c)
	if n.is_empty(): return
	if what=="play":
		book.revel(M.FEAST[n.ref][3] if n.kind=="festival" else "dance",func(score:float):
			var say: String=M.played(c,score)
			book.show_page("")
			stage.cheer(M.spot(c),20+int(score*40))
			if score>0.5: sound.cue("cheer",0.7)
			book.toast(say)
			store_game())
		return
	if what=="fight":
		stage.passage(book.start_fight.bind("Raid",false),"To the gate!")
		return
	var said: String=M.act(c,what)
	c.refill()
	if said=="": return
	book.toast(said)
	book.note_time=4.5
	if said.begins_with("You need"):
		sound.cue("error")
		return
	sound.cue({"treat":"food","pay":"coin","gift":"coin","hall":"wood"}.get(what,"achievement"))
	if what in ["treat","speech","toast","gift","hall"]: stage.cheer(M.spot(c) if M.spot(c).x>0 else stage.camera,24)
	store_game()

func shovel(house:String):
	var at: Vector2=stage.town.plots[house][0]
	var clear: bool=book.Moments.shovel(c,house)
	stage.shakes["drift"+house]=stage.elapsed
	sound.cue("shovel")
	buzz(20,0.4)
	for i in 12: stage.bit(at+Vector2(randf_range(-60,60),randf_range(-70,-10)),Vector2(randf_range(-160,160),randf_range(-200,-40)),randf_range(0.4,0.9),"smoke",randf_range(10,22))
	if clear:
		stage.reward("gold",4,at-Vector2(0,120))
		sound.cue("coin")
		if book.Moments.now(c).drifts.all(func(q):return q[1]<=0):
			stage.cheer(at,34)
			book.toast("Every roof is clear! Someone left you a rose tonic.")

## A pet shows what it can do, and people throw coins.
func perform_trick(pet:String):
	var d: Dictionary=c.Kennel.of(c,pet)
	if d.tricks.is_empty():
		book.companion=pet
		book.show_page("Dante")
		return
	var coins: int=c.Kennel.show(c,pet)
	var trick: String=d.tricks[randi()%d.tricks.size()]
	stage.stunt=[pet,stage.elapsed+2.2,c.Kennel.TRICKS[trick][3]]
	var at: Vector2=c.player.dog if pet=="Dante" else stage.second
	hearts(at)
	stage.rise(trick+"!",at-Vector2(30,80),Color("ffe6a0"),26)
	sound.cue("bark" if pet=="Dante" else "tap")
	if coins>0: stage.reward("gold",coins,at-Vector2(0,60))
	elif coins<0: book.toast("They have seen that one today. Tomorrow, more coins.")

func wonder_wheel(kind:String):
	var W=book.Wonders
	var n: int=W.stage(c,kind)
	var where: Vector2=W.PLACE[kind][0]
	book.wheel(kind+("" if n==3 else "   •   part %d of 3"%n),func():return stage.to_screen(where-Vector2(0,W.PLACE[kind][1]*0.6)),[["star" if n==3 else "hammer","Look" if n==3 else "Build on",func():book.show_page("Works")]])

func notice():
	for kind in c.town.buildings:
		if int(c.town.buildings[kind])>int(levels.get(kind,0)) and stage.over():
			stage.shakes["up"+kind]=stage.elapsed
			stage.cheer(stage.town.plots[kind][0],22)
			stage.rise(kind+" finished!",stage.town.plots[kind][0]-Vector2(70,190),Color("ffe6a0"),32)
			sound.cue("upgrade")
	levels=c.town.buildings.duplicate()
	if c.world.has("echo"):
		book.news(c.world.echo)
		c.world.erase("echo")
	if c.world.has("tale_home"):
		var back: Array=c.world.tale_home
		c.world.erase("tale_home")
		book.homecoming(back[0],back[1])
	for key in ["risen","found","grew"]:
		if c.world.has(key):
			var who: String=c.world[key]
			c.world.erase(key)
			match key:
				"risen": stage.shout("Now they call you "+who)
				"found": stage.shout("%s joined you!"%who)
				"grew": stage.shout("%s has grown!"%who)
			stage.cheer(stage.camera if stage.over() else c.player.pos,30)
			sound.cue("achievement")

func _input(event):
	if not loaded:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if last_input>60: clock_.clear()
		last_input=0
		Engine.max_fps=active_limit()
	if event.is_action_pressed("ui_cancel"):
		if not stage.parlor.is_empty() and book.page=="": leave_room()
		else: book.back()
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
			"strike":
				act_finger=id
				book.press_pad("strike")
				c.battle.command(c,"Strike")
				return true
			"dodge":
				act_finger=id
				book.press_pad("dodge")
				if c.battle.command(c,"Dodge"): buzz(18,0.4)
				return true
			"guard":
				act_finger=id
				book.press_pad("guard")
				c.battle.command(c,"Guard")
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
	stick=((book.transform.affine_inverse()*at-stick_at())/58).limit_length()

## Wide phones have room at the sides: in a fight the thumbs get it.
func aside() -> float:
	return minf(stage.margin.x*0.72,96.0) if c and c.battle.active else 0.0

func stick_at() -> Vector2:
	return STICK+(Vector2(-aside(),32) if c and c.battle.active else Vector2.ZERO)

func pad_slot(what:String) -> Array:
	return PADS[LAYOUTS[0][LAYOUTS[layout_index].find(what)]]

func pad_at(what:String) -> Vector2:
	return pad_slot(what)[0]+Vector2(aside(),0)

func spell_anchor() -> float:
	return PADS.strike[0].x+aside()

func on_pad(at:Vector2) -> String:
	if not c or book.page!="" or book.placing!="" or stage.linger or not stage.passing.is_empty() or c.world.mode=="Observer":
		return ""
	var p: Vector2=book.transform.affine_inverse()*at
	if c.battle.active:
		if not c.battle.choosing(): return ""
		for what in PADS:
			if p.distance_to(pad_at(what))<pad_slot(what)[1]+6: return what
		return ""
	if joystick and p.distance_to(STICK)<92:
		return "stick"
	if stage.over(): return ""
	return "act" if p.distance_to(ACT)<78 else ""

func _unhandled_input(event):
	if not c or book.page!="" or not stage.passing.is_empty() or stage.linger:
		return
	if event is InputEventMagnifyGesture:
		stage.desired=clampf(stage.desired*event.factor,stage.fit(),2.4)
	elif event is InputEventMouseMotion and not stage.grab.is_empty():
		stage.grab.at=stage.ground(event.position-stage.position)
	elif event is InputEventMouseMotion and press!=Vector2.INF:
		# Dragging moves the map. A tap walks.
		if not dragged and event.position.distance_to(press)>16:
			dragged=true
			if stage.over() and take_hold(event.position-stage.position): return
		if dragged and stage.over() and not active_stick and fingers.size()<2:
			stage.aim_at=Vector2.INF
			stage.camera=stage.clamp_view(stage.camera-event.relative/stage.magnify)
			push=push.lerp(-event.relative/stage.magnify/maxf(0.008,get_process_delta_time()),0.35)
	elif event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT:
			if event.pressed:
				press=event.position
				dragged=false
				held=0.0
				push=Vector2.ZERO
				stage.drift_v=Vector2.ZERO
				under=hit_at(event.position-stage.position) if stage.over() else []
				if c.battle.active:
					choose((event.position-stage.position)/stage.scale)
					press=Vector2.INF
			elif not stage.grab.is_empty():
				press=Vector2.INF
				let_go()
			elif press!=Vector2.INF:
				press=Vector2.INF
				if dragged and stage.over() and push.length()>90: stage.drift_v=push.limit_length(1500)
				if not dragged:
					choose(event.position-stage.position)
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			stage.desired=clampf(stage.desired+(0.1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else -0.1),stage.fit(),2.4)

func choose(point:Vector2):
	if book.placing!="":
		book.relocate(stage.ground(point))
		return
	if c.battle.active:
		if not c.battle.choosing(): return
		for f in c.battle.fighters:       # a tap on an enemy: that one
			if f.side==1 and f.hp>0 and Rect2(f.at-Vector2(60,170 if f.role!="boss" else 260),Vector2(120,190 if f.role!="boss" else 280)).has_point(point):
				c.battle.quarry=f.id
				if c.battle.order in ["Move","Hold"]: c.battle.order="Advance"
				stage.add_bit([f.at-Vector2(0,40),Vector2.ZERO,0.35,0.35,"ring",90.0,0.0])
				return
		c.battle.quarry=-1
		return
	var ringed: bool=book.unwheel()
	var hit:=hit_at(point)
	if hit:
		if stage.over() or not stage.parlor.is_empty():
			touch(hit)
			return
		if true:
			if c.world.mode=="Observer" and hit[1] in ["gather","wild","foe","urn","site","leave","deeper","chest"]:
				return
			match hit[1]:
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
			return
	if stage.over():
		var at: Vector2=stage.ground(point)
		if not ringed and c.world.mode!="Observer" and stage.town.wet(at) and at.y>110:
			strike_at("fish",at)
		elif not ringed: stage.add_bit([stage.ground(point),Vector2.ZERO,0.3,0.3,"ring",26.0,0.0])
	elif not stage.parlor.is_empty() and c.world.mode!="Observer":
		room_go([],stage.ground(point) if stage.over() else point)
		stage.add_bit([stage.parlor.me.to,Vector2.ZERO,0.3,0.3,"ring",40.0,0.0])
	elif stage.parlor.is_empty() and c.world.mode!="Observer":
		go(stage.ground(point),"")

func hit_at(point:Vector2) -> Array:
	# A quarrel's two figures and balloon are actionable even when a passer-by
	# overlaps them. Otherwise the ordinary citizen wheel hides the choice.
	if stage.over():
		for i in range(stage.hits.size()-1,-1,-1):
			var event: Array=stage.hits[i]
			if event[1]=="task" and event[0].has_point(point):
				var task_: Dictionary=Tasks.find(c,event[2])
				if task_.get("type","")=="quarrel": return event
	for i in range(stage.hits.size()-1,-1,-1):
		if stage.hits[i][0].has_point(point): return stage.hits[i]
	return []

## ---- the hand from above

func touch(hit:Array):
	var watching: bool=c.world.mode=="Observer"
	sound.cue("tap",0.6)
	match hit[1]:
		"person": person_wheel(hit[2])
		"dog","friend":
			book.companion="Dante" if hit[1]=="dog" else stage.friend()
			var where:=func():return stage.to_screen((c.player.dog if hit[1]=="dog" else stage.second)-Vector2(0,54))
			book.wheel(book.companion,where,[["paw","Pet",func():
				hearts(c.player.dog if hit[1]=="dog" else stage.second)
				sound.cue("bark" if hit[1]=="dog" else "tap")],["star","Trick",perform_trick.bind(book.companion)],["up","Stats",func():book.show_page("Dante")]])
		"build": building_wheel(hit[2])
		"wonder": wonder_wheel(hit[2])
		"moment": to_moment(false)
		"drift":
			if not watching: shovel(hit[2])
		"animal":
			var a:=Estate.animal(c,hit[2])
			if a.is_empty(): return
			if a.ready and not watching:
				var n:=Estate.collect(c,a)
				stage.reward(Estate.KINDS[a.kind][2],n,beast_at(a.id)-Vector2(0,60))
				hearts(beast_at(a.id))
				return
			book.wheel(a.name,func():return stage.to_screen(beast_at(a.id)-Vector2(0,70)),[["heart","Pet",func():
				Estate.pet(c,a)
				hearts(beast_at(a.id))],["lens","Look",func():book.open_animal(a.id)],["grass","Herd",func():book.show_page("Herd")]])
		"field": field_touch(hit[2])
		"gather":
			if not watching: strike_at(hit[2],stage.town.GATHER[hit[2]])
		"wild":
			var t: Array=stage.town.trees[hit[2]]
			if not watching: strike_at(stage.YIELD[t[1]],t[0])
		"board": book.show_page("Board")
		"caravan": book.show_page("Caravan")
		"goto":
			var t:=Tasks.find(c,hit[2])
			if t: stage.fly_to(t.at)
		"task":
			if not watching: task_touch(Tasks.find(c,hit[2]))
		# inside
		"out":
			if watching: leave_room()
			else: room_go(["out",0],Rooms.DOOR+Vector2(20,60))
		"station":
			if watching: return
			var f: Array=Rooms.ROOMS[stage.parlor.kind][1][hit[2]]
			var beside: float=f[1]+(-58.0 if stage.parlor.me.at.x<f[1] else 58.0)
			room_go(["station",hit[2]],Vector2(beside,540))
		"mend":
			if watching: return
			room_go(["mend",0],Vector2([480,860,720][hit[2]],524))

func strike_at(what:String, at:Vector2):
	if doing!="" or stage.action_time>0: return
	labor(what,at)
	if what!="fish": stage.blow()

func beast_at(id:int) -> Vector2:
	for b in stage.town.beasts:
		if b.id=="a%d"%id: return b.at
	return stage.camera

func mend(kind:String):
	if Estate.wear(c,kind)<=0:
		book.toast("Nothing to mend here.")
	elif Estate.repair(c,kind):
		sound.cue("build")
		buzz(26,0.5)
		stage.shakes["up"+kind]=stage.elapsed
		stage.reward("hammer",0,stage.town.plots[kind][0]-Vector2(0,150) if stage.over() else Vector2(640,250))
		book.toast(kind+" is as good as new.")
	else: book.toast("Needs %d wood and %d stone."%Estate.repair_cost(c,kind))

func person_wheel(i:int):
	var p: Dictionary=c.town.people[i]
	var where:=func():return speaker(i)-Vector2(0,22)
	var all: Array=[["talk","Talk",func():meet(i)],["lens","About",func():
		book.index=i
		book.show_page("Record")]]
	if c.world.mode!="Observer":
		all.append(["coin","Gift",func():
			if c.town.gift(i):
				stage.reward("heart",10,stage.town.folk[i].at-Vector2(0,60) if stage.over() else speaker(i))
				sound.cue("coin")
			else: book.toast("A gift is 10 gold.")])
		if p.hunger>=50 and c.town.food>=3:
			all.append(["stew","Feed",func():
				c.town.food-=3
				p.hunger=maxi(0,p.hunger-60)
				Tasks.warm(p,4,4)
				stage.reward("happy",0,stage.town.folk[i].at-Vector2(0,60) if stage.over() else speaker(i))])
	book.wheel("%s   •   %s"%[p.name,"%s %s"%[Estate.rank(p),p.job.to_lower()] if p.age>=16 and p.age<64 else Estate.rank(p)],where,all,p)

## Where somebody's head is on the screen, outside or in.
func speaker(i:int) -> Vector2:
	if not stage.parlor.is_empty():
		for a in stage.parlor.folk:
			if a.i==i: return a.at-Vector2(0,150)
		return Vector2(640,360)
	if i<0 or i>=stage.town.folk.size(): return Vector2(640,360)
	return stage.to_screen(stage.town.folk[i].at-Vector2(0,72))

func building_wheel(kind:String):
	var at: Vector2=stage.town.plots[kind][0]
	var all:=[]
	if Rooms.has(kind) and c.town.level(kind)>0: all.append(["enter","Enter",func():enter_room(kind)])
	all.append(["up","Upgrade",func():book.open_site(kind)])
	if c.world.mode!="Observer" and Estate.wear(c,kind)>=20: all.append(["hammer","Mend",func():mend(kind)])
	var page: Array={"Farm":["basket","Farm","Herd"],"Market":["coin","Trade","Goods"],"Castle":["star","Court","Court"],"Town hall":["deed","Laws","Decrees"],"Barracks":["guard","Army","Army"],"Stables":["speed","Ride","Ruler"],"Tavern":["heart","Romance","Romance"],"Warehouse":["box","Stores","Goods"],"Port":["cart","Trade","Goods"]}.get(kind,[])
	if page: all.append([page[0],page[1],func():book.show_page(page[2])])
	var how:=Estate.state(c,kind)
	book.wheel("%s   •   %s"%[kind,{"open":"Open","closed":"Closed until %d:00"%Estate.HOURS.get(kind,[0,24])[0],"broken":"Too broken to use","empty":"Nobody works here","none":"Being built"}[how]],func():return stage.to_screen(at-Vector2(0,stage.town.house_size(kind,c.town.level(kind))*0.72)),all)

func enter_room(kind:String):
	if not stage.passing.is_empty() or not Rooms.has(kind): return
	stage.iris=stage.town.plots[kind][0]-Vector2(0,40)
	sound.cue("open")
	stage.passage(func():
		stage.iris=Vector2.INF
		stage.parlor=Rooms.enter(c,kind)
		update_audio()
		stage.bits.clear()
		stage.marks.clear()
		stage.prizes.clear()
		book.show_page("")
		print("TK_ROOM ",kind),kind)

func leave_room():
	if stage.parlor.is_empty() or not stage.passing.is_empty(): return
	var kind: String=stage.parlor.kind
	sound.cue("close")
	stage.passage(func():
		stage.parlor={}
		update_audio()
		stage.bits.clear()
		stage.marks.clear()
		stage.prizes.clear()
		stage.camera=stage.clamp_view(stage.town.plots[kind][0]-Vector2(0,20))
		stage.puppet.forget()
		book.show_page("")
		print("TK_ROOM out"))

func field_touch(i:int):
	var b: Dictionary=Estate.st(c).fields[i]
	var r: Rect2=stage.bed_rect(i)
	var at: Vector2=r.get_center()
	if c.world.mode=="Observer": return
	if Estate.ripe(b):
		var got:=Estate.reap(c,i,true)
		stage.reward(got[0],got[1],at)
		for n in 12: stage.bit(at+Vector2(randf_range(-36,36),randf_range(-40,40)),Vector2(randf_range(-70,70),randf_range(-170,-60)),0.7,"leaf",9)
		sound.cue("food")
		buzz(20,0.4)
		if got[1]==0: book.toast("The stores are full. Sell something, or build a warehouse.")
		return
	book.wheel("%s   •   %d%%"%[Estate.title(b.crop) if b.crop else "Bare soil",clampi(roundi(100*b.age/(Estate.CROPS[b.crop][0]*24.0)),0,99) if b.crop else 0],func():return stage.to_screen(at-Vector2(0,60)),[["water","Water",func():
		if Estate.water(c,i):
			sound.cue("tap")
			for n in 16: stage.bit(at+Vector2(randf_range(-38,38),-90),Vector2(0,60),0.5,"drop",7)
		else: book.toast("Wet enough." if b.wet>=18 else "The well is dry.")],["hoe","Plant",func():book.open_field(i)]])

func task_touch(t:Dictionary):
	if t.is_empty(): return
	match t.type:
		"repair":
			if doing!="": return
			doing="task%d"%t.id
			stage.perform("Working","hammer",0.5,t.at-Vector2(0,60))
			stage.shakes["up"+t.ref]=stage.elapsed
			sound.cue("build")
			for n in 7: stage.bit(t.at-Vector2(0,80),Vector2(randf_range(-150,150),randf_range(-220,-60)),0.6,"wood",8)
			buzz(26,0.5)
		"fire":
			t.step+=1
			for n in 22: stage.bit(t.at+Vector2(randf_range(-90,90),-190),Vector2(randf_range(-20,20),120),0.6,"drop",9)
			sound.cue("tap")
			buzz(18,0.4)
			if t.step>=t.need: complete(t,"done")
		"fox":
			t.step+=1
			t.left=mini(t.all,t.left+1)
			stage.shake=3
			sound.cue("bark")
			if t.step>=t.need: complete(t,"done")
			else: book.toast("%d more!"%(t.need-t.step))
		"child": complete(t,"done")
		"quarrel":
			book.wheel("%s and %s are shouting"%[t.who.split(" ")[0],t.other.split(" ")[0]],func():return stage.to_screen(t.at-Vector2(0,120)),[["face:"+t.who,"%s is right"%t.who.split(" ")[0],func():complete(t,"first")],["heart","Make peace",func():complete(t,"peace")],["face:"+t.other,"%s is right"%t.other.split(" ")[0],func():complete(t,"second")]])
		"thief":
			book.wheel("Caught: %s"%t.who,func():return stage.to_screen(t.at-Vector2(0,110)),[["heart","Let go",func():complete(t,"forgive")],["hammer","Work it off",func():complete(t,"work")],["speed","Send away",func():complete(t,"banish")]],Tasks.person(c,t.who))
		"crate","stray": book.toast("Hold it and drag it." if t.type=="crate" else "Hold it and carry it home.")

func worked(id:int):
	var t:=Tasks.find(c,id)
	if t.is_empty(): return
	t.step+=1
	if t.step>=t.need: complete(t,"done")

func complete(t:Dictionary, how:String):
	var at: Vector2=t.at
	var size_: int=c.town.people.size()
	var r:=Tasks.finish(c,t,how)
	if r.is_empty(): return
	stage.cheer(at,18)
	if r.gold>0:
		stage.reward("coin",r.gold,at-Vector2(0,40))
		sound.cue("coin")
	else: sound.cue("achievement")
	book.toast(r.line)
	c.refill()
	if c.town.people.size()!=size_: stage.selected=-1

## A finger that rests on somebody picks them up.
func hold_on(dt:float):
	if press==Vector2.INF or dragged or not stage.grab.is_empty() or under.is_empty() or c.world.mode=="Observer": return
	held+=dt
	if held>0.38 and under[1] in ["person","task"]: take_hold(press-stage.position)

func take_hold(point:Vector2) -> bool:
	if book.placing!="": return false
	if under.is_empty() or c.world.mode=="Observer" or fingers.size()>1: return false
	var g:={}
	match under[1]:
		"task":
			var t:=Tasks.find(c,under[2])
			if t and t.type in ["crate","stray"]: g={"kind":t.type,"id":t.id,"i":-1}
		"person":
			if held>0.38: g={"kind":"person","i":under[2],"id":-1}
	if g.is_empty(): return false
	g["at"]=stage.ground(point)
	stage.grab=g
	dragged=true
	book.unwheel()
	sound.cue("pop")
	buzz(22,0.45)
	if g.kind=="person": book.toast("Drop them on a building to give them work.")
	print("TK_GRAB ",g.kind)
	return true

func let_go():
	var g: Dictionary=stage.grab
	stage.grab={}
	dragged=false
	var at: Vector2=g.at
	for n in 6: stage.bit(at,Vector2(randf_range(-60,60),randf_range(-50,-10)),0.4,"dust",10)
	sound.cue("step_grass",0.8)
	match g.kind:
		"crate","stray":
			var t:=Tasks.find(c,g.id)
			if t.is_empty(): return
			var home: bool=at.distance_to(t.to)<120 if t.type=="crate" else (stage.town.PEN.grow(26).has_point(at) or (stage.town.wide and stage.town.PEN2.grow(20).has_point(at)))
			t.at=stage.town.opening(at)
			if home: complete(t,"done")
		"person":
			if g.i>=stage.town.folk.size(): return
			var f: Dictionary=stage.town.folk[g.i]
			f.at=stage.town.opening(at)
			f.path=PackedVector2Array()
			f.wait=1.0
			for kind in stage.town.plots:
				if c.town.level(kind)>0 and at.distance_to(stage.town.plots[kind][0]-Vector2(0,60))<130:
					var job:=Estate.hire(c,g.i,kind)
					if job!="":
						stage.reward("learn" if c.town.people[g.i].age<16 else "hammer",0,f.at-Vector2(0,60))
						stage.shout("%s: %s"%[c.town.people[g.i].name.split(" ")[0],job])
						sound.cue("achievement")
						print("TK_HIRED ",kind)
					elif c.town.people[g.i].age<12: book.toast("Too young to work.")
					return

func go(to:Vector2, why:String):
	var box: Rect2=stage.bounds()
	destination=to.clamp(box.position,box.end)
	trail.clear()
	pending=why
	stage.follow=true
	stage.action_time=0
	doing=""

## Start talking to somebody, wherever they are.
func meet(i:int):
	book.index=i
	book.show_page("Audience")
