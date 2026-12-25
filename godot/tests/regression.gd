extends SceneTree
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
var failed:=0
var checks:=0

func check(value:bool, title:String):
	checks+=1
	if not value:
		push_error(title)
		failed+=1

func _initialize():
	var folder:="user://qa-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var a=Archive.new(folder)
	var c=Campaign.new()
	var other=Campaign.new()
	c.start(167,"Kingdom","Wren",1)
	other.start(167,"Kingdom","Wren",1)
	check(c.world==other.world,"Seed repeat")
	check(c.tend(true) and c.player.bond==30 and not c.tend(true),"Dante play limit")
	check(c.gather("wood")==6 and c.town.wood==86,"Gather")
	check(not c.town.construct("Unknown") and c.town.gold==100,"Rejected payment")
	check(c.town.construct("Sawmill") and not c.town.construct("Sawmill"),"Single job per site")
	for i in 6:
		c.advance()
	check(c.town.level("Sawmill")==1 and c.town.construct("Sawmill"),"Upgrade")
	for i in 6:
		c.advance()
	check(c.town.level("Sawmill")==2,"Upgrade completes")
	c.town.gold=500
	check(c.recruit("Archers") and c.recruit("Infantry") and not c.recruit("Knights"),"Army capacity")
	check(c.heroes.recruit("Mage",c.town) and c.heroes.learn(0,"Firebolt"),"Hero")
	check(c.quests.complete(0,c.town,c.court) and not c.quests.complete(0,c.town,c.court),"Petition cannot repeat")
	check(c.diplomacy(1,"Trade") and c.trade("food",false),"Trade")
	check(c.court.act("Marry",c.town) and c.court.act("Welcome heir",c.town),"Heir")
	check(c.travel(1) and not c.travel(19),"Map adjacency")
	if not c.battle.active:
		c.battle.begin(c,"Explore")
	check(c.battle.command(c,"Starfall"),"Cast")
	c.battle.command(c,"Auto")
	c.battle.step(c,0.04)
	check(a.save(c,0),"Save mid battle")
	var copy=a.restore(0,false)
	check(copy!=null and copy.battle.active and copy.world==c.world,"Restore battle")
	if copy:
		for i in 1800:
			copy.battle.step(copy,1.0/30)
			c.battle.step(c,1.0/30)
		check(copy.world.won==1 and copy.battle.result==c.battle.result,"Deterministic victory")
		check(a.save(copy,0),"Save after fight")
		var f:=FileAccess.open(a.path(0),FileAccess.WRITE)
		f.store_string("bad")
		f.close()
		var recovery=a.restore(0,false)
		check(recovery!=null and recovery.protected and not a.save(recovery,0) and a.save(recovery,1),"Protect corrupt original")
		check(FileAccess.get_file_as_string(a.path(0))=="bad","Original preserved")
	check(other.offline(999999)==480 and other.offline(-10)==0,"Offline cap")
	var xml:=folder.path_join("kingdom.xml")
	var f:=FileAccess.open(xml,FileAccess.WRITE)
	f.store_string('<map><long name="gold" value="123"/><long name="stone" value="90"/><long name="wood" value="43"/><long name="food" value="76"/><int name="soldiers" value="3"/><int name="territory" value="4"/><long name="last" value="0"/>')
	for i in 6:
		f.store_string('<int name="level%d" value="%d"/>'%[i,i+1])
	f.store_string("</map>")
	f.close()
	var imported=a.migrate_xml(xml)
	check(imported!=null and imported.town.gold==123 and imported.town.level("Castle")==6 and imported.realms.army==3,"Android migration")
	var test=Campaign.new()
	test.start(9001,"Observer","Ash",0)
	var start:=Time.get_ticks_usec()
	for i in 24*600:
		test.advance()
		if i%1200==0:
			check(test.town.food>=0 and test.town.gold>=0 and test.town.people.size()>0 and a.valid(a.snapshot(test)),"Long run %d"%i)
	print("600 days, 14400 ticks: ",Time.get_ticks_usec()-start," us; citizens ",test.town.people.size(),"; generation ",test.court.state.generation)
	check(test.court.state.generation>1,"Succession")
	check(a.save(test,2) and a.restore(2,false).court.state.line.size()>0,"Dynasty persisted")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Campaign checks: ",checks," failures: ",failed)
	quit(1 if failed else 0)
