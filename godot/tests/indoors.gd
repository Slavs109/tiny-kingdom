extends "res://tests/hoard.gd"
## Pictures of the rooms with the ruler in them, and of the builders, settings and citizen pages.
func start():
	out=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.joystick=true
	w.archive=w.Archive.new("user://indoors")
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	for k in c.town.PLANS: c.town.buildings[k]=2
	c.town.buildings.erase("Port")
	for i in 14: c.town.arrive()
	c.town.gold=700
	c.town.construct("Port")
	for i in 3: c.town.advance()
	c.player.gear[1]="Mail"
	w.enter(c)
	w.joystick=true
	for kind in ["Bakery","Forge","Tavern","Library"]:
		w.stage.parlor=w.Rooms.enter(c,kind)
		w.book.show_page("")
		var set_: Array=w.Rooms.ROOMS[kind][1]
		w.room_go(["station",1],Vector2(set_[1][1]-60,560))
		for i in 200:
			await process_frame
			if w.stage.parlor.me.busy>0.1 and w.stage.parlor.me.busy<0.8: break
		await snap("room_"+kind)
	w.stage.parlor={}
	w.gauge=true
	for page in ["Build","Settings","Record"]:
		w.book.index=3
		w.book.show_page(page)
		await rest(4)
		await snap("page_"+page)
		w.book.scroll.scroll_vertical=430
		await rest(3)
		await snap("page_"+page+"2")
	w.sound.shutdown()
	quit()
