extends SceneTree
## Forty citizens side by side, then one row for each thing they can do. CAPTURE_DIR.
class Stage extends "res://theatre.gd":
	var people:=[]
	var page:=0
	func _draw():
		RenderingServer.canvas_item_clear(land.get_canvas_item())
		lamps.clear()
		draw_rect(Rect2(-400,-400,3000,2000),Color(0.55,0.72,0.48))
		puppet.tick(1/30.0,elapsed)
		var acts:=[["Idle",""],["Walking",""],["Walking","axe"],["Walking","sack"],["Walking","bread"],["Idle","mug"],["Walking","lantern"],["Walking","umbrella"],["Idle","flowers"],["Reading","book"],["Sitting",""],["Sitting","mug"],["Waving",""],["Dancing",""],["Embrace",""],["Kneeling","ring"],["Walking","apples"],["Talking",""],["Working","hoe"],["Working","broom"],["Celebrating",""],["Eating","bread"],["Walking","purse"],["Walking","stick"]]
		for i in 48 if page==0 else 24:
			var at:=Vector2(75+i%12*140,170+i/12*(178 if page==0 else 330))
			var a: Array=acts[i%24] if page else ["Idle",""]
			facing["x%d"%(i+page*100)]=1.0
			actor(Looks.of(people[i]),at+Vector2(0,60*page),132,"x%d"%(i+page*100),a[0],Color.WHITE,fmod(elapsed*0.8,1.0) if a[0]=="Working" else 0.0,0,0,a[1])
func _initialize(): call_deferred("run")
func run():
	var out:=OS.get_environment("CAPTURE_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1680,760)
	root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
	var s:=Stage.new()
	var jobs:=["Baker","Innkeeper","Smith","Healer","Merchant","Scholar","Farmer","Lumberjack","Miner","Builder","Knight","Settler"]
	var names:=["Mara","Osric","Bram","Ada","Silas","Rowan","Fenn 7","Iris 8","Gale 9","Pip 10","Una 11","Lark 12"]
	for i in 48: s.people.append({"name":names[i%12]+("" if i<12 else str(i)),"job":jobs[(i*5+i/12)%12],"age":[30,24,41,8,66,35][(i+i/12)%6],"parents":[]})
	root.add_child(s)
	for shot in 3:
		s.page=0 if shot==0 else 1
		for k in 34:
			s.elapsed+=1/30.0
			s.queue_redraw()
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(out.path_join("crowd%d.jpg"%shot),0.92)
	quit()
