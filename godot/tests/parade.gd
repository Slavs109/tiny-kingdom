extends SceneTree
## Every figure walking, then striking, side by side. CAPTURE_DIR.
class Stage extends Node2D:
	var art=preload("res://art.gd").new()
	var puppet=preload("res://puppet.gd").new()
	var time:=0.0
	var strike:=false
	var list: Array=[]
	func _draw():
		draw_rect(Rect2(0,0,1680,1000),Color(0.55,0.72,0.48))
		puppet.tick(1/30.0,time)
		for i in list.size():
			var at:=Vector2(66+i%13*128,150+i/13*165)
			var tex=art.frame(list[i]) if list[i]<48 else art.dog("Running" if list[i]==69 else "Idle",3.0) if list[i]>=64 else art.outfit((list[i]-48)/8,["Patched shirt","Wool cloak","Mail","Plate","Dragon coat","Founder's mantle","Royal robes"][(list[i]-48)%8])
			puppet.draw(self,tex,at,135,i,"Idle" if strike else ("Running" if i%2 else "Walking"),-1.0 if i%5==4 else 1.0,Color.WHITE,fmod(time*1.1,1.0) if strike else 0.0,0,0)
func _initialize(): call_deferred("run")
func run():
	var out:=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1680,1000)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var s:=Stage.new()
	for code in s.puppet.Rig.FIGURES: s.list.append(code)
	s.list.append(30) if not 30 in s.list else null
	root.add_child(s)
	for shot in [["walk",12],["walk2",18],["swing",38],["swing2",43]]:
		while s.time*30<shot[1]:
			s.time+=1/30.0
			s.strike=shot[0].begins_with("swing")
			s.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("parade-%s.jpg"%shot[0]),0.9)
	quit()
