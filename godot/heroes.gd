extends RefCounted
const CLASSES = {"Knight":["Guard","Shield Bash","Valor"],"Mage":["Firebolt","Frost Ward","Arcane Surge"],"Rogue":["Stealth","Poison Blade","Ambush"],"Ranger":["Marksmanship","Beast Bond","Tracking"],"Cleric":["Heal","Purify","Radiance"],"Alchemist":["Brew","Antidote","Mutagen"],"Druid":["Roots","Wild Shape","Spirit Call"],"Bard":["Inspire","Illusion","Charm"],"Summoner":["Familiar","Binding","Conjure"]}
const SPECIALIZATIONS = {"Knight":["Berserker","Duelist"],"Mage":["Elementalist","Necromancer"],"Rogue":["Assassin","Spy"],"Ranger":["Beastmaster","Marksman"],"Cleric":["Paladin","Oracle"],"Alchemist":["Artificer","Mutagenist"],"Druid":["Shaman","Shapeshifter"],"Bard":["Diplomat","Enchanter"],"Summoner":["Spirit Binder","Conjurer"]}
var roster: Array[Dictionary] = []
func recruit(kind: String,town) -> bool:
	if not CLASSES.has(kind) or town.gold<30 or roster.size()>=12:
		return false
	town.gold-=30
	roster.append({"name":kind+" "+str(roster.size()+1),"class":kind,"level":1,"xp":0,"points":1,"skills":[],"hp":100,"mana":50,"weapon":"Training weapon"})
	town.record("A "+kind+" joined the royal company.")
	town.save_game()
	save_game()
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
	town.save_game()
	save_game()
	return true
func learn(i: int,skill: String) -> bool:
	if i<0 or i>=roster.size():
		return false
	var h := roster[i]
	var tree: Array = CLASSES[h["class"]]
	if skill in SPECIALIZATIONS[h["class"]]:
		if h.level<3 or h.points<1 or h.has("specialization"):
			return false
		h["specialization"]=skill
		h.points-=1
		save_game()
		return true
	var rank := tree.find(skill)
	if rank<0 or h.points<1 or skill in h.skills or (rank>0 and not tree[rank-1] in h.skills):
		return false
	h.skills.append(skill)
	h.points-=1
	save_game()
	return true
func equip(i: int,town) -> bool:
	if i<0 or i>=roster.size() or town.gold<20 or town.wood<5 or town.stone<5 or roster[i].weapon=="Forged weapon":
		return false
	town.gold-=20
	town.wood-=5
	town.stone-=5
	roster[i].weapon="Forged weapon"
	town.save_game()
	save_game()
	return true
func save_game():
	var f := FileAccess.open("user://heroes_v1.save",FileAccess.WRITE)
	if f!=null:
		f.store_var(roster)
func load_game():
	if FileAccess.file_exists("user://heroes_v1.save"):
		var f := FileAccess.open("user://heroes_v1.save",FileAccess.READ)
		if f!=null:
			var data = f.get_var(false)
			if data is Array:
				roster.assign(data)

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
	town.save_game()
	save_game()
	return true
func repair(i: int,town) -> bool:
	if i<0 or i>=roster.size() or town.gold<10 or int(roster[i].get("durability",100))>=100:
		return false
	town.gold-=10
	roster[i]["durability"]=100
	town.save_game()
	save_game()
	return true
