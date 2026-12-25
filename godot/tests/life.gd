extends SceneTree
## Rank and clothes, companions, conversations, the overhead town and the ground in battle.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
const Talk=preload("res://talk.gd")
const R=preload("res://romance.gd")
var bad:=0
var total:=0
func check(ok:bool, title:String):
	total+=1
	if not ok:
		push_error(title)
		bad+=1

func _initialize():
	var folder:="user://life-%d"%OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(folder)
	var a=Archive.new(folder)
	var c=Campaign.new()
	c.start(77,"Kingdom","Wren",0,false,true)
	check(c.title()=="Peasant" and c.player.gear==["Walking stick","Patched shirt"],"Starts as a peasant")
	check(not c.equip("Mail") and not c.equip("Royal robes") and not c.equip("Sunbreaker"),"Cannot wear what you do not have")
	c.town.wood=200
	c.town.stone=200
	c.town.food=200
	c.town.construct("House")
	for i in 4: c.advance()
	check(c.title()=="Settler","Settler with a roof")
	c.town.construct("Farm")
	for i in 20: c.advance()
	check(c.title()=="Founder" and c.player.gear[1]=="Founder's mantle","Founder dressed for it")
	check(c.Pets.has(c,"Marmalade") and c.world.friend=="Marmalade","A stray cat comes")
	c.town.gold=500
	c.town.stock.iron=20
	c.town.stock.metal=9
	check(c.equip("Mail") and c.player.gear[1]=="Mail" and not c.equip("Plate"),"Plate needs a forge")
	c.town.buildings.Forge=1
	check(c.equip("Plate"),"Plate")
	c.town.buildings.Castle=2
	c.advance()
	check(c.title()=="King" and "Royal robes" in c.player.items and c.player.gear[1]=="Plate","Crowned, armor kept on")
	c.court.state.portrait=1
	check(c.title()=="Queen","Queen")
	# companions
	var P=c.Pets
	check(P.stage(c,"Dante")==0 and P.ability(c,"Dante")[0]=="Bark","Puppy")
	var sizes:=[]
	for i in 40:
		P.train(c,"Dante",40)
		sizes.append(P.SCALE[P.stage(c,"Dante")])
	check(P.stage(c,"Dante")==3 and sizes[0]<sizes[8] and sizes.back()==1.2,"Grows up")
	c.player.bond=100
	check(P.learned(c,"Dante").size()==3 and not P.meet(c,"Dante") and not P.meet(c,"Nobody"),"Learned all")
	P.book(c).Dante.pick=2
	check(P.ability(c,"Dante")[0]=="Howl","Chosen ability")
	for name in P.KINDS:
		P.meet(c,name)
		if name!="Dante": P.book(c)[name].bond=100
	# every ability of every pet works in a fight, and everybody keeps their feet on the ground
	for name in P.KINDS:
		for pick in 3:
			c.world.friend=name if name!="Dante" else ""
			P.book(c)[name].pick=pick
			c.player.hp=120
			c.player.loyalty=90
			c.battle.active=false
			c.battle.begin(c,"Ambush")
			for i in 40: c.battle.step(c,1.0/30)
			var used: bool=c.battle.command(c,"Pet Dante" if name=="Dante" else "Pet friend")
			check(used and not c.battle.pet_ready(c,name),"%s %d"%[name,pick])
			for i in 200:
				c.battle.step(c,1.0/30)
				if not c.battle.active: break
				for f in c.battle.fighters:
					if f.hp>0 and (f.at.y<c.battle.TOP-1 or f.at.y>c.battle.LOW+1 or not f.at.is_finite()):
						check(false,"%s left the ground at %s"%[f.name,f.at])
						break
	c.battle.active=false
	# a dodge faces the enemy, a blow lands after the wind-up
	c.battle.begin(c,"Ambush")
	for i in 90: c.battle.step(c,1.0/30)
	check(c.battle.fighters[0].get("face",1.0)==signf(c.battle.fighters.back().at.x-c.battle.fighters[0].at.x) or not c.battle.active,"Faces the enemy")
	check(a.save(c,0),"Save with pets in battle")
	var copy=a.restore(0,false)
	check(copy!=null and copy.world.pets==c.world.pets and copy.title()==c.title(),"Restored")
	c.battle.active=false
	# conversations: every topic, every tone, every trait and age
	var said:=0
	for i in c.town.people.size():
		var p: Dictionary=c.town.people[i]
		for t in Talk.TAKES:
			p.trait=t
			for age in [7,30]:
				p.age=age
				p.erase("talked")
				p.trust=60
				for option in Talk.hub(p,c):
					if option[1]=="love:hub":
						for o in R.options(p,c): check(o[0].length()>3,"Sweet talk has words")
						continue
					var n:=Talk.node(option[1],p,c,said)
					check(n.say.length()>3 and not "%s" in n.say,"Says something: "+option[1])
					for o in n.options:
						p.erase("talked")
						Talk.effect(o[1],p,c)
						var after:=Talk.node(o[1],p,c,said)
						check(after.say.length()>3 and p.trust in range(101),"Answers: "+o[1])
						said+=1
	var p: Dictionary=c.town.people[0]
	p.erase("talked")
	p.trait="Sarcastic"
	p.age=30
	p.trust=50
	Talk.effect("mood:joke",p,c)
	check(p.trust==57,"A joke lands with the right person")
	Talk.effect("mood:joke",p,c)
	check(p.trust==57,"But only once a day")
	p.erase("talked")
	Talk.effect("mood:firm",p,c)
	check(p.trust==54,"And the wrong tone costs")
	c.town.food=0
	c.town.wood=0
	c.town.stone=0
	c.town.gold=0
	check(Talk.effect("favor:give",p,c)[1]=="broke","Cannot give what you lack")
	# the town
	var map=preload("res://town_map.gd").new()
	map.reset(c)
	for kind in c.town.PLANS:
		check(map.plots.has(kind),"A plot for "+kind)
		check(map.graph.get_point_path(map.ids[map.plots[kind][1]],map.ids.plaza).size()>0,"A road to "+kind)
	c.town.food=900
	for k in c.town.PLANS: c.town.buildings[k]=3
	for i in 60: c.town.arrive()
	for i in 24*20:
		if i%20==0: c.advance()
		map.tick(0.1,c,1.0+i%4,-1,Vector2(1200,1000))
		for f in map.folk:
			if not f.at.is_finite() or not Rect2(-60,-60,2700,1950).has_point(f.at):
				check(false,"Somebody walked off the map")
	check(map.folk.size()==c.town.people.size(),"Everybody is somewhere")
	while c.town.people.size()>3: c.town.people.pop_back()
	map.tick(0.1,c,1,-1,Vector2.ZERO)
	check(map.folk.size()==3,"The departed are gone")
	# every grown figure steps on its own legs, and everybody who holds a weapon can swing it
	var rig: Dictionary=preload("res://rig.gd").FIGURES
	var art=preload("res://art.gd").new()
	for code in art.JOBS.values()+[0,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,32,38,41,42,43,44,45,46,47]:
		check(rig.has(code) and rig[code].legs.size()>=2 and art.frame(code).get_meta("rig")==code,"Figure %d has legs"%code)
	for code in [0,6,11,12,13,14,15,17,18,20,21,23,36,37,38,40,41,42,44,45,46]:
		check(rig[code].arm.size()>=11 and absf(rig[code].arm[8]-rig[code].arm[9])>10,"Figure %d can strike"%code)
	for code in [0,1,4,6,7,8,9,10,11,14,16,24,25,26,28,29,30,31,34,35,37,39,69,73]: check(rig[code].has("head"),"Figure %d turns its head"%code)
	for code in [3,16,24,25,27,31,47,69,73]: check(rig[code].has("tail"),"Figure %d has a tail to wag"%code)
	for kind in art.Move.PARTS: check(kind in art.Move.STILL and art.still(kind)!=art.house(kind),"%s has moving parts"%kind)
	var puppet=preload("res://puppet.gd").new()
	var last:=0.0
	var leap:=0.0
	for i in 201:
		var now: float=puppet.strike(i/200.0)
		leap=maxf(leap,absf(now-last))
		last=now
	check(leap<0.16 and absf(last)<0.02,"A blow has no jumps in it: %.3f"%leap)
	for who in 2:
		for outfit in ["Patched shirt","Wool cloak","Mail","Plate","Dragon coat","Founder's mantle","Royal robes"]:
			check(rig.has(art.outfit(who,outfit).get_meta("rig")),"%s moves"%outfit)
	for kind in art.BUILDINGS: check(art.house(kind)!=null,"%s is painted"%kind)
	# everybody looks like themselves, and children like their parents
	var Looks=preload("res://looks.gd")
	var crowd=Campaign.new()
	crowd.start(9,"Kingdom","Wren",0)
	crowd.town.buildings.House=12
	crowd.town.food=900
	while crowd.town.people.size()<60: crowd.town.arrive()
	var faces:={}
	var names:={}
	for q_ in crowd.town.people:
		faces[str(Looks.genes(q_))]=true
		names[q_.name]=true
		check(Looks.Library.data.humans.figures.has(Looks.of(q_).body) and Looks.Library.data.humans.figures.has(Looks.of(q_).face),q_.name+" has a body")
	check(faces.size()>=58,"%d different looks among 60"%faces.size())
	check(names.size()==60,"No two people share a name")
	var ma: Dictionary=crowd.town.people[10]
	var pa: Dictionary=crowd.town.people[11]
	crowd.town.arrive([ma.name,pa.name])
	var baby: Dictionary=crowd.town.people[-1]
	check(Looks.genes(baby)[2] in [ma.genes[2],pa.genes[2],Looks.HAIR_FOR[baby.genes[1]][0]],"Hair runs in the family")
	check(baby.name.split(" ")[1] in [ma.name.split(" ")[1],pa.name.split(" ")[1]] ,"So does the name")
	# buildings
	var Works=preload("res://works.gd")
	for kind in crowd.town.PLANS:
		check(kind=="Bridge" or kind in art.Move.TIERS and art.stage_of(kind,1)!=art.stage_of(kind,3) and art.stage_of(kind,3)!=art.stage_of(kind,6),kind+" looks better as it grows")
		check(Works.does(kind,1,crowd.town).size()>0 and Works.TALE.has(kind),kind+" explains itself")
	for n in range(1,8): check(map.house_size("Farm",n+1)>=map.house_size("Farm",n),"Farms grow")
	# courting
	crowd.court.state.age=25
	crowd.court.state.spouse=""
	var one:={}
	for q_ in crowd.town.people:
		var was: int=q_.age
		for age in [0,8,15,17]:
			q_.age=age
			q_.trust=100
			check(not R.can_court(q_,crowd),"Nobody under eighteen is ever courted")
			check(not Talk.hub(q_,crowd).any(func(o):return str(o[1]).begins_with("love")),"Nor is it offered")
		q_.age=was
		if one.is_empty() and R.can_court(q_,crowd) and not R.shy(q_): one=q_
	one.trust=80
	crowd.court.state.age=17
	check(not R.can_court(one,crowd),"Nor may a ruler under eighteen court")
	crowd.court.state.age=25
	one["partner"]="Somebody"
	check(not R.can_court(one,crowd),"Married people are left in peace")
	one.erase("partner")
	check(R.can_court(one,crowd),"A free grown-up can be courted")
	check(R.does("love:say:"+R.taste(one).tone,one,crowd).hearts>=9,"The right words count")
	check(not R.does("love:say:sweet",one,crowd).has("hearts"),"Once a day")
	crowd.town.gold=200
	crowd.town.food=200
	crowd.town.stock.gems=3
	R.does("love:gift:"+R.taste(one).gift,one,crowd)
	check(R.hearts(one,crowd)>=23 and R.note(one,crowd).likes_gift,"A favourite present is remembered")
	crowd.town.gold=0
	crowd.town.food=0
	check(not R.pay(crowd,"gold",4) and crowd.town.gold==0,"No money, no flowers")
	crowd.town.gold=200
	crowd.town.food=200
	for i in 4: R.evening(one,crowd,R.taste(one).place,R.taste(one).tone)
	check(R.options(one,crowd).any(func(o):return o[1]=="love:ask"),"In love")
	R.does("love:ask",one,crowd)
	check(R.with_me(one,crowd) and one.courting,"Sweethearts")
	var saved_: Dictionary=crowd.world.love.duplicate(true)
	check(R.valid(saved_),"Love can be saved")
	crowd.slot=2
	check(a.save(crowd,2),"And is")
	var again=a.restore(2,false)
	check(again!=null and again.world.love.with==one.name and R.st(again).stage=="sweetheart","And comes back")
	crowd.world.love.since-=5
	R.does("love:ring",one,crowd)
	check(crowd.world.love.stage=="betrothed" and crowd.town.stock.gems<=2,"A ring costs a gem")
	R.does("love:wed",one,crowd)
	check(crowd.court.state.spouse==one.name and crowd.world.love.stage=="married","Married")
	var other_: Array=crowd.town.people.filter(func(q):return q.name!=one.name and q.age>=18)
	for q in other_: check(not R.can_court(q,crowd),"Married to one person")
	crowd.world.love.since-=5
	var kids: int=crowd.court.state.heirs.size()
	R.does("love:child",one,crowd)
	check(crowd.court.state.heirs.size()==kids+1,"A child")
	crowd.town.people.erase(one)
	crowd.town.day+=1
	R.dawn(crowd)
	check(crowd.world.love.with=="" and crowd.court.state.spouse=="","Widowed")
	crowd.world.love={"with":3}
	check(R.st(crowd).stage=="","A broken note is thrown away")
	# a save from before any of this
	var old=Campaign.new()
	old.start(5,"Kingdom","Ada",1)
	for key in ["pets","overhead","standing","friend"]: old.world.erase(key)
	old.player.gear=["Oak blade","Wool cloak"]
	old.player.items=["Oak blade","Wool cloak"]
	old.player.pos=Vector2(631,535)
	old.slot=1
	check(a.save(old,1),"Old shape saves")
	var back=a.restore(1,false)
	check(back!=null and back.world.pets.has("Dante") and back.player.pos==Vector2(1235,1010) and back.player.bond==25,"Old save brought forward")
	for file in DirAccess.get_files_at(folder): DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Life checks: ",total," failed: ",bad," lines spoken ",said)
	quit(1 if bad else 0)
