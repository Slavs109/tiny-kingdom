extends RefCounted
const CLASSES = {"Warrior":["Cleave","Rally","Whirlwind"],"Paladin":["Heal","Valor","Radiance"],"Necromancer":["Raise","Drain","Blight"],"Berserker":["Fury","Cleave","Rampage"],"Knight":["Guard","Shield Bash","Valor"],"Mage":["Firebolt","Frost Ward","Arcane Surge"],"Rogue":["Stealth","Poison Blade","Ambush"],"Ranger":["Marksmanship","Beast Bond","Tracking"],"Cleric":["Heal","Purify","Radiance"],"Alchemist":["Brew","Antidote","Mutagen"],"Druid":["Roots","Wild Shape","Spirit Call"],"Bard":["Inspire","Illusion","Charm"],"Summoner":["Familiar","Binding","Conjure"]}
const SPECIALIZATIONS = {"Warrior":["Duelist","Champion"],"Paladin":["Templar","Guardian"],"Necromancer":["Lich","Seer"],"Berserker":["Raider","Slayer"],"Knight":["Berserker","Duelist"],"Mage":["Elementalist","Necromancer"],"Rogue":["Assassin","Spy"],"Ranger":["Beastmaster","Marksman"],"Cleric":["Paladin","Oracle"],"Alchemist":["Artificer","Mutagenist"],"Druid":["Shaman","Shapeshifter"],"Bard":["Diplomat","Enchanter"],"Summoner":["Spirit Binder","Conjurer"]}
const PARTY_LIMIT=5 # plus the ruler

func party_size() -> int:
	return roster.filter(func(h):return h.party and h.fate=="Active").size()

static func recognized(skill) -> bool:
	for tree in CLASSES.values():
		if skill in tree: return true
	return false

var roster: Array[Dictionary] = []
func recruit(kind: String,town) -> bool:
	if not CLASSES.has(kind) or town.gold<30 or active_count()>=12:
		return false
	town.gold-=30
	var n: int=town.rng.randi_range(0,5)
	var title: String = ["Hazel","Wren","Odo","Bea","Skye","Tarn"][n]+" the "+kind
	for veteran in roster:
		if veteran.name==title:
			title+=" "+str(roster.size()+1)
			break
	roster.append({"name":title,"bio":["A miller's child searching for a missing sister.","Left the watch after the bridge fell.","Swore a vow to protect the last oak.","A fugitive from the Ember court.","A healer who grew up on the road.","Lost a farm to the dragon fire."][n],
		"bond":10,"wounds":0,"party":party_size()<PARTY_LIMIT,"fate":"Active","trait":town.TRAITS[n],"class":kind,"level":1,"xp":0,"points":1,"skills":[],"hp":100,"mana":50,"weapon":"Training weapon"})
	town.record(title+" joined the royal company.")
	return true
func train(i: int,town) -> bool:
	if i<0 or i>=roster.size() or town.gold<10:
		return false
	town.gold-=10
	var h := roster[i]
	h.xp+=25
	while h.xp>=h.level*100:
		h.xp-=h.level*100
		h.level+=1
		h.points+=1
	return true
func learn(i: int,skill: String,school:String="") -> bool:
	if i<0 or i>=roster.size():
		return false
	var h := roster[i]
	if school=="": school=h["class"]
	if not CLASSES.has(school) or h.fate!="Active": return false
	var tree: Array = CLASSES[school]
	if skill in SPECIALIZATIONS[h["class"]]:
		if h.level<3 or h.points<1 or h.has("specialization"):
			return false
		h["specialization"]=skill
		h.points-=1
		return true
	var rank := tree.find(skill)
	if rank<0 or h.points<1 or skill in h.skills or (rank>0 and not tree[rank-1] in h.skills):
		return false
	h.skills.append(skill)
	h.points-=1
	return true
func equip(i: int,town) -> bool:
	if i<0 or i>=roster.size() or town.gold<20 or town.wood<5 or town.stone<5 or roster[i].weapon=="Forged weapon":
		return false
	town.gold-=20
	town.wood-=5
	town.stone-=5
	roster[i].weapon="Forged weapon"
	return true
func upgrade(i: int,town) -> bool:
	if i<0 or i>=roster.size():
		return false
	var h: Dictionary=roster[i]
	var tier: int=int(h.get("tier",0))
	if tier>=3 or h.weapon=="Training weapon" or town.gold<30*(tier+1) or town.stock.get("metal",0)<3*(tier+1):
		return false
	town.gold-=30*(tier+1)
	town.stock.metal-=3*(tier+1)
	h["tier"]=tier+1
	h["durability"]=100
	h["enchantment"]=["Keen","Flame","Runic"][tier]
	town.record(str(h.name)+" upgraded a weapon to "+str(h.enchantment)+".")
	return true
func repair(i: int,town) -> bool:
	if i<0 or i>=roster.size() or town.gold<10 or int(roster[i].get("durability",100))>=100:
		return false
	town.gold-=10
	roster[i]["durability"]=100
	return true


func active_count() -> int:
	var count:=0
	for h in roster:
		if h.get("fate","Active")=="Active":
			count+=1
	return count
