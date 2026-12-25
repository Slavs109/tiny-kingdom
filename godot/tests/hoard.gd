extends SceneTree
## Pictures of loot, great works and duels. CAPTURE_DIR says where; ONLY picks.
var w
var out: String
func _init(): start()
func snap(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),0.9)
func rest(n:int):
	for i in n: await process_frame
func start():
	out=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	var only:=OS.get_environment("ONLY").split(" ",false)
	var wants:=func(k):return only.is_empty() or k in only
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new("user://hoard")
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	for k in ["House","Farm","Market","Mill","Bakery","Barracks","Forge","Castle","Town hall","Church","Library","School","Port","Bridge","Gate","Wall"]: c.town.buildings[k]=3
	for i in 9: c.town.arrive()
	c.town.gold=700; c.town.wood=5000; c.town.stone=5000
	c.town.hour=11
	for k in c.town.stock: c.town.stock[k]=9
	c.world["wonders"]={"Cathedral":{"stage":3,"put":[0,0,0],"day":0},"Observatory":{"stage":3,"put":[0,0,0],"day":0},"Colossus":{"stage":2,"put":[0,0,0],"day":-1},"Lighthouse harbor":{"stage":3,"put":[0,0,0],"day":0},"Great wall":{"stage":3,"put":[0,0,0],"day":0}}
	c.Loot.st(c).potions={"heal":3,"fire":2,"fury":1,"stone":1,"luck":2}
	c.Loot.st(c).charms=["Little sun","Stout heart","Wolf tooth"]
	c.Loot.st(c).worn=["Little sun","Stout heart"]
	c.player.items+=["Frostbite","Thunder hammer","Oathkeeper","Twin axe"]
	for job in ["Mage","Rogue","Knight","Ranger"]: c.heroes.recruit(job,c.town)
	w.enter(c)
	for spot in [["north",Vector2(800,300),11],["northeast",Vector2(1780,300),11],["south",Vector2(1300,1500),11],["harbor",Vector2(2100,1480),11],["night",Vector2(800,300),22],["harbornight",Vector2(2100,1480),22]]:
		if not wants.call("town"): break
		c.town.hour=spot[2]
		w.stage.camera=w.stage.clamp_view(spot[1])
		w.stage.camera=spot[1]
		await rest(20)
		await snap("town_"+spot[0])
	for page in ["Works","Satchel","Gear","Ruler","Kingdom","Hunt","Build"]:
		if not wants.call("page"): break
		w.book.show_page(page)
		await rest(4)
		await snap("page_"+page)
		if page in ["Works","Satchel","Gear","Hunt","Ruler"]:
			w.book.scroll.scroll_vertical=460
			await rest(3)
			await snap("page_"+page+"2")
	if wants.call("plan"):
		c.world.wonders={"Colossus":{"stage":1,"put":[100,0,40],"day":-1}}
		w.book.show_page("Works")
		await rest(3)
		await snap("plan_a")
		w.book.scroll.scroll_vertical=900
		await rest(3)
		await snap("plan_b")
	if wants.call("chest"):
		c.Loot.fill(c,c.town.rng)
		w.book.show_page("Chest")
		await rest(20)
		await snap("chest_0")
		w.book.menu_buttons["Open chest"].pressed.emit()
		for i in 5:
			await rest(12)
			await snap("chest_%d"%(i+1))
	for spec in [["duelmage",0,"Cave troll"],["duelrogue",1,"Forest wolf"],["duelknight",2,"Crypt skeleton"],["duelranger",3,"Young dragon"]]:
		if not wants.call(spec[0]) and not wants.call("duel"): continue
		c.heroes.roster[spec[1]].level=3
		c.combat.enemy=spec[2]
		c.battle.begin(c,"Duel",spec[1])
		w.stage.flow=false
		w.book.show_page("")
		await play(c,spec[0],10)
	if wants.call("storm"):
		c.world.place=1
		c.player.gear[0]="Thunder hammer"
		w.enter(c)
		c.world.regions[1].depth=1
		w.book.start_fight("Patrol",false)
		await play(c,"storm",12)
	w.sound.shutdown()
	quit()

func play(c, name:String, most:int):
	var n:=0
	var shots:=0
	var b=c.battle
	while b.active and n<420 and shots<most:
		await process_frame
		n+=1
		var me: Dictionary=b.fighters[0]
		var foe: Dictionary=b.nearest(me)
		if foe and b.time>0.8:
			var far: bool=b.kind=="Duel" and b.Champion.form(b,c)[0]!="blade"
			var gap: Vector2=foe.at-me.at
			w.active_stick=gap.length()>(340 if far else 78)
			w.stick=gap.normalized() if w.active_stick else Vector2.ZERO
			if gap.length()<(640 if far else 110) and n%8==0: b.command(c,"Strike")
			if b.kind=="Duel" and n%50==45: b.command(c,"Skill "+b.Champion.moves(b.Champion.hero(b,c))[0])
			if b.kind!="Duel" and n==60: b.command(c,"Potion fire")
		if n%26==1:
			await snap("%s_%03d"%[name,n])
			shots+=1
	b.active=false
	w.active_stick=false
	w.stage.linger=false
