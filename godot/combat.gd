extends RefCounted
const MONSTERS = {"Forest wolf":[45,9,15,20],"Crypt skeleton":[65,12,25,35],"Cave troll":[110,18,45,65],"Young dragon":[180,24,90,120]}
var enemy := ""
var hp := 0
var hero_index := -1
var active := false
var log_line := ""
var guard := false
var poison_turns := 0
var burn_turns := 0
func start(kind: String,i: int,heroes) -> bool:
	if active or not MONSTERS.has(kind) or i<0 or i>=heroes.roster.size() or heroes.roster[i].hp<=0:
		return false
	enemy=kind
	hp=MONSTERS[kind][0]
	hero_index=i
	active=true
	poison_turns=0
	burn_turns=0
	log_line="Encounter: "+kind
	return true
func turn(action: String,heroes,town):
	if not active:
		return
	var h: Dictionary=heroes.roster[hero_index]
	var damage: int=10+int(h.level)*3+(5 if h.weapon=="Forged weapon" else 0)
	guard=false
	var durability: int=int(h.get("durability",100))
	if durability>0:
		damage+=int(h.get("tier",0))*4
	else:
		damage=maxi(1,damage-5)
	var spec: String = h.get("specialization","")
	if spec in ["Berserker","Duelist","Assassin","Marksman"]:
		damage+=5
	if action=="Retreat":
		active=false
		log_line="Retreated safely."
		return
	elif action=="Guard":
		damage=0
		guard=true
	elif action!="Attack":
		if not action in h.skills or h.mana<10:
			log_line="Skill unavailable or insufficient mana."
			return
		h.mana-=10
		match action:
			"Heal","Purify","Antidote","Brew":
				h.hp=mini(100,h.hp+25)
				damage=0
			"Guard","Frost Ward","Binding","Roots":
				guard=true
				damage=5
			"Poison Blade":
				poison_turns=3
				damage+=5
			"Firebolt","Radiance":
				if action=="Firebolt" and enemy!="Young dragon":
					burn_turns=2
				damage+=18 if enemy=="Crypt skeleton" else 10
			"Tracking","Marksmanship","Beast Bond":
				damage+=18 if enemy=="Forest wolf" else 8
			_:
				damage+=10
	if action=="Attack" and durability>0 and h.get("enchantment","")=="Flame" and enemy!="Young dragon":
		burn_turns=2
	if action=="Attack" and h.weapon!="Training weapon":
		h["durability"]=maxi(0,durability-3)
	if poison_turns>0:
		damage+=4
		poison_turns-=1
	if burn_turns>0:
		damage+=5
		burn_turns-=1
	if spec=="Elementalist" and action=="Firebolt":
		damage+=8
	hp=maxi(0,hp-damage)
	if hp==0:
		active=false
		town.gold+=MONSTERS[enemy][2]
		var loot: String = {"Forest wolf":"hide","Crypt skeleton":"bone","Cave troll":"ore","Young dragon":"dragon scale"}[enemy]
		town.stock[loot]=int(town.stock.get(loot,0))+1
		h.xp+=MONSTERS[enemy][3]
		while h.xp>=h.level*100:
			h.xp-=h.level*100
			h.level+=1
			h.points+=1
		log_line="Victory over "+enemy+"!"
		town.record(log_line)
	else:
		var hit: int=MONSTERS[enemy][1]
		if spec=="Paladin":
			hit=maxi(1,hit-3)
		if guard:
			hit=ceili(hit/3.0)
		h.hp=maxi(0,h.hp-hit)
		log_line="%s dealt %d damage; received %d." % [action,damage,hit]
		if h.hp==0:
			active=false
			log_line="Defeated. Rest at the village."
	heroes.save_game()
	town.save_game()
func rest(i: int,heroes,town) -> bool:
	if active or i<0 or i>=heroes.roster.size() or town.food<5:
		return false
	town.food-=5
	heroes.roster[i].hp=100
	heroes.roster[i].mana=50
	heroes.save_game()
	town.save_game()
	return true
