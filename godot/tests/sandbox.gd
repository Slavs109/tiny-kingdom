extends SceneTree

func _initialize():
	var c=preload("res://campaign.gd").new()
	c.start(823,"Sandbox","Leaf",0)
	c.world.rules={"aging":false,"mortality":false,"events":false,"double_tax":true}
	c.town.day=3
	c.town.hour=23
	c.town.people[0].age=82
	c.court.state.age=69
	var last:int=c.director.last_day
	var elder:String=c.town.people[0].name
	if c.offline(60)!=1 or c.court.state.age!=69 or c.director.last_day!=last or not c.town.people.any(func(p):return p.name==elder and p.age==82):
		quit(1)
		return
	var before:int=c.town.gold
	c.court.state.last_day=-1
	c.court.advance(c.town,true)
	if c.town.gold-before!=2*c.court.state.tax*(3+c.town.people.size()/4):
		quit(1)
		return
	c.world.erase("rules")
	c.advance()
	if not c.town.aging or not c.town.mortality or c.director.last_day!=c.town.day:
		quit(1)
		return
	print("Sandbox offline rules and legacy defaults passed")
	quit()
