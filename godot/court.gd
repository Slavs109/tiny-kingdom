extends RefCounted
var state := {"generation":1,"age":25,"spouse":"","heirs":[],"tax":1,"law":"Balanced","faith":"Old Gods","legitimacy":70,"last_day":-1,"factions":{"Nobles":50,"Merchants":50,"Clergy":50,"Workers":50},"crimes":0}
func advance(town):
	if state.last_day==town.day:
		return
	state.last_day=town.day
	town.gold+=state.tax*3
	var factions: Dictionary=state.factions
	factions.Workers=clampi(factions.Workers+1-state.tax,0,100)
	factions.Merchants=clampi(factions.Merchants+1-state.tax,0,100)
	if town.food<10 or factions.Workers<25:
		state.crimes+=1
	if town.day>0 and town.day%12==0:
		state.age+=1
		for heir in state.heirs:
			heir.age+=1
		if state.age>=70:
			succeed(town)
	save_game()
func succeed(town):
	state.generation+=1
	var next_age:=25
	for i in range(state.heirs.size()):
		if state.heirs[i].age>=18:
			next_age=state.heirs[i].age
			state.heirs.remove_at(i)
			break
	state.age=next_age
	state.spouse=""
	state.legitimacy=60
	town.record("A new ruler ascended the throne, generation "+str(state.generation)+".")
func act(action: String,town) -> bool:
	match action:
		"Marry":
			if state.spouse!="" or town.gold<30:
				return false
			town.gold-=30
			state.spouse="Consort Elin"
		"Welcome heir":
			if state.spouse=="" or town.gold<20 or state.heirs.size()>=4:
				return false
			town.gold-=20
			state.heirs.append({"name":"Royal heir "+str(state.heirs.size()+1),"age":0})
		"Raise taxes":
			state.tax=mini(3,state.tax+1)
		"Lower taxes":
			state.tax=maxi(0,state.tax-1)
		"Merciful law":
			state.law="Merciful"
			state.factions.Workers=mini(100,state.factions.Workers+5)
		"Strict law":
			state.law="Strict"
			state.factions.Nobles=mini(100,state.factions.Nobles+5)
		"Resolve crime":
			if state.crimes<=0:
				return false
			state.crimes-=1
			state.legitimacy=mini(100,state.legitimacy+2)
		"Festival":
			if town.food<15 or town.gold<10:
				return false
			town.food-=15
			town.gold-=10
			for faction in state.factions:
				state.factions[faction]=mini(100,state.factions[faction]+5)
		_:
			return false
	town.record("Royal court: "+action+".")
	save_game()
	town.save_game()
	return true
func save_game():
	var f:=FileAccess.open("user://court_v1.save",FileAccess.WRITE)
	if f!=null:
		f.store_var(state)
func load_game():
	if FileAccess.file_exists("user://court_v1.save"):
		var f:=FileAccess.open("user://court_v1.save",FileAccess.READ)
		if f!=null:
			var data=f.get_var(false)
			if data is Dictionary:
				state.merge(data,true)
