extends SceneTree
## Focused tests of local utility AI, contextual conversations and autonomous village decisions.
const Campaign=preload("res://campaign.gd")
const AI=preload("res://citizen_ai.gd")
const Village=preload("res://village_ai.gd")
const Talk=preload("res://talk.gd")
const Estate=preload("res://estate.gd")
const Archive=preload("res://archive.gd")
var n:=0
var bad:=0
func check(test:bool,label_:String):
	n+=1
	if not test:
		bad+=1
		print("FAIL citizen AI: "+label_)
func _initialize():
	var c=Campaign.new()
	c.start(82,"Kingdom","Test",0)
	var t=c.town
	t.buildings.merge({"Hospital":1,"School":1,"Sawmill":1,"Quarry":1,"Forge":1},true)
	c.world["village_autonomy"]=true
	for p in t.people:
		p.age=30
		p.trust=60
		p.hunger=20
		p.health=100
		p.happiness=65
		p.wealth=20
		p.memories=[]
		p.erase("talked")
	t.food=100
	t.stock.ore=0
	var smith:Dictionary=t.people[2]
	var healer:Dictionary=t.people[3]
	check(AI.work_question(smith)!=AI.work_question(healer),"Different professions have different entry points")
	check(Talk.node("work",smith,c,0).say.contains("ore"),"Smith discusses actual shortage")
	check(Talk.node("work",healer,c,0).say!=Talk.node("work",smith,c,0).say,"Responses depend on job")
	var topic: Array=Talk.hub(smith,c)
	check(topic.size()<=4 and topic.any(func(o):return o[1]=="work"),"Limited contextual topics")
	var line:=Talk.node("work",smith,c,0)
	check(line.options.size()==2,"Two brief responses")
	Talk.effect(line.options[0][1],smith,c)
	check(not Talk.hub(smith,c).any(func(o):return o[1]=="work"),"Repeated topic is suppressed")
	smith.hunger=80
	smith.erase("talked")
	var choices:=Talk.hub(smith,c)
	check(choices[0][1]=="mood" and choices.any(func(o):return o[1]=="favor"),"Urgent need drives conversation")
	var before: int=t.food
	Talk.effect("favor:give",smith,c)
	check(smith.hunger==40 and t.food==before-5,"Help meets actual food need")
	Talk.effect("favor:give",smith,c)
	check(t.food==before-5,"No duplicate resource transfer")
	smith.memories=["received a royal gift."]
	smith.erase("talked")
	check(Talk.node("memory",smith,c,0).say.contains("royal gift"),"Actual memory comes back")
	healer.age=7
	check(not Talk.hub(healer,c).any(func(o):return o[1] in ["favor","dream","love:hub"]), "Child conversation age appropriate")
	healer.age=30
	healer.health=20
	t.hour=10
	check(t.doing(healer)=="Recovering","Ill citizens rest before working")
	healer.health=100
	# Grow a village with unassigned citizens, protect manual appointment.
	while t.people.size()<12: t.arrive()
	for p in t.people:
		p.age=30
		p.job="Settler"
		p.health=100
	t.people[0].job="Smith"
	t.people[0]["appointed"]=true
	t.food=16
	t.wood=180
	t.stone=180
	t.gold=180
	t.buildings.House=1
	t.projects.clear()
	Village.daily(c)
	check(t.people[0].job=="Smith","Ruler appointed worker stays in job")
	check(t.people.any(func(p):return p.job=="Farmer"),"Food shortage draws a worker")
	check(t.projects.size()==1 and t.projects[0].kind=="House","Residents commission needed housing")
	check(t.wood>=15 and t.stone>=10 and t.gold>=20,"Emergency reserves kept")
	var plan: Array=t.projects.duplicate(true)
	var cash: int=t.gold
	Village.daily(c)
	check(t.projects==plan and t.gold==cash,"Only one council round per day")
	c.world["village_autonomy"]=false
	t.day+=1
	t.projects.clear()
	Village.daily(c)
	check(t.projects.is_empty(),"Autonomy toggle honored")
	c.world["village_autonomy"]=true
	t.bare=true
	t.day+=1
	Village.daily(c)
	check(t.projects.is_empty(),"No automation before a founded village")
	t.bare=false
	var data:=Archive.new().snapshot(c)
	check(data.world.get("village_autonomy")==true and data.town.people[0].appointed,"Existing save format preserves autonomy and manual control")
	var farm=Campaign.new()
	farm.start(14,"Kingdom","Peasant",0,false,true)
	farm.start_farmstead()
	check(farm.title()=="Peasant" and farm.town.people.is_empty() and farm.town.level("Farm")==1 and farm.town.gold==0,"Peasant begins with a small working farm")
	check(Estate.st(farm).herd.size()==2 and Estate.plots(farm)==2,"Two starter hens and fields")
	check(not farm.town.construct("House"),"Cannot build cottage before earning gold")
	var harvest: Array=Estate.reap(farm,0,true)
	check(not harvest.is_empty() and harvest[1]>0,"First crop ready for the player")
	check(Estate.sell(farm,"wheat",999)>=10 and farm.town.construct("House"),"Harvest income pays for cottage")
	check(farm.town.people.is_empty() and farm.town.projects.size()==1,"No instant village")
	for i in 26: farm.advance()
	check(not farm.town.bare and farm.town.people.size()>=6 and Village.enabled(farm),"Settlers found a village, autonomy becomes available")
	print("Citizen AI checks: ",n," failed: ",bad)
	quit(1 if bad else 0)
