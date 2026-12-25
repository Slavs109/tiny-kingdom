extends SceneTree
## Time for one picture in busy scenes, script and drawing orders, without a screen.
func _init(): start()
func start():
	root.size=Vector2i(1280,720)
	var w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new("user://perf")
	root.add_child(w)
	await process_frame
	var c=w.Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	for k in c.town.PLANS: c.town.buildings[k]=3
	for i in 44: c.town.arrive()
	w.enter(c)
	Engine.max_fps=0
	for spec in [["town, near",1.35,Vector2(1280,1000),11],["town, night",1.35,Vector2(1280,1000),22],["town, whole map",0.62,Vector2(1280,880),11],["battle",0,Vector2.ZERO,11]]:
		c.town.hour=spec[3]
		if spec[0]=="battle":
			for u in ["Infantry","Archers","Pikemen","Knights"]: c.world.army[u]=15
			c.realms.army=60
			c.battle.begin(c,"Patrol")
			w.book.show_page("")
		else:
			w.stage.desired=spec[1]
			w.stage.magnify=spec[1]
			w.stage.camera=spec[2]
		for i in 40: await process_frame
		var all:=[]
		for i in 200:
			var t:=Time.get_ticks_usec()
			await process_frame
			all.append((Time.get_ticks_usec()-t)/1000.0)
		all.sort()
		print("PERF %-18s middle %.1f ms, slowest tenth %.1f ms, %d people"%[spec[0],all[100],all[180],c.town.people.size()])
	w.set_process(false)
	w.sound.shutdown()
	quit()
