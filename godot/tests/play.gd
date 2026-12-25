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

func away_from(at:Vector2):
	w.stage.desired=1.35
	w.stage.magnify=1.35
	w.stage.aim_at=Vector2.INF
	w.stage.drift_v=Vector2.ZERO
	w.stage.camera=w.stage.clamp_view(at)
	for i in 4: await process_frame

func on(at:Vector2) -> Vector2:
	return w.stage.to_screen(at)+w.stage.position

## Pick something up at a, wait if it is a person, and put it down at b.
func carry(a:Vector2, b:Vector2, wait:float):
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=a
	e.pressed=true
	root.push_input(e,true)
	await create_timer(0.05+wait).timeout
	for i in 12:
		var m:=InputEventMouseMotion.new()
		m.position=a.lerp(b,(i+1)/12.0)
		m.relative=(b-a)/12
		m.button_mask=MOUSE_BUTTON_MASK_LEFT
		root.push_input(m,true)
		await process_frame
	expect(not w.stage.grab.is_empty(),"Something is in the hand")
	var up:=InputEventMouseButton.new()
	up.button_index=MOUSE_BUTTON_LEFT
	up.position=b
	root.push_input(up,true)
	for i in 3: await process_frame

## The hand from above: choices around a thing, going inside, helping, mending, carrying, hiring, harvesting.
func above(c):
	var E=c.Estate
	var s: Dictionary=E.st(c)
	s.tasks.clear()
	s.calm=999
	c.town.weather="Clear"
	c.town.buildings.Bakery=1
	c.town.buildings.Tavern=1
	c.town.hour=9
	var at: Vector2=w.stage.town.plots.Bakery[0]
	await away_from(at-Vector2(0,60))
	var p:=on(at-Vector2(-40,60))
	await tap(p.x/12.8,p.y/7.2)
	expect(w.book.menu_buttons.has("Enter") and w.book.page=="","Choices around the bakery")
	await tap(30,30)
	expect(not w.book.menu_buttons.has("Enter"),"And gone with a tap elsewhere")
	await tap(p.x/12.8,p.y/7.2)
	s.store={"corn":3,"flour":3}
	s.wear["Bakery"]=40
	await create_timer(0.4).timeout
	await press("Enter")
	await create_timer(2.4).timeout
	expect(w.stage.parlor.get("kind","")=="Bakery" and not w.stage.over(),"Inside the bakery")
	await tap(330/12.8,420/7.2)
	await create_timer(1.8).timeout
	expect(absf(w.stage.parlor.me.at.x-272)<12,"The ruler walks to the oven: %s"%w.stage.parlor.me.at)
	expect(w.stage.parlor.heat.get(0,0.0)>0.5 and E.has(c,"cornbread")>=2,"A touch on the oven bakes: "+str(s.store))
	await press("Mend")
	expect(E.wear(c,"Bakery")==0,"Mended")
	w.active_stick=true
	w.stick=Vector2(1,0)
	await create_timer(1.2).timeout
	w.active_stick=false
	w.stick=Vector2.ZERO
	expect(w.stage.parlor.me.at.x>400,"The stick walks indoors too")
	w.stage.parlor.me.at=Vector2(1010,540)
	w.stage.parlor.me.to=w.stage.parlor.me.at
	await create_timer(0.3).timeout
	expect(w.near.get("kind","") in ["station","person"],"Something to do by the shelf")
	await press("Outside")
	await create_timer(2.4).timeout
	expect(w.stage.over() and w.book.page=="","Out again")
	var T=w.Tasks
	var t: Dictionary=T.add(c,"crate",{"ref":"Bakery>Tavern","who":c.town.people[0].name})
	T.settle(c,w.stage.town)
	expect(t.at!=Vector2.ZERO and t.to!=Vector2.ZERO,"The crate stands somewhere, and has somewhere to go")
	t.to=t.at+Vector2(230,-70)
	await away_from(t.at)
	var gold: int=c.town.gold
	await carry(on(t.at-Vector2(0,18)),on(t.to),0.0)
	expect(s.tasks.is_empty() and c.town.gold>gold and s.deeds.back().type=="crate","Carried there: "+str(s.tasks))
	t=T.add(c,"repair",{"ref":"Bakery","need":4,"who":c.town.people[0].name})
	await away_from(at-Vector2(0,60))
	for i in 4:
		await tap(p.x/12.8,p.y/7.2)
		await create_timer(0.7).timeout
	expect(s.tasks.is_empty(),"Four blows of the hammer")
	t=T.add(c,"quarrel",{"who":c.town.people[1].name,"other":c.town.people[2].name,"n":2})
	T.settle(c,w.stage.town)
	await away_from(t.at)
	p=on(t.at-Vector2(0,40))
	await tap(p.x/12.8,p.y/7.2)
	await create_timer(0.4).timeout
	await press("Make peace")
	expect(s.tasks.is_empty() and s.deeds.back().how=="peace","Peace, for now")
	var f: Dictionary=w.stage.town.folk[3]
	f.at=w.stage.town.opening(at+Vector2(-250,40))
	f.path=PackedVector2Array()
	f.wait=20.0
	f.inside=false
	f.pose="Idle"
	c.town.people[3].job="Settler"
	c.town.people[3].age=30
	await away_from(at-Vector2(120,40))
	await carry(on(f.at-Vector2(0,30)),on(at-Vector2(0,70)),0.6)
	expect(c.town.people[3].job=="Baker","Put to work by hand: "+c.town.people[3].job)
	var bed: Dictionary=s.fields[0]
	bed.crop="wheat"
	bed.age=400.0
	c.town.buildings.Farm=maxi(1,c.town.level("Farm"))
	var spot: Vector2=w.stage.bed_rect(0).get_center()
	await away_from(spot)
	p=on(spot)
	var had: int=E.has(c,"wheat")
	await tap(p.x/12.8,p.y/7.2)
	expect(E.has(c,"wheat")>had and not E.ripe(bed),"The harvest is in")
	for title in ["Farm"]:
		await press(title)
		expect(w.book.page=="Herd","The herd")
		await press("Fields")
		await press("Stores")
		expect(w.book.page=="Goods","The stores")
		var g: int=c.town.gold
		await press("Sell all wheat")
		expect(c.town.gold>g and E.has(c,"wheat")==0,"Sold")
		await press("Back")
	w.book.show_page("Stats")
	await create_timer(0.3).timeout
	await press("Raise Might")
	expect(E.stat(c,"might")==1,"Stronger")
	w.book.show_page("")
	await away_from(Vector2(1240,1040))

## Thumbs: walk with the joystick, work with the action button, both at once, then in and out of a dungeon.
func thumbs(c):
	w.joystick=true
	w.book.show_page("")
	await away_from(Vector2(1240,1040))
	var pad: Transform2D=w.book.transform
	var from: Vector2=w.stage.camera
	await finger(0,pad*w.STICK,true)
	var move:=InputEventScreenDrag.new()
	move.index=0
	move.position=pad*(w.STICK+Vector2(-60,14))
	root.push_input(move,true)
	await create_timer(0.8).timeout
	expect(w.stage.camera.x<from.x-90,"The stick moves the view")
	await finger(0,pad*w.STICK,false)
	expect(w.stick==Vector2.ZERO and not w.active_stick,"And lets go")
	var had: int=c.player.gathered
	var pool:=Vector2(w.stage.town.river_x(700),700)
	await away_from(pool-Vector2(200,0))
	var p:=on(pool)
	await tap(p.x/12.8,p.y/7.2)
	await create_timer(2.0).timeout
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
	var me: Dictionary=c.battle.fighters[0]
	for f in c.battle.fighters:
		if f.side==1:
			f.hp=400
			f.max=400
	await create_timer(1.2).timeout
	pad=w.book.transform
	for combat_action in ["guard","strike","dodge"]:
		await finger(1,pad*w.pad_at(combat_action),true)
		await finger(1,pad*w.pad_at(combat_action),false)
		expect(not c.battle.choosing(),"Committed "+combat_action)
		if combat_action=="guard": expect(c.battle.guarding,"Block lasts after release")
		if combat_action=="dodge": expect(c.battle.roll>0,"Dodges")
		for i in 450:
			if c.battle.choosing(): break
			await process_frame
		expect(c.battle.choosing(),"Next turn")
		if combat_action=="strike": expect(int(me.get("chain",0))>0,"The strike lands")
	await press("Auto")
	me.hp=me.max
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
	if is_instance_valid(w.book.scroll) and w.book.scroll.is_ancestor_of(btn):
		w.book.scroll.ensure_control_visible(btn)
		await process_frame
		await process_frame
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
	w.telling=false      # the long story has a test of its own: scenes.gd
	await press("Begin")
	if w.c==null:
		expect(false,"Start new game")
		quit(1)
		return
	var c=w.c
	expect(c.slot==0 and c.town.people.is_empty() and c.town.gold==0 and c.town.level("Farm")==1 and c.title()=="Peasant","Peasant farm ready")
	expect(w.book.page=="Tale" and not w.stage.tale.is_empty(),"The story opens")
	var hour: int=c.town.hour
	await create_timer(0.6).timeout
	await tap(50,50)
	expect(w.stage.tale.n==1,"A tap turns the page")
	await create_timer(6).timeout
	expect(w.stage.tale.n==2,"Or it turns by itself")
	await press("Skip")
	await create_timer(3.4).timeout
	expect(w.stage.tale.is_empty() and w.book.page=="" and c.town.hour==hour,"Skipped into the farm, and no time was lost")
	await create_timer(1.5).timeout
	expect(w.book.menu_buttons.has("Farm") and not w.book.menu_buttons.has("Kingdom") and w.book.goal().id=="farmstead","Farm first, kingdom later")
	await press("Farm")
	expect(w.book.page=="Fields","Manage starter crops")
	await press("Harvest ripe crops")
	expect(c.Estate.has(c,"wheat")>0,"Peasant harvested wheat by hand")
	await press("Sell produce")
	expect(w.book.page=="Goods","Take crops to market")
	await press("Sell all wheat")
	expect(c.town.gold>=10 and c.Estate.st(c).earned>=10,"Earned first cottage budget")
	await press("Back")
	await press("Build")
	expect(w.book.page=="Build","The builders")
	await press("Build  •  10 gold")
	expect(w.book.page=="Site" and w.book.kind=="House","Cottage follows earned income")
	await press("Begin construction")
	expect(c.town.projects.size()==1,"The first roof")
	for i in 14: c.advance()
	expect(c.town.people.size()>=2,"Settlers came by themselves")
	c.town.wood+=60
	c.town.stone+=60
	c.town.food+=60
	c.town.gold+=40
	c.town.construct("Farm")
	for i in 14: c.advance()
	expect(not c.town.bare and c.town.people.size()==6,"A village")
	c.world["village_autonomy"]=false # existing manual-control journey; council has its own suite
	await create_timer(0.3).timeout
	for title in ["Build","World","Kingdom","Map","Clock"]: expect(w.book.menu_buttons.has(title),title+" has its place")
	await press("Kingdom")
	expect(w.book.page=="Kingdom","Six doors")
	for door in {"Market":"Market","Company":"Company","Court":"Court","Journal":"Journal","You":"Ruler"}:
		await press(door)
		expect(w.book.page=={"You":"Ruler"}.get(door,door),"Through the door: "+door)
		if door=="Court":
			expect(w.book.menu_buttons.has("Townfolk"),"Real Townfolk card registered")
			await press("Townfolk")
			expect(w.book.page=="People" and w.book.menu_buttons.has("Mara"),"Townfolk page and named resident reached")
			await press("Mara")
			expect(w.book.page=="Record" and w.book.menu_buttons.has("Go and talk"),"Resident profile and conversation action")
			await press("Back")
			await press("Back")
			expect(w.book.page=="Court","Return from Townfolk")
		await press("Back")
		expect(w.book.page=="Kingdom","And back from "+door)
	await press("Back")
	expect(w.book.page=="","Out again")
	c.town.gold=100
	c.town.wood=80
	c.town.stone=60
	c.town.food=100
	c.player.gathered=0
	expect(w.stage.over() and w.near.is_empty() and not is_instance_valid(w.book.act_ring),"Nobody to steer: the town is seen from above")
	var view: Vector2=w.stage.camera
	await drag(Vector2(700,300),Vector2(480,300))
	expect(w.stage.camera.distance_to(view)>60,"Dragging looks around")
	await above(c)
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
	for i in 90:       # however crowded the square is, the game always ends
		if w.stage.fetch.is_empty(): break
		await create_timer(0.1).timeout
	expect(w.stage.fetch.is_empty(),"Dante brought it back")
	w.meet(0)
	await create_timer(1.5).timeout
	expect(w.book.page=="Audience","Talking")
	var trust: int=c.town.people[0].trust
	var topics: Array=w.book.Talk.hub(c.town.people[0],c)
	expect(not topics.is_empty() and topics[0][1]!="love:hub","A relevant topic is offered")
	await press(topics[0][0])
	await create_timer(0.4).timeout
	expect(w.book.menu_buttons.size()==3,"Two tailored answers and a way out")
	for title in w.book.menu_buttons.keys():
		if title!="Let's talk about something else.":
			await press(title)
			break
	expect(topics[0][1] in c.town.people[0].talked,"Words had an effect")
	await press("Goodbye.")
	expect(w.book.page=="","Conversation over")
	var had_: int=c.player.gathered
	await touch_map(w.stage.town.GATHER.wood-Vector2(0,56))
	await create_timer(7).timeout
	expect(c.player.gathered==had_+1,"Gather wood")
	await tap(8,92)
	for title in w.book.menu_buttons.keys():
		if title.begins_with("Upgrade  "):
			await create_timer(0.3).timeout
			await press(title)
			break
	expect(w.book.page=="Site" and w.book.kind=="Farm","Upgrade card")
	await press("Back")
	expect(w.book.page=="Build","Return from the building detail")
	await press("Back")
	expect(w.book.page=="","Back to the village")
	for i in 3:
		await press("Clock")
	expect(w.speed==10,"Time runs faster")
	for i in 7: c.advance()
	w.speed=1
	expect(c.town.level("Farm")==2,"Upgrade")
	await press("Kingdom")
	await press("Company")
	await press("Army")
	expect(w.book.page=="Army","Army from Company")
	await press("Infantry")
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
	await press("Auto")
	await create_timer(16).timeout
	expect(not c.battle.active and c.world.won==1,"Won battle")
	await press("Kingdom")
	await press("Journal")
	await press("Quests")
	var active: int=-1
	for i in c.quests.quests.size():
		if c.quests.quests[i].status=="Open" and c.quests.quests[i].deadline>=c.town.day:
			active=i
			break
	expect(active>=0,"A current village petition")
	if active>=0:
		var q: Dictionary=c.quests.quests[active]
		c.town.set(q.resource,maxi(c.town.get(q.resource),q.amount))
		await press("Deliver %d %s   •   Earn %d gold"%[q.amount,q.resource,q.reward])
		expect(q.status=="Completed","Petition fulfilled for its actual resource")
	await thumbs(c)
	await treasure(c)
	await festival(c)
	w.sound.shutdown()
	for file in DirAccess.get_files_at(root_path):
		DirAccess.remove_absolute(root_path.path_join(file))
	DirAccess.remove_absolute(root_path)
	print("Touch checks: ",total," failed: ",bad)
	quit(1 if bad else 0)

## A duel from the page to the end, a chest, a potion and a cartload for the builders.
func treasure(c):
	w.telling=false
	w.enter(c)
	c.world.place=0
	c.battle.active=false
	w.stage.linger=false
	w.stage.home_view()
	c.heroes.roster[0].hp=100
	c.player.pos=Vector2(1235,1010)
	w.book.show_page("Hunt")
	await create_timer(0.4).timeout
	await press("Forest wolf")
	await create_timer(2.6).timeout
	expect(c.battle.active and c.battle.kind=="Duel" and w.book.menu_buttons.has("Skill Firebolt"),"The mage stands ready")
	var before: int=c.battle.fighters[1].hp
	await create_timer(1.0).timeout
	await press("Skill Firebolt")
	await create_timer(1.2).timeout
	expect(not c.battle.active or c.battle.fighters[1].hp<before,"Firebolt lands")
	if c.battle.active: c.battle.fighters[1].hp=1
	for i in 40:
		if not c.battle.active: break
		if i%3==0: c.battle.command(c,"Strike")
		await create_timer(0.4).timeout
	expect(not c.battle.active and c.battle.result.begins_with("Victory"),"The duel is won")
	await create_timer(3.5).timeout
	expect(w.book.page=="" and w.stage.over() and not w.stage.linger,"Home from the duel")
	c.Loot.st(c).chest={"gold":50,"gems":1,"potion":"heal","weapon":"Frostbite","charm":""}
	w.lid()
	await create_timer(0.5).timeout
	expect(w.book.page=="Chest","The chest waits")
	await press("Open chest")
	await create_timer(1.6).timeout
	await press("Take it in hand")
	expect(c.player.gear[0]=="Frostbite" and w.book.page=="" and c.Loot.st(c).chest.is_empty(),"Frostbite in hand")
	c.town.buildings["Town hall"]=1
	c.town.wood=2000; c.town.stone=2000; c.town.gold=900
	w.book.show_page("Works")
	await create_timer(0.4).timeout
	await press("Build Cathedral")
	await create_timer(0.8).timeout
	expect(w.book.page=="" and c.Wonders.stage(c,"Cathedral")==1,"The ground is laid")
	await touch_map(c.Wonders.PLACE.Cathedral[0]-Vector2(0,60))
	await press("Build on")
	expect(w.book.page=="Works","From the building to its page")
	await press("Back")

## A festival joined by touch, a dance played with the thumb, snow off a roof, a trick taught and shown.
func festival(c):
	w.book.show_page("")
	w.speed=1
	c.town.hour=16
	c.town.season="Spring"
	c.Moments.begin(c,"festival",{"ref":"Spring"})
	await create_timer(0.5).timeout
	expect(w.book.menu_buttons.has("Moment"),"The festival announces itself")
	await press("Moment")
	await create_timer(1.2).timeout
	await press("Speech")
	expect("speech" in c.Moments.now(c).joined,"A speech")
	await press("Moment")
	await create_timer(0.5).timeout
	await press("Dance")
	await create_timer(0.3).timeout
	expect(w.book.page=="Revel","On the dance floor")
	var g=w.book.ui.get_child(w.book.ui.get_child_count()-1)
	var gold: int=c.town.gold
	for i in 900:
		await process_frame
		if w.book.page!="Revel": break
		if g.shown: continue
		for b in g.beats:
			if not b[1] and absf(g.t-b[0])<0.03:
				var e:=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_LEFT
				e.pressed=true
				e.position=Vector2(640,300)
				root.push_input(e,true)
				break
	expect(w.book.page=="" and c.town.gold>=gold+20,"Danced well: %d"%(c.town.gold-gold))
	c.Moments.finish(c)
	c.Moments.begin(c,"storm",{"drifts":[["House",4]]})
	c.town.weather="Snow"
	for i in 4:
		await away_from(w.stage.town.plots["House"][0]-Vector2(0,60))
		await touch_map(w.stage.town.plots["House"][0]-Vector2(0,60))
	expect(c.Moments.now(c).drifts[0][1]==0,"The roof is clear")
	c.Moments.finish(c)
	c.player.bond=90
	w.book.companion="Dante"
	w.book.show_page("Dante")
	await create_timer(0.4).timeout
	await press("Tricks")
	await create_timer(0.4).timeout
	await press("Teach Sit")
	await create_timer(0.3).timeout
	g=w.book.ui.get_child(w.book.ui.get_child_count()-1)
	for i in 900:
		await process_frame
		if w.book.page!="Revel": break
		if g.shown: continue
		for b in g.beats:
			if not b[1] and absf(g.t-b[0])<0.03: g.tap(Vector2.ZERO)
	expect(w.book.page=="Dante" and c.Kennel.knows(c,"Dante","Sit"),"Dante sits")
	await create_timer(0.3).timeout
	await press("Clothes")
	await create_timer(0.4).timeout
	c.town.gold=500
	await press("Straw hat")
	expect(c.Kennel.worn(c,"Dante")==["straw"],"A hat for Dante")
	await create_timer(0.3).timeout
	await press("Trips")
	await create_timer(0.4).timeout
	await press("The truffle question")
	expect(c.Kennel.away(c,"Dante"),"Off he goes")
	await press("Back")
