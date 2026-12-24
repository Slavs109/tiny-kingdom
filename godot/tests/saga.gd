extends SceneTree
## Walks the whole story, every ending and every way of losing, and saves in the middle of it.
const Campaign=preload("res://campaign.gd")
const Saga=preload("res://saga.gd")
var total:=0
var bad:=0
func check(ok:bool, what:String):
	total+=1
	if not ok:
		bad+=1
		print("FAILED ",what)

func fresh():
	var c=Campaign.new()
	c.start(421,"Kingdom","Leaf",0)
	c.town.gold=400
	c.town.food=400
	c.town.hour=10
	return c

func fight(c, kind:String, won:bool, habit:Dictionary={}):
	c.player.hp=120
	c.battle.begin(c,kind)
	check(c.battle.fighters.any(func(f):return f.role==("nemesis" if kind=="Nemesis" else "boss")),kind+" has an enemy")
	c.battle.fighters[0]["habit"]=habit
	c.battle.finish(c,won)

func tell(c, id:String, n:=0) -> String:
	check(Saga.due(c)==id,"Wanted %s, got '%s'"%[id,Saga.due(c)])
	var sc:=Saga.scene(c,id)
	check(not sc.is_empty() and sc.say.size()>0,"%s says something"%id)
	for l in sc.say: check(Saga.WHO.has(l[0]) or l[0]=="me","Somebody speaks in "+id)
	for l in sc.say: check(l[1].length()<330 and not l[1].contains("%"),"Fits: "+l[1].left(40))
	for a in sc.answers: check(a[0].length()<52 and a[3].length()>0,"Answer in "+id)
	return Saga.close(c,id,sc.answers[mini(n,sc.answers.size()-1)][1] if sc.answers else {})

func later(c, days:=3):
	c.town.day+=days
	c.town.hour=10
	c.player.hp=120

func _init():
	for spec in [["share",true,0],["break",true,1],["wear",false,2]]:
		var c=fresh()
		var win: bool=spec[1]
		var end: int={"break":0,"wear":1,"share":2}[spec[0]]
		check(Saga.goal(c)=="","No goal yet")
		tell(c,"watchman",0)
		later(c)
		tell(c,"toll",1 if spec[0]=="share" else 2)
		later(c)
		check(tell(c,"dog",1)=="fight","Steel")
		fight(c,"Nemesis",win,{"stars":3})
		check("stars" in Saga.st(c).learned,"He learns")
		var gold: int=c.town.gold
		tell(c,"won1" if win else "lost1")
		check(Saga.goal(c).begins_with("Find an ember"),"Now for the embers")
		for i in 3:
			c.world.regions[i+1].cleared=true
			later(c)
			tell(c,"ember%d"%(i+1),0 if spec[0]=="share" else 1)
			if i==0:
				later(c)
				check(tell(c,"again",0)=="fight","Again")
				fight(c,"Nemesis",win,{"combo":4,"stars":9})
				check(c.battle.fighters.back().learned==["stars"],"Brings what he knows")
				tell(c,"won2" if win else "lost2")
		later(c)
		tell(c,"last",0)
		if not win:
			fight(c,"Nemesis",false)
			tell(c,"lost3")
			later(c)
			tell(c,"last",0)
		fight(c,"Nemesis",true)
		tell(c,"won3",spec[2])
		check(Saga.chapter(c)==4,"The road east")
		check(not Saga.ready(c),"Not alone")
		c.realms.army=20
		c.player.level=8
		check(Saga.ready(c),"Strong enough")
		Saga.open_pass(c)
		var last:=Saga.scene(c,"pass")
		check(Saga.close(c,"pass",last.answers[0][1])=="queen","To the Queen")
		if not win:
			fight(c,"Ember",false)
			tell(c,"queen_lost")
		# a save in the middle
		DirAccess.make_dir_recursive_absolute("user://saga_test")
		var store=load("res://archive.gd").new("user://saga_test")
		check(store.save(c,0),"Saves mid-story: "+store.message)
		var twin=store.restore(0,false)
		check(twin!=null and twin.world.saga==c.world.saga,"Opens mid-story")
		for file in DirAccess.get_files_at("user://saga_test"): DirAccess.remove_absolute("user://saga_test/"+file)
		fight(c,"Ember",true)
		var fin:=Saga.scene(c,"queen_won")
		check(Saga.affords(c,fin.answers[2][1])==(spec[0]=="share"),"The third way opens only for the kind (%s)"%spec[0])
		tell(c,"queen_won",end)
		check(Saga.st(c).ending==spec[0],"Ending "+spec[0])
		tell(c,"epilogue")
		check(Saga.due(c)=="" and Saga.goal(c)=="" and Saga.chapter(c)==5,"Over, and life goes on")
		if spec[2]==0: check(c.heroes.roster.any(func(h):return h.name==Saga.FOE),"Corvin stays")
		for i in 72: c.advance()
		check(c.town.people.size()>0,"Life goes on")
	# an old kingdom that had already emptied the dungeons hears it in order
	var c=fresh()
	for i in 4: c.world.regions[i+1].cleared=true
	c.world.erase("saga")
	check(Saga.due(c)=="watchman","From the start")
	check(not Saga.valid({"day":"x"}) and not Saga.valid({"learned":["x"]}) and Saga.valid(Saga.st(c)),"Bad saves are refused")
	# how hard it is asked to be
	var hp: Array=[]
	for t in 3:
		c=fresh()
		c.world["trial"]=t
		c.battle.begin(c,"Patrol")
		hp.append(c.battle.fighters.back().max)
	check(hp[0]<hp[1] and hp[1]<hp[2],"Three kinds of fight %s"%str(hp))
	# what is left behind
	c=fresh()
	var t=c.town
	var p: Dictionary=t.people[0]
	var kid: Dictionary=t.people[1]
	p.age=90
	p.job="Baker"
	p.wealth=30
	p.erase("partner")
	kid.age=20
	kid.job="Miner"
	kid.parents=[p.name]
	var had: int=kid.wealth
	t.inherit(p)
	check(kid.job=="Baker" and kid.wealth==had+30,"The bakery stays in the family")
	print("Story checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
