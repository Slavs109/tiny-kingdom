extends SceneTree
## Pictures of the town from above: work to be done, choices, night, the insides of buildings and the picture pages. CAPTURE_DIR, SCREEN, ONLY.
var w
var out:=OS.get_environment("CAPTURE_DIR")
var only:=OS.get_environment("ONLY").split(",",false)
func _initialize(): call_deferred("run")
func snap(title:String, frames:=20):
	if only.size() and not title in only: frames=mini(frames,6)
	await wait(frames)
	if only.size() and not title in only: return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(title+".jpg"),0.9)
	print("CAPTURE ",title)
func wait(n:int):
	for i in n: await process_frame
func look(at:Vector2, zoom:=1.35):
	w.stage.desired=zoom
	w.stage.magnify=zoom
	w.stage.camera=w.stage.clamp_view(at)
	w.stage.aim_at=Vector2.INF
func hour(c, h:int):
	c.town.hour=(h+23)%24
	c.advance()
	w.clock=0
	w.stage.light=w.stage.dusk()*0.86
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
	await snap("00-empty",30)
	c.world["hello"]=true
	c.world.tutor=false
	for k in c.town.PLANS: c.town.buildings[k]=2
	c.town.buildings.Farm=5
	c.town.buildings.House=5
	c.town.food=900
	c.town.gold=700
	c.town.wood=300
	c.town.stone=300
	while c.town.people.size()<24: c.town.arrive()
	c.town.people[8].age=7
	c.town.people[9].age=5
	c.town.people[10].age=13
	c.town.people[11].age=70
	for i in 6: c.town.people[12+i].job=["Farmer","Baker","Smith","Innkeeper","Knight","Builder"][i]
	c.town.weather="Clear"
	for i in 30: c.advance()
	var E=c.Estate
	var s=E.st(c)
	c.town.weather="Clear"
	for g in ["wheat","corn","pumpkin","milk","wool","egg","flour","cheese","jam","wine","cloth","cornbread","pie"]: s.store[g]=4+hash(g)%6
	s.tasks.clear()
	s.calm=99
	for i in 6: s.fields[i].age=E.CROPS[s.fields[i].crop][0]*24.0*[1.1,0.6,1.1,1.1,0.2,1.1][i] if s.fields[i].crop else 0.0
	hour(c,10)
	w.levels=c.town.buildings.duplicate()
	await wait(200)
	look(Vector2(1280,1000))
	await snap("01-town",60)
	look(Vector2(330,1290),1.5)
	await snap("02-farm",20)
	var T=w.Tasks
	T.add(c,"crate",{"ref":"Bakery>Tavern","icon":"pie","who":c.town.people[3].name})
	T.add(c,"quarrel",{"who":c.town.people[4].name,"other":c.town.people[5].name,"n":1})
	T.add(c,"repair",{"ref":"Bakery","need":4,"who":c.town.people[2].name})
	T.add(c,"fire",{"ref":"Tavern","need":7,"who":c.town.people[2].name})
	look(Vector2(1580,1080),1.35)
	await snap("03-tasks",30)
	w.building_wheel("Bakery")
	await snap("04-wheel",24)
	w.book.unwheel()
	w.stage.grab={"kind":"crate","id":s.tasks[0].id,"i":-1,"at":Vector2(1600,1090)}
	await snap("05-carry",10)
	w.stage.grab={}
	T.add(c,"stray",{"ref":str(s.herd[0].id),"n":1,"who":c.town.people[2].name})
	T.add(c,"order",{"ref":"cheese","icon":"cheese","need":3,"gold":60,"who":c.town.people[6].name})
	w.book.show_page("Board")
	await snap("06-board",24)
	for q in s.tasks.duplicate(): if q.type!="stray": T.finish(c,q,"peace" if q.type=="quarrel" else "done")
	for pg in ["Herd","Fields","Goods","Stats","Deeds","Dante"]:
		w.book.show_page(pg)
		await snap("07-"+pg,20)
	for a in s.herd:
		if a.kind=="cow" and a.sex=="f": w.book.open_animal(a.id)
	await snap("08-animal",20)
	w.book.open_field(1)
	await snap("08-crop",20)
	w.book.index=9
	w.book.show_page("Record")
	await snap("08-person",20)
	s.caravan={"day":c.town.day,"want":["cheese","wine"],"offer":[E.newborn(c,"goat","f",5,0,E.dice(c,5))]}
	w.book.show_page("Caravan")
	await snap("08-caravan",20)
	w.book.show_page("")
	s.tasks.clear()
	hour(c,23)
	T.add(c,"fox",{"need":3,"n":1})
	T.add(c,"thief",{"who":c.town.people[7].name,"ref":"Market"})
	look(Vector2(1300,1040))
	await snap("09-night",120)
	look(Vector2(460,1330),1.4)
	await snap("10-night-farm",30)
	hour(c,19)
	look(Vector2(1300,1040))
	await snap("11-dusk",40)
	s.tasks.clear()
	hour(c,10)
	s.wear["Tavern"]=80
	for kind in ["Bakery","Tavern","Forge","House","Farm","Market","School","Library","Mage tower","Castle","Church","Stables"]:
		w.stage.parlor={}
		hour(c,{"House":23,"Tavern":20,"Church":18}.get(kind,10))
		w.stage.parlor=w.Rooms.enter(c,kind)
		w.book.show_page("")
		await snap("20-"+kind,170)
	w.stage.parlor={}
	hour(c,12)
	w.book.show_page("")
	for l in ["mood","wear"]:
		w.stage.lens=l
		look(Vector2(1300,1040),0.9)
		await snap("30-lens-"+l,20)
	quit()
