extends RefCounted
## What the animals know, wear and get up to. world.kennel is optional: {owned:[], pets:{name:{tricks,hat,neck,shown,trip}}}
const Pets=preload("res://pets.gd")
## name: [bond needed, picture, what it is good for, pose]
const TRICKS={"Sit":[10,"check","Shows off for guests: +1 happiness when he performs.","Sitting"],"Speak":[20,"talk","Fights start with one enemy startled.","Celebrating"],"Roll over":[35,"happy","Performing earns 4 more gold.","Rolling"],
	"Dance":[50,"star","Festivals cheer everybody a little more.","Dancing"],"Play dead":[65,"sleep","Gets up again once in a fight, at a third of his health.","Fallen"],"Fetch a star":[80,"moon","1 stardust every morning.","Playing"]}
## name: [picture, where, gold, what it takes besides, words]
const WARDROBE={"Straw hat":["straw","hat",15,"","For thinking about turnips."],"Party hat":["party","hat",20,"","Every day is somebody's birthday."],"Flower chain":["wreath","neck",12,"","Smells nice. Tastes nicer, apparently."],"Bow tie":["bow","neck",25,"","For court, and for soup."],
	"Bell collar":["bell2","neck",18,"","No more sneaking into the larder."],"Winged helm":["helm","hat",60,"","Terrifying, from the ankle up."],"Wizard hat":["wizard","hat",55,"","Knows one spell: more bacon."],"Little cape":["cape","neck",70,"","Dramatic when running. So: always."],
	"Small crown":["crown","hat",150,"","Technically he now outranks the baker."],"Hero medal":["medal","neck",0,"trips","Three adventures, one medal, no regrets."]}
## id: [title, hours, how grown (0 baby..), words before, words after, what it brings]
const TRIPS={"truffle":["The truffle question",4,0,"%s has smelled something. It might be a truffle. It might be a boot.","It was a boot. Under the boot: truffles.",{"food":18,"gold":12}],
	"fox":["Tea with the fox",6,0,"The fox has sent for %s. Something about hens, and an apology.","They have agreed on Thursdays. The hens were not asked.",{"stock":{"egg":4},"bond":4}],
	"post":["The lost letter",5,1,"The postman dropped a letter in the marsh. %s knows the marsh.","Delivered, slightly chewed. The widow cried, and gave him a sausage.",{"happy":4,"gold":25}],
	"moon":["What the owl saw",7,1,"The owl will not say what she saw, except to %s.","A cave, a chest, an owl who wanted company.",{"potion":2,"stock":{"stardust":1}}],
	"bear":["A bear with a splinter",8,2,"Something large is crying in the wood. %s would like to go and look.","One splinter, one thank-you, one very big hug.",{"potion":1,"bond":8,"stock":{"herbs":4}}],
	"star":["The fallen star",10,2,"A star came down behind the hill. %s has already packed a bone.","He carried it home in his mouth. It hummed the whole way.",{"stock":{"stardust":4,"gems":2},"gold":40}]}

static func st(c) -> Dictionary:
	if not c.world.get("kennel") is Dictionary: c.world["kennel"]={}
	var s: Dictionary=c.world.kennel
	if not s.has("owned"): s["owned"]=[]
	if not s.has("pets"): s["pets"]={}
	return s

static func of(c, pet:String) -> Dictionary:
	var s:=st(c)
	if not s.pets.has(pet): s.pets[pet]={"tricks":[],"hat":"","neck":"","shown":-1,"trip":"","back":0,"trips":0}
	return s.pets[pet]

static func knows(c, pet:String, trick:String) -> bool:
	return trick in c.world.get("kennel",{}).get("pets",{}).get(pet,{}).get("tricks",[])

static func worn(c, pet:String) -> Array:
	var d: Dictionary=c.world.get("kennel",{}).get("pets",{}).get(pet,{})
	var out:=[]
	for k in ["neck","hat"]:
		if d.get(k,"")!="": out.append(WARDROBE[d[k]][0])
	return out

## The next one there is to learn, in order, or "".
static func next(c, pet:String) -> String:
	for t in TRICKS:
		if not knows(c,pet,t): return t
	return ""

static func teach(c, pet:String, trick:String, score:float) -> bool:
	if knows(c,pet,trick) or Pets.bond(c,pet)<TRICKS[trick][0]: return false
	Pets.befriend(c,pet,1+roundi(score*2))
	if score<0.6: return false
	of(c,pet).tricks.append(trick)
	c.town.record("%s learned to %s."%[pet,trick.to_lower()])
	return true

## Once a day, for whoever is watching. Returns the coins thrown.
static func show(c, pet:String) -> int:
	var d:=of(c,pet)
	if d.tricks.is_empty() or d.shown==c.town.day: return -1
	d.shown=c.town.day
	for p in c.town.people: p.happiness=mini(100,p.happiness+1+int("Sit" in d.tricks))
	var coins: int=2*d.tricks.size()+(4 if "Roll over" in d.tricks else 0)
	c.town.gold+=coins
	return coins

static func buy(c, item:String) -> bool:
	var s:=st(c)
	var w: Array=WARDROBE[item]
	if item in s.owned or c.town.gold<w[2]: return false
	if w[3]=="trips" and trips(c)<3: return false
	c.town.gold-=w[2]
	s.owned.append(item)
	return true

static func trips(c) -> int:
	var n:=0
	for p in c.world.get("kennel",{}).get("pets",{}).values(): n+=int(p.trips)
	return n

static func put_on(c, pet:String, item:String) -> bool:
	if not item in st(c).owned: return false
	var d:=of(c,pet)
	var where: String=WARDROBE[item][1]
	d[where]="" if d[where]==item else item
	return true

static func away(c, pet:String) -> bool:
	return c.world.get("kennel",{}).get("pets",{}).get(pet,{}).get("trip","")!=""

static func can_go(c, pet:String, trip:String) -> bool:
	return not away(c,pet) and Pets.stage(c,pet)>=TRIPS[trip][2] and Pets.bond(c,pet)>=15

static func send(c, pet:String, trip:String) -> bool:
	if not can_go(c,pet,trip): return false
	var d:=of(c,pet)
	d.trip=trip
	d.back=c.town.day*24+c.town.hour+TRIPS[trip][1]
	return true

static func hours_left(c, pet:String) -> int:
	return maxi(0,int(of(c,pet).back)-(c.town.day*24+c.town.hour))

## Somebody comes trotting home. Returns [pet, trip] pairs that have just ended.
static func hour(c) -> Array:
	var out:=[]
	if not c.world.has("kennel"): return out
	if c.town.hour==6:
		for pet in st(c).pets:
			if knows(c,pet,"Fetch a star"): c.town.stock.stardust+=1
	for pet in st(c).pets:
		var d: Dictionary=st(c).pets[pet]
		if d.trip=="" or hours_left(c,pet)>0: continue
		var t: Array=TRIPS[d.trip]
		var gifts: Dictionary=t[5]
		c.town.gold+=gifts.get("gold",0)
		c.town.food+=gifts.get("food",0)
		for k in gifts.get("stock",{}):
			if k=="egg": c.Estate.put(c,"egg",gifts.stock[k])
			else: c.town.stock[k]=int(c.town.stock.get(k,0))+gifts.stock[k]
		if gifts.has("bond"): Pets.befriend(c,pet,gifts.bond)
		if gifts.has("happy"):
			for p in c.town.people: p.happiness=mini(100,p.happiness+gifts.happy)
		if gifts.has("potion"): c.Loot.add(c,"heal",gifts.potion)
		Pets.train(c,pet,14)
		d.trips+=1
		out.append([pet,d.trip])
		c.town.record("%s came home. %s"%[pet,t[4]])
		c.world["tale_home"]=[pet,d.trip]
		d.trip=""
	return out

static func valid(s) -> bool:
	if not s is Dictionary or not s.get("owned",[]) is Array or not s.get("pets",{}) is Dictionary: return false
	for x in s.get("owned",[]):
		if not WARDROBE.has(x): return false
	for pet in s.get("pets",{}):
		var d=s.pets[pet]
		if not Pets.KINDS.has(pet) or not d is Dictionary: return false
		if not d.get("tricks") is Array or not d.get("shown") is int or not d.get("back") is int or not d.get("trips") is int: return false
		for t in d.tricks:
			if not TRICKS.has(t): return false
		if d.get("trip")!="" and not TRIPS.has(d.get("trip")): return false
		for k in ["hat","neck"]:
			if d.get(k)!="" and not WARDROBE.has(d.get(k)): return false
	return true
