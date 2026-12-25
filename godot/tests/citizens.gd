extends SceneTree
## Every kind of citizen, whole and in every pose. With CAPTURE_DIR it also saves pictures to look at.
const Looks=preload("res://looks.gd")
const Folk=preload("res://folk.gd")
const POSES_:=["Idle","Walking","Waving","Celebrating","Embrace","Sitting","Sleeping","Talking","Working","Kneeling"]
var checks:=0
var failed:=0
func check(ok:bool, what:String):
	checks+=1
	if not ok:
		failed+=1
		print("FAIL ",what)

class Board extends Control:
	var folk:=[]
	var pose:=""
	var face_only:=false
	var puppet=preload("res://puppet.gd").new()
	func _draw():
		draw_rect(Rect2(0,0,1600,900),Color("7fae7a"))
		for i in 40: puppet.tick(0.05,1.0+i*0.05); 
		for i in folk.size():
			var p: Dictionary=folk[i]
			var q: String=pose if pose!="" else POSES_[i%POSES_.size()]
			puppet.manner=""
			for n in 8:
				puppet.tick(0.08,3.0+n*0.08)
				if n<7: RenderingServer.canvas_item_set_custom_rect(get_canvas_item(),false)
			puppet.draw(self,Looks.of(p),Vector2(80+i%10*158,212+i/10*222),178,"c%d"%i,q,1.0)
func _init():
	run()
func run():
	var trades: Array=Looks.TRADE.keys()
	var kinds:={}
	var folk:=[]
	for i in 2400:
		var p:={"name":"Person %d"%i,"job":trades[i%trades.size()],"age":[9,24,38,52,64,71][i/trades.size()%6]}
		var rig: Dictionary=Looks.of(p)
		kinds["%s|%s|%s"%[rig.body,rig.face,rig.from.position]]=true
		check(Folk.BODIES.has(rig.body) and Folk.HEADS.has(rig.face),"%s and %s are drawn"%[rig.body,rig.face])
		check(rig.legs.size()==2 and rig.has("head"),"%s is whole"%rig.body)
		check(rig.has("full")!=rig.has("near") and rig.has("full")==rig.arm.is_empty(),"%s has two arms or full hands"%rig.body)
		if p.age<16: check(not rig.face in ["ginger","trader","farmer","elder","wizard","knight"],"No beards on children: "+rig.face)
		if folk.size()<240: folk.append(p)
	check(kinds.size()>350,"%d different looks"%kinds.size())
	# every piece lies on its sheet, and is drawn at its own size
	for t in [[Folk.HEADS,Looks.HEADS_TEX],[Folk.BODIES,Looks.BODIES_TEX]]:
		var all: Vector2=t[1].get_size()
		check(all.x<=4096 and all.y<=4096,"The sheet fits an ordinary phone: %s"%all)
	var puppet=preload("res://puppet.gd").new()
	puppet.tick(1.0,1.0)
	var board:=Control.new()
	root.add_child(board)
	for i in 60:
		var rig: Dictionary=Looks.of(folk[i])
		puppet.reel=[]
		board.draw.connect(func(): puppet.draw(board,rig,Vector2(200,200),100,"x%d"%i,"Idle",1.0),CONNECT_ONE_SHOT)
		board.queue_redraw()
		await process_frame
		await process_frame
		var pieces: Array=[rig.head]+rig.legs+([rig.near,rig.arm] if rig.has("near") else [])
		for a in pieces:
			var sheet: Vector2=(rig.crown if a==rig.head else rig.tex).get_size()
			var want:=Vector2(a[2],a[3])/sheet
			var hit:=false
			for r in puppet.reel:
				var uv: PackedVector2Array=r[3]
				var box:=Rect2(uv[0],Vector2.ZERO)
				for q in uv: box=box.expand(q)
				if box.position.is_equal_approx(Vector2(a[0],a[1])/sheet) and box.size.is_equal_approx(want): hit=true
			check(hit,"%s: a piece is drawn from its own place on the sheet, no more and no less"%rig.body)
		puppet.reel=null
	board.queue_free()
	var dir:=OS.get_environment("CAPTURE_DIR")
	if dir!="":
		root.size=Vector2i(1600,900)
		for n in 6:
			var b:=Board.new()
			b.size=Vector2(1600,900)
			b.folk=folk.slice(n*40,n*40+40)
			b.pose=["Idle","Walking","Waving","Celebrating","","Embrace"][n]
			root.add_child(b)
			for i in 6: await process_frame
			root.get_texture().get_image().save_png("%s/crowd%d.png"%[dir,n])
			b.queue_free()
	print("TK_CITIZENS checks: %d failed: %d looks: %d"%[checks,failed,kinds.size()])
	quit(1 if failed else 0)
