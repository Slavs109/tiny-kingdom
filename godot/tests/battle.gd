extends SceneTree
## Turn economy, deterministic defense, save continuity and automatic combat.
const Campaign=preload("res://campaign.gd")
var total:=0
var bad:=0
func check(ok:bool, what:String):
	total+=1
	if not ok:
		bad+=1
		print("FAILED ",what)

func ring(art:=17, foes:=1):
	var c=Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	c.battle.begin(c,"Patrol")
	var b=c.battle
	b.fighters.resize(1)
	for i in foes: b.spawn(1,"Raider",art,300,20,65,99,"foe")
	b.time=1.0
	b.fighters[0].at=Vector2(400,520)
	for i in foes: b.fighters[1+i].at=Vector2(470,520+i*8)
	return c

func run(c, seconds:float):
	for i in roundi(seconds*30):
		if c.battle.active: c.battle.step(c,1.0/30)

func resolve(c):
	for i in 350:
		if not c.battle.active or c.battle.choosing(): return
		c.battle.step(c,1.0/30)
	check(false,"Action completed in bounded animation steps")

func _init():
	var c=ring()
	var b=c.battle
	var me: Dictionary=b.fighters[0]
	var foe: Dictionary=b.fighters[1]
	var hits: Array=[]
	for i in 3:
		var had: int=foe.hp
		var start_round: int=b.turn().number
		var before: Array=b.fighters.duplicate(true)
		run(c,180)
		check(b.fighters==before and b.choosing() and b.turn().number==start_round,"No deadline or unattended play")
		check(b.command(c,"Strike"),"Commit one attack")
		check(not b.command(c,"Dodge") and not b.command(c,"Strike"),"No extra moves during resolution")
		resolve(c)
		hits.append(had-foe.hp)
		check(b.turn().number==i+2,"Exactly one round")
	check(hits[0]>0 and hits[1]>0 and hits[2]>hits[0]*1.8,"A combo grows: %s"%str(hits))
	check(me.chain==3 and me.fury>0,"Counted")
	check(b.events.any(func(e):return e[0]=="hit" and e[4]),"Third strike is heavy")
	c.town.weather="Clear"
	check(b.elemental(c,foe,10,"fire")==15,"Skeletons are weak to fire")
	c.town.weather="Rain"
	check(b.elemental(c,foe,10,"fire")==7 and b.elemental(c,foe,10,"lightning")==15,"Rain changes elemental damage")
	foe.art=19
	check(b.elemental(c,foe,10,"fire")==0,"Dragon fire immunity")
	var lost: Array=[]
	for action in ["Strike","Guard","Dodge"]:
		c=ring()
		b=c.battle
		me=b.fighters[0]
		me.hp=100
		check(b.command(c,action),"Order "+action)
		resolve(c)
		lost.append(100-me.hp)
	check(lost[0]>lost[1] and lost[1]>0 and lost[2]==0,"Damage by defense: %s"%str(lost))
	check(not b.command(c,"Dodge"),"Dodge rests for a round")
	c=ring(22)
	b=c.battle
	me=b.fighters[0]
	foe=b.fighters[1]
	foe.reach=400
	foe.at=Vector2(750,520)
	b.turn().number=3
	check(b.command(c,"Guard"),"Parry order")
	resolve(c)
	check(foe.hp<300 and me.hp==me.max,"Perfect guard reflects missiles")
	c=ring(17,4)
	b=c.battle
	b.fighters[0]["fury"]=100.0
	b.command(c,"Strike")
	run(c,0.5)
	check(b.fighters.slice(1).all(func(f):return f.hp<300) and b.fighters[0].fury<100,"Royal fury reaches everybody")
	c=ring()
	# saved in the middle, with everything new in it
	var folder:="user://battle_test-%d-%d"%[OS.get_process_id(),Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(folder)
	var store=load("res://archive.gd").new(folder)
	c.battle.command(c,"Strike")
	c.battle.step(c,1.0/30)
	var damaged:Dictionary=store.snapshot(c).duplicate(true)
	damaged.battle.fighters[0].rounds.speed=-1
	check(not store.valid(damaged),"Reject invalid battle speed")
	damaged.battle.fighters[0].rounds.speed=1
	damaged.battle.fighters[0].rounds.erase("ward")
	check(not store.valid(damaged),"Reject incomplete cooldowns")
	check(store.save(c,0),"Saved in mid-swing")
	var twin=store.restore(0,false)
	check(twin!=null and twin.battle.fighters==c.battle.fighters,"And opened again")
	resolve(c)
	resolve(twin)
	check(twin.battle.fighters==c.battle.fighters,"Resume exactly once with identical damage")
	check(c.battle.command(c,"Auto"),"Auto enabled")
	c.battle.step(c,1.0/30)
	check(c.battle.command(c,"Auto"),"Auto disabled mid-animation")
	resolve(c)
	run(c,15)
	check(c.battle.turn().number==3,"Stop after current round")
	# every kind of land and creature ends by itself, and nobody leaves the field
	for place in range(1,20):
		for mission in ["Explore","Boss"]:
			c=Campaign.new()
			c.start(500+place,"Kingdom","Leaf",0)
			c.world.place=place
			c.world.regions[place].depth=2 if mission=="Boss" else place%3
			c.battle.begin(c,mission)
			c.battle.command(c,"Auto")
			var inside:=true
			for i in 4600:
				if not c.battle.active: break
				c.battle.step(c,1.0/30)
				for f in c.battle.fighters:
					if not f.at.is_finite() or f.at.x<40 or f.at.x>1230 or f.at.y<c.battle.TOP-1 or f.at.y>c.battle.LOW+1: inside=false
			check(not c.battle.active and inside,"%s at %d"%[mission,place])
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Battle checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
