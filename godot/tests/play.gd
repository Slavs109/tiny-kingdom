extends SceneTree
## Exercise real controls through the viewport, including the Maestro coordinates.
var w
var root_path:String
var bad:=0
var total:=0

func _initialize():
	root_path="user://play-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(root_path)
	call_deferred("start")

func expect(ok:bool, explanation:String):
	total+=1
	if not ok:
		push_error(explanation+" · page "+w.book.page)
		bad+=1

func tap(x:float, y:float):
	for down in [true,false]:
		var input:=InputEventMouseButton.new()
		input.button_index=MOUSE_BUTTON_LEFT
		input.position=Vector2(12.8*x,7.2*y)
		input.pressed=down
		root.push_input(input,true)
		await process_frame
	await create_timer(0.22).timeout

## A place on the map, wherever the view happens to be.
func touch_map(at:Vector2):
	w.stage.follow=true
	for i in 200:
		var on: Vector2=w.stage.to_screen(at)
		if Rect2(60,170,1160,420).has_point(on): break
		w.stage.follow=false
		w.stage.camera=w.stage.clamp_view(w.stage.camera.move_toward(at,30))
		await process_frame
	var pt: Vector2=w.stage.to_screen(at)+w.stage.position
	await tap(pt.x/12.8,pt.y/7.2)

func finger(id:int, at:Vector2, down:bool):
	var e:=InputEventScreenTouch.new()
	e.index=id
	e.position=at
	e.pressed=down
	root.push_input(e,true)
	await process_frame

## In the running game: the stick cannot push anybody through a wall, and a tap finds the way round it.
func solid(c):
	var t=w.stage.town
	var kind:=""
	for k in t.plots:
		if c.town.level(k)>0 and k!="Bridge" and k!="Gate": kind=k; break
	var foot: Vector2=t.plots[kind][0]
	c.player.pos=foot+Vector2(0,60)
	w.destination=c.player.pos
	w.trail.clear()
	var pad: Transform2D=w.book.transform
	await finger(0,pad*w.STICK,true)
	var up:=InputEventScreenDrag.new()
	up.index=0
	up.position=pad*(w.STICK+Vector2(0,-62))
	root.push_input(up,true)
	var entered:=false
	for i in 90:
		await process_frame
		if t.hit(c.player.pos,8).size()>0: entered=true
	await finger(0,pad*w.STICK,false)
	expect(not entered and c.player.pos.y>foot.y-20,"%s stops the stick at %s"%[kind,c.player.pos-foot])
	var behind: Vector2=t.opening(foot+Vector2(0,-t.house_size(kind,1)*0.26-40))
	w.go(behind,"")
	for i in 400:
		await process_frame
		if t.hit(c.player.pos,8).size()>0: entered=true
		if c.player.pos.distance_to(behind)<12: break
	expect(not entered and c.player.pos.distance_to(behind)<12,"Walks round %s, ended %s away"%[kind,c.player.pos-behind])

## Thumbs: walk with the joystick, work with the action button, both at once, then in and out of a dungeon.
func thumbs(c):
	w.joystick=true
	w.book.show_page("")
	await solid(c)
	c.player.pos=Vector2(1235,1010)
	w.destination=c.player.pos
	await create_timer(0.4).timeout
	var pad: Transform2D=w.book.transform
	var from: Vector2=c.player.pos
	await finger(0,pad*w.STICK,true)
	var move:=InputEventScreenDrag.new()
	move.index=0
	move.position=pad*(w.STICK+Vector2(-60,14))
	root.push_input(move,true)
	await create_timer(0.8).timeout
	expect(c.player.pos.x<from.x-90,"Joystick walks")
	c.player.pos=w.stage.town.GATHER.wood+Vector2(80,14)
	await create_timer(0.1).timeout
	var had: int=c.player.gathered
	await finger(1,pad*w.ACT,true)
	expect(w.doing=="wood","Second thumb works while the first holds the stick")
	await finger(1,pad*w.ACT,false)
	await finger(0,pad*w.STICK,false)
	await create_timer(2.6).timeout
	await create_timer(1.2).timeout
	expect(w.book.owed[2]==0 and w.book.stats[2].text==str(c.town.wood),"The logs reached the counter: %s of %d"%[w.book.stats[2].text,c.town.wood])
	expect(c.player.gathered==had+1 and w.stick==Vector2.ZERO and not w.active_stick,"Chopped, and both thumbs let go")
	var wild: Array=[]
	for t in w.stage.town.trees:
		if t[1]=="pine" and w.stage.grows(t) and t[0].x>200 and t[0].x<2000: wild=t
	c.player.pos=wild[0]+Vector2(50,10)
	w.destination=c.player.pos
	await create_timer(0.3).timeout
	expect(w.near.get("kind","")=="gather" and w.near.say=="Chop","Any tree can be chopped: "+str(w.near))
	c.player.pos=Vector2(w.stage.town.river_x(700)-150,700)
	w.destination=c.player.pos
	await create_timer(0.3).timeout
	expect(w.near.get("say","")=="Fish","The river can be fished: "+str(w.near))
	had=c.player.gathered
	w.act()
	await create_timer(2.6).timeout
	expect(c.player.gathered==had+1,"Caught something")
	var home: int=c.world.place
	for i in range(1,20):
		if c.world.regions[i].site=="Dungeon": c.world.place=i
	var r: Dictionary=c.world.regions[c.world.place]
	r.depth=0
	r.cleared=false
	w.stage.home_view()
	c.player.pos=Vector2(820,500)
	w.destination=c.player.pos
	w.book.show_page("")
	await create_timer(0.3).timeout
	expect(w.near.get("say","")=="Enter","At the gate: "+str(w.near))
	w.act()
	var dark:=0.0
	var last:=0.0
	var jump:=0.0
	for i in 240:
		await process_frame
		var k: float=w.stage.cover()
		dark=maxf(dark,k)
		jump=maxf(jump,absf(k-last))
		last=k
		if w.stage.inside and w.stage.passing.is_empty(): break
	expect(w.stage.inside and dark==1.0 and jump<0.35,"The light closes and opens smoothly (%.2f)"%jump)
	await create_timer(1.5).timeout
	expect(c.player.pos.x>200,"Walked in by himself")
	c.player.pos=Vector2(720,540)
	w.destination=c.player.pos
	await create_timer(0.3).timeout
	expect(w.near.get("say","")=="Fight","Face to face: "+str(w.near))
	var stood: Vector2=c.player.pos
	w.act()
	await process_frame
	expect(c.battle.active and c.battle.fighters[0].at.distance_to(stood)<2,"The fight starts where he stands")
	for f in c.battle.fighters:
		if f.side==1: f.hp=1
	for i in 900:
		await process_frame
		if not c.battle.active: break
	expect(not c.battle.active and r.depth==1 and w.stage.deeper() and not w.stage.guarded(),"Won: the way on is open")
	await create_timer(2.4).timeout
	c.player.pos=Vector2(1090,500)
	w.destination=c.player.pos
	w.act()
	await create_timer(5).timeout
	expect(w.stage.chamber==1 and w.stage.guarded(),"The next chamber")
	c.player.pos=Vector2(120,510)
	w.destination=c.player.pos
	await create_timer(0.2).timeout
	w.act()
	await create_timer(4).timeout
	expect(not w.stage.inside and c.player.pos.x>600,"Back in daylight")
	c.world.place=home
	w.stage.home_view()
	w.joystick=false

func drag(a:Vector2, b:Vector2):
	var input:=InputEventMouseButton.new()
	input.button_index=MOUSE_BUTTON_LEFT
	input.position=a
	input.pressed=true
	root.push_input(input,true)
	for i in 10:
		var move:=InputEventMouseMotion.new()
		move.position=a.lerp(b,(i+1)/10.0)
		move.relative=(b-a)/10
		move.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(move,true)
		await process_frame
	var up:=InputEventMouseButton.new()
	up.button_index=MOUSE_BUTTON_LEFT
	up.position=b
	root.push_input(up,true)
	await process_frame

func press(title:String):
	if not w.book.menu_buttons.has(title):
		expect(false,"Missing button "+title)
		return
	var btn: Button=w.book.menu_buttons[title]
	var pt:=btn.get_global_rect().get_center()
	await tap(pt.x/12.8,pt.y/7.2)

func spawn_scene():
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(root_path)
	root.add_child(w)
	await process_frame

func start():
	root.size=Vector2i(1280,720)
	await process_frame
	await spawn_scene()
	await tap(50,52)
	expect(w.book.page=="Create","Create")
	w.book.number="421"
	w.opening=true
	await press("Begin")
	if w.c==null:
		expect(false,"Start new game")
		quit(1)
		return
	var c=w.c
	expect(c.slot==0 and c.town.people.is_empty() and c.town.gold==0,"Empty valley ready")
	expect(w.book.page=="Tale" and not w.stage.tale.is_empty(),"The story opens")
	var hour: int=c.town.hour
	await create_timer(0.6).timeout
	await tap(50,50)
	expect(w.stage.tale.n==1,"A tap turns the page")
	await create_timer(6).timeout
	expect(w.stage.tale.n==2,"Or it turns by itself")
	await press("Skip")
	await create_timer(3.4).timeout
	expect(w.stage.tale.is_empty() and w.book.page=="" and c.town.hour==hour,"Skipped into the valley, and no time was lost")
	await create_timer(1.5).timeout
	expect(not w.book.menu_buttons.has("Build") and not w.book.menu_buttons.has("Kingdom") and w.book.goal().id=="wood","An empty screen and one thing to do")
	for what in ["wood","wood","wood","stone","food","food","food"]:
		var had: int=c.player.gathered
		await touch_map(w.stage.town.GATHER[what]-Vector2(0,56))
		for i in 110:
			if c.player.gathered>had:
				break
			await create_timer(0.1).timeout
		expect(c.player.gathered==had+1,"Gathered "+what)
	expect(w.book.menu_buttons.has("Build") and w.book.goal().id=="house" and w.book.wanted==w.book.menu_buttons.Build,"Now there is something to build")
	await tap(8,92)
	expect(w.book.page=="Build" and is_instance_valid(w.book.wanted),"The right row is marked")
	await press("Build  •  14w 6s")
	expect(w.book.page=="Site" and w.book.kind=="House","House comes first")
	await press("Begin construction")
	expect(c.town.projects.size()==1,"The first roof")
	for i in 14:
		c.advance()
	expect(c.town.people.size()>=2,"Settlers came by themselves")
	c.town.wood+=60
	c.town.stone+=60
	c.town.food+=60
	c.town.construct("Farm")
	for i in 14:
		c.advance()
	expect(not c.town.bare and c.town.people.size()==6,"A village")
	await create_timer(0.3).timeout
	for title in ["Build","World","Kingdom","Map","Clock"]: expect(w.book.menu_buttons.has(title),title+" has its place")
	await press("Kingdom")
	expect(w.book.page=="Kingdom","Six doors")
	for door in {"Market":"Market","Company":"Company","Court":"Court","Journal":"Journal","You":"Ruler"}:
		await press(door)
		expect(w.book.page=={"You":"Ruler"}.get(door,door),"Through the door: "+door)
		await press("Back")
		expect(w.book.page=="Kingdom","And back from "+door)
	await press("Back")
	expect(w.book.page=="","Out again")
	c.town.gold=100
	c.town.wood=80
	c.town.stone=60
	c.town.food=100
	c.player.gathered=0
	var from: Vector2=c.player.pos
	await touch_map(Vector2(1285,1010))
	await create_timer(1.6).timeout
	expect(c.player.pos.distance_to(from)>60,"Ruler moved")
	var view: Vector2=w.stage.camera
	await drag(Vector2(700,300),Vector2(480,300))
	expect(w.stage.camera.distance_to(view)>60 and not w.stage.follow,"Dragging looks around")
	await press("Map")
	await create_timer(1.2).timeout
	expect(w.stage.magnify<0.8,"Whole valley")
	await press("Map")
	await create_timer(1.2).timeout
	await press("Kingdom")
	await press("Companions")
	expect(w.book.page=="Dante","Companions")
	await press("Play fetch")
	expect(c.player.bond==30 and w.book.page=="" and not w.stage.fetch.is_empty(),"Fetch is played out in the world")
	await create_timer(6).timeout
	expect(w.stage.fetch.is_empty(),"Dante brought it back")
	w.meet(0)
	await create_timer(1.5).timeout
	expect(w.book.page=="Audience","Talking")
	var trust: int=c.town.people[0].trust
	await press("How are you, really?")
	await create_timer(0.4).timeout
	expect(w.book.menu_buttons.size()==4,"Three answers and a way out")
	for title in w.book.menu_buttons.keys():
		if title!="Let's talk about something else.":
			await press(title)
			break
	expect(c.town.people[0].trust!=trust and "mood" in c.town.people[0].talked,"Words had an effect")
	await press("Goodbye.")
	expect(w.book.page=="","Conversation over")
	var had_: int=c.player.gathered
	await touch_map(w.stage.town.GATHER.wood-Vector2(0,56))
	await create_timer(7).timeout
	expect(c.player.gathered==had_+1,"Gather wood")
	await tap(8,92)
	await tap(74,36)
	expect(w.book.page=="Site" and w.book.kind=="Farm","Upgrade card")
	await tap(50,58)
	for i in 3:
		await press("Clock")
	await create_timer(3.0).timeout
	expect(c.town.level("Farm")==2,"Upgrade")
	await press("Kingdom")
	await press("Company")
	await press("Army")
	expect(w.book.page=="Army","Army from Company")
	await tap(70,64)
	expect(c.realms.army==5,"Recruited five")
	w._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	await spawn_scene()
	await tap(50,64)
	if w.c==null:
		expect(false,"Reopen failed")
		quit(1)
		return
	c=w.c
	expect(c.realms.army==5 and c.town.level("Farm")==2 and c.player.bond==30,"Cold scene restore")
	expect(c.world.get("hello",false)==true,"Greetings are remembered")
	# an evening out, all by touch
	var dear: Dictionary=c.town.people[0]
	dear.age=c.court.state.age
	dear.erase("partner")
	dear.trust=80
	while w.book.Romance.shy(dear): dear.name+="a"
	w.book.Romance.st(c).hearts[dear.name]=30
	c.town.buildings.Tavern=1
	w.meet(0)
	await create_timer(1.5).timeout
	await press("About us…")
	await press("Ask them out")
	await press("Watch the stars")
	await create_timer(5.0).timeout
	expect(w.book.page=="Date" and w.stage.date.place=="stars" and w.book.menu_buttons.size()==3,"Under the stars, three things to say")
	await press("It suits you.")
	expect(w.book.Romance.hearts(dear,c)>30,"A good evening")
	await press("Walk home together")
	await create_timer(3.0).timeout
	expect(w.stage.date.is_empty() and w.book.page=="","Home again")
	await press("Kingdom")
	await press("You")
	await press("Matters of the heart")
	expect(w.book.page=="Romance","The page of the heart")
	await press("Back")
	await press("Back")
	await press("Back")
	await press("Kingdom")
	await press("Company")
	await press("Heroes")
	await press("Mage")
	expect(c.heroes.roster.size()==1,"Hired a hero")
	await press("Back")
	await press("Explore the wilds")
	await press("Fight a patrol")
	await create_timer(3.0).timeout
	expect(c.battle.active,"Entered battle")
	await press("Starfall")
	await create_timer(16).timeout
	expect(not c.battle.active and c.world.won==1,"Won battle")
	await press("Kingdom")
	await press("Journal")
	await press("Quests")
	await press("Deliver 10 stone   •   Earn 15 gold")
	expect(c.quests.quests[0].status=="Completed","Petition")
	await thumbs(c)
	w.sound.shutdown()
	for file in DirAccess.get_files_at(root_path):
		DirAccess.remove_absolute(root_path.path_join(file))
	DirAccess.remove_absolute(root_path)
	print("Touch checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
