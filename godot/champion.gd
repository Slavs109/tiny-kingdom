extends RefCounted
## A hero alone with something large. The same thumbs as the ruler, but every trade fights its own way.
## manner: what the strike is; tempo: length of a stroke; hit; guard: harm taken off; parry: how long a perfect block lasts; roll: rest after a dodge
const FORM={"Warrior":["blade",1.0,1.1,2,0.22,0.9,"Honest three-blow combinations."],"Knight":["blade",1.05,1.0,4,0.36,0.9,"The shield is the weapon. Block always parries."],"Paladin":["blade",1.08,1.0,3,0.28,0.9,"A perfect block gives back some health."],
	"Berserker":["blade",0.86,1.25,0,0.18,0.9,"Hits harder the more it hurts."],"Rogue":["blade",0.70,0.85,0,0.22,0.55,"Quick knives. Can dodge every round."],"Ranger":["arrow",0.95,0.95,1,0.22,0.75,"Shoots from a safe distance."],
	"Mage":["spark",1.05,1.1,0,0.22,0.9,"Throws sparks from across the room."],"Cleric":["spark",1.0,0.8,2,0.26,0.9,"Holy light, and a steady supply of bandages."],"Alchemist":["spark",1.1,1.0,1,0.22,0.9,"Throws bottles. Every third one burns."],
	"Druid":["spark",1.0,0.85,1,0.22,0.9,"Throws thorns, and the ground helps."],"Necromancer":["spark",1.05,1.0,0,0.22,0.9,"Each bolt borrows a little life."],"Summoner":["spark",1.05,0.8,0,0.22,0.9,"Never fights quite alone."],"Bard":["blade",0.9,0.85,1,0.24,0.8,"Every hit is a verse. Fury fills twice as fast."]}
## What a skill does, by hand: [kind, how much]. Everything costs 10 mana.
const MOVE={"Cleave":["sweep",1.6],"Rally":["rouse",45],"Whirlwind":["whirl",1.7],"Heal":["heal",32],"Valor":["ward",5],"Radiance":["light",26],"Raise":["call",17],"Drain":["drain",20],"Blight":["burn",6],"Fury":["rouse",100],"Rampage":["whirl",2.1],
	"Guard":["ward",5],"Shield Bash":["bash",1.6],"Firebolt":["fire",24],"Frost Ward":["frost",3],"Arcane Surge":["stars",13],"Stealth":["hide",3],"Poison Blade":["venom",9],"Ambush":["leap",2.2],"Marksmanship":["shot",34],"Beast Bond":["call",16],"Tracking":["shot",24],
	"Purify":["heal",24],"Brew":["heal",28],"Antidote":["heal",20],"Mutagen":["strong",8],"Roots":["hold",2.2],"Wild Shape":["strong",10],"Spirit Call":["call",47],"Inspire":["rouse",60],"Illusion":["hide",3],"Charm":["hold",1.8],"Familiar":["call",47],"Binding":["hold",2.4],"Conjure":["call",47]}
const DOES={"sweep":"One wide blow","rouse":"Fills fury","whirl":"Spins through everything","heal":"Mends wounds","ward":"Softens blows for a while","light":"Burns bright and dazes","call":"Brings a friend","drain":"Takes life for yourself","burn":"Wilts them slowly","bash":"Stuns","fire":"Sets it alight","frost":"Freezes, and shields you","stars":"Three stars","hide":"Nobody finds you; the next hit counts double","venom":"Your blows poison","leap":"Jumps in and hits hard","shot":"One great shot","strong":"Stronger for a while","hold":"Cannot move"}
## Everybody knows one thing before they learn anything.
const BORN={"Warrior":"Cleave","Knight":"Guard","Paladin":"Heal","Berserker":"Fury","Rogue":"Stealth","Ranger":"Marksmanship","Mage":"Firebolt","Cleric":"Heal","Alchemist":"Brew","Druid":"Roots","Necromancer":"Drain","Summoner":"Familiar","Bard":"Inspire"}
const PLACES={"Forest wolf":"Forest","Crypt skeleton":"crypt","Cave troll":"cavern","Young dragon":"Volcano","Orc captain":"Mountains","Stone gargoyle":"temple"}
const ART={"Forest wolf":16,"Crypt skeleton":17,"Cave troll":18,"Young dragon":19,"Orc captain":21,"Stone gargoyle":22}

static func hero(b, c) -> Dictionary:
	if b.kind!="Duel" or b.fighters.is_empty(): return {}
	var i: int=b.fighters[0].index
	return c.heroes.roster[i] if i>=0 and i<c.heroes.roster.size() else {}

static func form(b, c) -> Array:
	return FORM.get(hero(b,c).get("class","Warrior"),FORM.Warrior)

static func moves(h:Dictionary) -> Array:
	var out:=[]
	for s in [BORN.get(h["class"],"Cleave")]+h.skills:
		if MOVE.has(s) and not s in out: out.append(s)
	return out

static func hit(h:Dictionary) -> int:
	var n: int=11+int(h.level)*3+(5 if h.weapon!="Training weapon" else 0)
	n+=int(h.get("tier",0))*4 if int(h.get("durability",100))>0 else -5
	if h.get("specialization","") in ["Berserker","Duelist","Assassin","Marksman","Elementalist","Slayer","Champion"]: n+=5
	return maxi(5,roundi(n*FORM.get(h["class"],FORM.Warrior)[2]))

static func place(b) -> String:
	for f in b.fighters:
		if PLACES.has(f.name): return PLACES[f.name]
	return "cavern"

## The hero does the thing he is known for.
static func perform(b, c, skill:String) -> bool:
	var h:=hero(b,c)
	var me: Dictionary=b.fighters[0]
	if h.is_empty() or b.cooldown>0 or h.mana<10 or me.hp<=0 or me.get("stun",0.0)>0 or not skill in moves(h): return false
	var foe: Dictionary=b.nearest(me)
	if foe.is_empty(): return false
	h.mana-=10
	b.cooldown=3.2
	b.guarding=false
	var way:=Vector2(signf(foe.at.x-me.at.x),0)
	me["face"]=way.x if way.x!=0 else 1.0
	var power:=float(b.might(c,me))
	var n: float=MOVE[skill][1]
	b.events.append(["shout",me.at,skill])
	b.sound="spell"
	var what: String=MOVE[skill][0]
	if not what in ["sweep","whirl"]:
		me["style"]="spin" if what in ["bash","leap"] else "down"
		me["len"]=0.42
		me["wind"]=0.2
		me.swing=0.42
		me.erase("blow")
	match what:
		"sweep","whirl":
			me["style"]="whirl"
			me["len"]=0.62
			me["wind"]=0.18
			me.swing=0.62
			me["blow"]=["arc",roundi(power*n)]
			b.events.append(["whirl",me.at])
		"rouse":
			b.rouse(me,n)
			b.events.append(["cheer",me.at])
		"heal":
			me.hp=mini(me.max,me.hp+roundi(n)+int(h.level)*2)
			me.burn=0
			b.events.append(["heal",me.at])
		"ward":
			b.ward=n
			b.events.append(["ward",me.at])
		"light":
			b.events.append(["cast",foe.at])
			daze(b,foe,0.9)
			b.wound(foe,roundi(n+power*0.4+(14 if foe.art==17 else 0)),way,true)
		"call":
			for i in (2 if skill=="Conjure" else 1):
				b.spawn(0,"Friend",int(n),34+int(h.level)*5,8+int(h.level)*2,64,150,"summon")
				b.fighters.back().at=Vector2(clampf(me.at.x-40,b.LEFT,b.RIGHT),clampf(me.at.y-46+i*92,b.TOP,b.LOW))
				b.events.append(["cast",b.fighters.back().at])
		"drain":
			b.wound(foe,roundi(n+power*0.3),way)
			me.hp=mini(me.max,me.hp+roundi(n))
			b.events.append(["heal",me.at])
		"burn","venom":
			if what=="venom": me["venom"]=n
			else:
				foe.burn=int(n)
				b.wound(foe,roundi(power*0.5),way)
			b.events.append(["fire" if what=="burn" else "cast",foe.at if what=="burn" else me.at])
		"bash":
			b.events.append(["leap",me.at,foe.at,me.id])
			me.at=Vector2(clampf(foe.at.x-way.x*62,b.LEFT,b.RIGHT),foe.at.y)
			daze(b,foe,n)
			b.wound(foe,roundi(power),way,true)
		"fire","shot","stars":
			for i in (3 if what=="stars" else 1):
				var from: Vector2=me.at+Vector2(way.x*(30-i*50),-44-i*34)
				b.missiles.append({"from":from,"to":foe.id,"damage":roundi(n+power*0.5),"magic":what!="shot","start":from,"by":me.id,"star":what=="stars","element":"fire" if what=="fire" else ""})
			if what=="fire": foe.burn=3
		"frost","hold":
			daze(b,foe,2.0 if what=="frost" else n)
			b.events.append(["frost" if what=="frost" else "stun",foe.at])
			if what=="frost": b.ward=n
		"hide":
			me["hidden"]=n
			b.events.append(["cast",me.at])
		"leap":
			b.events.append(["leap",me.at,foe.at,me.id])
			me.at=Vector2(clampf(foe.at.x+way.x*66,b.LEFT,b.RIGHT),foe.at.y)
			me["face"]=-me.face
			b.wound(foe,roundi(power*n),-way,true)
		"strong":
			me["strong"]=n
			b.events.append(["fire",me.at])
	return true

static func daze(b, foe:Dictionary, n:float):
	foe["stun"]=maxf(foe.get("stun",0.0),n*(0.55 if foe.role=="boss" else 1.0))
	b.drop(foe)

## A bolt or an arrow from the hand, at whoever is in front.
static func loose(b, c, f:Dictionary, power:int):
	var h:=hero(b,c)
	var best:=720.0
	var mark:={}
	for e in b.fighters:
		if e.side==1 and e.hp>0:
			var d: float=e.at.distance_to(f.at)+(260.0 if (e.at.x-f.at.x)*f.get("face",1.0)<-30 else 0.0)
			if d<best:
				best=d
				mark=e
	if mark.is_empty(): return
	var from: Vector2=f.at+Vector2(32*f.get("face",1.0),-46)
	b.missiles.append({"from":from,"to":mark.id,"damage":power,"magic":form(b,c)[0]=="spark","start":from,"by":f.id})
	b.rouse(f,6)
	if h["class"]=="Alchemist" and f.get("combo",0)==2: mark.burn=3
	if h["class"]=="Necromancer": f.hp=mini(f.max,f.hp+1)
	b.sound="spell" if form(b,c)[0]=="spark" else "arrow"

static func finish(b, c, won:bool):
	var h:=hero(b,c)
	var foe: String=""
	for f in b.fighters:
		if c.combat.MONSTERS.has(f.name): foe=f.name
	b.active=false
	h.hp=clampi(b.fighters[0].hp,0,100)
	if h.weapon!="Training weapon": h["durability"]=maxi(0,int(h.get("durability",100))-6)
	if won and foe!="":
		var prize:=c.combat.reward(foe,h,c.town) as Array
		b.result="Victory!  +%d gold, %s   •   %s +%d XP"%[prize[0],prize[1],h.name.split(" ")[0],prize[2]]
		var luck: String=c.Loot.find(c,c.town.rng)
		if luck!="": b.result+="   •   "+luck
		h.bond=mini(100,h.bond+4)
	else:
		h.hp=maxi(5,h.hp)
		b.result="%s limps home. A rest will help."%h.name.split(" ")[0]
	b.sound="victory" if won else "defeat"
	c.combat.log_line=("%s beat the %s."%[h.name,foe.to_lower()]) if won else "%s lost to the %s. For now."%[h.name,foe.to_lower()]
	c.town.record(c.combat.log_line)
