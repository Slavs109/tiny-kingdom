extends SceneTree
const Campaign=preload("res://campaign.gd")
const Saga=preload("res://saga.gd")

func _initialize():
	var old=Campaign.new()
	var fresh=Campaign.new()
	old.start(432,"Kingdom","Bess",0)
	old.player.items.append("Frostbite")
	old.court.state.heirs.append({"name":"Rowan","portrait":1,"trait":"Bold","age":14})
	if Saga.next_reign(old,fresh,0,"Frostbite",2):
		quit(1)
		return
	Saga.st(old).ending="share"
	if Saga.next_reign(old,fresh,0,"Moonblade",2) or not Saga.next_reign(old,fresh,0,"Frostbite",2):
		quit(1)
		return
	var a=preload("res://archive.gd").new()
	if not a.valid(a.snapshot(fresh)) or fresh.court.state.name!="Rowan" or fresh.world.trial!=2 or fresh.player.gear[0]!="Frostbite" or Saga.st(fresh).ending!="" or Saga.st(old).ending!="share":
		quit(1)
		return
	print("New Game Plus unlock, ownership, dynasty and new save passed")
	quit()
