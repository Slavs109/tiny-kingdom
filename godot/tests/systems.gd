extends SceneTree
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
var count:=0
var failed:=0

func check(condition:bool, feature:String):
	count+=1
	if not condition:
		failed+=1
		push_error(feature)

func _initialize():
	var c=Campaign.new()
	c.start(38,"Sandbox","Willow",1,true)
	var t=c.town
	var folder:="user://systems-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var store=Archive.new(folder)
	var invalid:=store.snapshot(c).duplicate(true)
	invalid.version=99
	check(not store.valid(invalid),"Future schema")
	invalid=store.snapshot(c).duplicate(true)
	invalid.town.people[0].friend=-1
	check(not store.valid(invalid),"Invalid social reference")
	invalid=store.snapshot(c).duplicate(true)
	invalid.town.projects.append({"kind":"Castle"})
	check(not store.valid(invalid),"Damaged construction")
	var v1:=folder.path_join("town_v1.save")
	var f:=FileAccess.open(v1,FileAccess.WRITE)
	f.store_var({"people":t.people,"day":8,"hour":16,"gold":81,"food":120,"chronicle":["Old event"],"rng":t.rng.state,"buildings":{"Mill":2}})
	f.close()
	var legacy=store.migrate_v1()
	check(legacy!=null and legacy.town.gold==81 and legacy.town.hour==16 and legacy.town.buildings=={"Mill":2},"V1 exact buildings")
	check(legacy!=null and store.save(legacy,0) and store.retire(0) and FileAccess.file_exists(v1),"Archive preserves source")
	var filename:=""
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("retired-"):
			filename=file
	check(store.recover(filename,1) and store.restore(1,false).town.day==8,"Restore retired world")
	for k in t.PLANS:
		var level: int=t.level(k)
		check(t.construct(k),"Build "+k)
		for tick in 16:
			c.advance()
		check(t.level(k)==level+1,"Complete "+k)
	check(c.court.act("Marry",t) and c.court.act("Welcome heir",t),"Marriage and birth")
	var heir: String=c.court.state.heirs[0].name
	c.world.erase("dilemma")
	t.day=24
	c.council()
	check(c.world.dilemma.type=="search" and c.court.state.heirs.is_empty(),"Missing heir")
	c.player.bond=55
	check(c.choose_story(false) and c.court.state.heirs[0].name==heir,"Dante rescue")
	c.court.state.heirs[0].age=20
	check(c.court.act("Abdicate",t) and c.court.state.name==heir and c.court.state.generation==2,"Succession")
	t.day=25
	c.court.state.pretender="Alder"
	c.council()
	check(c.choose_story(false) and c.battle.kind=="Civil war" and c.battle.active,"Armed claim")
	c.battle.command(c,"Retreat")
	check(c.court.state.legitimacy==15,"Defeat consequences")
	c.heroes.recruit("Summoner",t)
	var index: int=c.heroes.roster.size()-1
	c.heroes.roster[index].party=true
	c.heroes.learn(index,"Familiar")
	for unit in c.UNITS:
		if c.realms.army+5>t.army_limit():
			t.buildings.Barracks+=1
		check(c.recruit(unit),"Recruit "+unit)
	c.world.rank=6
	c.world.morale=100
	check(c.diplomacy(0,"War") and c.diplomacy(0,"Campaign"),"Siege")
	c.battle.target=Vector2(103,502)
	c.battle.order="Move"
	c.battle.command(c,"Starfall")
	c.battle.command(c,"Auto")
	for tick in 4500:
		c.battle.step(c,1.0/30)
	print("Siege ",c.battle.result," morale ",c.battle.morale," army ",c.realms.army," land ",c.realms.land," time ",c.battle.time," ruler ",c.player.hp," battle ",c.battle.kind)
	check(c.realms.land==2 and not c.battle.active,"Conquest")
	check(c.world.army.values().reduce(func(a,b):return a+b,0)==c.realms.army,"Army counts")
	c.world.place=1
	c.world.regions[1].depth=2
	c.player.hp=120
	c.battle.begin(c,"Boss")
	c.battle.command(c,"Auto")
	for tick in 4500:
		c.battle.step(c,1.0/30)
	check(c.world.regions[1].cleared and "Sunbreaker" in c.player.items,"Dungeon reward")
	var d=Campaign.new()
	d.start(421,"Kingdom","Leaf",0)
	d.town.buildings.House=85
	for i in 494:
		d.town.arrive()
	d.town.food=100000
	var start:=Time.get_ticks_usec()
	for tick in 240:
		d.advance()
	print("500 residents, 240 ticks in ",Time.get_ticks_usec()-start," us. Population ",d.town.people.size())
	check(d.town.people.size()==500 and store.save(d,2) and store.restore(2,false).town.people.size()==500,"Populous save")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Systems checks: ",count," failed: ",failed)
	quit(1 if failed else 0)
