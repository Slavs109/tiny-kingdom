extends SceneTree
## Small film strips of single actions, to judge how one pose flows into the next.
var w
var out:=OS.get_environment("CAPTURE_DIR")
func _initialize(): call_deferred("run")
func strip(title:String, around:Callable, frames:int, every:int, box:=Vector2(230,200)):
	var sheet:=Image.create(int(box.x)*8,int(box.y)*ceili(frames/8.0),false,Image.FORMAT_RGB8)
	for i in frames:
		for k in every: await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var at: Vector2=around.call()+w.stage.position-Vector2(box.x/2,box.y*0.8)
		sheet.blit_rect(img,Rect2i(Vector2i(at.clamp(Vector2.ZERO,Vector2(img.get_size())-box)),Vector2i(box)),Vector2i(i%8*int(box.x),i/8*int(box.y)))
	sheet.save_jpg(out.path_join(title+".jpg"),0.9)
	print("FILM ",title)
func whole(title:String, frames:int, every:int):
	var sheet:=Image.create(480*4,216*ceili(frames/4.0),false,Image.FORMAT_RGB8)
	for i in frames:
		for k in every: await process_frame
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.resize(480,216,Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(img,Rect2i(0,0,480,216),Vector2i(i%4*480,i/4*216))
	sheet.save_jpg(out.path_join(title+".jpg"),0.9)
	print("FILM ",title)
func run():
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1600,720)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	var c=w.Campaign.new()
	c.start(3725,"Kingdom","Bram",0,false,true)
	w.enter(c)
	for i in 30: await process_frame
	var me:=func(): return w.stage.to_screen(c.player.pos)
	w.go(Vector2(1000,1050),"")
	await strip("walk",me,16,2)
	w.go(w.stage.town.GATHER.wood+Vector2(62,14),"wood")
	for i in 300:
		await process_frame
		if w.stage.action_time>0: break
	await strip("chop",me,24,2)
	for i in 60: await process_frame
	w.stage.follow=true
	c.town.hour=9
	w.book.pet(true)
	await strip("fetch",func(): return w.stage.to_screen(c.player.pos+Vector2(-100,0)),32,5,Vector2(420,220))
	for i in range(1,20):
		if c.world.regions[i].site=="Dungeon": c.world.place=i
	w.stage.home_view()
	c.player.pos=Vector2(700,540)
	c.player.dog=Vector2(630,550)
	w.book.show_page("")
	w.go(Vector2(900,456),"enter")
	await whole("doorway",24,5)
	for i in 30: await process_frame
	c.player.pos=Vector2(700,540)
	w.destination=c.player.pos
	for i in 10: await process_frame
	w.act()
	await whole("into-battle",12,4)
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.3).timeout
	quit()
