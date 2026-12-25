extends SceneTree
## Loot, great works and hero duels, by the rules alone.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
var good:=0
var bad:=0
func check(ok:bool, what:String):
	if ok: good+=1
	else:
		bad+=1
		print("FAILED ",what)

func fresh() -> Object:
	var c=Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	for i in 6: c.town.arrive()
	return c

func through(c, what:String):
	var a=Archive.new("user://vault%d-%d"%[Time.get_ticks_usec(),OS.get_process_id()])
	DirAccess.make_dir_recursive_absolute(a.folder)
	c.slot=-1
	check(a.save(c,0),what+" saves: "+a.message)
	var back=a.restore(0,false)
	check(back!=null,what+" opens")
	return back

## Plays a duel with simple thumbs: walk up, strike, step out of marked ground, block late.
func fight(c, who:int, monster:String, clever:=true) -> bool:
	c.combat.enemy=monster
	var b=c.battle
	b.begin(c,"Duel",who)
	var form: Array=b.Champion.form(b,c)
	var n:=0
	while b.active and n<6000:
		n+=1
		var me: Dictionary=b.fighters[0]
		var foe: Dictionary=b.nearest(me)
		b.steer=Vector2.ZERO
		b.guarding=false
		if foe and clever:
			b.take_hand()
			var gap: Vector2=foe.at-me.at
			var want:=84.0 if form[0]=="blade" else 330.0
			if gap.length()>want+20: b.steer=gap.normalized()
			elif form[0]!="blade" and gap.length()<200: b.steer=-gap.normalized()
			if n%7==0 and gap.length()<(120.0 if form[0]=="blade" else 640.0): b.command(c,"Strike")
			var skills: Array=b.Champion.moves(b.Champion.hero(b,c))
			if b.cooldown<=0 and n%40==0: b.command(c,"Skill "+skills[(n/40)%skills.size()])
			for f in b.fighters:
				if f.side!=1 or f.hp<=0: continue
				if f.has("zones") and b.inside(f.zones,me.at): b.steer=Vector2(-1,0.4); b.command(c,"Dodge")
				elif f.has("blow") and f.wind-(f.len-f.swing)<0.12 and f.reach<=100 and n%2: b.block(true)
		b.step(c,1.0/30)
		b.events.clear()
	check(not b.active,"%s against %s ends"%[c.heroes.roster[who]["class"],monster])
	return b.result.begins_with("Victory")

func _init():
	seed(7)
	var c=fresh()
	var L=c.Loot
	# potions
	for k in c.town.stock: c.town.stock[k]=30
	for key in L.POTIONS:
		check(L.brew(c,key) and L.held(c,key)==1,"Brews "+key)
	c.town.stock.herbs=0
	check(not L.brew(c,"heal") and L.held(c,"heal")==1,"Nothing from nothing")
	c.battle.begin(c,"Patrol")
	c.battle.fighters[0].hp=30
	check(c.battle.command(c,"Potion heal") and c.battle.fighters[0].hp==90 and L.held(c,"heal")==0,"A tonic mends 60")
	check(not c.battle.command(c,"Potion fury"),"One sip at a time")
	c.battle.sip=0
	check(c.battle.command(c,"Potion fury") and c.battle.fighters[0].fury==100,"Pepper brew")
	c.battle.sip=0
	var before: int=c.battle.fighters.filter(func(f):return f.side==1)[0].hp
	check(c.battle.command(c,"Potion fire") and c.battle.fighters.filter(func(f):return f.side==1)[0].hp<before,"Fire flask")
	check(not c.battle.command(c,"Potion nothing"),"No such potion")
	c=through(c,"A fight with potions")
	check(c.battle.active and c.battle.fighters[0].fury==100,"The fight goes on")
	c.battle.finish(c,true)
	# chests
	var weapons:=0
	for i in 20:
		L.fill(c,c.town.rng)
		if i==3:
			c=through(c,"A closed chest")
			check(not L.st(c).chest.is_empty(),"The chest is still there")
		var gold: int=c.town.gold
		var got: Dictionary=L.open(c)
		check(c.town.gold==gold+got.gold and L.open(c).is_empty(),"A chest opens once")
		if got.weapon!="":
			weapons+=1
			check(c.equip(got.weapon) and c.player.gear[0]==got.weapon,"Takes "+got.weapon)
	check(weapons==L.WEAPONS.size() and L.st(c).charms.size()==L.CHARMS.size(),"In the end everything is found, once each")
	check(L.st(c).worn.size()==2,"Two charms at a time")
	L.wear(c,"Stout heart")
	if not L.wears(c,"Stout heart"): L.wear(c,"Stout heart")
	c.player.hp=120
	c.battle.begin(c,"Patrol")
	check(c.battle.fighters[0].max==150,"Stout heart")
	c.battle.finish(c,false)
	check(c.player.hp==120,"Health never leaves the fight above full")
	for w in L.WEAPONS:              # every blade in a whole fight
		c.player.gear[0]=w
		c.player.hp=120
		c.battle.begin(c,"Patrol")
		var n:=0
		while c.battle.active and n<5000:
			c.battle.take_hand()
			var foe: Dictionary=c.battle.nearest(c.battle.fighters[0])
			c.battle.steer=(foe.at-c.battle.fighters[0].at).normalized() if foe and foe.at.distance_to(c.battle.fighters[0].at)>70 else Vector2.ZERO
			if n%6==0: c.battle.command(c,"Strike")
			c.battle.step(c,1.0/30)
			c.battle.events.clear()
			n+=1
		check(not c.battle.active,"A fight with "+w)
	c=through(c,"A full satchel")
	# a warden pays
	c.world.place=1
	c.world.regions[1].depth=2
	c.battle.begin(c,"Boss")
	c.battle.finish(c,true)
	check(not L.st(c).chest.is_empty(),"A warden leaves a chest")
	c.world.place=0

	# great works
	c=fresh()
	var W=c.Wonders
	c.town.buildings["Town hall"]=1
	c.town.wood=0; c.town.stone=0; c.town.gold=0
	check(W.give(c,"Cathedral")==0,"Nothing to give")
	c.town.wood=100
	check(W.give(c,"Cathedral")==1 and c.town.wood==0 and W.stage(c,"Cathedral")==0,"A first cartload")
	c=through(c,"A half-paid cathedral")
	check(W.put(c,"Cathedral")[0]==100,"The cartload is remembered")
	for kind in W.ORDER:
		for part in 3:
			var cost: Array=W.cost(kind,part)
			c.town.wood=9000; c.town.stone=9000; c.town.gold=9000
			var gave: Array=W.put(c,kind).duplicate()
			check(W.give(c,kind)==2 and W.stage(c,kind)==part+1,"%s part %d"%[kind,part+1])
			check(c.town.wood==9000-cost[0]+gave[0] and c.town.stone==9000-cost[1]+gave[1] and c.town.gold==9000-cost[2]+gave[2],"The exact price")
			check(W.give(c,kind)==0,"The builders rest, or are done")
			c.town.day+=1
	check(c.town.walled and W.guard(c)==6,"The wall counts")
	c=through(c,"Five great works")
	check(c.town.walled,"The wall still stands after opening")
	c.town.gold=0
	W.dawn(c)
	check(c.town.gold==60,"Ships and visitors pay")
	var map=load("res://town_map.gd").new()
	map.settle(c)
	check(map.cleared.size()>0,"Trees made room")
	for kind in ["Cathedral","Lighthouse harbor","Observatory","Colossus"]:
		var way: PackedVector2Array=map.path(map.FIRE,W.PLACE[kind][0]+Vector2(0,40))
		check(way.size()>1 and way[-1].distance_to(W.PLACE[kind][0]+Vector2(0,40))<70,"People can walk to the "+kind)
	var gate: PackedVector2Array=map.path(map.FIRE,Vector2(1280,1650))
	check(gate.size()>1,"The gate is open")
	for broken in [{"Moon":{}},{"Cathedral":{"stage":9,"put":[0,0,0],"day":0}},{"Cathedral":{"stage":1,"put":[0,-1,0],"day":0}},3]: check(not W.valid(broken),"Bad works are refused")
	for broken in [{"charms":["Moon"]},{"potions":{"heal":-1}},{"chest":{"gold":1}},[]]: check(not L.valid(broken),"Bad loot is refused")

	# duels: every trade, every monster
	var score:={}
	for job in load("res://heroes.gd").CLASSES:
		for monster in c.combat.MONSTERS:
			c=fresh()
			c.town.gold=500
			c.heroes.recruit(job,c.town)
			var h: Dictionary=c.heroes.roster[0]
			h.level={"Forest wolf":1,"Crypt skeleton":2,"Orc captain":3,"Cave troll":4,"Stone gargoyle":5,"Young dragon":7}[monster]
			h.skills=c.heroes.CLASSES[job].slice(0,mini(3,h.level))
			var hp: int=c.player.hp
			var won:=fight(c,0,monster)
			score[monster]=score.get(monster,0)+int(won)
			score[job]=score.get(job,0)+int(won)
			check(c.player.hp==hp,"The ruler is not hurt by it")
			check(h.hp>0 and h.fate=="Active","Nobody dies in a duel")
			check(not won or h.xp>0 or h.level>1,"Winning teaches")
	print("DUELS WON ",score)
	c=fresh()
	c.town.gold=500
	c.heroes.recruit("Mage",c.town)
	c.combat.enemy="Cave troll"
	c.battle.begin(c,"Duel",0)
	for i in 90: c.battle.step(c,1.0/30)
	c.battle.events.clear()
	c=through(c,"A duel half way")
	check(c.battle.active and c.battle.Champion.hero(c.battle,c)["class"]=="Mage","The duel goes on")
	check(not c.battle.command(c,"Starfall") and not c.battle.command(c,"Potion heal"),"The ruler's things stay at home")
	for i in 60: c.battle.step(c,1.0/30)
	print("Vault passed: ",good,"  failed: ",bad)
	quit(int(bad>0))
