extends RefCounted
var mode := "Chronicler"
var event := "No active crisis."
var pending := false
var last_day := -1
var rng := RandomNumberGenerator.new()
func _init():
	rng.seed=827
func advance(town,court):
	if town.day==last_day:
		return
	last_day=town.day
	if pending:
		court.state.legitimacy=maxi(0,court.state.legitimacy-1)
	elif rng.randf()<({"Gardener":0.15,"Chronicler":0.35,"Mad God":0.75}.get(mode,0.35)):
		if town.food<20:
			event="Food shortage: hungry citizens petition the crown."
			court.state.crimes+=2
		else:
			match rng.randi_range(0,2):
				0:
					event="Flood damaged the farms."
					town.food=maxi(0,town.food-20)
				1:
					event="A fire destroyed timber stores."
					town.wood=maxi(0,town.wood-15)
				2:
					event="Travelers report a mysterious forest spirit."
		pending=true
		town.record(event)
func resolve(action: String,town,court) -> bool:
	if not pending:
		return false
	if action=="Relief":
		if town.gold<15:
			return false
		town.gold-=15
		court.state.factions.Workers=mini(100,court.state.factions.Workers+8)
		court.state.legitimacy=mini(100,court.state.legitimacy+3)
	elif action=="Ignore":
		court.state.factions.Workers=maxi(0,court.state.factions.Workers-8)
	else:
		return false
	town.record(action+": "+event)
	pending=false
	event="No active crisis."
	return true
