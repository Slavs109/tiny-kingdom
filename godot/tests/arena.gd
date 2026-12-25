extends SceneTree
## Pictures of fights played by hand. CAPTURE_DIR says where they go. ONLY picks scenes.
var w
var out: String
var root_path:="user://arena"
func _init():
	start()

func snap(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),0.9)
	print("CAPTURE ",name)

func start():
	out=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	var only:=OS.get_environment("ONLY").split(" ",false)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(root_path)
	root.add_child(w)
	await process_frame
	for spec in [["solo",1,0,0,"Explore",1],["cave",0,1,0,"Explore",2],["troll",3,1,0,"Explore",3],["army",6,1,30,"Patrol",2],["queen",0,2,0,"Boss",6],["siege",0,0,40,"Siege",3]]:
		if only and not spec[0] in only: continue
		var c=load("res://campaign.gd").new()
		c.start(421,"Kingdom","Leaf",0)
		c.town.buildings.House=2
		c.world.place=spec[1]
		if spec[0] in ["cave","queen"]:
			for i in range(1,20):
				if c.world.regions[i].site=="Dungeon": c.world.place=i
		c.world.regions[c.world.place].depth=spec[2]
		c.player.level=spec[5]*2
		c.player.hp=120
		if spec[5]>1:
			c.player.gear=["Iron blade","Mail"]
			c.player.items+=["Iron blade","Mail"]
		for u in ["Infantry","Archers","Pikemen"]: c.world.army[u]=int(spec[3]/3)
		c.realms.army=spec[3]
		c.world.morale=90
		c.town.stock.mana=60
		c.player.loyalty=60
		w.enter(c)
		w.stage.home_view()
		c.battle.active=false
		c.player.pos=Vector2(430,530)
		w.stage.inside=spec[0] in ["cave","queen"]
		if spec[4]=="Siege":
			c.battle.begin(c,"Siege",0)
			w.book.show_page("")
		else: w.book.start_fight(spec[4],true)
		var b=c.battle
		var n:=0
		var shots:=0
		while b.active and n<900:
			await process_frame
			n+=1
			if not b.active: break
			if b.choosing():
				var action: String="Strike"
				if b.kind=="Duel" and b.cooldown<=0: action="Skill "+b.Champion.moves(b.Champion.hero(b,c))[0]
				elif b.turn().number==2: action="Starfall"
				if not b.command(c,action): b.command(c,"Strike")
			if n%int(OS.get_environment("EVERY") if OS.get_environment("EVERY") else "9")==1 and shots<70:
				await snap("%s%03d"%[spec[0],n])
				shots+=1
		w.active_stick=false
		print("ARENA ",spec[0]," ",b.result," ",b.time)
	w.sound.shutdown()
	quit()
