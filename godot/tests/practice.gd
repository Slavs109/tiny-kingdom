extends SceneTree

func _initialize():
	call_deferred("start")

func start():
	var w=load("res://world.tscn").instantiate()
	w.testing=true
	var folder:="user://practice-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	w.archive=w.Archive.new(folder)
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Rowan",0)
	w.enter(c)
	c.player.hp=75
	c.town.stock.mana=18
	if not w.archive.save(c,0):
		quit(1)
		return
	w.book.show_page("Pause")
	w.book.menu_buttons["Practice battle"].pressed.emit()
	if w.c==c or not w.c.battle.active or w.store_game():
		quit(1)
		return
	var saved:String=w.archive.copy_code(0)
	w.c.town.gold=0
	w.c.player.items.clear()
	w.c.battle.finish(w.c,true)
	w.after_battle()
	var ok:bool=w.c==c and c.player.hp==75 and c.town.stock.mana==18 and c.world.won==0 and c.town.gold>0 and not c.player.items.is_empty() and w.archive.copy_code(0)==saved
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	print("Practice save isolation: ",ok)
	quit(0 if ok else 1)
