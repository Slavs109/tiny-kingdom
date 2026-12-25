extends SceneTree
func _initialize():
	var c=preload("res://campaign.gd").new()
	c.start(421,"Kingdom","Moss",0)
	c.town.gold=20
	c.town.food=20
	c.town.stock.mana=20
	c.town.buildings.merge({"Port":1,"Stables":1,"Mage tower":1},true)
	if c.travel(19,"Ship") or c.town.gold!=20:
		quit(1)
		return
	for i in [19,12,6]:
		c.world.regions[i].seen=true
		c.world.regions[i].biome="Forest"
	c.world.regions[12].cleared=true
	if not c.travel(19,"Ship") or c.town.gold!=14 or not c.travel(12,"Caravan") or c.town.food!=14 or not c.travel(6,"Portal") or c.town.stock.mana!=8:
		quit(1)
		return
	if c.travel(6,"Portal") or c.travel(0,"Ship") or c.travel(20,"Caravan"):
		quit(1)
		return
	print("Ship, caravan and portal fares and known destinations passed")
	quit()
