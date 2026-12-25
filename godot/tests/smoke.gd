extends SceneTree
func _initialize():
	var town = preload("res://town.gd").new()
	var heroes = preload("res://heroes.gd").new()
	var combat = preload("res://combat.gd").new()
	var realms = preload("res://realms.gd").new()
	var court = preload("res://court.gd").new()
	var director = preload("res://director.gd").new()
	var failures: Array[String] = []
	var initial_gold: int = town.gold
	if not town.construct("Farm"):
		failures.append("Farm construction")
	for i in range(4):
		town.advance()
	if town.buildings.get("Farm",0)!=1:
		failures.append("Construction completion")
	if town.gold != initial_gold-15:
		failures.append("Construction cost")
	town.gold=1000
	if not heroes.recruit("Mage",town) or not heroes.learn(0,"Firebolt"):
		failures.append("Hero progression")
	if not combat.ready(0,heroes):
		failures.append("Duel readiness")
	var purse: int=town.gold
	if combat.reward("Forest wolf",heroes.roster[0],town)[0]!=15 or town.gold!=purse+15 or heroes.roster[0].xp!=20:
		failures.append("Duel reward")
	if not realms.recruit(town):
		failures.append("Army recruitment")
	if not court.act("Marry",town) or not court.act("Welcome heir",town):
		failures.append("Dynasty")
	director.pending=true
	if not director.resolve("Relief",town,court):
		failures.append("Story resolution")
	for failure in failures:
		push_error(failure)
	print("Simulation smoke failures: ",failures.size())
	quit(0 if failures.is_empty() else 1)
