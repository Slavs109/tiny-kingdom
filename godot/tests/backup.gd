extends SceneTree

func _initialize():
	var dir:="user://copies-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(dir)
	var a=preload("res://archive.gd").new(dir)
	var c=preload("res://campaign.gd").new()
	c.start(421,"Kingdom","Leaf",0)
	if not a.save(c,0):
		quit(1)
		return
	var code:String=a.copy_code(0)
	var damaged:=code.left(12)+("A" if code[12]!="A" else "B")+code.substr(13)
	if a.paste_code(damaged,1) or a.paste_code(code,0) or a.paste_code(code,-1) or a.paste_code("TK2-"+"A".repeat(400001),1) or a.occupied(1):
		quit(1)
		return
	if not a.paste_code(code,1) or a.copy_code(1)!=code or not a.restore(1,false):
		quit(1)
		return
	print("Backup round trip, corruption, size and slot protection passed")
	quit()
