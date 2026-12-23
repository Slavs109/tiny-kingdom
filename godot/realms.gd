extends RefCounted
var realms: Array[Dictionary] = [
	{"name":"Ironvale","ruler":"Queen Astrid","relation":10,"land":5,"army":24,"wealth":100,"pact":"Neutral"},
	{"name":"Greenreach","ruler":"King Rowan","relation":25,"land":4,"army":16,"wealth":80,"pact":"Neutral"},
	{"name":"Ashmoor","ruler":"Duke Varek","relation":-20,"land":6,"army":30,"wealth":120,"pact":"Neutral"}]
var land := 1
var army := 0
var last_day := -1
func advance(town):
	if town.day==last_day:
		return
	last_day=town.day
	for realm in realms:
		realm.wealth+=realm.land*3
		if realm.wealth>=30:
			realm.wealth-=30
			realm.army+=2
		if realm.pact=="Trade":
			town.gold+=5
		if realm.pact=="War" and realm.army>army+5:
			var loss: int=mini(town.food,5)
			town.food-=loss
			town.record(realm.name+" raided the border; lost "+str(loss)+" food.")
	save_game()
func recruit(town) -> bool:
	if town.gold<15 or town.food<10:
		return false
	town.gold-=15
	town.food-=10
	army+=5
	save_game()
	return true
func act(i: int,action: String,town) -> bool:
	if i<0 or i>=realms.size():
		return false
	var realm := realms[i]
	match action:
		"Gift":
			if town.gold<20:
				return false
			town.gold-=20
			realm.relation=mini(100,realm.relation+15)
		"Trade":
			if realm.relation<20 or realm.pact=="War":
				return false
			realm.pact="Trade"
		"Alliance":
			if realm.relation<50 or realm.pact=="War":
				return false
			realm.pact="Alliance"
		"War":
			realm.pact="War"
			realm.relation=-100
		"Peace":
			if realm.pact!="War" or town.gold<30:
				return false
			town.gold-=30
			realm.pact="Neutral"
			realm.relation=-20
		"Campaign":
			if realm.pact!="War" or army<5 or town.food<15 or realm.land<=1:
				return false
			town.food-=15
			if army>realm.army:
				army=maxi(0,army-ceili(realm.army/3.0))
				realm.army=maxi(0,realm.army-8)
				realm.land-=1
				land+=1
				town.record("Captured territory from "+realm.name+".")
			else:
				army=maxi(0,army-5)
				realm.army=maxi(0,realm.army-2)
				town.record("Campaign against "+realm.name+" failed.")
		_:
			return false
	town.record(action+" with "+realm.name+".")
	save_game()
	town.save_game()
	return true
func save_game():
	var f := FileAccess.open("user://realms_v1.save",FileAccess.WRITE)
	if f!=null:
		f.store_var({"realms":realms,"land":land,"army":army,"last_day":last_day})
func load_game():
	if not FileAccess.file_exists("user://realms_v1.save"):
		return
	var f := FileAccess.open("user://realms_v1.save",FileAccess.READ)
	if f!=null:
		var data = f.get_var(false)
		if data is Dictionary and data.has_all(["realms","land","army","last_day"]):
			realms.assign(data.realms)
			land=int(data.land)
			army=int(data.army)
			last_day=int(data.last_day)
