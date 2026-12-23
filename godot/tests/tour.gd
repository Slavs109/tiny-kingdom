extends SceneTree
## Pictures of a new kingdom growing from nothing, on a wide phone. CAPTURE_DIR and optional SCREEN=1600x720.
var w
var out:=OS.get_environment("CAPTURE_DIR")
func _initialize():
	call_deferred("run")

func snap(title:String):
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(title+".png"))
	print("CAPTURE ",title)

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
	await snap("02-nothing")
	w.book.show_page("Build")
	await snap("03-first-build")
	w.book.show_page("")
	c.town.wood=40
	c.town.stone=30
	c.town.construct("House")
	c.advance()
	await snap("04-first-roof")
	c.town.food=30
	for i in 7:
		c.advance()
	await snap("05-first-settlers")
	c.town.construct("Farm")
	for i in 14:
		c.advance()
	for i in 40:
		await process_frame
	await snap("06-village")
	w.book.show_page("Audience")
	await snap("07-talk")
	w.book.show_page("Court")
	await snap("08-court")
	c.director.mode="Jester"
	c.director.event=c.director.CARDS[13][1]
	c.director.pending=true
	w.book.show_page("Court",true)
	await snap("09-goose")
	w.book.show_page("")
	c.battle.begin(c,"Boss")
	w.book.show_page("")
	for i in 40:
		c.battle.step(c,1.0/30)
	await snap("10-battle")
	c.battle.active=false
	c.town.weather="Rain"
	c.town.hour=22
	w.book.show_page("")
	for i in 40:
		await process_frame
	await snap("11-night")
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.3).timeout
	quit()
