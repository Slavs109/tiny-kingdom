extends RefCounted
const NAMES = ["Mara","Osric","Bram","Ada","Silas","Rowan"]
const JOBS = ["Baker","Innkeeper","Smith","Healer","Merchant","Scholar"]
const TRAITS = ["Ambitious","Sarcastic","Generous","Paranoid","Greedy","Curious"]
const PETS = ["Tabby","Raven","Hound","Calico","Fox","Owl"]
var people: Array[Dictionary] = []
var day: int = 0
var hour: int = 6
var gold: int = 100
var wood: int = 80
var stone: int = 60
var buildings: Dictionary = {}
var stock: Dictionary = {"grain":20,"flour":10,"ore":10,"metal":0,"tools":0}
var businesses: Dictionary = {}
var projects: Array[Dictionary] = []
const PLANS = {"Farm":[20,10,15,4],"Sawmill":[15,15,20,5],"Quarry":[25,5,20,5],"Market":[30,20,35,8],"Mill":[20,15,25,6],"Bakery":[20,10,25,6],"Forge":[15,30,35,8]}
var food: int = 100
var chronicle: Array[String] = []
var rng := RandomNumberGenerator.new()
func _init():
	rng.seed = 421
	for i in range(NAMES.size()):
		people.append({"name":NAMES[i],"job":JOBS[i],"trait":TRAITS[i],"pet":PETS[i],"hunger":20,"energy":90,"trust":50,"wealth":10,"activity":"Resting","friend":(i+1)%6})
func advance():
	advance_economy()
	hour += 1
	if hour >= 24:
		hour = 0
		day += 1
	for p in people:
		p.hunger = mini(100,p.hunger+5)
		if p.hunger >= 50 and food > 0:
			food -= 1
			p.hunger = maxi(0,p.hunger-40)
			p.activity = "Eating"
		elif hour < 6 or hour >= 21 or p.energy < 20:
			p.energy = mini(100,p.energy+20)
			p.activity = "Sleeping"
		elif hour < 17:
			p.energy = maxi(0,p.energy-6)
			p.wealth += 2
			p.activity = "Working"
			if p.job == "Baker":
				food += 2
		else:
			p.activity = "Socializing"
			p.energy = maxi(0,p.energy-2)
	for p in people:
		p["health"] = clampi(int(p.get("health",100)) + (-2 if p.hunger>=80 else 1),0,100)
		p["happiness"] = clampi(int(p.get("happiness",60)) + (-2 if p.hunger>=65 else (1 if p.activity=="Socializing" else 0)),0,100)
		if p.health<35:
			p.activity="Recovering"
	if hour == 18:
		advance_relationships()
		advance_businesses()
		var i := rng.randi_range(0,people.size()-1)
		var p := people[i]
		var friend := people[int(p.friend)]
		record(str(p.name)+" shared gossip with "+str(friend.name)+".")
func record(line: String):
	chronicle.append("Day %d: %s" % [day+1,line])
	if chronicle.size()>100:
		chronicle.pop_front()
func gift(i: int) -> bool:
	if i<0 or i>=people.size() or gold<10:
		return false
	gold -= 10
	people[i].wealth += 10
	people[i].trust = mini(100,people[i].trust+10)
	people[i]["happiness"] = mini(100,int(people[i].get("happiness",60))+10)
	record(str(people[i].name)+" received a royal gift.")
	save_game()
	return true
func save_game():
	var f := FileAccess.open("user://town_v1.save",FileAccess.WRITE)
	if f != null:
		f.store_var({"people":people,"day":day,"hour":hour,"gold":gold,"food":food,"chronicle":chronicle,"rng":rng.state,"wood":wood,"stone":stone,"buildings":buildings,"projects":projects,"stock":stock,"businesses":businesses})
func load_game():
	if not FileAccess.file_exists("user://town_v1.save"):
		return
	var f := FileAccess.open("user://town_v1.save",FileAccess.READ)
	if f == null:
		return
	var data = f.get_var(false)
	if not data is Dictionary or not data.has_all(["people","day","hour","gold","food","chronicle","rng"]):
		return
	if not data.people is Array or data.people.size()!=6:
		return
	people.assign(data.people)
	day = int(data.day)
	hour = int(data.hour)
	gold = int(data.gold)
	food = int(data.food)
	chronicle.assign(data.chronicle)
	rng.state = int(data.rng)
	wood = int(data.get("wood",80))
	stone = int(data.get("stone",60))
	buildings = data.get("buildings",{})
	projects.assign(data.get("projects",[]))
	stock.merge(data.get("stock",{}),true)
	businesses = data.get("businesses",{})

func construct(kind: String) -> bool:
	if not PLANS.has(kind) or projects.size()>=3:
		return false
	var cost: Array = PLANS[kind]
	if wood<cost[0] or stone<cost[1] or gold<cost[2]:
		return false
	wood -= cost[0]
	stone -= cost[1]
	gold -= cost[2]
	projects.append({"kind":kind,"remaining":cost[3]})
	record("Construction began on a "+kind+".")
	return true
func advance_economy():
	for i in range(projects.size()-1,-1,-1):
		projects[i].remaining -= 1
		if projects[i].remaining<=0:
			var kind: String = projects[i].kind
			buildings[kind] = int(buildings.get(kind,0))+1
			record(kind+" construction completed.")
			projects.remove_at(i)
	food += int(buildings.get("Farm",0))*2
	stock.grain += int(buildings.get("Farm",0))*2
	stock.ore += int(buildings.get("Quarry",0))
	wood += int(buildings.get("Sawmill",0))*2
	stone += int(buildings.get("Quarry",0))*2
	if hour>=8 and hour<18:
		gold += int(buildings.get("Market",0))*2
func food_price() -> int:
	return clampi(6-food/25,2,6)
func buy_food() -> bool:
	var price := food_price()
	if gold<price*5:
		return false
	gold -= price*5
	food += 5
	return true
func sell_food() -> bool:
	if food<5:
		return false
	gold += maxi(1,food_price()-1)*5
	food -= 5
	return true

func advance_relationships():
	for i in range(people.size()):
		var p: Dictionary = people[i]
		var j: int = int(p.friend)
		if j<0 or j>=people.size() or j==i:
			continue
		var other: Dictionary = people[j]
		var bonds: Dictionary = p.get("bonds",{})
		var score: int = int(bonds.get(other.name,40))
		score=clampi(score+(3 if p.happiness>=50 and other.happiness>=50 else -2),0,100)
		bonds[other.name]=score
		p["bonds"]=bonds
		if score>=80 and not p.has("partner") and not other.has("partner"):
			p["partner"]=other.name
			other["partner"]=p.name
			record("%s and %s married." % [p.name,other.name])
		if score<=15 and not p.get("feud",false):
			p["feud"]=true
			record("%s began a feud with %s." % [p.name,other.name])
		elif score>=45 and p.get("feud",false):
			p["feud"]=false
			record("%s reconciled with %s." % [p.name,other.name])
		if p.has("partner") and day>0 and day%12==0 and not p.has("child"):
			for partner in people:
				if partner.name==p.partner and not partner.has("child"):
					var child_name: String = "Child of "+str(p.name)+" and "+str(partner.name)
					p["child"]=child_name
					partner["child"]=child_name
					record(child_name+" was born.")
					break

func advance_businesses():
	var recipes: Dictionary = {"Mill":["grain","flour",4,3],"Bakery":["flour","food",3,6],"Forge":["ore","metal",4,2]}
	for kind in recipes:
		var count: int = int(buildings.get(kind,0))
		if count<=0:
			continue
		var firm: Dictionary = businesses.get(kind,{"cash":30,"profit":0,"workers":0,"status":"Open"})
		var recipe: Array = recipes[kind]
		var batches: int = mini(count,mini(int(stock.get(recipe[0],0))/int(recipe[2]),int(firm.cash)/5))
		firm.workers=batches
		firm.profit=0
		if batches<=0:
			firm.status="Shortage" if stock.get(recipe[0],0)<recipe[2] else "Insolvent"
		else:
			firm.status="Open"
			stock[recipe[0]]-=batches*int(recipe[2])
			if recipe[1]=="food":
				food+=batches*int(recipe[3])
			else:
				stock[recipe[1]]=int(stock.get(recipe[1],0))+batches*int(recipe[3])
			var revenue: int = batches*(food_price()+3)
			firm.profit=revenue-batches*5
			firm.cash+=firm.profit
			for i in range(batches):
				people[i%people.size()].wealth+=3
		businesses[kind]=firm
