extends SceneTree
func _initialize():
	var c=preload("res://campaign.gd").new()
	c.start(11,"Sandbox","Wren",0)
	var source:='{"version":1,"events":[{"story":"A loan","tone":"court","choices":[{"label":"Give","effects":{"gold":-6},"result":"Thank you."},{"label":"Decline","effects":{},"result":"Goodbye."}]}]}'
	var d=c.director
	for bad in [source.replace("-6","-600"),source.replace("gold","script"),source.replace("-6","1.5"),source.replace("A loan","[bad]"),source.replace('{}','{"food":-3}')]:
		if d.parse_pack(bad):
			quit(1)
			return
	c.world.events_json=source
	d.custom=d.parse_pack(source)
	d.event="A loan"
	d.pending=true
	var folder:="user://events-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var a=preload("res://archive.gd").new(folder)
	if not a.save(c,0):
		quit(1)
		return
	var back=a.restore(0,false)
	if not back or back.director.card()[4][0]!="Give" or not back.director.resolve("Relief",back.town,back.court) or back.town.gold!=c.town.gold-6:
		quit(1)
		return
	print("Event pack validation, reload and resolution passed")
	quit()
