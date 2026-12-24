extends SceneTree
## What one frame costs the processor, without the picture: a crowded town and a full siege.
func _initialize(): call_deferred("run")
func run():
	var w=load("res://world.tscn").instantiate()
	w.testing=true
	root.add_child(w)
	root.size=Vector2i(1600,720)
	var c=w.Campaign.new()
	c.start(671,"Kingdom","Quill",1)
	for k in c.town.PLANS: c.town.buildings[k]=3
	c.town.food=9999
	for i in 44: c.town.arrive()
	w.enter(c)
	for name in ["village","battle"]:
		if name=="battle":
			c.town.gold=9999
			for unit in c.UNITS: c.recruit(unit)
			c.battle.begin(c,"Siege",0)
			w.book.show_page("")
		for i in 40: await process_frame
		var spent:=0.0
		var worst:=0.0
		for i in 120:
			await process_frame
			var t:=Time.get_ticks_usec()
			w._process(0.016)
			spent+=Time.get_ticks_usec()-t
			worst=maxf(worst,Performance.get_monitor(Performance.TIME_PROCESS)*1000)
		print("BENCH %s logic %.2f ms, whole frame worst %.2f ms, people %d fighters %d"%[name,spent/120000.0,worst,c.town.people.size(),c.battle.fighters.size()])
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.35).timeout
	quit()
