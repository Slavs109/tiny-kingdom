extends RefCounted
const Looks=preload("res://looks.gd")
const CitizenAI=preload("res://citizen_ai.gd")
const NAMES = ["Mara","Osric","Bram","Ada","Silas","Rowan"]
const JOBS = ["Baker","Innkeeper","Smith","Healer","Merchant","Scholar"]
const TRAITS = ["Ambitious","Sarcastic","Generous","Paranoid","Greedy","Curious"]
const PETS = ["Tabby","Raven","Hound","Calico","Fox","Owl"]
var people: Array[Dictionary] = []
var day: int = 0
var vows: Array=[]           # who said yes since the last hour; moments.gd makes a day of it
var walled := false          # the great wall is up; set by wonders.gd, not saved here
var hour: int = 6
var gold: int = 100
var wood: int = 80
var stone: int = 60
var buildings: Dictionary = {}
var stock: Dictionary = {"grain":20,"flour":10,"ore":10,"metal":0,"tools":0,"iron":4,"coal":4,"water":25,"leather":3,"herbs":3,"gems":0,"mana":20,"stardust":0}
var businesses: Dictionary = {}
var projects: Array[Dictionary] = []
const PLANS = {"Farm":[20,10,15,4],"Sawmill":[15,15,20,5],"Quarry":[25,5,20,5],"Market":[30,20,35,8],"Mill":[20,15,25,6],"Bakery":[20,10,25,6],"Forge":[15,30,35,8],
	"House":[14,6,10,3],"Castle":[50,50,65,12],"Town hall":[24,22,35,7],
	"Barracks":[25,15,30,7],"Tavern":[20,8,20,4],"Church":[20,30,25,6],
	"Hospital":[16,15,25,6],"School":[12,12,20,4],"Library":[20,18,30,5],
	"Mine":[15,15,20,5],"Stables":[25,8,25,4],"Warehouse":[18,10,15,4],
	"Mage tower":[20,35,45,9],"Wall":[5,25,15,3],"Gate":[15,18,12,4],
	"Watchtower":[15,14,20,5],"Bridge":[25,15,20,5],"Port":[40,12,35,8]}
const BENEFIT = {
	"Farm":"Grain and fresh food","Sawmill":"Timber for construction","Quarry":"Stone and ore","Market":"Gold during market hours",
	"Mill":"Grain into flour","Bakery":"Flour into bread","Forge":"Ore into metal","House":"Six beds and five army places",
	"Castle":"Legitimacy and army capacity","Town hall":"Daily taxes","Barracks":"Training and capacity","Tavern":"Leather and morale",
	"Church":"Public happiness","Hospital":"Herbs and recovery","School":"Faster learning","Library":"Research stardust",
	"Mine":"Iron, coal and gems","Stables":"Ride a horse","Warehouse":"Water and tools","Mage tower":"Restores mana",
	"Wall":"Reduces siege damage","Gate":"Protects food stores","Watchtower":"Archer support","Bridge":"Cheaper travel","Port":"Trading income"}
var serial := 6
var weather := "Clear"
var season := "Spring"
var departed: Array = []
var unlimited := false
var food: int = 100
var chronicle: Array[String] = []
var rng := RandomNumberGenerator.new()
## A kingdom founded on empty land, until its first village stands. Saved with the world.
var bare := false
var farmstead := false # optional campaign opening; derived from saved world.farmstead
## Buildings too worn to be used. Worked out from their wear, not saved.
var shut := {}
const FIRST = ["House","Farm","Sawmill","Quarry","Market"]
func _init():
	rng.seed = 421
	for i in range(NAMES.size()):
		people.append({"name":NAMES[i],"job":JOBS[i],"trait":TRAITS[i],"pet":PETS[i],"hunger":20,"energy":90,"trust":50,"wealth":10,"activity":"Resting","friend":(i+1)%6})
	for p in people:
		settle(p)

func settle(p: Dictionary):
	p.merge({"age":rng.randi_range(18,42),"health":100,"happiness":60,"loyalty":55,"skill":1,
		"belief": ["River","Sun","Oak"][rng.randi_range(0,2)],"reputation":0,"memories":[],"bonds":{},
		"ambition":["Master a trade","Join the guard","Build a family"][rng.randi_range(0,2)],"parents":[]})

## Bare land: nobody, nothing built, nothing in store.
func clear_land():
	bare=true
	people.clear()
	buildings={}
	businesses={}
	gold=0
	wood=0
	stone=0
	food=0
	for k in stock:
		stock[k]=25 if k=="water" else (20 if k=="mana" else 0)

## Somebody sees the smoke. They come by themselves, one at a time, with a trade of their own.
func welcome():
	if not bare or level("House")==0 or hour%2!=0 or food<6 or people.size()>=NAMES.size():
		return
	var i:=people.size()
	var p:={"name":NAMES[i],"job":JOBS[i],"trait":TRAITS[rng.randi_range(0,5)],"pet":PETS[i],"hunger":20,"energy":90,"trust":50,"wealth":10,"activity":"Resting","friend":0}
	settle(p)
	people.append(p)
	print("TK_SETTLER ",people.size())
	if i==1:
		people[0].friend=1
	record(p.name+(" saw your chimney smoke, and stayed." if i==0 else " walked into the valley and picked a bed."))
	if people.size()==NAMES.size():
		for k in people.size():
			people[k].friend=(k+rng.randi_range(1,5))%people.size()

const SURNAMES:=["Ashby","Barrow","Cobb","Dell","Elder","Fairway","Gorse","Hollin","Inkpen","Jessop","Kettle","Larch","Mossop","Nettle","Oakes","Penny","Quince","Reed","Sorrel","Thatch","Underhill","Vetch","Wick","Yarrow","Bramble","Copper","Drover","Fennel","Garland","Hart","Ivory","Lantern","Marsh","Pepper","Rook","Salter","Tansy","Willow"]
## A first name and a family name that nobody here has, or had. Children take a parent's.
func full_name(first:String, parents:Array) -> String:
	var taken:={}
	for p in people: taken[p.name]=true
	var tries:=[]
	for parent in parents:
		var bits: PackedStringArray=str(parent).split(" ")
		if bits.size()==2 and not bits[1].is_valid_int(): tries.append(bits[1])
	for i in SURNAMES.size(): tries.append(SURNAMES[(serial*7+i)%SURNAMES.size()])
	for family in tries:
		if not taken.has(first+" "+family) and not departed.any(func(line):return str(line).contains(first+" "+family)): return first+" "+family
	return first+" "+str(serial)

func arrive(parents: Array = []):
	serial += 1
	var title: String = ["Fenn","Iris","Gale","Pip","Una","Lark","Nico","Quill","Tove","Kit","Fern","Linn"][rng.randi_range(0,11)]
	var p := {"name":full_name(title,parents),"job":"Child" if parents else "Settler","trait":TRAITS[rng.randi_range(0,5)],
		"pet":PETS[rng.randi_range(0,5)],"hunger":20,"energy":90,"trust":50,"wealth":5,
		"activity":"Resting","friend":rng.randi_range(0,maxi(0,people.size()-1)),"parents":parents}
	settle(p)
	if parents:
		p.age = 0
		for parent in people:
			if parent.name in parents:
				parent["child"]=p.name
				if rng.randf()<0.6:
					p.trait=parent.trait
		var kin:=people.filter(func(q):return q.name in parents)
		if kin.size()==2: Looks.inherit(p,kin[0],kin[1])
		elif kin.size()==1: Looks.inherit(p,kin[0],kin[0])
	people.append(p)
	record(p.name+(" was born to "+" and ".join(parents)+"." if parents else " settled in the valley."))

func level(kind: String) -> int:
	return buildings.get(kind,0)

func beds() -> int:
	return 0 if bare and level("House")==0 else mini(500,6+level("House")*6)

func army_limit() -> int:
	return 0 if bare and level("House")==0 else 5+5*level("House")+10*level("Barracks")+5*level("Castle")

func remember(p: Dictionary, line: String):
	p.memories.append(line)
	if p.memories.size()>6:
		p.memories.pop_front()
	record(p.name+" "+line)

func advance():
	advance_economy()
	welcome()
	hour += 1
	if hour >= 24:
		hour = 0
		day += 1
		dawn()
	for p in people:
		p.hunger = mini(100,p.hunger+5)
		if p.hunger >= 50 and food > 0:
			food -= 1
			p.hunger = maxi(0,p.hunger-40)
			p.activity = "Eating"
		else:
			p.activity=doing(p)
			match p.activity:
				"Sleeping","Recovering": p.energy=mini(100,p.energy+16)
				"Working":
					p.energy=maxi(0,p.energy-6)
					p.wealth+=2
					match p.job:
						"Farmer": food+=1
						"Lumberjack": wood+=1
						"Miner": stone+=1
						"Baker": food+=2
				"Learning","Studying":
					p.energy=maxi(0,p.energy-4)
					if p.age>=16: p.skill=mini(100,p.skill+1)
				_: p.energy=maxi(0,p.energy-2)
	for p in people:
		p["health"] = clampi(int(p.get("health",100)) + (-2 if p.hunger>=80 else 1+level("Hospital")),0,100)
		p["happiness"] = clampi(int(p.get("happiness",60)) + (-2 if p.hunger>=65 else (1 if p.activity=="Socializing" else 0)),0,100)
		if p.health<35:
			p.activity="Recovering"
	if hour == 18 and people.size()>1:
		advance_relationships()
		advance_businesses()
		var i := rng.randi_range(0,people.size()-1)
		var p := people[i]
		var friend := people[int(p.friend)]
		record(str(p.name)+" shared gossip with "+str(friend.name)+".")
## When each trade gets up and goes home: [start, end]. Ends past midnight carry over.
const SHIFTS={"Baker":[4,13],"Innkeeper":[13,23],"Farmer":[5,15],"Merchant":[8,18],"Healer":[8,18],"Scholar":[9,17],"Smith":[7,16],"Miner":[7,16],"Lumberjack":[7,16],"Builder":[7,16],"Wizard":[11,21],"Knight":[6,18],"Settler":[7,16]}
func shift(p:Dictionary) -> Array:
	if p.job=="Knight" and absi(hash(p.name))%2: return [18,30]      # the night watch
	return SHIFTS.get(p.job,[7,16])

## What somebody is up to at this hour. Everybody keeps their own.
func doing(p:Dictionary) -> String:
	if p.age<3: return "Sleeping" if hour<7 or hour>=18 or hour in [12,13] else "Playing"
	if p.age<12:
		if hour<7 or hour>=20: return "Sleeping"
		return "Studying" if hour>=8 and hour<13 and level("School")>0 else "Playing"
	if p.age<16:
		if hour<6 or hour>=21: return "Sleeping"
		return "Learning" if hour>=8 and hour<15 else ("Playing" if hour<18 else "Socializing")
	var s:=shift(p)
	var at:=hour+24 if s[1]>24 and hour<s[1]-24 else hour
	var up: int=(s[0]-1+24)%24          # out of bed an hour before
	var slept:=(hour-(up-8)+24)%24
	if slept<8 and not (at>=s[0] and at<s[1]): return "Sleeping"
	if p.health<35: return "Recovering"
	if p.energy<14: return "Sleeping"
	if p.age>=64: return "Working" if at>=s[0]+2 and at<s[0]+5 else CitizenAI.leisure(p,self)
	return "Working" if at>=s[0] and at<s[1] else CitizenAI.leisure(p,self)

func run(kind:String) -> int:
	return 0 if shut.has(kind) else level(kind)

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
	remember(people[i],"received a royal gift.")
	return true
func price(kind: String) -> Array:
	var rank := level(kind)
	var base: Array=PLANS[kind]
	if rank==0:
		base=base.duplicate()
		if bare and kind in FIRST and not farmstead:
			base[2]=0          # nobody asks for gold before there is any
		return base
	var factor := 1+rank*rank
	return [base[0]*factor,base[1]*factor,base[2]*factor,base[3]+rank]

func construct(kind: String) -> bool:
	if not PLANS.has(kind) or projects.size()>=3:
		return false
	for project in projects:
		if project.kind==kind:
			return false
	if level(kind)>=100:
		return false
	var cost := price(kind)
	if wood<cost[0] or stone<cost[1] or gold<cost[2]:
		return false
	wood -= cost[0]
	stone -= cost[1]
	gold -= cost[2]
	projects.append({"kind":kind,"remaining":cost[3],"hours":cost[3]})
	record("Construction began on a "+kind+".")
	return true
func advance_economy():
	for i in range(projects.size()-1,-1,-1):
		projects[i].remaining -= 1
		if projects[i].remaining<=0:
			var kind: String = projects[i].kind
			buildings[kind] = int(buildings.get(kind,0))+1
			print("TK_FINISHED ",kind," level=",buildings[kind])
			record(kind+" construction completed.")
			projects.remove_at(i)
	var harvest := run("Farm")*(1 if season=="Winter" or weather=="Thunder" else 2)
	if hour%6==0:
		stock.water=maxi(0,stock.water-run("Farm"))
	food+=harvest if stock.water>0 else harvest/2
	if hour%4==0:
		stock.iron+=run("Mine")
		stock.coal+=run("Mine")
		if level("Forge") and stock.iron>=2 and stock.coal>=1:
			stock.iron-=2
			stock.coal-=1
			stock.metal+=1
	stock.grain += run("Farm")*2
	stock.ore += run("Quarry")
	wood += run("Sawmill")*2
	stone += run("Quarry")*2
	if hour>=8 and hour<18:
		gold += run("Market")*2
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
		if score>=80 and p.age>=18 and other.age>=18 and not related(p,other) and not p.has("partner") and not other.has("partner") and not p.has("courting") and not other.has("courting"):
			p["partner"]=other.name
			other["partner"]=p.name
			record("%s and %s married." % [p.name,other.name])
			vows.append([p.name,other.name])
		if score<=15 and not p.get("feud",false):
			p["feud"]=true
			record("%s began a feud with %s." % [p.name,other.name])
		elif score>=45 and p.get("feud",false):
			p["feud"]=false
			record("%s reconciled with %s." % [p.name,other.name])

func related(p: Dictionary, other: Dictionary) -> bool:
	if p.name in other.parents or other.name in p.parents:
		return true
	for parent in p.parents:
		if parent in other.parents:
			return true
	return false

var autonomous:=false # computed from campaign settings, no separate save field
var aging:=true
var mortality:=true

func dawn():
	season=["Spring","Summer","Autumn","Winter"][(day/3)%4]
	weather=["Clear","Clear","Fog","Thunder","Snow" if season=="Winter" else "Rain"][rng.randi_range(0,4)]
	var upkeep := 0
	for n in buildings.values():
		upkeep+=n
	gold=maxi(0,gold-upkeep/4+level("Port")*4+level("Town hall")*3)
	stock.water+=5+level("Warehouse")*4+(8 if weather in ["Rain","Thunder"] else 0)
	stock.herbs+=level("Hospital")
	stock.leather+=level("Tavern")
	stock.mana=mini(100,stock.mana+5+level("Mage tower")*10)
	stock.stardust+=level("Library")
	stock.gems+=level("Mine")
	stock.tools+=level("Warehouse")
	for p in people:             # children shoot up, grown people take their time
		if aging and (p.age<16 or day%4==0): p.age+=1
		if p.age==12 and not p.has("trade"): apprentice(p)
	for i in range(people.size()-1,-1,-1):
		var p := people[i]
		if not mortality: p.health=maxi(1,p.health)
		if ((mortality and (p.health<=0 or p.age>=82)) or p.loyalty<=0) and people.size()>1:
			var line: String = p.name+(" emigrated." if p.loyalty<=0 and p.health>0 else " died aged %d."%p.age)
			record(line)
			departed.append(line)
			if departed.size()>100:
				departed.pop_front()
			people.remove_at(i)
			if line.contains(" died "): inherit(p)
			for q in people:
				if q.get("partner","")==p.name:
					q.erase("partner")
				if q.friend==i:
					q.friend=rng.randi_range(0,people.size()-1)
				elif q.friend>i:
					q.friend-=1
			continue
		if p.age>=16 and p.job=="Child" and p.get("trade","") in SHIFTS:
			p.job=p.trade
			p.skill=mini(60,p.skill+12)
			remember(p,"finished learning, and is a %s now."%p.job.to_lower())
		if not autonomous and not p.get("appointed",false) and p.age>=16 and (p.job in ["Settler","Child"] or p.happiness<30 or (food<15 and p.job!="Baker")):
			var next_job:=CitizenAI.trade(p,self)
			if next_job!=p.job:
				p.job=next_job
				remember(p,"took work as a "+p.job+".")
		if p.age>=16 or level("School")>0:
			p.skill=mini(100,p.skill+1+level("School"))
		p.happiness=clampi(p.happiness+level("Church")+level("Tavern"),0,100)
		p.loyalty=clampi(p.loyalty+signi(p.happiness-45)+signi(p.trust-50),0,100)
		if p.wealth>=6 and level("Market"):
			p.wealth-=6
			gold+=2
			p.happiness=mini(100,p.happiness+2)
		if p.has("partner") and p.age>=18 and p.age<48 and people.size()<beds() and rng.randf()<0.10:
			var born:=people.filter(func(q):return p.name in q.parents).size()
			if born<3 and people.any(func(q):return q.name==p.partner and q.age<48): arrive([p.name,p.partner])
		if day%16==0 and people.size()>1:
			p.friend=(p.friend+1)%people.size()
	if not bare and food>25 and people.size()<beds() and (people.size()<6 or day%3==0):
		arrive()

## What somebody leaves behind: savings to the family, and the workbench to a child who can use it.
func inherit(p:Dictionary):
	var kin:=people.filter(func(q):return p.name in q.parents)
	var left:=people.filter(func(q):return q.get("partner","")==p.name)
	var heirs: Array=left if left else kin
	if heirs.is_empty(): return
	for q in heirs: q.wealth+=maxi(0,p.wealth)/heirs.size()
	for q in kin:
		if q.age>=16 and p.job in SHIFTS and p.job!="Settler" and q.job!=p.job and q.job!="Knight":
			q.job=p.job
			q.skill=mini(100,maxi(q.skill,p.skill/2)+5)
			remember(q,"took over the work of %s."%p.name)
			record("%s took over as %s from %s."%[q.name,p.job.to_lower(),p.name])
			break

## At twelve everybody picks somebody to learn from: often a parent, sometimes not.
func apprentice(p:Dictionary):
	var masters:=people.filter(func(q):return q.age>=16 and q.job in SHIFTS and q.job!="Settler")
	if masters.is_empty(): return
	var own:=masters.filter(func(q):return q.name in p.parents)
	var one: Dictionary=(own if own and rng.randf()<0.6 else masters)[0 if own else rng.randi_range(0,masters.size()-1)]
	p["trade"]=one.job
	p["master"]=one.name
	remember(p,"started learning from %s, the %s."%[one.name,one.job.to_lower()])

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
