extends SceneTree
## Pictures of every kind of scene, on a wide phone. CAPTURE_DIR, optional SCREEN=1600x720 and ONLY=name,name.
var w
var out:=OS.get_environment("CAPTURE_DIR")
var only:=OS.get_environment("ONLY").split(",",false)
func _initialize():
	call_deferred("run")

func snap(title:String, frames:=20):
	if only.size() and title not in only:
		for i in 3: await process_frame
		return
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(title+".jpg"),0.9)
	print("CAPTURE ",title)

func wait(n:int):
	for i in n: await process_frame

func run():
	var size:=OS.get_environment("SCREEN").split("x")
	if size.size()==2:
		root.size=Vector2i(int(size[0]),int(size[1]))
	DirAccess.make_dir_recursive_absolute(out)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	await snap("01-title")
	var c=w.Campaign.new()
	c.start(3725,"Kingdom","Bram",0,false,true)
	w.enter(c)
	await snap("02-nothing",40)
	w.choose(w.stage.to_screen(w.stage.town.GATHER.wood-Vector2(0,60)))
	for i in 400:
		await process_frame
		if w.stage.action_time>0 and w.stage.action_time<1.5: break
	await snap("03-chop",12)
	await wait(150)
	w.book.companion="Dante"
	w.book.pet(true)
	await snap("04-fetch",46)
	await snap("05-fetch-back",50)
	c.town.wood=60
	c.town.stone=50
	c.town.construct("House")
	w.go(Vector2(1120,1290),"")
	await snap("06-first-roof",60)
	for i in 3: c.advance()
	w.notice()
	c.town.food=40
	await snap("07-roof-done",26)
	for i in 12: c.advance()
	c.town.construct("Farm")
	for i in 14: c.advance()
	w.notice()
	await wait(260)
	w.meet(1)
	await snap("08-talk",90)
	w.book.answer(["How are you, really?","mood",""])
	await snap("09-talk-choice",80)
	w.book.answer(["x","mood:kind","kind"])
	await snap("10-talk-after",60)
	w.book.show_page("Dante")
	await snap("11-pets")
	w.book.show_page("Gear")
	await snap("12-gear")
	w.book.show_page("")
	for k in c.town.PLANS: c.town.buildings[k]=2
	c.town.buildings.House=7
	c.town.food=900
	for i in 14: c.town.arrive()
	c.town.hour=10
	c.player.gear=["Iron blade","Royal robes"]
	c.town.weather="Clear"
	c.advance()
	w.levels=c.town.buildings.duplicate()
	w.stage.follow=true
	await wait(500)
	await snap("13-town",40)
	w.book.zoom()
	await snap("14-overview",90)
	w.book.zoom()
	for spot in [["14b-fence",Vector2(300,1305)],["14c-in-the-gate",Vector2(345,1440)],["14d-behind-house",Vector2(1060,1150)],["14e-bridge",Vector2(2290,935)],["14f-behind-tree",Vector2(935,1010)]]:
		c.player.pos=spot[1]
		w.destination=spot[1]
		w.trail.clear()
		w.stage.follow=true
		await wait(70)
		await snap(spot[0],20)
	w.book.zoom()
	c.town.hour=22
	c.advance()
	await wait(200)
	await snap("15-night",30)
	c.town.hour=10
	c.town.season="Winter"
	c.town.weather="Snow"
	await wait(160)
	await snap("15b-winter",30)
	c.town.season="Autumn"
	c.town.weather="Rain"
	await snap("15c-autumn",30)
	c.town.season="Spring"
	c.town.weather="Clear"
	c.town.hour=12
	var t0:=Time.get_ticks_usec()
	for i in 60: await process_frame
	print("CROWD ms per frame ",(Time.get_ticks_usec()-t0)/60000.0," draw/process ",Performance.get_monitor(Performance.TIME_PROCESS)*1000)
	var n:=0
	for pick in ["Volcano","Forest","Snowlands"]:
		for i in range(1,20):
			if c.world.regions[i].biome==pick:
				c.world.place=i
				c.world.regions[i].seen=true
				c.player.pos=Vector2(430,540)
				c.player.dog=Vector2(350,556)
				break
		w.stage.light=0
		w.stage.home_view()
		w.go(Vector2(520,540),"")
		await snap("16-wild-"+pick,50)
	for site in ["Dungeon","Cave","Lost temple"]:
		for i in range(1,20):
			if c.world.regions[i].site==site:
				c.world.place=i
				break
		w.stage.inside=true
		w.stage.smashed.clear()
		c.world.regions[c.world.place].depth=n
		n+=1
		c.player.pos=Vector2(300,540)
		c.player.gear=["Sunbreaker",["Mail","Plate","Dragon coat"][n-1]]
		w.go(Vector2(360,540),"")
		await snap("17-"+site,50)
	c.world["pets"]["Dante"]["xp"]=400
	c.player.bond=80
	c.Pets.meet(c,"Cinder")
	c.world["friend"]="Cinder"
	c.world.pets.Cinder.xp=220
	c.world.pets.Cinder.bond=80
	c.heroes.recruit("Mage",c.town)
	c.town.gold=900
	c.recruit("Infantry")
	c.recruit("Archers")
	c.town.stock.mana=90
	w.fight("Boss") if w.has_method("fight") else w.book.fight("Boss")
	await snap("18-boss-enter",16)
	await snap("19-boss",130)
	w.book.order("Pet friend")
	await snap("20-inferno",9)
	w.book.order("Starfall")
	await snap("21-starfall",16)
	c.battle.active=false
	for i in range(1,20):
		if c.world.regions[i].biome=="Volcano": c.world.place=i
	c.player.gear=["Oak blade","Patched shirt"]
	w.stage.inside=false
	c.battle.begin(c,"Patrol")
	w.book.show_page("")
	await snap("22-volcano",110)
	await snap("23-volcano",14)
	c.battle.active=false
	w.stage.was_fight=false
	c.combat.enemy="Cave troll"
	c.battle.begin(c,"Duel",0)
	w.book.show_page("")
	await snap("24-duel",40)
	c.battle.command(c,"Strike")
	await snap("25-duel-hit",26)
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.3).timeout
	quit()
