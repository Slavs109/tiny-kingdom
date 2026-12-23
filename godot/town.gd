extends RefCounted
const NAMES = ["Mara","Osric","Bram","Ada","Silas","Rowan"]
const JOBS = ["Baker","Innkeeper","Smith","Healer","Merchant","Scholar"]
const TRAITS = ["Ambitious","Sarcastic","Generous","Paranoid","Greedy","Curious"]
const PETS = ["Tabby","Raven","Hound","Calico","Fox","Owl"]
var people: Array[Dictionary] = []
var day: int = 0
var hour: int = 6
var gold: int = 100
var food: int = 100
var chronicle: Array[String] = []
var rng := RandomNumberGenerator.new()
func _init():
	rng.seed = 421
	for i in range(NAMES.size()):
		people.append({"name":NAMES[i],"job":JOBS[i],"trait":TRAITS[i],"pet":PETS[i],"hunger":20,"energy":90,"trust":50,"wealth":10,"activity":"Resting","friend":(i+1)%6})
func advance():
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
	if hour == 18:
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
	record(str(people[i].name)+" received a royal gift.")
	return true
func save_game():
	var f := FileAccess.open("user://town_v1.save",FileAccess.WRITE)
	if f != null:
		f.store_var({"people":people,"day":day,"hour":hour,"gold":gold,"food":food,"chronicle":chronicle,"rng":rng.state})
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
