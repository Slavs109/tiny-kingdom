extends SceneTree
## Uncapped wall clock benchmark, never run with --fixed-fps.
func _initialize():
	call_deferred("run")

func run():
	var w=load("res://world.tscn").instantiate()
	w.testing=true
	root.add_child(w)
	var c=w.Campaign.new()
	c.start(671,"Kingdom","Quill",1)
	w.enter(c)
	for name in ["village","battle"]:
		if name=="battle":
			c.town.buildings.Barracks=4
			c.town.food=999
			c.town.gold=999
			for unit in c.UNITS:
				c.recruit(unit)
			c.battle.begin(c,"Siege",0)
			w.book.show_page("")
		Engine.max_fps=0
		for frame in 20:
			await process_frame
		var frame_times: Array[int]=[]
		var start:=Time.get_ticks_usec()
		var last:=start
		for frame in 150:
			await process_frame
			var now:=Time.get_ticks_usec()
			frame_times.append(now-last)
			last=now
		frame_times.sort()
		print("BENCH ",name," ",root.size," 150 frames fps=%.2f median=%.2f ms p95=%.2f ms static=%d peak=%d"%[150000000.0/(last-start),frame_times[74]/1000.0,frame_times[142]/1000.0,OS.get_static_memory_usage(),OS.get_static_memory_peak_usage()])
	w.set_process(false)
	w.sound.shutdown()
	await create_timer(0.35).timeout
	quit()
