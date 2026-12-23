extends RefCounted
var realms: Array[Dictionary] = [
	{"name":"Ironvale","ruler":"Queen Astrid","relation":10,"land":5,"army":24,"wealth":100,"pact":"Neutral"},
	{"name":"Greenreach","ruler":"King Rowan","relation":25,"land":4,"army":16,"wealth":80,"pact":"Neutral"},
	{"name":"Ashmoor","ruler":"Duke Varek","relation":-20,"land":6,"army":30,"wealth":120,"pact":"Neutral"}]
var land := 1
var army := 0
var last_day := -1
func establish(town):
	for i in realms.size():
		var r:=realms[i]
		r.merge({"culture":["Hill clans","River folk","Ember court"][i],"goal":["Expand","Trade","Plunder"][i],
			"food":60,"population":30,"history":[],"spy":0,"marriage":false,"levy":0})
		r.name+=[" Reach"," Vale"," March"," Isles"][town.rng.randi_range(0,3)]
		r.relation+=town.rng.randi_range(-4,4)

func advance(town):
	if town.day==last_day:
		return
	last_day=town.day
	for realm in realms:
		realm.wealth+=realm.land*3
		realm.food=maxi(0,realm.food+realm.land*3-realm.population/3-realm.army/6)
		realm.population=clampi(realm.population+(1 if realm.food>20 else -1),5,realm.land*10)
		if realm.food<10 and realm.wealth>=10:
			realm.food+=20
			realm.wealth-=10
		realm.spy=maxi(0,realm.spy-1)
		if realm.pact=="Vassal":
			var due:=mini(8,realm.wealth)
			realm.wealth-=due
			town.gold+=due
			if realm.army>army+12 and realm.relation<0:
				realm.pact="War"
				town.record(realm.name+" rebelled against tribute.")
		elif realm.pact=="Neutral" and realm.goal=="Trade" and realm.relation>=25:
			realm.pact="Trade"
			town.record(realm.name+" sent a caravan.")
		elif realm.goal=="Plunder" and realm.army>army+12 and realm.relation<0 and town.day%7==6:
			realm.relation-=10
			if realm.pact!="War":
				realm.pact="War"
				town.record(realm.name+" disputed the border and declared war.")
		if realm.army>realm.population:
			realm.army-=1
		elif realm.wealth>=30 and realm.food>=10:
			realm.food-=5
			realm.wealth-=30
			realm.army+=2
		if realm.pact=="Trade":
			town.gold+=5
		if realm.pact=="War" and realm.army>army+5:
			var loss: int=mini(town.food,maxi(0,5-town.level("Gate")*2))
			town.food-=loss
			town.record(realm.name+" raided the border; lost "+str(loss)+" food.")
func recruit(town) -> bool:
	if town.gold<15 or town.food<10 or army+5>town.army_limit():
		return false
	town.gold-=15
	town.food-=10
	army+=5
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
		"Spy":
			if town.gold<12:
				return false
			town.gold-=12
			realm.spy=5
			realm.relation-=5
		"Vassal":
			if realm.pact!="War" or army<=realm.army or realm.land>3:
				return false
			realm.pact="Vassal"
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
	realm.history.append("Day %d · %s"%[town.day+1,action])
	if realm.history.size()>16:
		realm.history.pop_front()
	town.record(action+" with "+realm.name+".")
	return true
