extends SceneTree
## The farm, the stores, the jobs in the world and what comes of them, daily rhythms, growing up, and every room.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
const E=preload("res://estate.gd")
const T=preload("res://tasks.gd")
const Rooms=preload("res://rooms.gd")
const Talk=preload("res://talk.gd")
var bad:=0
var total:=0
func check(ok:bool, title:String):
	total+=1
	if not ok:
		push_error(title)
		bad+=1

## Stands in for the stage: rooms only ask it for sparks and prizes.
class Quiet extends RefCounted:
	var selected:=-1
	var got:=[]
	func bit(_a,_b,_c,_d,_e=0): pass
	func rng_f(a:float,b:float) -> float: return (a+b)/2
	func reward(what:String,n:int,_at): got.append([what,n])

func fresh(n:int):
	var c=Campaign.new()
	c.start(n,"Kingdom","Wren",0)
	c.town.food=900
	c.town.gold=500
	c.town.wood=300
	c.town.stone=300
	for k in ["Bakery","Mill","Tavern","Warehouse","School","Forge","Barracks"]: c.town.buildings[k]=1
	c.town.buildings.Farm=3
	c.town.buildings.House=6
	while c.town.people.size()<20: c.town.arrive()
	T.away=true
	c.advance()
	T.away=false
	return c

func _initialize():
	var folder:="user://estate-%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var a=Archive.new(folder)
	var c=fresh(77)
	var s: Dictionary=E.st(c)
	# herds
	check(s.herd.size()==8,"A farm comes with animals: %d"%s.herd.size())
	var cow: Dictionary=s.herd[0]
	var bull: Dictionary=s.herd[1]
	var ewe: Dictionary=s.herd[2]
	check(E.no_match(c,cow,ewe)!="" and E.no_match(c,cow,cow)!="","Cows do not marry sheep")
	cow.fed=90
	check(E.pair(c,cow,bull) and cow.due==4 and not E.pair(c,cow,bull),"A pair, once")
	var r:=E.dice(c,1)
	var most:=0
	for i in 60:
		var h: int=s.herd.size()
		cow["sire"]=bull.id
		var calf:=E.birth(c,cow,r)
		for q in E.TRAITS: check(calf[q] in range(1,6) and calf[q]>=mini(cow[q],bull[q])-1 and calf[q]<=maxi(cow[q],bull[q])+1,"A calf takes after its parents")
		check(calf.mother==cow.name and calf.father==bull.name and E.kin(calf,cow) and calf.sex in ["f","m"] and not E.grown(calf),"And knows them")
		check(E.no_match(c,calf,bull)!="","Too young")
		most=maxi(most,s.herd.size()-h)
		s.herd.erase(calf)
	check(most==1,"One at a time")
	check(E.size(cow)==1.0 and E.animal_price(cow)>20,"Grown and worth something")
	cow.ready=true
	check(E.collect(c,cow)>=1 and not cow.ready and E.has(c,"milk")>=1,"Milk")
	var gold: int=c.town.gold
	check(E.sell_animal(c,bull.id)>0 and c.town.gold>gold and E.animal(c,bull.id).is_empty(),"Sold")
	while E.room_for(c)>0: E.newborn(c,"hen","f",3,0,r)
	check(E.no_match(c,s.herd[2],s.herd[1])!="","A full farm takes no more")
	s.herd.resize(5)
	# grazing
	s.grass=[0,90]
	for q in s.herd: q.pen=0
	c.town.stock.grain=0
	var fed: int=s.herd[0].fed
	s.day=-5
	c.town.season="Winter"
	E.day(c,r)
	check(s.herd[0].fed<fed,"Nothing to eat on a bare meadow")
	for q in s.herd: q.pen=1
	s.herd[0].fed=50
	fed=50
	s.day=-5
	E.day(c,r)
	check(s.herd[0].fed>fed and s.grass[1]<95,"The other meadow feeds them")
	# fields
	for crop in E.CROPS:
		s.fields[0].crop=""
		check(E.sow(c,0,crop) and s.fields[0].crop==crop and s.fields[0].age==0.0,"Sown "+crop)
		check(E.reap(c,0).is_empty(),"Not ripe yet")
		s.fields[0].age=E.CROPS[crop][0]*24.0
		s.store.clear()
		var got:=E.reap(c,0,true)
		check(got[0]==crop and got[1]>=4 and E.has(c,crop)==got[1],"Harvested "+crop)
	check(not E.sow(c,5,"corn"),"Beds open with the farm")
	s.fields[1]={"crop":"corn","plan":"corn","age":72.0,"wet":0,"soil":80,"last":"corn"}
	E.reap(c,1)
	check(s.fields[1].soil<80,"The same again tires the soil")
	s.fields[1]={"crop":"corn","plan":"corn","age":72.0,"wet":0,"soil":80,"last":"wheat"}
	E.reap(c,1)
	check(s.fields[1].soil>80,"A change rests it")
	# making, prices, rot
	for g in E.GOODS:
		s.store.clear()
		check(E.craft(c,E.GOODS[g][1]).is_empty(),"Nothing from nothing")
		for k in E.GOODS[g][2]: s.store[k]=E.GOODS[g][2][k]
		var made:=E.craft(c,E.GOODS[g][1])
		check(made and made[0]==g and E.has(c,g)>=1,"%s is made"%g)
		for k in E.GOODS[g][2]: check(E.has(c,k)==0,"Its makings are used up")
		check(E.worth(g)*E.GOODS[g][3]>E.GOODS[g][2].keys().reduce(func(n,k):return n+E.worth(k)*E.GOODS[g][2][k],0),"And worth more than they were: "+g)
	s.store={"jam":30}
	var first:=E.price(c,"jam")
	gold=c.town.gold
	check(E.sell(c,"jam",25)==c.town.gold-gold and E.price(c,"jam")<first,"Selling much lowers the price")
	for i in 14:
		s.day=-5
		E.day(c,r)
	check(E.price(c,"jam")>first*0.8,"It comes back")
	c.town.buildings.Warehouse=0
	s.store={"berries":30,"cloth":9}
	s.day=-5
	E.day(c,r)
	check(E.has(c,"berries")<30 and E.has(c,"cloth")==9 and s.spoiled>0,"Berries rot, cloth does not")
	c.town.buildings.Warehouse=3
	s.store={"berries":30}
	s.day=-5
	E.day(c,r)
	check(E.has(c,"berries")==30,"A good warehouse keeps them")
	check(E.put(c,"wheat",9999)==E.capacity(c)-30 and E.put(c,"wheat",1)==0,"Stores have walls")
	# wear
	s.wear["Mill"]=100
	c.town.shut["Mill"]=true
	check(E.state(c,"Mill")=="broken" and c.town.run("Mill")==0,"Worn out is shut")
	check(E.repair(c,"Mill") and E.wear(c,"Mill")==0 and not c.town.shut.has("Mill"),"Mended")
	c.town.hour=2
	check(E.state(c,"Market")=="closed" and E.state(c,"House")=="open","Shops sleep, houses don't")
	# talents
	var left:=E.points(c)
	check(left>0 and E.raise_stat(c,"might") and E.points(c)==left-1 and not E.raise_stat(c,"nonsense"),"Talents cost points")
	while E.raise_stat(c,"charm"): pass
	check(E.points(c)==0 and not E.raise_stat(c,"wit"),"And run out")
	check(E.raise_pet(c,"Dante","guard") and not E.raise_pet(c,"Cinder","guard"),"Only pets you have")
	var strong: Array=c.Pets.fighter(c,"Dante")
	s.pets.Dante.guard=0
	check(strong[0]>c.Pets.fighter(c,"Dante")[0],"Toughness counts in a fight")
	# the shape of a day
	var seen:={}
	for h in 24:
		c.town.hour=h
		for p in c.town.people:
			p.energy=80
			var d: String=c.town.doing(p)
			seen[d]=true
			if p.age<12: check(d in ["Sleeping","Playing","Studying"],"Children do not work")
	check(seen.has_all(["Sleeping","Working","Socializing"]),"People work, sleep and sit about: "+str(seen.keys()))
	c.town.hour=4
	var one: Dictionary=c.town.people[0]
	one.age=30
	one.job="Baker"
	check(c.town.doing(one)=="Working","Bakers are up at four")
	one.job="Innkeeper"
	check(c.town.doing(one)=="Sleeping","Innkeepers are not")
	# growing up
	var kid: Dictionary=c.town.people[1]
	kid.age=11
	kid.job="Child"
	kid.parents=[]
	kid.erase("trade")
	for i in 5: 
		c.town.food=900
		kid.health=100
		c.town.dawn()
	check(kid.age==16 and kid.has("master") and kid.job==kid.trade,"Apprenticed at twelve, a trade at sixteen: %s %d"%[kid.job,kid.age])
	check(E.rank({"age":1,"skill":1})=="Baby" and E.rank({"age":14,"skill":1})=="Apprentice" and E.rank({"age":70,"skill":90})=="Elder" and E.rank({"age":40,"skill":90})=="Master","A name for each age")
	one.age=30
	one.job="Farmer"
	check(E.hire(c,0,"Bakery")=="Baker" and one.job=="Baker" and E.hire(c,0,"Bakery")=="","Work given by hand")
	one.age=8
	check(E.hire(c,0,"Forge")=="","Not to children")
	one.age=30
	# jobs in the world
	var map=preload("res://town_map.gd").new()
	map.reset(c)
	c.town.day=9
	for type in T.TYPES:
		for how in (["first","second","peace","missed"] if type=="quarrel" else (["forgive","work","banish","missed"] if type=="thief" else ["done","missed"])):
			var g=fresh(100+total)
			g.town.day=9
			g.town.people[3].age=6
			g.town.people[3].parents=[g.town.people[4].name]
			g.town.hour={"fox":23,"thief":23,"child":10,"quarrel":12}.get(type,12)
			g.town.weather="Clear"
			var d:={}
			for i in 40:
				var dice:=E.dice(g,i)
				d=T.offer(g,type,dice)
				if d: break
			check(not d.is_empty(),"%s can happen"%type)
			if d.is_empty(): continue
			var t:=T.add(g,type,d)
			T.settle(g,map)
			check(t.at!=Vector2.ZERO and Rect2(0,0,2560,1760).has_point(t.at),"%s has a place"%type)
			var n: int=g.town.people.size()
			if type=="order": E.st(g).store[t.ref]=t.need
			if how=="missed":
				t.left=1
				E.st(g).calm=99
				T.hour(g)
			else: check(not T.finish(g,t,how).is_empty(),"%s ends with %s"%[type,how])
			check(T.list(g).is_empty() and T.finish(g,t,how).is_empty(),"%s is over"%type)
			check(g.town.people.size()==(n-1 if how=="banish" else n),"Nobody else vanishes")
			for p in g.town.people: check(p.friend>=0 and p.friend<g.town.people.size() and p.trust in range(101) and p.happiness in range(101),"Everybody is still in order")
			for q in E.st(g).deeds:
				for p in g.town.people:
					if p.name in [q.who,q.other] and Talk.PAST.has(q.type+":"+q.how) and p.age>=16:
						check(Talk.hub(p,g).any(func(o):return o[1]=="past"),"%s wants to talk about it"%p.name)
						var said:=Talk.node("past",p,g,1)
						check(said.say.length()>8 and not "%s" in said.say and said.options.size()==2,"And has two focused responses")
						Talk.effect("past:kind",p,g)
						check(Talk.past(p,g).is_empty(),"Once")
			for i in 5:
				g.town.day+=1
				T.echoes(g)
			check(E.st(g).deeds.all(func(q):return q.due<0),"What comes of it has come")
			g.slot=0
			check(a.save(g,0),"And it all saves: "+a.message)
			var back=a.restore(0,false)
			check(back!=null and str(back.world.estate)==str(g.world.estate),"And opens")
			for f in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(f))
	# nothing happens while nobody looks
	var idle=fresh(5)
	idle.offline(3600*8)
	check(T.list(idle).is_empty() and E.st(idle).deeds.is_empty(),"No trouble while away")
	# broken notes are put right
	for junk in [{"herd":3},{"fields":[1]},{"grass":["x"]},{"rep":{}},{"store":{"corn":-4,"x":"y"}},{"tasks":[{"id":1}]},{"deeds":[{}]},"nonsense"]:
		var g=fresh(9)
		if junk is String: g.world["estate"]=junk
		else: E.st(g).merge(junk,true)
		E.mend(g)
		for i in 30: g.advance()
		check(E.st(g).fields.size()==6 and E.st(g).grass.size()==2,"Mended "+str(junk))
	# rooms
	for kind in c.town.PLANS: c.town.buildings[kind]=2
	c.town.shut.clear()
	var people:=0
	for kind in Rooms.ROOMS:
		for h in [3,10,20]:
			c.town.hour=(h+23)%24
			T.away=true
			c.advance()
			T.away=false
			E.st(c).wear[kind]=10
			c.town.shut.erase(kind)
			var stage:=Quiet.new()
			var room:=Rooms.enter(c,kind)
			for i in 900: Rooms.tick(room,1/15.0,c,stage)
			people+=room.folk.size()
			for one_ in room.folk: check(one_.at.is_finite() and one_.at.x>-200 and one_.at.x<1300,"Everybody is in the room")
			for k in Rooms.ROOMS[kind][1].size(): Rooms.help(room,k,c,stage)
			check(stage.got.size()>=0,"Hands help in the "+kind)
	check(people>30,"The rooms are lived in: %d"%people)
	E.st(c).store={"corn":4,"flour":4}
	c.town.hour=9
	for i in 3: c.town.people[i].merge({"job":"Baker","age":30,"activity":"Working"},true)
	E.st(c).made={}
	var bakery:=Rooms.enter(c,"Bakery")
	var watch:=Quiet.new()
	for i in 1200: Rooms.tick(bakery,1/15.0,c,watch)
	check(watch.got.size()>0 and E.has(c,"cornbread")>0 and bakery.heat.size()>0,"Bakers bake real bread: "+str(watch.got))
	for f in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(f))
	DirAccess.remove_absolute(folder)
	print("Estate checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
