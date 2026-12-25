extends RefCounted
var state := {"name":"Bram","portrait":0,"house":"Alder","trait":"Bold","line":[],"claims":[],"generation":1,"age":25,"spouse":"","heirs":[],"tax":1,"law":"Balanced","faith":"Old Gods","legitimacy":70,"last_day":-1,"factions":{"Nobles":50,"Merchants":50,"Clergy":50,"Workers":50},"crimes":0}
func advance(town, double_tax:=false):
	if state.last_day==town.day:
		return
	state.last_day=town.day
	town.gold+=state.tax*(3+town.people.size()/4)*(2 if double_tax else 1)
	state.legitimacy=clampi(state.legitimacy+town.level("Castle")-state.crimes/3,0,100)
	if town.food<10 or state.tax==3:
		for person in town.people:
			person.happiness=maxi(0,person.happiness-6)
	if state.claims and state.legitimacy<35:
		var rival=state.claims.pop_front()
		town.record(rival.name+" raised a rebel banner for the crown.")
		state["pretender"]=rival.name
		town.gold/=2
		state.factions.Nobles=10
		state.legitimacy=40
	var factions: Dictionary=state.factions
	factions.Workers=clampi(factions.Workers+1-state.tax,0,100)
	factions.Merchants=clampi(factions.Merchants+1-state.tax,0,100)
	if town.food<10 or factions.Workers<25:
		state.crimes+=1
	if not town.aging: return
	for heir in state.heirs:
		if town.day>0 and (heir.age<16 or town.day%4==0): heir.age+=1
	if town.day>0 and town.day%4==0:
		state.age+=1
		if town.mortality and state.age>=70:
			succeed(town)
func succeed(town):
	state.line.append({"name":state.name,"spouse":state.spouse,"day":town.day,"children":state.heirs.duplicate(true),"house":state.house})
	state.generation+=1
	var heir: Dictionary
	if state.heirs:
		heir=state.heirs.pop_front()
		state.claims=state.heirs.duplicate(true)
	else:
		heir={"name":"Regent %d"%state.generation,"age":25,"trait":"Cautious","portrait":town.rng.randi_range(0,1)}
		town.record("No direct heir. The council elected a regent.")
	state.heirs=[]
	state.age=heir.age
	state.name=heir.name
	state.trait=heir.get("trait","Bold")
	state.portrait=heir.get("portrait",0)
	state.spouse=""
	state.legitimacy=60 if state.age>=18 else 35
	town.record("%s inherited House %s in generation %d."%[state.name,state.house,state.generation])

func act(action: String,town) -> bool:
	match action:
		"Marry":
			if state.age<18 or state.spouse!="" or town.gold<30:
				return false
			town.gold-=30
			state.spouse="Consort Elin"
		"Welcome heir":
			if state.age<18 or state.spouse=="" or town.gold<20 or state.heirs.size()>=4:
				return false
			town.gold-=20
			var number: int=state.heirs.size()
			state.heirs.append({"name":["Aster","Briar","Colm","Dawn"][number]+" "+str(state.generation+1),"age":0,
				"trait":state.trait if town.rng.randf()<0.6 else "Gentle","portrait":state.portrait if town.rng.randf()<0.6 else 1-state.portrait})
		"Abdicate":
			if state.heirs.is_empty() or state.heirs[0].age<18:
				return false
			succeed(town)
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
			for p in town.people:
				p.happiness=mini(100,p.happiness+12)
				p.loyalty=mini(100,p.loyalty+6)
				p.activity="Celebrating"
		_:
			return false
	town.record("Royal court: "+action+".")
	return true
