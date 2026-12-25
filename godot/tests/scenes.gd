extends SceneTree
## Plays every story scene on the real screen with real taps, both fights included, and takes pictures when CAPTURE_DIR is set.
const Saga=preload("res://saga.gd")
var w
var bad:=0
var out: String
func _init(): start()

func check(ok:bool, what:String):
	if not ok:
		bad+=1
		push_error("Scene: "+what)

func snap(name:String):
	if out=="": return
	for i in 14: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name+".jpg"),0.9)

func still():
	for i in 200:
		await process_frame
		if w.stage.passing.is_empty(): return

func play(id:String, n:int):
	for i in 200:
		await process_frame
		if w.book.page=="Scene": break
	check(w.book.page=="Scene" and w.book.act_id==id,"%s is told (%s)"%[id,w.book.act_id])
	await still()
	var shot:=0
	for i in 60:
		if w.book.page!="Scene" or w.book.act_id!=id: break
		var l: Label=w.book.act_words
		if is_instance_valid(l): check(l.get_line_count()*l.get_line_height()<=l.size.y+6,"%s fits: %s"%[id,l.text.left(30)])
		if shot<2:
			await snap(id+str(shot))
			shot+=1
		if w.book.menu_buttons.has("Answer 0"):
			await snap(id+"_ask")
			w.book.menu_buttons["Answer %d"%mini(n,w.book.act_.answers.size()-1)].pressed.emit()
			w.book.menu_buttons.erase("Answer 0")
			await process_frame
		w.book.scene_next()
		await process_frame
	await still()

func start():
	out=OS.get_environment("CAPTURE_DIR")
	if out: DirAccess.make_dir_recursive_absolute(out)
	else: root.size=Vector2i(1280,720)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.opening=true
	w.archive=w.Archive.new("user://scenes")
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	c.town.gold=500
	c.town.food=500
	c.town.hour=9
	c.player.level=8
	c.player.gear=["Iron blade","Mail"]
	w.enter(c)
	w.telling=true
	await play("watchman",0)
	for step in [["toll",1],["dog",1]]:
		c.town.day+=3
		c.town.hour=9
		await play(step[0],step[1])
	check(c.battle.active and c.battle.kind=="Nemesis","The duel begins")
	for i in 50: await process_frame
	await snap("duel")
	c.battle.fighters.back().hp=1
	check(c.battle.command(c,"Strike"),"Commit the duel strike")
	for i in 400:
		await process_frame
		if not c.battle.active: break
	await play("won1",0)
	check(w.book.page=="","Back in the town")
	await snap("goal")
	check(w.book.badge.visible and w.book.menu_buttons.has("Your story"),"The card names the story")
	for i in 3:
		c.world.regions[i+1].cleared=true
		c.town.day+=3
		c.town.hour=9
		await play("ember%d"%(i+1),0)
		if i==0:
			Saga.close(c,"again",{"fight":true})
			Saga.fought(c,"Nemesis",true,{})
			await play("won2",0)
	c.town.day+=3
	c.town.hour=9
	await play("last",0)
	check(c.battle.active,"The last duel")
	c.battle.finish(c,true)
	w.after_battle()
	await play("won3",0)
	c.realms.army=20
	c.world.army["Infantry"]=20
	w.book.show_page("Saga")
	await snap("page")
	w.walk_to_pass()
	await play("pass",0)
	check(c.battle.active and c.battle.kind=="Ember" and c.world.place==19,"The Queen")
	for i in 60: await process_frame
	await snap("queen")
	c.battle.finish(c,true)
	w.after_battle()
	await play("queen_won",2)
	await play("epilogue",0)
	check(c.world.place==0 and w.book.page=="" and Saga.st(c).ending=="share","Home again")
	await snap("home")
	w.remember(1)
	for i in 200:
		await process_frame
		if w.book.page=="Scene": break
	await play("ember1",0)
	check(w.book.page=="Saga","A memory leads back to the book")
	print("Scene checks failed: ",bad)
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	quit(1 if bad else 0)
