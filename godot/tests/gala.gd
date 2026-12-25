extends SceneTree
## Festivals, weddings, storms, sieges, the three neighbors' story and the animals' own lives, by the rules alone.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
const Saga=preload("res://saga.gd")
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
	for k in ["House","Farm","Market","Church","Tavern","Bakery","School","Barracks"]: c.town.buildings[k]=3
	for i in 12: c.town.arrive()
	c.town.food=900
	c.town.gold=400
	return c

func through(c, what:String):
	var a=Archive.new("user://gala%d-%d"%[Time.get_ticks_usec(),OS.get_process_id()])
	DirAccess.make_dir_recursive_absolute(a.folder)
	c.slot=-1
	c.protected=false
	check(a.save(c,0),what+" saves: "+a.message)
	var back=a.restore(0,false)
	check(back!=null,what+" opens")
	return back

func fight(c):
	var n:=0
	c.battle.command(c,"Auto")
	while c.battle.active and n<9000:
		c.battle.step(c,1.0/30)
		c.battle.events.clear()
		n+=1
	check(not c.battle.active,"The fight ends")

func _init():
	var c=fresh()
	var M=c.Moments
	var seen:={}
	var map=load("res://town_map.gd").new()
	map.reset(c)
	# a whole year, hour by hour, with the people walking to where things happen
	for h in 24*12:
		c.town.food=900
		c.advance()
		var k: String=M.kind(c)
		if k!="" and not seen.has(k+str(M.now(c).ref)):
			seen[k+str(M.now(c).ref)]=true
			check(M.title(c)!="" and not M.choices(c).is_empty(),"%s has a name and something to do"%k)
			c=through(c,"During "+k)
			for i in 90: map.tick(0.1,c,1.0,-1,Vector2(-9999,0))
			check(map.folk.size()==c.town.people.size(),"Everybody is somewhere")
			if k=="festival":
				var near:=0
				for f in map.folk:
					var to: Vector2=f.path[-1] if f.path.size() else f.at
					if to.distance_to(M.SQUARE)<330: near+=1
				check(near>map.folk.size()/2,"Most of the town comes to %s (%d of %d)"%[M.title(c),near,map.folk.size()])
			if k=="storm":
				for d in M.now(c).drifts.duplicate(true):
					for i in 4: M.shovel(c,d[0])
				check(M.now(c).drifts.all(func(q):return q[1]==0) and c.Loot.held(c,"heal")>0,"Roofs cleared")
			for q in M.choices(c):
				if q[2] in ["play","fight"]: continue
				check(M.act(c,q[2])!="","%s: %s"%[k,q[1]])
			if k in ["festival","wedding"]:
				check(M.played(c,0.9)!="" and M.played(c,0.9)=="","One dance each")
				check(M.choices(c).is_empty(),"Nothing left to do")
	check(["festivalSpring","festivalSummer","festivalAutumn","festivalWinter"].all(func(k):return seen.has(k)),"Four festivals in a year: %s"%[seen.keys()])
	check(seen.has("storm"),"One storm in winter")
	# a wedding
	c=fresh()
	c.town.vows.append([c.town.people[2].name,c.town.people[3].name])
	c.town.day=2
	c.town.hour=11
	for i in 5:
		c.advance()
		if M.kind(c)=="wedding": break
	check(M.kind(c)=="wedding","A wedding in the afternoon")
	check(M.calls(c,2,c.town.people[2],c.town.rng).pose in ["Talking","Embrace"] or c.town.people[2].activity=="Sleeping","The couple stands at the arch")
	check(M.act(c,"gift")!="" and c.town.people[2].wealth>=10,"A purse for the couple")
	# sieges, every way
	for way in ["pay","talk","wait","strong","fight"]:
		c=fresh()
		c.town.day=11
		c.town.hour=7
		c.realms.army=5 if way!="strong" else 90
		c.world.army["Infantry"]=c.realms.army
		c.town.gold=900
		c.player.level=9
		c.realms.realms[2].pact="War"
		c.realms.realms[2].army=30
		c.advance()
		check(M.kind(c)=="siege","Tents at the gate")
		c=through(c,"A siege")
		match way:
			"pay": check(M.act(c,"pay")!="" and M.kind(c)=="" and c.realms.realms[2].pact=="Neutral","Paid off")
			"talk": check(M.act(c,"talk")!="" and (M.kind(c)=="" or M.choices(c).size()==3) and M.act(c,"talk")=="","Talked once")
			"wait","strong":
				var food: int=c.town.food
				for i in 31: c.advance()
				check(M.kind(c)=="","It is over")
				check((c.town.chronicle.any(func(l):return "broke in" in l))==(way=="wait"),"Strength decides (%s)"%way)
			"fight":
				c.world.trial=0
				c.battle.begin(c,"Raid")
				check(c.battle.fighters.filter(func(f):return f.side==1).size()>=4,"They are many")
				c=through(c,"A battle at the gate")
				fight(c)
				check(M.kind(c)=="","No tents after the battle")
	# the three neighbors
	for how in 3:
		c=fresh()
		c.world["saga"]={"done":["watchman","toll","fight1"],"day":3,"ending":""}
		Saga.st(c)
		c.town.day=12
		c.town.hour=10
		var told:=0
		for i in 60:
			var id: String=Saga.due(c)
			if not id.begins_with("t_"):
				if id!="": Saga.close(c,id,{})
				c.town.day+=1
				c.player.hp=120
				if c.Tales.st(c).ending!="" and told>3 and c.Tales.did(c,"white3"): break
				continue
			var s:=Saga.scene(c,id)
			told+=1
			check(not s.is_empty() and s.say.size()>0,"Scene "+id)
			for l in s.say: check(c.Tales.WHO.has(l[0]) or Saga.WHO.has(l[0]) or l[0]=="me","Somebody speaks in "+id)
			for q in s.cast: check(q[0]=="me" or Saga.face(q[0])>=0 and Saga.called(c,q[0])!="","Somebody stands in "+id)
			for l in s.say: check(l[1].length()<330,"Fits the box: "+l[1].left(30))
			var answer:={}
			if s.answers:
				var n: int=mini(how,s.answers.size()-1) if id=="t_white2won" else (0 if how==2 else how%s.answers.size())
				if id=="t_white2won" and how==2: check(not s.answers[2][1].has("locked"),"The kind way is open")
				if id=="t_white2won" and how==0: n=0
				if id=="t_ash3" and how<2: n=1
				answer=s.answers[n][1]
				c.town.wood=200
				check(Saga.affords(c,answer),"Can answer in "+id)
			var next:=Saga.close(c,id,answer)
			if next=="tale":
				c.battle.begin(c,"Tale")
				check(c.battle.fighters.any(func(f):return f.role=="boss"),"Somebody stands in the way")
				if told==2: c=through(c,"A tale in a fight")
				c.battle.finish(c,not (told==2 and how==1))          # once, lose
				check(Saga.due(c).begins_with("t_") and Saga.due(c).ends_with("lost" if told==2 and how==1 else "won"),"The story goes on: "+Saga.due(c))
			if told==5: c=through(c,"Between two tales")
		check(c.Tales.did(c,"white3") and c.Tales.st(c).ending==["break","home","father"][how],"Ending %d: %s after %d scenes"%[how,c.Tales.st(c).ending,told])
		check(Saga.scene(c,"t_white3").say.size()>3,"The last scene can be told")
		if how==2: check(c.realms.realms[2].pact=="Alliance","Varek is a friend")
		through(c,"After the tales")
	# the animals
	c=fresh()
	var K=c.Kennel
	c.player.bond=0
	check(not K.teach(c,"Dante","Sit",1.0),"Not before he trusts you")
	c.player.bond=100
	for t in K.TRICKS:
		check(K.next(c,"Dante")==t,"In order")
		check(not K.teach(c,"Dante",t,0.3) and K.teach(c,"Dante",t,0.9),"Learns "+t)
	check(K.show(c,"Dante")>0 and K.show(c,"Dante")==-1,"One show a day")
	c.town.gold=9999
	for item in K.WARDROBE:
		check(K.buy(c,item)==(item!="Hero medal"),"Buys "+item)
		check(K.put_on(c,"Dante",item)==(item!="Hero medal"),"Wears "+item)
	check(K.worn(c,"Dante").size()==2,"A hat and something round the neck")
	c.Pets.book(c).Dante.xp=5000
	for id in K.TRIPS:
		check(K.send(c,"Dante",id) and K.away(c,"Dante") and not K.send(c,"Dante","fox"),"Off to "+id)
		c=through(c,"While he is away")
		for i in K.TRIPS[id][1]+1: c.advance()
		check(not K.away(c,"Dante"),"Back from "+id)
	check(K.buy(c,"Hero medal"),"A medal after three adventures")
	c.player.loyalty=90
	c.battle.begin(c,"Patrol")
	var dog: Dictionary=c.battle.fighters[1]
	check(c.battle.fighters.any(func(f):return f.side==1 and f.get("stun",0)>0),"A bark to begin with")
	c.battle.wound(dog,999)
	check(dog.hp>0,"Only playing")
	c.battle.wound(dog,999)
	check(dog.hp==0,"Not twice")
	for broken in [{"owned":["Moon"]},{"pets":{"Dante":{}}},3]: check(not K.valid(broken),"Bad kennel refused")
	for broken in [{"now":{"kind":"flood"}},{"pairs":[1]},{"x":1}]: check(not M.valid(broken),"Bad moments refused")
	for broken in [{"done":[3]},{"queue":"moon"}]: check(not c.Tales.valid(broken),"Bad tales refused")
	print("Gala passed: ",good,"  failed: ",bad)
	quit(int(bad>0))
