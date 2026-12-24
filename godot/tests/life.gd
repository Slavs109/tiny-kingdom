extends SceneTree
## Rank and clothes, companions, conversations, the overhead town and the ground in battle.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
const Talk=preload("res://talk.gd")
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
