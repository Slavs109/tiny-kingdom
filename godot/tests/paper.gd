extends SceneTree
## The paper-craft look: every picture and frame is there, blows land when they should, the switch works, is remembered
## and changes nothing in the kingdom. With CAPTURE_DIR it also takes pictures of the town, fights and pages in that look.
const Paper=preload("res://papercraft.gd")
const Puppet=preload("res://puppet.gd")
var bad:=0
var done:=0
var w
var out:=""

func check(ok:bool, what:String):
	done+=1
	if not ok:
		bad+=1
		print("FAILED ",what)

func _init(): start()

func tables():
	var t:=Paper.Table
	var page:=(load("res://art/paper.webp") as Texture2D).get_size()
	for name in t.CELLS:
		var a: Array=t.CELLS[name]
		check(a[2]==a[3] and a[0]>0 and a[1]>0 and a[0]+a[2]<=page.x and a[1]+a[3]<=page.y,name+" cell")
	for table in [t.HOUSES,Paper.TREES,Paper.PIECES,Paper.ICONS,Paper.LOOT,Paper.TOOLS]:
		for key in table: check(t.CELLS.has(table[key]),str(key)+" has a picture")
	for code in t.FIGURES: check(t.MOVES.has(t.FIGURES[code]) and t.CELLS.has(t.FIGURES[code]),str(code)+" moves")
	for name in ["cherry_tree","fountain","war_tent","shield","merchant","fire_slash","water_slash","magic_orb","holy_cross","explosion","ice_burst","lightning","sparkles","smoke"]: check(t.CELLS.has(name),name)
	for name in t.MOVES:
		var sheet: Texture2D=Paper.sheet(name)
		var size:=sheet.get_size()
		var pic:=sheet.get_image()
		if pic.is_compressed(): pic.decompress()
		check(size.x<=1024 and size.y<=1024,name+" page is small")
		var m: Dictionary=t.MOVES[name]
		check(m.idle.size()==6 and m.walk.size()==8 and m.action.size()==8,name+" frame count")
		for clip in ["idle","walk","action"]:
			for f in m[clip]:
				check(f[0]>=2 and f[1]>=2 and f[0]+f[2]<=size.x-2 and f[1]+f[3]<=size.y-2,name+" "+clip+" stays on the page")
				check(pic.get_region(Rect2i(f[0],f[1],f[2],f[3])).get_used_rect().size.x>=f[2]-3,name+" "+clip+" is drawn")
				check(absf(f[5]+f[3])<34,name+" "+clip+" stands on the ground")
		for pose in Puppet.POSES:
			for k in 21:
				var f:=Paper.frame_of(name,pose,k/20.0,k*1.3,Puppet.POSES[pose][0],k*0.7)
				check(f.size()==8,name+" "+pose)
		check(Paper.frame_of(name,"Ready",0.499,0,0,0)==m.action[m.hit-1] and Paper.frame_of(name,"Ready",0.5,0,0,0)==m.action[m.hit],name+" lands its blow at a half")
		check(Paper.frame_of(name,"Ready",1.0,0,0,0)==m.action[7],name+" finishes its blow")

func snap(name:String):
	if out=="": return
	w.stage.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),0.92)

func fight(place:int, depth:int, level:int, kind:String, title:String, army:int):
	var c=load("res://campaign.gd").new()
	c.start(421,"Kingdom","Leaf",0)
	c.world.place=place
	if depth>0:
		for i in range(1,20):
			if c.world.regions[i].site=="Dungeon": c.world.place=i
	c.world.regions[c.world.place].depth=depth
	c.player.level=level
	c.player.hp=120
	c.player.gear=["Iron blade","Mail"]
	for u in ["Infantry","Archers","Knights"]: c.world.army[u]=army
	c.realms.army=army*3
	c.world.morale=90
	c.player.loyalty=60
	w.enter(c)
	w.stage.inside=depth>0
	w.book.start_fight(kind,true)
	var b=c.battle
	b.command(c,"Auto")
	var n:=0
	var shots:=0
	var seen:={}
	while b.active and n<700:
		await process_frame
		n+=1
		for q in w.stage.bits:
			if q[4].begins_with("fx:"): seen[q[4]]=1
		if out!="" and shots<5 and n>40+shots*45:
			shots+=1
			await snap("%s%d"%[title,shots])
	check(n>30,title+" was fought")
	return seen

func start():
	out=OS.get_environment("CAPTURE_DIR")
	if out: DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	tables()
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new("user://paper")
	root.add_child(w)
	await process_frame
	check(Paper.on,"paper craft is what everybody starts with")
	w.dress_world(false)
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0,false,false)
	for k in ["House","Farm","Market","Mill","Forge","Tavern","Barracks","Hospital","Mine","Castle"]: c.town.buildings[k]=2
	for i in 9: c.town.arrive()
	c.town.gold=900
	c.town.food=300
	w.enter(c)
	await process_frame
	var before:=JSON.stringify([c.town.buildings,c.town.people,c.player,c.world])
	var art=w.stage.art
	var painted:=[art.frame(17),art.still("Castle"),art.part("oak"),art.icon(2),art.piece("statue"),art.loot("heal"),art.tool("axe")]
	w.book.show_page("Settings")
	await process_frame
	var press: Array=w.book.rows.find_children("*","Button",true,false).filter(func(q): return q.find_children("*","Label",true,false).any(func(l): return l.text=="Art style") or q.text=="Art style" or str(q.name)=="Art style")
	check(press.size()==1,"Settings has one Art style switch (%d)"%press.size())
	if press.size()>0: press[0].pressed.emit()
	await process_frame
	check(Paper.on,"the switch turns it on")
	check(JSON.stringify([c.town.buildings,c.town.people,c.player,c.world])==before,"the kingdom is untouched")
	await snap("settings")
	var paper:=[art.frame(17),art.still("Castle"),art.part("oak"),art.icon(2),art.piece("statue"),art.loot("heal"),art.tool("axe")]
	for i in painted.size(): check(painted[i]!=paper[i],"picture %d changes"%i)
	check(art.dog("Idle",0.0).get_meta("rig")>=64,"Dante stays Dante")
	check(not art.frame(8).has_meta("paper") and art.trader().get_meta("paper")=="merchant","the duke keeps his face, the trader does not")
	for kind in Paper.PLOTS:
		var plot: MeshTexture=art.house(kind)
		check(plot==art.stage_of(kind,1) and plot==art.stage_of(kind,5),kind+" shared village and book mesh")
		check(plot.get_size()==Vector2(256,256) and plot.base_texture==Paper.tile("house").atlas,kind+" shared atlas")
		for part in Paper.PLOTS[kind]:
			if kind=="Stables": check(part[0]!="horse","the live horse has no static duplicate")
			check(Paper.Table.CELLS.has(part[0]),kind+" source")
			check(part[1]>=part[3]*0.5 and part[1]+part[3]*0.5<=256 and part[2]>=part[3]*0.945 and part[2]+part[3]*0.055<=256,kind+" unclipped "+part[0])
	check(art.stage_of("House",1)==art.stage_of("House",7),"one house for every level")
	w.book.show_page("")
	for season in ["Spring","Autumn","Winter"]:
		c.town.season=season
		for i in 20: await process_frame
		w.stage.queue_redraw()
		await snap("town_"+season.to_lower())
	c.town.season="Summer"
	for q in [["valley",Vector2(1280,900),0.62],["west",Vector2(620,760),1.1],["north",Vector2(1300,520),1.1],["east",Vector2(1950,820),1.1],["south",Vector2(1500,1350),1.1]]:
		w.stage.desired=q[2]
		w.stage.magnify=q[2]
		w.stage.camera=w.stage.clamp_view(q[1])
		for i in 3: await process_frame
		await snap("town_"+q[0])
	for page in ["Heroes","Army","Hunt","Works","Satchel","Explore"]:
		w.book.show_page(page)
		await process_frame
		await process_frame
		check(w.book.page==page and w.book.rows.get_child_count()>1,page+" opens")
		await snap("page_"+page.to_lower())
	# hats on the animals that have them
	w.book.show_page("")
	w.book.visible=false if w.book is CanvasItem or w.book is CanvasLayer else true
	var pup=Puppet.new()
	pup.wear=["crown","cape"]
	var sheet:=Control.new()
	sheet.draw.connect(func():
		var x:=60
		for name in Paper.Table.MOVES:
			pup.tick(0.016,1.0)
			pup.draw(sheet,Paper.tile(name),Vector2(x,300),120,name,"Walking",1.0)
			pup.draw(sheet,Paper.tile(name),Vector2(x,520),120,name+"b","Ready",-1.0,Color.WHITE,0.55)
			x+=76)
	var cloth:=ColorRect.new()
	cloth.size=Vector2(1280,720)
	cloth.color=Color("6f9f6b")
	cloth.show_behind_parent=true
	sheet.add_child(cloth)
	sheet.z_index=50
	w.add_child(sheet)
	sheet.top_level=true
	await process_frame
	await process_frame
	await snap("figures")
	sheet.queue_free()
	if w.book is CanvasItem or w.book is CanvasLayer: w.book.visible=true
	var seen: Dictionary={}
	for q in [[1,0,2,"Explore","field",0],[0,1,5,"Explore","cave",0],[6,0,4,"Patrol","army",8],[0,2,9,"Boss","boss",0]]:
		seen.merge(await fight(q[0],q[1],q[2],q[3],q[4],q[5]))
	var x_:=130
	for e in ["fire","frost","bolt","heal","cast","parry"]:
		w.stage.c.battle.events.append([e,Vector2(x_,470),0])
		x_+=200
	w.stage.read_battle()
	for q in w.stage.bits: if q[4].begins_with("fx:"): seen[q[4]]=1
	check(seen.size()>=6,"effects are used: "+str(seen.keys()))
	for i in 4: await process_frame
	await snap("effects")
	w.dress_world(false)
	check(not Paper.on and art.frame(17)==painted[0] and art.still("Castle")==painted[1] and Paper.sheets.is_empty(),"and off again")
	# what is written into the settings comes back, and nonsense in the file is not a problem
	const FILE:="user://settings.cfg"
	var was:=FileAccess.get_file_as_bytes(FILE) if FileAccess.file_exists(FILE) else PackedByteArray()
	for q in [["paper",true],["painted",false],["paper",true],[7,true],[null,true]]:
		var keep:=ConfigFile.new()
		keep.set_value("play","gauge",false)
		if q[0]!=null: keep.set_value("play","style",q[0])
		keep.set_value("play","look","painted")       # what older versions wrote down by themselves counts for nothing
		keep.save(FILE)
		w.settings(false)
		check(Paper.on==q[1],"settings file says "+str(q[0]))
	w.testing=false
	w.dress_world(true)
	w.settings(true)
	w.testing=true
	w.dress_world(false)
	w.settings(false)
	check(Paper.on,"the choice is remembered")
	w.dress_world(false)
	if was.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))
	else: FileAccess.open(FILE,FileAccess.WRITE).store_buffer(was)
	print("Paper-craft checks: ",done," failed: ",bad)
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	Paper.cells.clear()
	Paper.forget()
	quit(1 if bad else 0)
