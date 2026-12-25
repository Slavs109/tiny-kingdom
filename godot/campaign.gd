extends RefCounted
## One clock, one random stream per domain, one snapshot for all systems.
const MODES = ["Kingdom","Sandbox","Adventure","Observer"]
const BIOMES = ["Grasslands","Forest","Mountains","Desert","Snowlands","Swamp","Islands","Volcano","Magic woods","Blight"]
const SITES = ["Village","Cave","Ruins","Dungeon","Lost temple","Old keep","Dragon lair","Buried vault","Fey court","Sunken city"]
const UNITS = {
	# gold, food, health, damage, reach, speed, sprite
	"Infantry":[15,10,48,9,62,82,40],"Archers":[23,12,28,8,300,70,13],
	"Pikemen":[21,12,50,12,94,68,41],"Cavalry":[32,18,64,16,66,142,40],
	"Knights":[38,20,85,17,70,70,12],"Ballista":[45,25,48,25,400,38,37],
	"Battle mages":[42,15,35,17,255,72,14],"Royal guard":[55,20,96,20,75,85,43],
	"Gryphons":[85,30,125,32,120,120,47]}
const SKILLS = {"Steel":["Riposte","Royal charge"],"Arcana":["Starfall","Wildfire"],"Stewardship":["Forager","Prosperity"]}
## attack, guard, how it is come by: "" given, "forge" 25 gold and 3 iron, "smith" needs a Forge building, "legend" from a boss, "rank" earned
const GEAR = {"Walking stick":[-2,0,""],"Oak blade":[0,0,"carve"],"Iron blade":[6,0,"forge"],"Sunbreaker":[19,0,"legend"],
	"Briar club":[7,0,"loot"],"Long spear":[8,0,"loot"],"Frostbite":[9,0,"loot"],"Cinderfang":[10,0,"loot"],"Moonblade":[11,0,"loot"],"Twin axe":[13,0,"loot"],"Thunder hammer":[14,0,"loot"],"Oathkeeper":[16,0,"loot"],
	"Patched shirt":[0,0,""],"Wool cloak":[0,1,"weave"],"Mail":[0,4,"forge"],"Plate":[0,7,"smith"],"Dragon coat":[0,9,"legend"],"Founder's mantle":[0,2,"rank"],"Royal robes":[0,3,"rank"]}
const ARMOR = ["Patched shirt","Wool cloak","Mail","Plate","Dragon coat","Founder's mantle","Royal robes"]
const PRICES = {"carve":[0,6,0,0],"weave":[8,0,0,0],"forge":[25,0,3,0],"smith":[60,0,4,3]}
const Pets = preload("res://pets.gd")
const Romance=preload("res://romance.gd")
const Estate=preload("res://estate.gd")
const VillageAI=preload("res://village_ai.gd")
const Saga=preload("res://saga.gd")
const Loot=preload("res://loot.gd")
const Wonders=preload("res://wonders.gd")
const Moments=preload("res://moments.gd")
const Kennel=preload("res://kennel.gd")
const Tales=preload("res://tales.gd")
const Look={"Mage":14,"Cleric":38,"Paladin":43,"Ranger":13,"Berserker":42,"Rogue":45,"Druid":7,"Necromancer":44,"Summoner":14,"Bard":39,"Warrior":40,"Alchemist":7}
var town = preload("res://town.gd").new()
var heroes = preload("res://heroes.gd").new()
var realms = preload("res://realms.gd").new()
var court = preload("res://court.gd").new()
var director = preload("res://director.gd").new()
var quests = preload("res://quests.gd").new()
var combat = preload("res://combat.gd").new()
var battle = preload("res://battle.gd").new()
var world := {"seed":0,"mode":"Kingdom","regions":[],"place":0,"army":{},"rank":1,"army_xp":0,"morale":75,
	"formation":"Line","commander":"","merchant":false,"last_story":-1,"won":0,"rumor":"","legends":[],"tutor":true,
	"year":1,"quest":0,"debt":0,"quests":[],"reward":0}
var player := {"pos":Vector2(631,535),"dog":Vector2(716,551),"bond":25,"loyalty":45,"level":1,"xp":0,"points":1,
	"skills":[],"hp":120,"mount":false,"gear":["Oak blade","Wool cloak"],"items":["Oak blade","Wool cloak"],"gathered":0,
	"color":0,"dante":"Following","last_pet":-1,"last_gather":-1,"last_place":-1}
var slot := -1
var protected := false

func start(number: int, mode: String, title: String, face: int, rich: bool=false, empty: bool=false):
	world.seed=number
	world.mode=mode
	world["village_autonomy"]=false
	town.rng.seed=number
	director.rng.seed=number^827
	court.state.name=title.strip_edges().left(18) if title.strip_edges()!="" else "Bram"
	court.state.portrait=face
	for p in town.people:
		p.age=town.rng.randi_range(18,43)
		p.trait=town.TRAITS[town.rng.randi_range(0,5)]
		p.friend=(town.people.find(p)+town.rng.randi_range(1,5))%6
	town.buildings={"House":1,"Farm":1,"Market":1}
	town.unlimited=mode=="Sandbox" and rich
	realms.establish(town)
	var terrain:=BIOMES.duplicate()
	var sites:=SITES.duplicate()
	for i in range(20):
		if i==10:
			terrain=BIOMES.duplicate()
			sites=SITES.duplicate()
		var biome=terrain.pop_at(0 if i==0 else town.rng.randi_range(0,terrain.size()-1))
		var site=sites.pop_at(0 if i==0 else town.rng.randi_range(0,sites.size()-1))
		var place_name: String=["Fox","Glen","Moss","Sun","Oak","Ash","Blue","Wren","Iron","Dusk"][town.rng.randi_range(0,9)]
		world.regions.append({"biome":biome,"site":site,"seen":i==0,"cleared":i==0,"depth":0,
			"title":"Clover Hollow" if i==0 else place_name+["wick","mere","fell","gate","down","bay"][town.rng.randi_range(0,5)],
			"x":town.rng.randi_range(-14,14),"y":town.rng.randi_range(-10,10),"enemy":town.rng.randi_range(0,7)})
	if mode=="Adventure":
		heroes.recruit("Ranger",town)
		player.items.append("Iron blade")
		player.gear[0]="Iron blade"
		player.points=2
	# Everybody begins in a patched shirt, whatever the crown on the box says.
	for i in 2:
		var plain: String=["Walking stick","Patched shirt"][i]
		if player.gear[i] in ["Oak blade","Wool cloak"]:
			player.gear[i]=plain
		player.items.erase(["Oak blade","Wool cloak"][i])
		if not plain in player.items:
			player.items.push_front(plain)
	world["overhead"]=true
	player.pos=Vector2(1235,1010)
	player.dog=Vector2(1150,1030)
	Pets.book(self)
	refill()
	if empty:
		town.clear_land()
		world["bare"]=true
	else:
		quests.advance(town,court)
	town.record("House "+court.state.house+" founded Clover Hollow.")
	world.rumor="The last watchman saw a crown made of fire beyond the eastern pass."

## The playable Kingdom opening is a single peasant's working farm, not a kingdom.
## The old empty-land API remains available for legacy saves and sandbox tests.
func start_farmstead():
	town.clear_land()
	world["bare"]=true
	world["farmstead"]=true
	world["village_autonomy"]=true
	town.farmstead=true
	town.buildings={"Farm":1}
	town.wood=14
	town.stone=6
	town.food=12
	town.gold=0
	town.stock.grain=16
	town.stock.water=25
	var s:=Estate.st(self)
	s.hatched=1
	var r:=Estate.dice(self,1)
	Estate.newborn(self,"hen","f",2,0,r)
	Estate.newborn(self,"hen","f",2,0,r)
	Estate.sow(self,0,"wheat")
	Estate.sow(self,1,"turnip")
	s.fields[0].age=float(Estate.CROPS.wheat[0]*24)
	s.fields[0].wet=12
	s.fields[1].age=24.0
	s.fields[1].wet=18
	town.record("A peasant began with two fields and two hens.")

func refill():
	if town.unlimited:
		for k in ["gold","wood","stone","food"]:
			town.set(k,99999)
		for k in town.stock:
			town.stock[k]=9999

func gain(amount: int):
	player.xp+=roundi(amount*(1.0+0.06*Estate.stat(self,"wit"))*(1.15 if Wonders.done(self,"Observatory") else 1.0))
	while player.xp>=player.level*50:
		player.xp-=player.level*50
		player.level+=1
		player.points+=1
		player.hp=120
		town.record(court.state.name+" reached level "+str(player.level)+".")

func learn(skill: String) -> bool:
	for branch in SKILLS.values():
		if skill in branch and not skill in player.skills and player.points>0:
			if skill==branch[1] and not branch[0] in player.skills:
				return false
			player.points-=1
			player.skills.append(skill)
			return true
	return false

func cost(item:String) -> Array:
	return PRICES.get(GEAR[item][2],[])

func equip(item: String) -> bool:
	if not GEAR.has(item):
		return false
	if not item in player.items:
		var price:=cost(item)
		if price.is_empty() or town.gold<price[0] or town.wood<price[1] or town.stock.iron<price[2] or town.stock.metal<price[3]:
			return false
		if GEAR[item][2]=="smith" and town.level("Forge")==0:
			return false
		town.gold-=price[0]
		town.wood-=price[1]
		town.stock.iron-=price[2]
		town.stock.metal-=price[3]
		player.items.append(item)
	player.gear[int(item in ARMOR)]=item
	return true

## 0 peasant, 1 settler, 2 founder, 3 reeve, 4 baron, 5 king
func standing() -> int:
	if town.bare:
		return 1 if town.level("House") else 0
	if town.level("Castle"):
		return 5 if town.people.size()>=12 or town.level("Castle")>=2 else 4
	return 3 if town.level("Town hall") else 2

func title() -> String:
	return [["Peasant","Settler","Founder","Reeve","Baron","King"],["Peasant","Settler","Founder","Reeve","Baroness","Queen"]][court.state.portrait][standing()]

## A step up comes with something to wear.
func rise():
	var n:=standing()
	if n<=int(world.get("standing",0)):
		return
	world["standing"]=n
	if n>0:
		town.record("%s is now called %s."%[court.state.name,title().to_lower()])
		world["risen"]=title()
	for step in [[2,"Founder's mantle"],[5,"Royal robes"]]:
		if n>=step[0] and not step[1] in player.items:
			player.items.append(step[1])
			if GEAR[player.gear[1]][1]<=2:
				player.gear[1]=step[1]

func pet_stage(name:String) -> int:
	return Pets.stage(self,name)

func tend(play: bool) -> bool:
	var hour: int=town.day*24+town.hour
	if (play and player.last_pet==hour) or (not play and town.food<2):
		return false
	if play:
		player.last_pet=hour
	else:
		town.food-=2
	player.bond=mini(100,player.bond+5)
	player.loyalty=mini(100,player.loyalty+(3 if play else 6))
	player.dante="Playing" if play else "Eating"
	if player.bond==50:
		town.record("Dante learned to sniff out hidden gems.")
	return true

func gather(resource: String) -> int:
	if not resource in ["wood","stone","food"]:
		return 0
	var count:=6+(4 if "Forager" in player.skills else 0)+Estate.stat(self,"might")/2
	count+=2 if (resource=="wood" and Pets.has(self,"Bramble")) or (resource=="stone" and Pets.has(self,"Sky")) else 0
	count+=1 if resource=="food" and Pets.has(self,"Marmalade") else 0
	town.set(resource,town.get(resource)+count)
	player.gathered+=1
	if player.bond>=50 and player.gathered%maxi(1,4-Estate.pet_stat(self,"Dante","luck")/3)==0:
		town.stock.gems+=1
	gain(4)
	return count

func recruit(kind: String) -> bool:
	if not UNITS.has(kind) or realms.army+5>town.army_limit():
		return false
	var price: Array=UNITS[kind]
	if town.gold<price[0] or town.food<price[1]:
		return false
	town.gold-=price[0]
	town.food-=price[1]
	realms.army+=5
	world.army[kind]=world.army.get(kind,0)+5
	return true

func train() -> bool:
	if town.gold<25 or realms.army<=0 or world.rank>=10:
		return false
	town.gold-=25
	world.rank+=1
	world.morale=mini(100,world.morale+5+town.level("Barracks"))
	return true

func diplomacy(i: int, action: String) -> bool:
	var r: Dictionary=realms.realms[i]
	if action=="Marriage":
		if court.state.age<18 or r.relation<35 or court.state.spouse!="" or r.pact=="War" or town.gold<30:
			return false
		town.gold-=30
		court.state.spouse="Heir of "+r.name
		r.marriage=true
		r.pact="Alliance"
		r.relation=100
		town.record("A marriage united House "+court.state.house+" and "+r.name+".")
		return true
	if action=="Campaign":
		if combat.active or r.pact!="War" or realms.army<5 or r.land<=1 or town.food<15 or battle.active:
			return false
		town.food-=15
		battle.begin(self,"Siege",i)
		return true
	return realms.act(i,action,town)

func nearby(i: int) -> bool:
	return absi(i%5-world.place%5)+absi(i/5-world.place/5)==1

# The five columns are stable across old and new maps. A district has four sites.
const PROVINCES=[
	["Clover Vale","wool","Shepherds at the ford trade fleece by lantern light."],
	["The Salt Roads","flour","The salt pans feed a hundred hungry bakers."],
	["Copper March","linen","Miners pay well for fresh work shirts."],
	["Thornwood","cheese","No cheese cart has ever left the forest full."],
	["Ember Coast","oil","The beacon keepers buy oil by the barrel."]]

func route_to(i:int) -> String:
	if i<=0 or i>=20 or i==world.place or not world.regions[i].seen: return ""
	if town.level("Port") and (i%5==4 or world.regions[i].biome=="Islands") and town.gold>=6: return "Ship"
	if town.level("Stables") and world.regions[i].cleared and town.food>=6: return "Caravan"
	if town.level("Mage tower") and town.stock.mana>=12: return "Portal"
	return ""

func travel(i: int, route:String="") -> bool:
	if i<0 or i>=20 or battle.active or combat.active:
		return false
	var price:=2 if town.level("Bridge") or world.mode=="Adventure" else 4
	if route!="":
		if route!=route_to(i) or world.mode=="Observer": return false
		match route:
			"Ship": town.gold-=6
			"Caravan": town.food-=6
			"Portal": town.stock.mana-=12
		town.record("%s to %s."%[route,world.regions[i].title])
	elif i!=0:
		if not nearby(i) or town.food<price: return false
		town.food-=price
	world.place=i
	var place: Dictionary=world.regions[i]
	player.pos=Vector2(330,540) if i else Vector2(300,935)
	player.dog=Vector2(260,556) if i else Vector2(240,950)
	if not place.seen:
		place.seen=true
		gain(15)
		town.stock.herbs+=2
		town.record("Discovered "+place.title+" in the "+place.biome+".")
		if town.rng.randf()<0.3:
			world.merchant=true
		elif town.rng.randf()<0.35:
			battle.begin(self,"Ambush")
	return true

func trade(item: String, buy: bool) -> bool:
	if item=="food":
		return town.buy_food() if buy else town.sell_food()
	if not town.stock.has(item):
		return false
	var price:=12 if item in ["gems","stardust","metal"] else 6
	if buy:
		if town.gold<price or (item=="stardust" and not world.merchant):
			return false
		town.gold-=price
		town.stock[item]+=1
	else:
		if town.stock[item]<1:
			return false
		town.stock[item]-=1
		town.gold+=price/2+int(world.merchant)
	return true

## The first village stands: a roof, a field and six people. Now the wider world takes notice.
func settle_in():
	if town.bare and town.level("House") and town.level("Farm") and town.people.size()>=6:
		town.bare=false
		town.farmstead=false
		world.erase("bare")
		world.erase("farmstead")
		realms.last_day=town.day
		court.state.last_day=town.day
		director.last_day=town.day
		town.gold+=40
		gain(20)
		town.record("Clover Hollow has a name on the map. The first taxes came to 40 gold.")
		Pets.meet(self,"Marmalade")

func advance():
	var rules:Dictionary={}
	if world.mode=="Sandbox" and world.get("rules") is Dictionary:
		rules=world.rules
	town.farmstead=world.get("farmstead",false)==true and town.bare
	town.autonomous=VillageAI.enabled(self) and not town.bare
	town.aging=rules.get("aging",true)!=false
	town.mortality=rules.get("mortality",true)!=false
	town.advance()
	Estate.hour(self)
	Moments.hour(self)
	Kennel.hour(self)
	settle_in()
	rise()
	if town.hour==0:
		VillageAI.daily(self)
		world.year=1+town.day/12
		world.merchant=town.day%4==1
		Wonders.dawn(self)
		world.morale=clampi(world.morale+(3 if town.food>=realms.army/3 else -15),0,100)
		town.food=maxi(0,town.food-realms.army/3)
		if "Prosperity" in player.skills:
			town.gold+=12
		if world.mode=="Observer":
			observe()
		if not town.bare:
			story()
	if town.hour==6:
		player.hp=mini(120,player.hp+30)
		player.loyalty=maxi(0,player.loyalty-1)
	if town.hour==18 and town.people:
		var p: Dictionary=town.people[town.rng.randi_range(0,town.people.size()-1)]
		p.happiness=mini(100,p.happiness+4)
		town.remember(p,"played fetch with Dante.")
	player.dante="Sleeping" if town.hour>=22 or town.hour<6 else "Following"
	if not town.bare:
		realms.advance(town)
		court.advance(town,rules.get("double_tax")==true)
		Romance.dawn(self)
		if rules.get("events",true)!=false: director.advance(town,court,player)
		quests.advance(town,court)
	refill()

func council():
	if world.get("dilemma",{}):
		if world.mode=="Observer":
			choose_story(town.gold>=15)
		return
	var dilemma:={}
	var s: Dictionary=court.state
	if s.has("pretender"):
		dilemma={"name":"A crown divided","detail":s.pretender+" has raised a rebel army.",
			"offer":"Cede a province","deny":"Defend the keep","type":"claim"}
	elif town.food<12 and s.crimes>=2:
		dilemma={"name":"The baker’s key","detail":"A crowd is at the granary. Open the palace stores or order the guard to disperse them?",
			"offer":"Buy grain • 15g","deny":"Break the strike","type":"grain"}
	elif town.day%11==0 and world.commander!="":
		dilemma={"name":"An unsigned letter","detail":world.commander+" has an offer from a rival court. Pay the company or risk losing its leader.",
			"offer":"Pay arrears • 15g","deny":"Call their bluff","type":"mutiny"}
	elif town.day%8==0 and s.heirs and not s.has("missing"):
		s.missing=s.heirs.pop_front()
		dilemma={"name":"Footprints by the ford","detail":s.missing.name+" vanished on a hunt. The ferryman will guide a search for a price.",
			"offer":"Send riders • 15g","deny":"Send Dante","type":"search"}
	elif town.day%6==0:
		var citizen: Dictionary=town.people[town.rng.randi_range(0,town.people.size()-1)]
		dilemma={"name":"The lantern prophecy","detail":citizen.name+" dreams of fire under the keep. Trust the warning or use the candles for a feast?",
			"offer":"Ward the keep • 15g","deny":"Hold a vigil","type":"prophecy","witness":citizen.name}
	if dilemma:
		world.dilemma=dilemma
		world.rumor=dilemma.detail
		town.record(dilemma.detail)

func choose_story(accept:bool) -> bool:
	var d: Dictionary=world.get("dilemma",{})
	if d.is_empty() or battle.active or combat.active:
		return false
	if d.type=="claim" and accept and realms.land<2:
		return false
	if accept and d.type!="claim":
		if town.gold<15:
			return false
		town.gold-=15
	var s: Dictionary=court.state
	var outcome: String
	match d.type:
		"claim":
			if accept or world.mode=="Observer":
				realms.land=maxi(1,realms.land-1)
				outcome=s.pretender+" took a border holding in return for peace."
			else:
				battle.begin(self,"Civil war")
				outcome="The royal guard marched against "+s.pretender+"."
			s.erase("pretender")
		"grain":
			if accept:
				town.food+=45
				s.crimes=maxi(0,s.crimes-2)
				outcome="Bread was shared. The strike ended."
			else:
				for p in town.people:
					p.loyalty=maxi(0,p.loyalty-20)
				world.morale=maxi(0,world.morale-15)
				outcome="The guard dispersed the crowd. Trust faltered."
		"mutiny":
			if accept:
				world.morale=100
				outcome="The garrison renewed its oaths."
			else:
				outcome=world.commander+" defected to "+realms.realms[2].name+"."
				for h in heroes.roster:
					if h.name==world.commander:
						h.fate="Defected"
						h.party=false
				realms.realms[2].army+=5
				world.commander=""
		"search":
			if accept or player.bond>=45:
				s.heirs.push_front(s.missing)
				outcome=s.missing.name+" returned safely with "+("the riders." if accept else "Dante.")
				player.bond=mini(100,player.bond+5)
			else:
				s.claims.append(s.missing)
				outcome="Dante lost the trail. A rival house sheltered "+s.missing.name+"."
			s.erase("missing")
		"prophecy":
			if accept:
				town.stock.stardust+=2
				town.stock.mana+=10
				outcome=d.witness+" found star metal under the hearth."
			else:
				town.wood=maxi(0,town.wood-20)
				s.factions.Clergy=mini(100,s.factions.Clergy+12)
				outcome="The clergy sang through the night. The timber shed burned."
	world.legends.append(outcome)
	world.rumor=outcome
	town.record(outcome)
	world.erase("dilemma")
	return true

func story():
	council()
	var p: Dictionary=town.people[town.rng.randi_range(0,town.people.size()-1)]
	if town.food<12 or p.loyalty<20:
		court.state.crimes+=1
		town.gold=maxi(0,town.gold-5)
		p.wealth+=5
		p.reputation-=4
		town.remember(p,"stole from the crown to buy bread.")
		if court.state.crimes>3:
			court.state.factions.Workers=10
			town.remember(p,"led a revolt that closed the market.")
			town.buildings["Market"]=maxi(0,town.level("Market")-1)
	elif p.age>=18 and p.skill>=12 and p.reputation>=0 and p.job!="Knight" and not p.get("appointed",false) and town.rng.randf()<0.23:
		var role: String=p.job
		if heroes.recruit("Knight",town):
			heroes.roster.back().name=p.name+" of Clover"
			heroes.roster.back().bio="Served as a "+role+" before joining the royal guard."
			p.job="Knight"
			p.reputation+=15
			world.legends.append(p.name+" rose from "+role+" to knight.")
			town.remember(p,"swore the oath of the guard.")
	elif town.day%9==0:
		var r: Dictionary=realms.realms[town.rng.randi_range(0,2)]
		r.army=maxi(0,r.army-5)
		world.rumor="A dragon struck "+r.name+". Five guards fell."
		town.record(world.rumor)
	elif p.trait=="Curious" and p.skill>=4 and not p.get("appointed",false):
		p.job="Wizard"
		town.stock.mana+=5
		town.remember(p,"found a spell hidden under the millstone.")
	if world.legends.size()>100:
		world.legends.pop_front()

func observe():
	if director.pending:
		if not director.resolve("Relief",town,court,player):
			director.resolve("Ignore",town,court,player)
	if court.state.spouse=="":
		court.act("Marry",town)
	elif court.state.heirs.size()<2:
		court.act("Welcome heir",town)
	for k in ["Sawmill","Quarry","Mine","House","Bakery","Forge","Town hall","Barracks","School","Library","Port"]:
		if town.level(k)==0:
			town.construct(k)
			break
	if town.food<30:
		town.construct("Farm")
	if town.gold>100:
		recruit("Infantry")
	if town.day%5==0:
		realms.act(1,"Trade",town)

func offline(seconds: int) -> int:
	# A minute away yields one hour. No simulated battles or forced choices.
	if battle.active or combat.active:
		return 0
	var hours:=clampi(seconds,0,28800)/60
	var Tasks=load("res://tasks.gd")
	Tasks.away=true
	for i in hours:
		advance()
	Tasks.away=false
	return hours

## Peaceful routes open one chamber. The warden and combat rewards stay separate.
func passage(route:String, place:int, depth:int) -> bool:
	if place!=world.place or place<=0 or battle.active or combat.active or world.mode=="Observer": return false
	var r:Dictionary=world.regions[place]
	if r.cleared or depth!=r.depth or depth not in [0,1]: return false
	var detail:String
	match route:
		"Stealth":
			var scout:bool=heroes.roster.any(func(h):return h.party and h.hp>0 and h["class"] in ["Rogue","Ranger"])
			if not scout and town.hour>=6 and town.hour<20: return false
			detail="The party slipped past the watch."
		"Bribe":
			if town.gold<20: return false
			town.gold-=20
			court.state.crimes+=1
			detail="A guide took twenty gold. The smugglers now know the way."
		"Truce":
			if town.food<8 or court.state.legitimacy<55: return false
			town.food-=8
			court.state.factions.Workers=mini(100,court.state.factions.Workers+3)
			detail="The party shared a meal and negotiated safe passage."
		"Veil":
			if town.stock.mana<25: return false
			town.stock.mana-=25
			detail="A veil of mist hid the party."
		_: return false
	r.depth+=1
	r["passage"+str(depth)]=route
	town.record(r.title+" • "+detail)
	return true
