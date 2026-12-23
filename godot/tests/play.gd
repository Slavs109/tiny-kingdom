extends SceneTree
## Exercise real controls through the viewport, including the Maestro coordinates.
var w
var root_path:String
var bad:=0
var total:=0

func _initialize():
	root_path="user://play-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(root_path)
	call_deferred("start")

func expect(ok:bool, explanation:String):
	total+=1
	if not ok:
		push_error(explanation+" · page "+w.book.page)
		bad+=1

func tap(x:float, y:float):
	for down in [true,false]:
		var input:=InputEventMouseButton.new()
		input.button_index=MOUSE_BUTTON_LEFT
		input.position=Vector2(12.8*x,7.2*y)
		input.pressed=down
		root.push_input(input,true)
		await process_frame
	await create_timer(0.22).timeout

func press(title:String):
	if not w.book.menu_buttons.has(title):
		expect(false,"Missing button "+title)
		return
	var btn: Button=w.book.menu_buttons[title]
	var pt:=btn.get_global_rect().get_center()
	await tap(pt.x/12.8,pt.y/7.2)

func spawn_scene():
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(root_path)
	root.add_child(w)
	await process_frame

func start():
	await spawn_scene()
	await tap(50,52)
	expect(w.book.page=="Create","Create")
	w.book.number="421"
	await tap(50,67)
	if w.c==null:
		expect(false,"Start new game")
		quit(1)
		return
	var c=w.c
	expect(c.slot==0 and c.town.people.size()==6,"World ready")
	await tap(67,78)
	await create_timer(1.3).timeout
	expect(c.player.pos.x>800,"Ruler moved")
	await tap(85,7)
	await tap(34,50)
	expect(c.player.bond==30,"Played with Dante")
	await tap(83,14)
	await tap(8,45)
	await create_timer(4.5).timeout
	expect(c.player.gathered==1,"Gather wood")
	await tap(8,92)
	await tap(74,36)
	expect(w.book.page=="Site" and w.book.kind=="Farm","Upgrade card")
	await tap(50,50)
	for i in 3:
		await tap(64,7)
	await create_timer(3.0).timeout
	expect(c.town.level("Farm")==2,"Upgrade")
	await tap(36,92)
	await tap(32,40)
	expect(w.book.page=="Army","Army from Company")
	await tap(70,64)
	expect(c.realms.army==5,"Recruited five")
	w._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	await spawn_scene()
	await tap(50,64)
	if w.c==null:
		expect(false,"Reopen failed")
		quit(1)
		return
	c=w.c
	expect(c.realms.army==5 and c.town.level("Farm")==2 and c.player.bond==30,"Cold scene restore")
	await press("Company")
	await press("Heroes")
	await press("Mage")
	expect(c.heroes.roster.size()==1,"Hired a hero")
	await press("Back")
	await press("Explore the wilds")
	await press("Fight a patrol")
	expect(c.battle.active,"Entered battle")
	await press("Starfall")
	await create_timer(10).timeout
	expect(not c.battle.active and c.world.won==1,"Won battle")
	await press("Journal")
	await press("Quests")
	await press("Deliver 10 stone   •   Earn 15 gold")
	expect(c.quests.quests[0].status=="Completed","Petition")
	w.sound.shutdown()
	for file in DirAccess.get_files_at(root_path):
		DirAccess.remove_absolute(root_path.path_join(file))
	DirAccess.remove_absolute(root_path)
	print("Touch checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
