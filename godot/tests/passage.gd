extends SceneTree

func _initialize():
	for route in ["Stealth","Truce","Bribe","Veil"]:
		var c=preload("res://campaign.gd").new()
		c.start(10,"Kingdom","Aster",1)
		c.world.place=1
		c.town.hour=12
		c.town.gold=0
		c.town.food=0
		c.town.stock.mana=0
		if c.passage(route,1,0):
			quit(1)
			return
		c.town.hour=22
		c.town.gold=100
		c.town.food=100
		c.town.stock.mana=100
		if not c.passage(route,1,0) or c.passage(route,1,0) or not c.passage(route,1,1) or c.passage(route,1,2) or c.world.won!=0 or c.world.regions[1].cleared:
			quit(1)
			return
	print("Four peaceful paths, costs, stale commands and boss lock passed")
	quit()
