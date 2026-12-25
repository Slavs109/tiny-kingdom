extends RefCounted
## What is won and what is brewed: weapons with a trick, charms, potions, and the chest after a warden.
## Everything sits in world.loot, which older saves do not have.
const FULL={"charms":[],"worn":[],"potions":{},"chest":{},"opened":0}
## name: [picture, attack, what it does, what it does in a word]
const WEAPONS={"Briar club":["thorn",7,"Every blow leaves thorns that keep on hurting.","Thorns"],"Long spear":["spear",8,"Reaches half as far again. Politeness at a distance.","Long reach"],
	"Frostbite":["frost",9,"Every third blow freezes them where they stand.","Freezes"],"Cinderfang":["flame",10,"Sets things on fire. Mostly the right things.","Burns"],
	"Moonblade":["moon",11,"Quick as a wink, and each hit gives you a little life.","Quick, heals"],"Twin axe":["waraxe",13,"Wide swings that throw everyone back.","Wide, heavy"],
	"Thunder hammer":["storm",14,"The third blow calls lightning on everybody near.","Lightning"],"Oathkeeper":["royal",16,"Royal fury fills twice as fast in its company.","Double fury"]}
const CHARMS={"Green leaf":["leaf","Mends 3 health every three rounds in a fight."],"Little sun":["sun","You start every fight half furious."],"Watchful eye":["eye","Block parries every round."],
	"Stout heart":["heart","+30 health in every fight."],"Wolf tooth":["tooth","+8 attack while you are below half health."],"Rain drop":["drop","Starfall costs half the mana."],
	"Lucky ring":["ring","Half as much gold again from every win."],"Dinner bell":["bell","Pets are ready again twice as fast."]}
## key: [name, what it does, what goes in]
const POTIONS={"heal":["Rose tonic","+60 health","Tastes like a garden that likes you.",{"herbs":2,"water":3}],"fury":["Hot pepper brew","Fills royal fury","Drink, then keep away from curtains.",{"herbs":2,"coal":2}],
	"stone":["Stoneskin","Two thirds less harm for 10 rounds","Chew. It is not really a drink.",{"herbs":1,"ore":4}],"swift":["Swift mint","Dodge each round for 12 rounds","Your boots will ask questions.",{"herbs":2,"leather":2}],
	"fire":["Fire flask","Burns every enemy","Not for drinking. We said that twice.",{"coal":3,"herbs":1}],"luck":["Fortune cordial","Double gold from this fight","Fizzes when somebody lies.",{"gems":1,"herbs":3}]}
const PICS=["frost","flame","storm","waraxe","moon","spear","royal","thorn","leaf","sun","eye","heart","tooth","drop","ring","bell","heal","fury","stone","swift","fire","luck","chest","open"]
const WORN:=2
const MOST:=9

static func st(c) -> Dictionary:
	if not c.world.get("loot") is Dictionary: c.world["loot"]={}
	var s: Dictionary=c.world.loot
	for k in FULL:
		if not s.has(k): s[k]=FULL[k].duplicate() if FULL[k] is Array or FULL[k] is Dictionary else FULL[k]
	return s

static func wears(c, charm:String) -> bool:
	return charm in c.world.get("loot",{}).get("worn",[])

static func held(c, potion:String) -> int:
	return c.world.get("loot",{}).get("potions",{}).get(potion,0)

static func add(c, potion:String, n:int=1):
	var p: Dictionary=st(c).potions
	p[potion]=mini(MOST,int(p.get(potion,0))+n)

static func wear(c, charm:String) -> bool:
	var s:=st(c)
	if not charm in s.charms: return false
	if charm in s.worn: s.worn.erase(charm)
	else:
		if s.worn.size()>=WORN: s.worn.pop_front()
		s.worn.append(charm)
	return true

static func can_brew(c, potion:String) -> bool:
	if held(c,potion)>=MOST: return false
	var needs: Dictionary=POTIONS[potion][3]
	for k in needs:
		if int(c.town.stock.get(k,0))<needs[k]: return false
	return true

static func brew(c, potion:String) -> bool:
	if not can_brew(c,potion): return false
	var needs: Dictionary=POTIONS[potion][3]
	for k in needs: c.town.stock[k]-=needs[k]
	add(c,potion)
	return true

## A small find after an ordinary fight.
static func find(c, r:RandomNumberGenerator) -> String:
	if r.randf()>0.45: return ""
	var key: String=["heal","heal","fury","stone","swift","fire","luck"][r.randi_range(0,6)]
	add(c,key)
	return POTIONS[key][0]

## What a warden kept under the bed. It waits, saved, until somebody lifts the lid.
static func fill(c, r:RandomNumberGenerator):
	var s:=st(c)
	if not s.chest.is_empty(): open(c)
	var left:=WEAPONS.keys().filter(func(w):return not w in c.player.items)
	var charms:=CHARMS.keys().filter(func(w):return not w in s.charms)
	var chest:={"gold":40+10*r.randi_range(0,4+c.world.place/3),"gems":r.randi_range(1,3),"potion":POTIONS.keys()[r.randi_range(0,5)],"weapon":"","charm":""}
	# Weapons come weakest first, more or less; a chest with no blade in it always has a charm.
	if left and (int(s.opened)%2==0 or charms.is_empty()): chest.weapon=left[r.randi_range(0,mini(2,left.size()-1))]
	elif charms: chest.charm=charms[r.randi_range(0,charms.size()-1)]
	else: chest.gold*=3
	s.chest=chest

static func open(c) -> Dictionary:
	var s:=st(c)
	var got: Dictionary=s.chest
	if got.is_empty(): return {}
	s.chest={}
	s.opened+=1
	c.town.gold+=got.gold
	c.town.stock.gems+=got.gems
	add(c,got.potion,2)
	if got.weapon!="" and not got.weapon in c.player.items: c.player.items.append(got.weapon)
	if got.charm!="" and not got.charm in s.charms:
		s.charms.append(got.charm)
		if s.worn.size()<WORN: s.worn.append(got.charm)
	return got

## ---- in a fight

## A sip or a throw. Returns whether it went down.
static func use(b, c, key:String) -> bool:
	if b.sip>0 or held(c,key)<=0 or b.fighters[0].hp<=0: return false
	st(c).potions[key]-=1
	b.sip=5.0
	var me: Dictionary=b.fighters[0]
	b.events.append(["shout",me.at,POTIONS[key][0]])
	b.sound="spell"
	match key:
		"heal":
			me.hp=mini(me.max,me.hp+60)
			b.events.append(["heal",me.at])
		"fury":
			b.rouse(me,100)
			b.events.append(["fire",me.at])
		"stone":
			b.ward=maxf(b.ward,10.0)
			b.events.append(["ward",me.at])
		"swift":
			me["swift"]=12.0
			b.events.append(["dust",me.at])
		"luck":
			me["lucky"]=true
			b.events.append(["cheer",me.at])
		"fire":
			for f in b.fighters:
				if f.side==1 and f.hp>0:
					f.burn=5
					b.events.append(["fire",f.at])
					b.wound(f,20,Vector2.ZERO)
	return true

## What the blade in his hand does besides hurting.
static func strike(b, c, f:Dictionary, foe:Dictionary, style:String):
	var last:=style in ["spin","whirl"]
	match c.player.gear[0]:
		"Briar club","Cinderfang":
			foe.burn=3
			if c.player.gear[0]=="Cinderfang": b.events.append(["fire",foe.at])
		"Frostbite":
			if foe.art in [19,22]: b.wound(foe,b.elemental(c,foe,8,"frost"))
			if last and foe.hp>0:
				foe["stun"]=maxf(foe.get("stun",0.0),1.5 if foe.role!="boss" else 0.6)
				b.drop(foe)
				b.events.append(["frost",foe.at])
		"Moonblade": f.hp=mini(f.max,f.hp+2)
		"Twin axe":
			if foe.speed>0 and foe.role!="boss": foe["knock"]=foe.get("knock",Vector2.ZERO)*1.7
		"Thunder hammer":
			if last:
				for other in b.fighters:
					if other.side==1 and other.hp>0 and other.id!=foe.id and other.at.distance_to(foe.at)<260:
						b.events.append(["bolt",other.at])
						b.wound(other,b.elemental(c,other,14,"lightning"))
				b.events.append(["bolt",foe.at])

static func valid(s) -> bool:
	if not s is Dictionary: return false
	for k in FULL:
		if s.has(k) and typeof(s[k])!=typeof(FULL[k]): return false
	for k in ["charms","worn"]:
		for x in s.get(k,[]):
			if not x is String or not CHARMS.has(x): return false
	for k in s.get("potions",{}):
		if not POTIONS.has(k) or not s.potions[k] is int or s.potions[k]<0: return false
	var chest: Dictionary=s.get("chest",{})
	if not chest.is_empty():
		for k in ["gold","gems"]:
			if not chest.get(k) is int or chest[k]<0: return false
		if not POTIONS.has(chest.get("potion")): return false
		if not chest.get("weapon") is String or not chest.get("charm") is String: return false
		if chest.weapon!="" and not WEAPONS.has(chest.weapon) or chest.charm!="" and not CHARMS.has(chest.charm): return false
	return true
