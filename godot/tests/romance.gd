extends SceneTree
## Pictures of the building page at three levels and of a whole courtship. CAPTURE_DIR, SCREEN.
var w
var out:=OS.get_environment("CAPTURE_DIR")
func _initialize(): call_deferred("run")
func snap(title:String, frames:=20):
	await wait(frames)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(title+".jpg"),0.9)
	print("CAPTURE ",title)
func wait(n:int):
	for i in n: await process_frame
func run():
	var size:=OS.get_environment("SCREEN").split("x")
	if size.size()==2: root.size=Vector2i(int(size[0]),int(size[1]))
	DirAccess.make_dir_recursive_absolute(out)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new(out)
	root.add_child(w)
	var c=w.Campaign.new()
	c.start(3725,"Kingdom","Bram",0,false,true)
	w.enter(c)
	c.world.tutor=false
	c.world["hello"]=true
	for shot in [[1,"level1"],[3,"level3"],[6,"level6"],[9,"level9"]]:
		for k in c.town.PLANS: c.town.buildings[k]=shot[0]
		c.town.food=900
		c.town.gold=700
		c.town.wood=400
		c.town.stone=300
		while c.town.people.size()<mini(22,c.town.beds()): c.town.arrive()
		c.town.hour=11 if shot[0]!=9 else 21
		c.advance()
		w.levels=c.town.buildings.duplicate()
		c.player.pos=Vector2(1120,1000)
		w.destination=c.player.pos
		w.stage.follow=true
		await snap("a-"+shot[1],130)
	c.player.pos=Vector2(2150,1000)
	w.destination=c.player.pos
	await snap("a-bridge",140)
	c.town.hour=11
	c.player.pos=Vector2(500,1250)
	w.destination=c.player.pos
	await snap("a-farm",140)
	c.town.buildings.Bakery=4
	w.book.show_page("Kingdom")
	await snap("b-kingdom",20)
	w.book.open_site("Bakery")
	await snap("b-site",40)
	w.book.open_site("House")
	w.book.scroll.scroll_vertical=400
	await snap("b-site-house",20)
	w.book.show_page("People")
	await snap("b-people",20)
	c.town.hour=10
	var R=w.book.Romance
	var who:=-1
	for i in c.town.people.size():
		var p: Dictionary=c.town.people[i]
		if who<0 and R.bar(p,c)=="" and not R.shy(p): who=i
	var p: Dictionary=c.town.people[who]
	p.trust=60
	w.book.show_page("Romance")
	await snap("c-page",20)
	w.book.show_page("")
	w.meet(who)
	await wait(80)
	w.book.answer(["About us…","love:hub","heart"])
	await snap("c-menu",60)
	w.book.answer(["x","love:say:"+R.taste(p).tone,"kind"])
	await snap("c-said",30)
	R.st(c).hearts[p.name]=40
	for place in R.PLACES:
		R.note(p,c).erase("date")
		w.meet(who)
		await wait(20)
		w.book.answer(["x","love:date:"+place,"kind"])
		await wait(130)
		await snap("d-"+place,60)
		var lines: Array=R.TALK[place]
		w.book.date_answer(lines[1],p)
		if place=="river": await snap("d-river-after",40)
		w.end_date()
		await wait(70)
	c.town.stock.gems=3
	R.st(c).hearts[p.name]=90
	w.meet(who)
	await wait(10)
	w.book.answer(["x","love:ask","kind"])
	await snap("e-sweetheart",40)
	R.st(c).since-=3
	w.book.answer(["x","love:ring","kind"])
	await snap("e-kneel",110)
	await snap("e-yes",120)
	w.end_date()
	await wait(80)
	w.meet(who)
	await wait(10)
	w.book.answer(["x","love:wed","kind"])
	await snap("f-walk",80)
	await snap("f-wedding",160)
	w.end_date()
	await wait(80)
	w.book.show_page("Romance")
	await snap("g-married",20)
	print("STATE ",c.world.love," spouse ",c.court.state.spouse)
	quit()
