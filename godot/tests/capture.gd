extends SceneTree
var w
var out:=OS.get_environment("CAPTURE_DIR")
func _initialize():
	call_deferred("run")

func snap(title:String):
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img:=root.get_texture().get_image()
	if img.save_png(out.path_join(title+".png"))!=OK:
		push_error(title)
	print("CAPTURE ",title," ",img.get_size()," memory=",OS.get_static_memory_usage())

func run():
	if out.is_empty():
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	await snap("title")
	w.book.number="3725"
	w.book.show_page("Create")
	await snap("create")
	var c=w.Campaign.new()
	c.start(3725,"Kingdom","Rowan",0)
	w.enter(c)
	await snap("village")
	for key in OS.get_environment("PAGES").split(",",false):
		w.book.show_page(key)
		await snap(key)
	w.book.show_page("")
	c.town.construct("Sawmill")
	w.destination=Vector2(w.stage.site_x(3),499)
	for i in 135:
		await process_frame
	await snap("construction")
	for i in 4:
		c.advance()
	w.destination=Vector2(646,501)
	c.town.gold+=100
	c.court.act("Marry",c.town)
	c.court.act("Welcome heir",c.town)
	w.book.show_page("Family")
	await snap("heir")
	w.book.show_page("")
	c.recruit("Archers")
	c.heroes.recruit("Mage",c.town)
	w.book.index=0
	w.book.show_page("Hero")
	await snap("hero")
	w.book.show_page("")
	for i in 131:
		await process_frame
	for i in 20:
		if c.world.regions[i].biome=="Forest":
			c.world.place=i
			c.world.regions[i].seen=true
			break
	await snap("forest")
	c.battle.begin(c,"Boss")
	w.book.show_page("")
	for i in 54:
		c.battle.step(c,1.0/30)
	await snap("battle")
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.3).timeout
	quit()
