extends SceneTree
## Two moments of the same view, and what changed between them. CAPTURE_DIR.
var w
func _initialize(): call_deferred("run")
func grab() -> Image:
	await RenderingServer.frame_post_draw
	var i:=root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i
func run():
	var out:=OS.get_environment("CAPTURE_DIR")
	root.size=Vector2i(1600,720)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	var c=w.Campaign.new()
	c.start(3725,"Kingdom","Bram",0,false,true)
	for kind in ["Farm","Mill","Sawmill","Quarry","Mine","Forge","Church","Mage tower","Market","Tavern","Castle","Town hall","School","Library","Hospital","Bakery","Barracks","Stables","Port","Bridge","Gate","Wall","Watchtower","Warehouse"]: c.town.buildings[kind]=1
	c.town.buildings.House=4
	c.town.food=900
	w.enter(c)
	for i in 30: await process_frame
	w.stage.marks.clear()
	for s in [["mill",Vector2(1735,1290)],["saw",Vector2(420,900)],["market",Vector2(1680,900)],["tower",Vector2(900,640)],["castle",Vector2(1180,470)],["mine",Vector2(450,610)],["port",Vector2(2130,1210)],["stables",Vector2(700,1290)],["school",Vector2(1700,640)]]:
		c.player.pos=w.stage.town.opening(s[1]); w.destination=c.player.pos; w.trail.clear()
		for i in 90: await process_frame
		var a: Image=await grab()
		a.save_jpg(out.path_join("m-%s-a.jpg"%s[0]),0.9)
		for i in 14: await process_frame
		(await grab()).save_jpg(out.path_join("m-%s-b.jpg"%s[0]),0.9)
	for biome in ["Volcano","Islands","Magic woods","Grasslands"]:
		for i in range(1,20):
			if c.world.regions[i].biome==biome: c.world.place=i
		w.stage.home_view()
		c.player.pos=Vector2(700,540); w.destination=c.player.pos
		for i in 20: await process_frame
		(await grab()).save_jpg(out.path_join("m-%s-a.jpg"%biome),0.9)
	quit()
