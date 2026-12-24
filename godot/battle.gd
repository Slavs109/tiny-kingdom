extends RefCounted
## Fixed steps. Each military counter represents up to five actual recruits.
var active := false
var fighters: Array = []
var missiles: Array = []
var kind := ""
var enemy_realm := -1
var result := ""
var order := "Advance"
var time := 0.0
var cooldown := 0.0
var roll := 0.0
var target := Vector2(585,510)
var sound := ""
var marks: Array = []
var morale := 80
var terrain := ""
var serial := 0
const Pets=preload("res://pets.gd")
## The ground a fight may use. Nobody stands in the scenery.
const TOP:=452.0
const LOW:=584.0
const SWING:=0.5
## Only for the picture on screen. Never saved.
var events: Array=[]
var pet_wait:={}
var ward:=0.0

func spawn(side:int, title:String, art:int, hp:int, hit:int, reach:int, speed:int, role:String, index:int=-1):
	var n:=0
	for f in fighters:
		if f.side==side:
			n+=1
	var at:=Vector2((245-n/4*43) if side==0 else (953+n/4*46),TOP+12+(n%4)*38)
	if role=="ruler":
		at=Vector2(345,528)
	serial+=1
	fighters.append({"side":side,"name":title,"art":art,"hp":hp,"max":hp,"hit":hit,"reach":reach,
		"speed":speed,"role":role,"index":index,"id":serial,"at":at,"delay":(n%3)*0.18,"hurt":0.0,
		"swing":0.0,"moving":false,"fall":0.0,"burn":0,"type":"Magic" if art in [14,44,19,22] else ("Pierce" if reach>100 else "Blade")})

## Where the creatures of a chamber stand while they wait for you.
static func post(i:int) -> Vector2:
	return Vector2(845+i%3*58+i/3*178,472+i%3*52)

static func waiting(c) -> int:
	return 1+mini(5,c.world.place/4+c.world.regions[c.world.place].depth)

func begin(c, mission:String, rival:int=-1):
	if active:
		return
	kind=mission
	enemy_realm=rival
	result=""
	time=0
	roll=0
	cooldown=0
	order="Advance"
	active=true
	fighters.clear()
	missiles.clear()
	marks.clear()
	events.clear()
	pet_wait.clear()
	ward=0
	target=Vector2(585,528)
	morale=c.world.morale
	var region: Dictionary=c.world.regions[c.world.place]
	terrain=region.biome
	var blade: int=c.GEAR[c.player.gear[0]][0]
	spawn(0,c.court.state.name,c.court.state.portrait,c.player.hp,13+blade+c.player.level*2+c.Estate.stat(c,"might")*2+(2 if Pets.has(c,"Ash") else 0),78,150,"ruler")
	if c.player.loyalty>=30:
		var stats:=Pets.fighter(c,"Dante")
		spawn(0,"Dante",2,stats[0],stats[1],54,160+7*c.Estate.pet_stat(c,"Dante","speed"),"dog")
	for name in Pets.party(c):
		if name!="Dante":
			var stats:=Pets.fighter(c,name)
			spawn(0,name,Pets.KINDS[name].art,stats[0],stats[1],64,140+7*c.Estate.pet_stat(c,name,"speed"),"pet")
	for i in c.heroes.roster.size():
		var h: Dictionary=c.heroes.roster[i]
		if not h.party or h.fate!="Active" or h.hp<=0:
			continue
		var art: int={"Mage":14,"Cleric":38,"Paladin":43,"Ranger":13,"Berserker":42,"Rogue":45,"Druid":7,"Necromancer":44,"Summoner":14,"Bard":9,"Alchemist":7}.get(h["class"],12)
		var gear: int=5+4*h.get("tier",0) if h.weapon!="Training weapon" and h.get("durability",100)>0 else 0
		spawn(0,h.name,art,h.hp,10+h.level*3+h.skills.size()*3+gear+h.bond/20,260 if art in [13,14,38,44,7] else 68,108,"hero",i)
	for ally in c.realms.realms:
		if ally.pact=="Alliance" and ally.army>8 and mission in ["Siege","Civil war"]:
			spawn(0,ally.name,41,68,14,88,95,"support")
	var deployed:=0
	for unit in c.world.army:
		var stats: Array=c.UNITS[unit]
		for i in ceili(c.world.army[unit]/5.0):
			if deployed>=12:
				break
			deployed+=1
			var lead: int=(3 if c.world.commander!="" else 0)+c.world.get("armory",0)*2
			spawn(0,unit,stats[6],stats[2]+c.world.rank*3,stats[3]+c.world.rank+lead,stats[4],stats[5],"army")
	var ranks:=0
	for fighter in fighters:
		if fighter.role!="army":
			continue
		var lane:=ranks%4
		if c.world.formation=="Wedge":
			fighter.at.x=310-absf(lane-1.5)*68-ranks/4*54
		elif c.world.formation=="Shield":
			fighter.at.x=288-ranks/4*49 if fighter.reach<100 else 96
		fighter.at.y=TOP+10+lane*38
		ranks+=1
	if c.town.level("Watchtower") and c.world.place==0:
		spawn(0,"Watch",13,70,12,435,0,"tower")
	if mission=="Civil war":
		spawn(1,"Claimant",39,135,15,92,93,"claimant")
		for i in clampi(c.realms.army/10+2,2,7):
			spawn(1,"Rebel",[41,13,40][i%3],47,11,240 if i%3==1 else 72,81,"rebel")
	elif mission=="Siege":
		var r: Dictionary=c.realms.realms[rival]
		for i in clampi(ceili(r.army/4.0),1,12):
			spawn(1,["Footguard","Bow","Rider"][i%3],[40,13,12][i%3],50,12,245 if i%3==1 else 65,78,"army")
		spawn(1,"Keep",44,90 if r.spy>0 else 150,14,340,0,"keep")
	else:
		var difficulty: int=c.world.place/4+region.depth
		var boss: bool=mission=="Boss"
		var count:=1+mini(5,difficulty)
		for i in count:
			var enemy: int=region.enemy if c.world.place else 0
			if boss and i==0:
				spawn(1,"Cinder Queen",19,220+25*difficulty,24,245,65,"boss")
			else:
				var art: int=[16,17,18,20,21,22,23,46][(enemy+i)%8]
				spawn(1,"Raider",art,53+8*difficulty,9+difficulty,190 if art==22 else 65,99,"foe")
	sound="march"

func command(c, action:String) -> bool:
	if not active:
		return false
	match action:
		"Retreat":
			finish(c,false)
		"Starfall":
			if cooldown>0 or c.town.stock.mana<star_cost(c):
				return false
			c.town.stock.mana-=star_cost(c)
			cooldown=4
			for f in fighters:
				if f.side==1 and f.hp>0:
					missiles.append({"from":Vector2(f.at.x-85,110),"to":f.id,"damage":35 if "Starfall" in c.player.skills else 18,"magic":true})
					if "Wildfire" in c.player.skills:
						f.burn=4
			sound="spell"
			events.append(["cast",fighters[0].at])
		"Dodge":
			if roll>0:
				return false
			roll=1.5
			events.append(["dust",fighters[0].at])
			fighters[0]["dash"]=0.24
		"Pet Dante","Pet friend":
			return pet_move(c,Pets.party(c)[0 if action=="Pet Dante" else -1])
		"Advance","Hold","Charge","Rally":
			if action=="Rally":
				if c.town.food<5:
					return false
				c.town.food-=5
				morale=mini(100,morale+20)
				events.append(["cheer",fighters[0].at])
				order="Advance"
			else:
				order=action
		_:
			return false
	return true

func star_cost(c) -> int:
	return 6 if Pets.has(c,"Cinder") else 10

func pet_ready(c, name:String) -> bool:
	if pet_wait.get(name,0.0)>0 or Pets.ability(c,name).is_empty():
		return false
	for f in fighters:
		if f.name==name and f.hp>0:
			return true
	return false

## The move you picked for a pet. Stronger as it grows.
func pet_move(c, name:String) -> bool:
	if not pet_ready(c,name):
		return false
	var skill:=Pets.ability(c,name)
	var me: Dictionary
	for f in fighters:
		if f.name==name and f.hp>0:
			me=f
	var power: float=skill[3]*(1.0+0.3*Pets.stage(c,name))
	pet_wait[name]=9.0
	me["swing"]=SWING
	events.append(["shout",me.at,skill[0]])
	var foes:=fighters.filter(func(f):return f.side==1 and f.hp>0)
	foes.sort_custom(func(a,b):return me.at.distance_squared_to(a.at)<me.at.distance_squared_to(b.at))
	match skill[2]:
		"stun":
			for f in foes:
				f.delay=maxf(f.delay,0)+skill[3]
				f.erase("blow")
				events.append(["stun",f.at])
		"guard":
			ward=power
			events.append(["ward",fighters[0].at])
		"heal":
			fighters[0].hp=mini(fighters[0].max,fighters[0].hp+roundi(power))
			morale=mini(100,morale+10)
			events.append(["heal",fighters[0].at])
		"morale":
			morale=mini(100,morale+roundi(power))
			events.append(["cheer",me.at])
		"strike":
			if foes:
				events.append(["leap",me.at,foes[0].at,me.id])
				wound(foes[0],roundi(power))
		"burn":
			if foes:
				foes[0].burn=5
				events.append(["fire",foes[0].at])
				wound(foes[0],roundi(power))
		"push":
			for f in foes:
				if f.role!="keep":
					f.at.x=minf(1210,f.at.x+110)
				events.append(["dust",f.at])
				wound(f,roundi(power))
		"wave":
			for f in foes:
				events.append(["fire" if name=="Cinder" else "burst",f.at])
				wound(f,roundi(power))
	sound="bark" if name=="Dante" else "crash"
	return true

func wound(f:Dictionary, amount:int):
	if f.hp<=0:
		return
	f.hp=maxi(0,f.hp-amount)
	f.hurt=0.19
	marks.append({"at":f.at,"amount":amount,"life":0.6})
	events.append(["hit",f.at,amount,f.side])
	if f.hp==0:
		f.fall=0.9
		events.append(["fall",f.at])
		if f.side==0:
			morale=maxi(0,morale-12)
	sound="sword"+str(1+int(time*10)%3)

func step(c, dt:float):
	if not active:
		return
	time+=dt
	if time<0.8:          # both sides walk on before anybody swings
		return
	ward=maxf(0,ward-dt)
	for name in pet_wait:
		pet_wait[name]=maxf(0,pet_wait[name]-dt)
	roll=maxf(0,roll-dt)
	cooldown=maxf(0,cooldown-dt)
	for i in range(marks.size()-1,-1,-1):
		marks[i].life-=dt
		if marks[i].life<=0:
			marks.remove_at(i)
	var alive:=[0,0]
	var summons: Array=[]
	for f in fighters:
		f.hurt=maxf(0,f.hurt-dt)
		f.swing=maxf(0,f.swing-dt)
		f.fall=maxf(0,f.fall-dt)
		f.moving=false
		if f.hp<=0:
			continue
		f.at.y=clampf(f.at.y,TOP,LOW)
		if f.get("dash",0.0)>0:
			f["dash"]=maxf(0,f.dash-dt)
			f.at.x=maxf(80,f.at.x-105*dt/0.24)
		alive[f.side]+=1
		f.delay-=dt
		var near={}
		var best:=INF
		for e in fighters:
			if e.side==f.side or e.hp<=0:
				continue
			var d: float=f.at.distance_to(e.at)
			if d<best:
				best=d
				near=e
		if near.is_empty():
			continue
		if absf(near.at.x-f.at.x)>6:
			f["face"]=signf(near.at.x-f.at.x)
		# Nobody stands inside anybody else.
		for other in fighters:
			if other.id!=f.id and other.hp>0 and f.speed>0:
				var gap: Vector2=f.at-other.at
				var room:=118.0 if other.role in ["boss","keep"] else (86.0 if other.side==f.side else 56.0)
				if absf(gap.x)<room and absf(gap.y)<27:
					var push:=signf(gap.x) if absf(gap.x)>1 else (1.0 if f.id>other.id else -1.0)
					f.at.x=clampf(f.at.x+push*dt*52,60,1215)
					f.at.y=clampf(f.at.y+(signf(gap.y) if absf(gap.y)>1 else (1.0 if f.id>other.id else -1.0))*dt*34,TOP,LOW)
		if f.has("blow"):
			if f.swing<=SWING*0.5:
				land(c,f)
			continue
		if f.swing>0:
			continue
		if f.role=="ruler" and order=="Move" and f.at.distance_to(target)>6:
			if absf(target.x-f.at.x)>6:
				f["face"]=signf(target.x-f.at.x)
			f.at=f.at.move_toward(target,dt*230)
			f.moving=true
			continue
		if best>f.reach:
			if f.speed>0 and (order!="Hold" or f.side==1) and not (order=="Move" and f.role=="ruler"):
				var speed: float=f.speed*(1.55 if order=="Charge" and f.side==0 else 1.0)
				if terrain=="Swamp" or (terrain=="Mountains" and f.name=="Cavalry"):
					speed*=0.68
				if f.role=="ruler" and order=="Advance" and c.realms.army>0:
					speed=62.0
				var step_to: Vector2=f.at.move_toward(near.at,speed*dt)
				for friend in fighters:
					if friend.id!=f.id and friend.side==f.side and friend.hp>0 and step_to.distance_squared_to(friend.at)<4200:
						step_to+=(step_to-friend.at).normalized()*dt*46
				f.at=step_to.clamp(Vector2(55,TOP),Vector2(1220,LOW))
				f.moving=true
			continue
		if f.delay>0:
			continue
		if f.burn>0:
			wound(f,5)
			f.burn-=1
			if f.hp==0:
				continue
		f.delay=1.35 if f.reach>100 else 0.94
		f.swing=SWING
		var power: int=f.hit
		if f.side==0:
			if morale<30:
				power=maxi(1,power-4)
			if order=="Charge" or c.world.formation=="Wedge":
				power+=4
			if f.name=="Pikemen" and near.name=="Rider":
				power*=2
			if f.name=="Ballista" and near.role=="keep":
				power*=3
			if f.role=="ruler" and "Royal charge" in c.player.skills:
				power+=6
			if f.role=="hero":
				var h: Dictionary=c.heroes.roster[f.index]
				if h["class"] in ["Cleric","Druid","Paladin"] and h.mana>=10 and fighters[0].hp<85 and fighters[0].hp>0:
					h.mana-=10
					fighters[0].hp+=18
				if h.mana>=10 and not h.skills.is_empty() and f.get("spell",0)<=time:
					f.spell=time+5
					h.mana-=10
					match h["class"]:
						"Mage","Alchemist":
							near.burn=3
							power+=10
						"Warrior","Berserker":
							for foe in fighters:
								if foe.side==1 and foe.id!=near.id and foe.at.distance_to(near.at)<115:
									wound(foe,8)
						"Knight","Paladin":
							morale=mini(100,morale+6)
							f.hp=mini(f.max,f.hp+14)
						"Summoner","Necromancer":
							if not f.get("called",false):
								f.called=true
								summons.append(47 if h["class"]=="Summoner" else 17)
						"Rogue":
							power*=2
						"Ranger":
							power+=14
						"Druid","Cleric":
							f.hp=mini(f.max,f.hp+18)
						"Bard":
							morale=mini(100,morale+12)
							near.delay+=1
				if h.get("enchantment","")=="Flame":
					near.burn=2
		else:
			power-=c.town.level("Wall") if c.world.place==0 else 0
			if c.world.formation=="Shield" and f.type!="Magic":
				power-=3
			if order=="Hold":
				power/=2
			if near.role=="ruler":
				power-=c.GEAR[c.player.gear[1]][1]+c.Estate.stat(c,"guard")
				if roll>1.0:
					continue
				if "Riposte" in c.player.skills and order=="Hold":
					wound(f,5)
		if terrain=="Forest" and f.type=="Pierce":
			power/=2
		if f.side==1 and near.role=="ruler" and ward>0:
			power/=3
		f["blow"]=[near.id,maxi(1,power)]
	for code in summons:
		spawn(0,"Familiar",code,35,8,64,128,"summon")
	for i in range(missiles.size()-1,-1,-1):
		var m: Dictionary=missiles[i]
		for foe in fighters:
			if foe.id==m.to:
				var end: Vector2=foe.at-Vector2(0,35)
				m.from=m.from.move_toward(end,dt*550)
				if m.from.distance_to(end)<4 or foe.hp==0:
					wound(foe,m.damage)
					missiles.remove_at(i)
				break
	if alive[0]==0 or fighters[0].hp<=0 or morale<=0 or time>150:
		finish(c,false)
	elif alive[1]==0:
		finish(c,true)

## The wind-up is over. The arrow leaves, or the blade arrives.
func land(c, f:Dictionary):
	var blow: Array=f.blow
	f.erase("blow")
	for foe in fighters:
		if foe.id!=blow[0] or foe.hp<=0:
			continue
		if f.reach>100:
			sound="spell" if f.type=="Magic" else "arrow"
			missiles.append({"from":f.at-Vector2(0,42),"to":foe.id,"damage":blow[1],"magic":f.type=="Magic"})
		else:
			wound(foe,blow[1])

func finish(c, won:bool):
	active=false
	c.player.hp=maxi(20,fighters[0].hp)
	c.world.morale=clampi(morale+(10 if won else -8),15,100)
	var losses:=0
	for f in fighters:
		if f.side!=0:
			continue
		if f.role=="army" and f.hp==0:
			var dead:=mini(5,c.world.army[f.name])
			c.world.army[f.name]-=dead
			c.realms.army-=dead
			losses+=dead
		if f.role=="hero":
			var h: Dictionary=c.heroes.roster[f.index]
			h.hp=f.hp
			h.bond=mini(100,h.bond+2)
			if h.weapon!="Training weapon":
				h.durability=maxi(0,h.get("durability",100)-7)
			if h.hp==0:
				h.wounds+=1
				if h.wounds>=3:
					h.fate="Fallen"
					h.party=false
					if c.world.commander==h.name:
						c.world.commander=""
					c.town.record(h.name+" died in battle.")
			elif won:
				h.xp+=40
				if h.xp>=100*h.level:
					h.xp-=100*h.level
					h.level+=1
					h.points+=1
	if kind=="Civil war":
		if won:
			c.court.state.legitimacy=85
			c.court.state.factions.Nobles=70
			c.town.record("The claimants laid down their arms and recognized the crown.")
		else:
			c.court.state.legitimacy=15
			c.town.gold/=2
			c.realms.land=maxi(1,c.realms.land-1)
			c.town.record("The pretender seized the treasury and a border county.")
	if enemy_realm>=0:
		var realm: Dictionary=c.realms.realms[enemy_realm]
		realm.army=maxi(0,realm.army-(8 if won else 2))
		if won:
			realm.land-=1
			c.realms.land+=1
	if won:
		c.world.won+=1
		c.world.army_xp+=1
		if c.world.army_xp%3==0:
			c.world.rank=mini(10,c.world.rank+1)
		c.gain(45)
		for name in Pets.party(c):
			if Pets.train(c,name,24+6*c.world.regions[c.world.place].depth):
				c.world["grew"]=name
			if name!="Dante" or c.player.loyalty>=30:
				Pets.befriend(c,name,2)
		var here: String=c.world.regions[c.world.place].biome
		if c.world.place!=0 and kind in ["Explore","Boss"] and Pets.FOUND.has(here) and Pets.meet(c,Pets.FOUND[here]):
			c.world["found"]=Pets.FOUND[here]
		c.town.gold+=35
		c.town.stock.leather+=2
		if kind in ["Explore","Boss"]:
			var r: Dictionary=c.world.regions[c.world.place]
			r.depth+=1
			if r.depth>=3:
				r.cleared=true
				c.town.stock.stardust+=5
				c.town.gold+=65
				var item: String="Dragon coat" if "Sunbreaker" in c.player.items else "Sunbreaker"
				if not item in c.player.items:
					c.player.items.append(item)
				c.world.legends.append(c.court.state.name+" defeated the Cinder Queen at "+r.title+".")
	result=("Victory!  +35 gold, +45 XP" if won else "Retreat to safety")+"   •   %d fallen"%losses
	sound="victory" if won else "defeat"
	c.town.record(kind+" · "+result)
