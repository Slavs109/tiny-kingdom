extends RefCounted
## What a hero can be sent against, what it is worth, and a bed afterwards. The fighting itself is in battle.gd and champion.gd.
## health, blow, gold, experience
const MONSTERS = {"Forest wolf":[45,9,15,20],"Crypt skeleton":[65,12,25,35],"Orc captain":[90,15,35,50],"Cave troll":[110,18,45,65],"Stone gargoyle":[125,17,60,85],"Young dragon":[180,24,90,120]}
const TROPHY = {"Forest wolf":"hide","Crypt skeleton":"bone","Orc captain":"metal","Cave troll":"ore","Stone gargoyle":"gems","Young dragon":"dragon scale"}
# Kept so that older saves still open.
var enemy := ""
var hp := 0
var hero_index := -1
var active := false
var log_line := ""
var guard := false
var poison_turns := 0
var burn_turns := 0

func ready(i:int, heroes) -> bool:
	return i>=0 and i<heroes.roster.size() and heroes.roster[i].hp>=20 and heroes.roster[i].get("fate","Active")=="Active"

func reward(kind:String, h:Dictionary, town) -> Array:
	var m: Array=MONSTERS[kind]
	town.gold+=m[2]
	var loot: String=TROPHY[kind]
	town.stock[loot]=int(town.stock.get(loot,0))+1
	h.xp+=m[3]
	while h.xp>=h.level*100:
		h.xp-=h.level*100
		h.level+=1
		h.points+=1
	return [m[2],loot,m[3]]

func rest(i: int,heroes,town) -> bool:
	if active or i<0 or i>=heroes.roster.size() or town.food<5:
		return false
	town.food-=5
	heroes.roster[i].hp=100
	heroes.roster[i].mana=50
	return true
