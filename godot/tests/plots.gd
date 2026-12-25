extends SceneTree
func _initialize():
	call_deferred("start")

func start():
	var c=preload("res://campaign.gd").new()
	c.start(77,"Kingdom","Wren",0)
	var map=preload("res://town_map.gd").new()
	map.reset(c)
	var first:Vector2=map.plots.Farm[0]
	var at:=Vector2.ZERO
	for y in range(300,1570,30):
		for x in range(170,2100,30):
			if map.fits_site("Farm",Vector2(x,y)):
				at=Vector2(x,y)
				break
		if at!=Vector2.ZERO: break
	if at==Vector2.ZERO or map.relocate(c,"Bridge",at) or map.relocate(c,"Farm",map.plots.Market[0]) or not map.relocate(c,"Farm",at):
		quit(1)
		return
	var folder:="user://plots-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var a=preload("res://archive.gd").new(folder)
	if map.hit(at-Vector2(0,16),5).is_empty() or map.relocate(c,"Market",at) or not a.save(c,0):
		quit(1)
		return
	var back=a.restore(0,false)
	map.reset(back)
	if map.plots.Farm[0]!=at or not map.relocate(back,"Farm",first) or map.plots.Farm[0]!=first:
		quit(1)
		return
	var w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=a
	root.add_child(w)
	await process_frame
	w.enter(back)
	w.book.open_site("Farm")
	w.book.menu_buttons["Move plot"].pressed.emit()
	await process_frame
	w.choose(w.stage.to_screen(at))
	if w.book.page!="Site" or w.stage.town.plots.Farm[0].distance_to(at)>1:
		quit(1)
		return
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	print("Building placement, obstruction, collision, restore and reset passed at ",at)
	quit()
