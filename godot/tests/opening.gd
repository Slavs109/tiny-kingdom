extends SceneTree
## Pictures of a first reign: title, opening scene, and the screen filling up button by button. CAPTURE_DIR.
var w
var out:=OS.get_environment("CAPTURE_DIR")
func _initialize(): call_deferred("run")
func wait(n:int):
	for i in n: await process_frame
func snap(name:String):
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join("o-%s.jpg"%name),0.9)
func gather(what:String, times:int):
	for i in times:
		w.choose(w.stage.to_screen(w.stage.town.GATHER[what]-Vector2(0,50)))
		var had: int=w.c.player.gathered
		for k in 500:
			await process_frame
			if w.c.player.gathered>had: break
		await wait(24)
func run():
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1600,720)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.opening=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	await wait(20)
	await snap("01-title")
	w.book.number="3725"
	w.book.slot=0
	w.book.show_page("Create")
	await wait(20)
	await snap("02-create")
	w.book.start_new()
	for n in 4:
		await wait([75,75,125,140][n])
		await snap("03-tale%d"%n)
		if n<3:
			while w.stage.tale.n==n: await process_frame
	w.end_tale()
	await wait(110)
	await snap("04-first")
	await gather("wood",1)
	await snap("05-build-appears")
	await gather("wood",2)
	await wait(50)
	await snap("06-stone")
	await gather("stone",1)
	await wait(50)
	await snap("07-house")
	w.book.show_page("Build")
	await wait(20)
	await snap("08-build")
	w.book.kind="House"
	w.book.show_page("Site")
	w.c.town.construct("House")
	w.book.show_page("")
	await wait(50)
	await snap("09-supper")
	await gather("food",1)
	await wait(50)
	await snap("10-dante")
	for i in 6: w.c.advance()
	w.notice()
	await wait(60)
	await snap("11-roof")
	for i in 6: w.c.advance()
	await wait(200)
	await snap("12-hello")
	w.book.show_page("Kingdom")
	await wait(20)
	await snap("13-kingdom")
	w.c.world["hello"]=true
	w.c.town.buildings.Farm=1
	w.c.town.food=80
	for i in 20: w.c.advance()
	w.c.director.pending=true
	w.book.show_page("")
	await wait(80)
	await snap("14-village")
	w.book.show_page("Kingdom")
	await wait(20)
	await snap("15-kingdom")
	quit()
