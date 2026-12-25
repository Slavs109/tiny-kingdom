extends SceneTree
func _initialize():
	var c=preload("res://campaign.gd").new()
	c.start(817,"Kingdom","Moss",0)
	c.town.gold=400
	for title in ["Knight","Mage","Bard","Cleric","Druid","Ranger"]:
		if not c.heroes.recruit(title,c.town):
			quit(1)
			return
	var h=c.heroes
	h.roster[0].points=3
	if h.party_size()!=5 or h.roster[5].party or h.learn(0,"Frost Ward","Mage") or not h.learn(0,"Firebolt","Mage") or not h.learn(0,"Frost Ward","Mage") or h.learn(0,"Firebolt","Mage") or h.roster[0].points!=1:
		quit(1)
		return
	var a=preload("res://archive.gd").new()
	if not a.valid(a.snapshot(c)):
		quit(1)
		return
	h.roster[0].skills.append("Unknown")
	if a.valid(a.snapshot(c)):
		quit(1)
		return
	print("Six-character party, reserve, hybrid skills and save validation passed")
	quit()
