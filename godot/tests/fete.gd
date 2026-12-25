extends "res://tests/hoard.gd"
## Pictures of festivals, weddings, storms, sieges, small games, tales and the animals' page.
func start():
	out=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	var only:=OS.get_environment("ONLY").split(" ",false)
	var wants:=func(k):return only.is_empty() or k in only
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new("user://fete")
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	for k in ["House","Farm","Market","Mill","Bakery","Barracks","Forge","Castle","Town hall","Church","Library","School","Gate","Tavern"]: c.town.buildings[k]=3
	for i in 14: c.town.arrive()
	c.town.gold=700
	c.town.food=500
	c.Pets.book(c).Dante.xp=400
	c.Pets.meet(c,"Bramble")
	c.player.bond=70
	c.Kennel.st(c).owned=["Straw hat","Bow tie","Small crown","Little cape","Wizard hat"]
	c.Kennel.of(c,"Dante").merge({"hat":"Straw hat","neck":"Bow tie","tricks":["Sit","Speak"]},true)
	c.Kennel.of(c,"Bramble").merge({"hat":"Small crown","neck":""},true)
	w.enter(c)
	for spec in [["spring","festival",{"ref":"Spring"},17,"Spring"],["autumn","festival",{"ref":"Autumn"},20,"Autumn"],["lantern","festival",{"ref":"Winter"},21,"Winter"],["summer","festival",{"ref":"Summer"},16,"Summer"],["wedding","wedding",{"who":c.town.people[1].name,"other":c.town.people[4].name,"left":3},15,"Spring"],["storm","storm",{"drifts":[["Bakery",4],["House",2],["Farm",4],["Tavern",3]]},10,"Winter"],["siege","siege",{"n":2},12,"Autumn"]]:
		if not wants.call(spec[0]): continue
		c.town.hour=spec[3]
		c.town.season=spec[4]
		c.realms.realms[2].pact="War"
		c.Moments.begin(c,spec[1],spec[2])
		w.book.show_page("")
		c.player.dog=c.Moments.SQUARE+Vector2(-90,130)
		w.stage.second=c.Moments.SQUARE+Vector2(110,130)
		for i in 500: w.stage.town.tick(0.1,c,1.0,-1,Vector2(-9999,0))
		w.to_moment()
		await rest(80)
		await snap(spec[0])
		c.Moments.finish(c)
	c.town.season="Summer"
	c.town.hour=12
	for mode in ["dance","aim","lights","trick"]:
		if not wants.call("games"): break
		w.book.revel(mode,func(_s):w.book.show_page(""),"Rolling","Dante" if mode!="trick" else "Bramble")
		var g=w.book.ui.get_child(w.book.ui.get_child_count()-1)
		for i in 130:
			await process_frame
			if mode in ["dance","trick"]:
				for b in g.beats:
					if not b[1] and absf(g.t-b[0])<0.03: g.tap(Vector2.ZERO)
			elif mode=="aim" and i in [70,95]: g.tap(Vector2.ZERO)
			elif mode=="lights" and i in [90,110]:
				for f in g.floats:
					if not f[4] and g.t>f[1]+0.6: g.tap(g.lamp_at(f)); break
			if i in [30,99,118]: await snap("game_%s_%d"%[mode,i])
		w.book.show_page("")
	for tab in ["Care","Tricks","Clothes","Trips","Friends"]:
		if not wants.call("page"): break
		w.book.set_meta("den",tab)
		w.book.companion="Dante"
		w.book.show_page("Dante")
		await rest(6)
		await snap("page_"+tab)
	if wants.call("tale"):
		c.world["saga"]={"done":["watchman","toll","fight1"]}
		c.Tales.st(c).sorry=2
		for id in ["iron1","iron2","green2","ash1","ash3","white2","white2won"]:
			w.book.tell_scene("t_"+id)
			for q in 12:
				if w.book.act_n>=w.book.act_.say.size()-1: break
				w.book.scene_next()
				w.book.scene_next()
			await rest(30)
			w.book.scene_next()
			await rest(4)
			await snap("tale_"+id)
			w.book.act_={}
			w.book.act_id=""
			w.book.show_page("")
	if wants.call("raid"):
		c.town.season="Autumn"
		c.Moments.begin(c,"siege",{"n":2})
		w.book.start_fight("Raid",false)
		await play(c,"raid",6)
	w.sound.shutdown()
	quit()
