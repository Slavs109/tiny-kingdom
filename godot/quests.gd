extends RefCounted
var quests: Array[Dictionary] = []
var last_day: int = -1
func advance(town,court):
	if last_day==town.day:
		return
	last_day=town.day
	for q in quests:
		if q.status=="Open" and town.day>q.deadline:
			q.status="Expired"
			town.record("Petition expired: "+str(q.title))
			court.state.legitimacy=maxi(0,court.state.legitimacy-2)
	for q in quests:
		if q.status=="Open":
			save_game()
			return
	var resource: String = "wood" if town.wood<30 else ("food" if town.food<30 else "stone")
	var amount: int = 10
	var title: String = {"wood":"Repair damaged homes","food":"Feed hungry families","stone":"Restore the village walls"}[resource]
	quests.append({"title":title,"resource":resource,"amount":amount,"reward":15,"deadline":town.day+3,"status":"Open"})
	if quests.size()>30:
		quests.pop_front()
	town.record("New petition: "+title)
	save_game()
func complete(index: int,town,court) -> bool:
	if index<0 or index>=quests.size():
		return false
	var q: Dictionary=quests[index]
	if q.status!="Open" or town.day>q.deadline:
		return false
	var resource: String=q.resource
	var amount: int=q.amount
	if not resource in ["food","wood","stone"] or int(town.get(resource))<amount:
		return false
	town.set(resource,int(town.get(resource))-amount)
	town.gold+=int(q.reward)
	court.state.legitimacy=mini(100,court.state.legitimacy+3)
	q.status="Completed"
	town.record("Petition fulfilled: "+str(q.title))
	save_game()
	town.save_game()
	court.save_game()
	return true
func save_game():
	var f:=FileAccess.open("user://quests_v1.save",FileAccess.WRITE)
	if f!=null:
		f.store_var({"quests":quests,"last_day":last_day})
func load_game():
	if not FileAccess.file_exists("user://quests_v1.save"):
		return
	var f:=FileAccess.open("user://quests_v1.save",FileAccess.READ)
	if f!=null:
		var data=f.get_var(false)
		if data is Dictionary:
			quests.assign(data.get("quests",[]))
			last_day=int(data.get("last_day",-1))
