extends SceneTree
## The rules of a fight played by hand, and that a fight nobody touches still ends.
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

func _init():
	# three strokes, the third one heavy
	var c=ring()
	var b=c.battle
	var me: Dictionary=b.fighters[0]
	var foe: Dictionary=b.fighters[1]
	foe.delay=99.0
	var hits: Array=[]
	for i in 3:
		var had: int=foe.hp
		b.command(c,"Strike")
		run(c,0.4)
		hits.append(had-foe.hp)
	check(hits[0]>0 and hits[1]>0 and hits[2]>hits[0]*1.8,"A combo grows: %s"%str(hits))
	check(me.chain==3 and me.fury>0,"Counted")
	check(foe.at.x>470,"Knocked back")
	# nothing happens until a hand asks for it
	c=ring()
	b=c.battle
	b.fighters[1].delay=99.0
	b.take_hand()
	run(c,1.5)
	check(b.fighters[1].hp==300,"His hands are yours")
	b.fighters[0].at=Vector2(400,520)
	b.steer=Vector2(-1,0)
	run(c,0.6)
	check(b.fighters[0].at.x<330,"Walks")
	b.steer=Vector2.ZERO
	# taking a blow, blocking it, and blocking it in time
	var lost: Array=[]
	for way in ["open","block","parry","dodge"]:
		c=ring()
		b=c.battle
		me=b.fighters[0]
		foe=b.fighters[1]
		me.hp=100
		b.take_hand()
		b.attack(c,foe,me,b.STYLE[17],[])
		if way=="block": b.block(true)
		while foe.has("blow"):
			var left: float=foe.wind-(foe.len-foe.swing)
			if way=="parry" and left<0.1 and not b.guarding: b.block(true)
			if way=="dodge" and left<0.1 and b.roll<=0:
				b.steer=Vector2(-1,0)
				b.command(c,"Dodge")
			b.step(c,1.0/30)
		lost.append(100-me.hp)
		if way=="parry": check(foe.stun>0.5,"The attacker is dazed")
	check(lost[0]>lost[1] and lost[1]>0 and lost[2]==0 and lost[3]==0,"Open, block, parry, dodge: %s"%str(lost))
	# the ground can be left in time
	for leave in [false,true]:
		c=ring(18)
		b=c.battle
		me=b.fighters[0]
		me.hp=100
		b.take_hand()
		b.attack(c,b.fighters[1],me,b.STYLE[18],[])
		check(b.fighters[1].zones.size()==1,"The ground warns")
		if leave: b.steer=Vector2(-1,0)
		run(c,1.0)
		check((me.hp==100)==leave,"The club lands %s"%leave)
	# fire goes back where it came from
	c=ring(22)
	b=c.battle
	me=b.fighters[0]
	foe=b.fighters[1]
	foe.at=Vector2(800,520)
	foe.delay=99.0
	b.missiles.append({"from":Vector2(440,485),"to":me.id,"damage":12,"magic":true,"start":Vector2(800,478),"by":foe.id})
	b.block(true)
	run(c,0.12)
	check(me.hp==me.max or me.hp>=c.player.hp,"No harm")
	b.guarding=false
	run(c,1.2)
	check(foe.hp<300,"Returned")
	# fury
	c=ring(17,4)
	b=c.battle
	for i in 4: b.fighters[1+i].delay=99.0
	b.fighters[0]["fury"]=100.0
	b.command(c,"Strike")
	run(c,0.5)
	check(b.fighters.slice(1).all(func(f):return f.hp<300) and b.fighters[0].fury<100,"Royal fury reaches everybody")
	# saved in the middle, with everything new in it
	DirAccess.make_dir_recursive_absolute("user://battle_test")
	var store=load("res://archive.gd").new("user://battle_test")
	c.battle.command(c,"Strike")
	c.battle.step(c,1.0/30)
	check(store.save(c,0),"Saved in mid-swing")
	var twin=store.restore(0,false)
	check(twin!=null and twin.battle.fighters==c.battle.fighters,"And opened again")
	# every kind of land and creature ends by itself, and nobody leaves the field
	for place in range(1,20):
		for mission in ["Explore","Boss"]:
			c=Campaign.new()
			c.start(500+place,"Kingdom","Leaf",0)
			c.world.place=place
			c.world.regions[place].depth=2 if mission=="Boss" else place%3
			c.battle.begin(c,mission)
			var inside:=true
			for i in 4600:
				if not c.battle.active: break
				c.battle.step(c,1.0/30)
				for f in c.battle.fighters:
					if not f.at.is_finite() or f.at.x<40 or f.at.x>1230 or f.at.y<c.battle.TOP-1 or f.at.y>c.battle.LOW+1: inside=false
			check(not c.battle.active and inside,"%s at %d"%[mission,place])
	for file in DirAccess.get_files_at("user://battle_test"): DirAccess.remove_absolute("user://battle_test/"+file)
	print("Battle checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
