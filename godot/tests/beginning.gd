extends SceneTree
## Starting from nothing, what people say, and every story the six narrators can tell.
const Campaign=preload("res://campaign.gd")
const Archive=preload("res://archive.gd")
const Voices=preload("res://voices.gd")
const Director=preload("res://director.gd")
var bad:=0
var total:=0

func expect(ok:bool, what:String):
	total+=1
	if not ok:
		bad+=1
		push_error(what)

func fresh(n:int):
	var c=Campaign.new()
	c.start(n,"Kingdom","Wren",1,false,true)
	return c

func _initialize():
	var c=fresh(77)
	var t=c.town
	expect(t.gold+t.wood+t.stone+t.food==0 and t.buildings.is_empty() and t.people.is_empty(),"Nothing to begin with")
	expect(t.beds()==0 and t.army_limit()==0 and not c.recruit("Infantry"),"No beds, no army")
	expect(not t.construct("House"),"Not for free")
	for i in 24*5:
		c.advance()
	expect(t.people.is_empty() and t.gold==0,"Nobody moves into a field, and nobody pays tax on it")
	expect(c.quests.quests.is_empty() and not c.director.pending and c.court.state.crimes==0,"No crimes or petitions without people")
	var folder:="user://begin-%d"%Time.get_ticks_usec()
	DirAccess.make_dir_recursive_absolute(folder)
	var a=Archive.new(folder)
	expect(a.save(c,0),"An empty valley saves: "+a.message)
	var d=a.restore(0,false)
	expect(d!=null and d.town.bare and d.town.people.is_empty(),"And opens again, still empty")
	# Play it: gather by hand, a roof, supper, a field.
	for i in 3:
		c.gather("wood")
	c.gather("stone")
	expect(t.construct("House") and t.gold==0,"The first house costs no gold")
	for i in 4:
		c.advance()
	expect(t.level("House")==1 and t.people.is_empty(),"A roof, but nothing to eat")
	c.gather("food")
	c.gather("food")
	c.gather("food")
	for i in 4:
		c.advance()
	expect(t.people.size()>=1 and t.people[0].name=="Mara","Somebody saw the smoke")
	expect(a.save(c,0) and a.restore(0,false).town.people.size()==t.people.size(),"Half a village saves")
	for i in 5:
		c.gather("wood")
		c.gather("stone")
	expect(t.construct("Farm"),"A field")
	var hours:=0
	while t.bare and hours<200:
		hours+=1
		if t.food<10:
			c.gather("food")
		c.advance()
	expect(not t.bare and t.people.size()==6,"Six settlers within %d hours"%hours)
	expect(t.gold>=40,"The first taxes")
	for p in t.people:
		expect(p.friend>=0 and p.friend<6 and t.people[p.friend]!=p,"Everybody has a neighbor")
	for i in 24*60:
		if t.food<10:
			c.gather("food")
		c.advance()
		if c.director.pending and i%50==0 and not c.director.resolve("Relief",t,c.court,c.player):
			c.director.resolve("Ignore",t,c.court,c.player)
	expect(t.people.size()>=6 and t.day>=60,"The village lasts a season of years: %d people"%t.people.size())
	expect(a.save(c,0) and a.restore(0,false)!=null,"And still saves: "+a.message)
	var old=Campaign.new()
	old.start(5,"Sandbox","Ash",0)
	expect(not old.town.bare and old.town.people.size()==6 and old.town.gold==100,"Other modes start as before")
	# Voices.
	var said:={}
	for p in t.people:
		for i in 12:
			var line: String=Voices.say(p,c,i)
			said[line]=true
			expect(line.length()>8 and not "%s" in line,"A finished sentence: "+line)
	expect(said.size()>=40,"Plenty to say: %d"%said.size())
	var one: Dictionary=old.town.people[0]
	var before:=Voices.lines(one,old).size()
	one.hunger=90
	one.partner="Osric"
	one.memories.append("received a royal gift.")
	expect(Voices.lines(one,old).size()>before+5,"Life changes what people say")
	expect(Voices.say(one,old,0)==Voices.say(one,old,0) and Voices.say(one,old,0)!=Voices.say(one,old,1),"Steady, until you ask again")
	one.age=5
	expect(not Voices.TRAITS[one.trait][0] in Voices.lines(one,old),"Children talk like children")
	# Every story, both answers.
	for q in Director.CARDS:
		for action in ["Relief","Ignore"]:
			var s=Campaign.new()
			s.start(9,"Sandbox","Ash",0)
			s.town.gold=500
			s.director.event=q[1]
			s.director.apply(q[3],s.town,s.court,s.player)
			s.director.pending=true
			expect(s.director.card()==q and q[4].size()==3 and q[5].size()==3,"Found by its first line: "+q[1])
			expect(s.director.resolve(action,s.town,s.court,s.player) and not s.director.pending,q[1]+" "+action)
			expect(mini(mini(s.town.food,s.town.wood),mini(s.town.gold,s.town.stone))>=0 and s.court.state.legitimacy<=100,"Nothing below nothing")
			s.slot=1
			expect(a.save(s,1) and a.read(a.path(1)).size()>0,"Saves after "+q[1])
	var poor=Campaign.new()
	poor.start(9,"Sandbox","Ash",0)
	poor.town.gold=0
	poor.director.event=Director.CARDS[1][1]
	poor.director.pending=true
	expect(not poor.director.resolve("Relief",poor.town,poor.court) and poor.director.pending,"What you cannot pay, you cannot promise")
	for who in Director.NARRATORS:
		var seen:={}
		var s=Campaign.new()
		s.start(31,"Sandbox","Ash",0)
		s.director.mode=who
		for i in 400:
			s.town.food=100
			seen[s.director.choose(s.town)[0]]=true
			s.director.event=s.director.choose(s.town)[1]
		for k in seen:
			expect(Director.NARRATORS[who][2].has(k),who+" tells its own kind of story")
		expect(seen.size()>=1,who+" has stories")
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(file))
	DirAccess.remove_absolute(folder)
	print("Beginning checks: ",total," failed: ",bad)
	quit(1 if bad else 0)
