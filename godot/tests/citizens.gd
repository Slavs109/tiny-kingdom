extends SceneTree
## Every kind of citizen and every figure of the pack on the skeletons of the rig library: whole, in every pose, with
## everything they can carry, and with blows that land when the game says so. With CAPTURE_DIR it also saves pictures.
const Looks=preload("res://looks.gd")
const Puppet=preload("res://puppet.gd")
const Paper=preload("res://papercraft.gd")
const Marionette=preload("res://marionette.gd")
const Library=Marionette.Library
const CARRY=["","axe","pick","hammer","hoe","basket","broom","rod","mug","bread","book","lantern","flowers","purse","staff","logs","stone","sack","umbrella","wheat","stick","net"]
var checks:=0
var failed:=0
var puppet=Puppet.new()
var board:=Control.new()
var now:=1.0
func check(ok:bool, what:String):
	checks+=1
	if not ok:
		failed+=1
		if failed<30: print("FAIL ",what)

func _init(): run()

## Draws one figure a few times without waiting for the screen, and returns what was drawn last.
func show(tex, key, pose:String, manner:="", swing:=0.0, times:=1, baby:=0.0, hurt:=0.0) -> Array:
	for i in times:
		now+=0.05
		puppet.tick(0.05,now)
		puppet.manner=manner
		puppet.reel=[]
		RenderingServer.canvas_item_clear(board.get_canvas_item())
		puppet.draw(board,tex,Vector2(200,200),100,key,pose,1.0,Color.WHITE,swing,hurt,baby)
	var out: Array=puppet.reel
	puppet.reel=null
	return out

func whole(drawn:Array, what:String, room:=170.0):
	check(drawn.size()==1,what+" is drawn once")
	if drawn.is_empty(): return
	var ids: PackedInt32Array=drawn[0][0]
	var pts: PackedVector2Array=drawn[0][1]
	var uvs: PackedVector2Array=drawn[0][3]
	check(ids.size()>60 and pts.size()==uvs.size() and pts.size()==drawn[0][2].size(),what+" has all its parts")
	var box:=Rect2(drawn[0][5]*pts[ids[0]],Vector2.ZERO)
	var on_sheet:=true
	for i in ids:
		box=box.expand(drawn[0][5]*pts[i])
		on_sheet=on_sheet and uvs[i].x>=0 and uvs[i].y>=0 and uvs[i].x<=1 and uvs[i].y<=1
	check(on_sheet,what+" is read from the sheet")
	check(box.position.is_finite() and box.size.is_finite() and box.size.x>25 and box.size.y>25 and box.size.x<room and box.size.y<room,"%s stays in shape: %s"%[what,box])
	check(box.end.y>(176 if what.ends_with("Casting") else 186) and box.end.y<232 or puppet.state.size()==0,"%s stands on the ground: %s"%[what,box.end.y])

func run():
	Paper.on=true
	root.add_child(board)
	await process_frame
	Library.open()
	for kind in ["humans","animals"]:
		var size: Vector2=Library.textures[kind].get_size()
		check(size.x<=4096 and size.y<=4096,"The sheet fits an ordinary phone: %s"%size)
	check(FileAccess.get_file_as_string("res://export_presets.cfg").contains("addons/sprite_rigs/data/*.json") or not FileAccess.file_exists("res://export_presets.cfg"),"The rigs' data goes into the APK")
	var trades: Array=Looks.TRADE.keys()
	var kinds:={}
	var folk:=[]
	var parts: Dictionary=Library.data.humans.parts
	for i in 2400:
		var p:={"name":"Person %d"%i,"job":trades[i%trades.size()],"age":[9,24,38,52,64,71][i/trades.size()%6]}
		var look: Dictionary=Looks.of(p)
		kinds["%s|%s|%s|%s"%[look.body,look.face,look.wear.get("hat","own"),look.paint]]=true
		check(Library.data.humans.figures.has(look.body) and Library.data.humans.figures.has(look.face),"%s and %s are drawn"%[look.body,look.face])
		for slot in look.wear: check(look.wear[slot]==null or parts.has(look.wear[slot]),"%s has a picture"%look.wear[slot])
		if p.age<16 or p.genes[0]==1: check(look.wear.get("beard","own")==null,"No beards on women and children: "+look.face)
		if look.body=="queen": check(look.wear.has("hat") and look.wear.hat!="queen.hat","No crowns in the village")
		check(Looks.of(p)==look and p.genes==Looks.genes(p),"Looks last")
		if folk.size()<240: folk.append(p)
	check(kinds.size()>350,"%d different looks"%kinds.size())
	for i in 168:
		var p: Dictionary=folk[i]
		whole(show(Looks.of(p),"c%d"%i,"Idle"),p.job)
		check(puppet.hand.distance_to(Vector2(200,170))<60 and puppet.near_hand.distance_to(puppet.hand)>3,p.job+" has two hands")
	# every pose, everything carried, standing, walking and at work
	for pose in Puppet.POSES:
		for i in 12: whole(show(Looks.of(folk[i*7]),"pose%d"%i,pose,"",0.0,6),"%s %s"%[folk[i*7].job,pose],190)
		for name in Paper.Table.CAST: whole(show(Paper.tile(name),name,pose,"",0.0,4),"%s %s"%[name,pose],190)
	for with in CARRY:
		for pose in ["Idle","Walking","Working","Sitting","Talking"]:
			whole(show(Looks.of(folk[5]),"with",pose,with,0.5 if pose=="Working" else 0.0,4),"%s with %s"%[pose,with],200)
			check(puppet.holds==Marionette.GEAR.has(with),with+" is held once, by the figure or by the game")
	# a blow lands at a half, whoever strikes and whatever with
	for q in [["axe","Working"],["pick","Working"],["hammer","Working"],["hoe","Working"],["","Ready"],["","Running"]]:
		var key: String="blow"+q[0]+q[1]
		show(Looks.of(folk[9]),key,q[1],q[0],0.0,12)
		var f=puppet.state[key].figure
		var before: int=f.hits
		for i in range(1,20):
			show(Looks.of(folk[9]),key,q[1],q[0],i/20.0)
			check(f.hits-before==(1 if i>=10 else 0),"%s %s strikes at a half, not at %d"%[q[0],q[1],i])
	# the young, the animals of the herd, the painted rabbit and bird
	for name in ["cow","sheep","hen","horse","cat"]:
		whole(show(Paper.tile(name),"young"+name,"Idle","",0.0,2,1.0),"young "+name)
		check(puppet.state["young"+name].figure.kind=="animals",name+" is an animal")
	var herd:={}
	for kind in ["cow","sheep"]:
		for coat in 5:
			var tex=Paper.coated(Paper.tile(kind),coat)
			whole(show(tex,"coat","Idle"),"%s of coat %d"%[kind,coat])
			herd[str(puppet.state.coat.figure.tints)+str(puppet.state.coat.figure.slots)]=true
			check(Paper.coated(Paper.tile(kind),coat)==tex,"One picture for each coat")
	check(herd.size()>=8,"Coats are breeds: %d"%herd.size())
	check(Paper.coated(Paper.tile("hen"),3)==Paper.tile("hen"),"Hens are only tinted")
	var art=load("res://art.gd").new()
	for code in Marionette.WILD:
		whole(show(art.frame(code),"wild%d"%code,"Walking","",0.0,3),Marionette.WILD[code])
		check(puppet.state["wild%d"%code].has("figure"),"The %s has a skeleton"%Marionette.WILD[code])
	check(Paper.rigged(art.dog("Idle",0.0))==null,"Dante keeps his face")
	Paper.on=false
	check(Paper.rigged(art.frame(30))==null and Paper.rigged(Looks.of(folk[0]))!=null,"The painted look keeps its painted animals")
	Paper.on=true
	# growing up and changing trade shows; standing still does not wear anybody out
	var kid:={"name":"Wren Alder","job":"Settler","age":10}
	show(Looks.of(kid),"kid","Idle")
	var was: String=puppet.state.kid.who
	kid.age=30
	show(Looks.of(kid),"kid","Idle")
	check(puppet.state.kid.who!=was,"Growing up shows")
	puppet.wear=["crown","cape"]
	check(show(Paper.tile("cat"),"cat","Idle").size()==3,"The cat wears a crown and a cape")
	puppet.wear=[]
	var dir:=OS.get_environment("CAPTURE_DIR")
	if dir!="": await pictures(folk,dir)
	print("TK_CITIZENS checks: %d failed: %d looks: %d"%[checks,failed,kinds.size()])
	puppet.state.clear()
	board.queue_free()
	Paper.cells.clear()
	await process_frame
	quit(1 if failed else 0)

func pictures(folk:Array, dir:String):
	var poses:=["Idle","Walking","Waving","Celebrating","Working","Embrace","Sitting","Sleeping","Talking","Kneeling"]
	var pen=Puppet.new()
	var sheet:=Control.new()
	var page:=[0]
	sheet.size=Vector2(1280,720)
	sheet.draw.connect(func():
		sheet.draw_rect(Rect2(0,0,1280,720),Color("7fae7a"))
		pen.tick(0.05,now)
		for i in 40:
			var p: Dictionary=folk[page[0]*40+i]
			pen.manner=CARRY[i%CARRY.size()] if page[0]==1 else ""
			pen.draw(sheet,Looks.of(p),Vector2(66+i%10*127,170+i/10*175),140,"p%d"%(page[0]*40+i),"Walking" if page[0]==1 else poses[i%10] if page[0]>1 else "Idle",1.0))
	root.add_child(sheet)
	for n in 4:
		page[0]=n
		for i in 20:
			now+=0.05
			sheet.queue_redraw()
			await process_frame
		root.get_texture().get_image().save_png("%s/crowd%d.png"%[dir,n])
	sheet.queue_free()
