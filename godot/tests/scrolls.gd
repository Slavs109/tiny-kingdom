extends SceneTree
## Turns every page of a full kingdom, presses nothing, and takes its picture when CAPTURE_DIR is set.
const PAGES=["Kingdom","Court","Family","Decrees","People","Diplomacy","Realm","Journal","Quests","Chronicle","Company","Army","Heroes","Hero","Hunt","Skills","Gear","Ruler","Explore","Atlas","Market","Guide","Pause","Saga","Create","Settings","Works","Satchel"]
var w
func _init(): start()
func start():
	var out:=OS.get_environment("CAPTURE_DIR")
	var only:=OS.get_environment("ONLY").split(" ",false)
	if out: DirAccess.make_dir_recursive_absolute(out)
	root.size=Vector2i(1280,720)
	w=load("res://world.tscn").instantiate()
	w.testing=true
	w.archive=w.Archive.new("user://scrolls")
	root.add_child(w)
	await process_frame
	var bad:=0
	for full in [false,true]:
		var c=w.Campaign.new()
		c.start(421,"Kingdom","Leaf",0,false,not full)
		if full:
			for k in ["House","Farm","Market","Mill","Bakery","Barracks","Forge"]: c.town.buildings[k]=2
			for i in 9: c.town.arrive()
			c.town.gold=900
			c.town.food=300
			c.town.wood=200
			for job in ["Mage","Paladin","Bard"]: c.heroes.recruit(job,c.town)
			for u in ["Infantry","Archers","Knights"]: c.world.army[u]=10
			c.realms.army=30
			c.court.state.heirs=[{"name":"Aster 2","age":15,"trait":"Bold","portrait":0},{"name":"Briar 2","age":6,"trait":"Gentle","portrait":1}]
			c.court.state.spouse="Consort Elin"
			c.court.state.claims=[{"name":"Colm 1","age":30}]
			c.court.state.line=[{"name":"Old Bram","spouse":"Mira","day":14,"children":[],"house":"Alder"}]
			c.realms.realms[2].pact="War"
			c.realms.realms[1].history=["Day 3 · Greenreach bought grain from Ironvale."]
			c.world.legends=["Leaf defeated the Cinder Queen at Oakmere."]
			c.director.event=c.director.CARDS[13][1]
			c.director.pending=true
			for i in 30: c.advance()
			c.world.place=1
			c.world.regions[1].seen=true
			c.player.points=1
			c.world["saga"]={"done":["watchman","toll","fight1","ember1","fight2","ember2","ember3","corvin3"],"won":2,"lost":1,"scars":["notch in my ear"],"learned":["stars","guard"]}
			c.world.dilemma={"name":"The baker’s key","detail":"A crowd is at the granary. Open the palace stores or order the guard to disperse them?","offer":"Buy grain • 15g","deny":"Break the strike","type":"grain"}
		c.battle.active=false
		w.enter(c)
		for page in PAGES:
			if only and not page in only: continue
			if page=="Hero" and not full: continue
			w.book.index=0
			w.book.show_page(page)
			await process_frame
			await process_frame
			if w.book.page!=page or not is_instance_valid(w.book.rows) or w.book.rows.get_child_count()<2:
				print("EMPTY PAGE ",page)
				bad+=1
			for l in w.book.rows.find_children("*","Label",true,false):
				# Nothing may run out of its card.
				if l.autowrap_mode!=TextServer.AUTOWRAP_OFF and l.get_parent() is Button and l.get_line_count()*l.get_line_height()>l.size.y+l.get_line_height()*0.4:
					print("TOO LONG ",page,": ",l.text)
					bad+=1
			if w.book.rows.size.x>940:
				print("TOO WIDE ",page," ",w.book.rows.size.x)
				bad+=1
			if out and full:
				var n:=0
				while n<4:
					w.book.scroll.scroll_vertical=n*470
					await process_frame
					await process_frame
					if n>0 and w.book.scroll.scroll_vertical<=(n-1)*470: break
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(out.path_join("%s%d.jpg"%[page,n]),0.9)
					n+=1
	print("Page checks failed: ",bad)
	w.sound.shutdown()
	w.queue_free()
	await process_frame
	quit(1 if bad else 0)
