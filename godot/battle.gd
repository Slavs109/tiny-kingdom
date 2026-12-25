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
const LEFT:=130.0
const RIGHT:=1000.0
## Only for the picture on screen. Never saved.
var events: Array=[]
var pet_wait:={}
var ward:=0.0

## ---- the ruler's own hands. What the thumbs are doing is never saved.
var steer:=Vector2.ZERO
var hands:=0.0             # how long since the player last did something; then he fights on alone
var pressed:=0.0           # a strike asked for a moment too early is remembered
var guarding:=false
var guard_time:=0.0
var quarry:=-1
const HANDS:=4.0
const PARRY:=0.22
## How the wild things fight: manner, wind-up, weight of the blow, rest after it.
const STYLE={16:["pounce",0.46,1.05,1.25],17:["cut",0.42,1.0,1.0],18:["slam",0.86,1.7,2.0],20:["dart",0.30,0.72,0.74],
	21:["cleave",0.66,1.4,1.5],23:["rush",0.40,1.0,1.1],40:["cut",0.42,1.0,1.0],41:["rush",0.46,1.0,1.2],42:["cleave",0.70,1.5,1.6],46:["slam",0.95,1.8,2.2]}
## Three blows in a row: [weight, whole length, moment it lands]
const COMBO=[[0.55,0.30,0.11],[0.62,0.30,0.11],[1.25,0.46,0.17]]

## Who keeps the last chamber: [name, picture, how he fights]
const WARDENS={"Village":["Big Bertram",46,"brute"],"Cave":["Grumble",18,"brute"],"Ruins":["The Dust Abbot",44,"caster"],"Dungeon":["The Jailer",21,"brute"],"Lost temple":["The Stone Choir",22,"caster"],
	"Old keep":["Sir Hollow",17,"brute"],"Dragon lair":["Smolder",19,"fire"],"Buried vault":["The Last Clerk",44,"caster"],"Fey court":["The Moth King",47,"caster"],"Sunken city":["Drowned Tom",18,"brute"]}
const BRUTE=[["slam",0.88,1.2,1.9],["rush",0.72,1.1,1.5],["quake",1.05,1.1,2.2]]
const DUEL=[["cut",0.44,1.0,0.95],["rush",0.42,1.0,1.1],["cleave",0.66,1.4,1.4]]
const Saga=preload("res://saga.gd")
const Loot=preload("res://loot.gd")
const Wonders=preload("res://wonders.gd")
const Champion=preload("res://champion.gd")
const Moments=preload("res://moments.gd")
const Tales=preload("res://tales.gd")
const Kennel=preload("res://kennel.gd")
var sip:=0.0          # until the next potion
var window:=PARRY     # how long a guard counts as perfect
var boost:=1.0        # how fast royal fury fills
var risen:=0          # bones called up during this step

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
	sip=0
	steer=Vector2.ZERO
	hands=0
	pressed=0
	guarding=false
	quarry=-1
	target=Vector2(585,528)
	morale=c.world.morale
	var region: Dictionary=c.world.regions[c.world.place]
	terrain=region.biome
	if mission=="Duel":
		single(c,rival)
		return
	var blade: int=c.GEAR[c.player.gear[0]][0]
	spawn(0,c.court.state.name,c.court.state.portrait,c.player.hp,13+blade+c.player.level*2+c.Estate.stat(c,"might")*2+(2 if Pets.has(c,"Ash") else 0),78,150,"ruler")
	if Loot.wears(c,"Stout heart"):
		fighters[0].max+=30
		fighters[0].hp+=30
	if Loot.wears(c,"Little sun"): fighters[0]["fury"]=50.0
	tune(c)
	var alone: bool=mission=="Nemesis"          # a duel is a duel; only Dante never listens
	if c.player.loyalty>=30:
		var stats:=Pets.fighter(c,"Dante")
		spawn(0,"Dante",2,stats[0],stats[1],54,160+7*c.Estate.pet_stat(c,"Dante","speed"),"dog")
	for name in Pets.party(c):
		if name!="Dante" and not alone:
			var stats:=Pets.fighter(c,name)
			spawn(0,name,Pets.KINDS[name].art,stats[0],stats[1],64,140+7*c.Estate.pet_stat(c,name,"speed"),"pet")
	for i in c.heroes.roster.size():
		var h: Dictionary=c.heroes.roster[i]
		if not h.party or h.fate!="Active" or h.hp<=0 or alone:
			continue
		var art: int={"Mage":14,"Cleric":38,"Paladin":43,"Ranger":13,"Berserker":42,"Rogue":45,"Druid":7,"Necromancer":44,"Summoner":14,"Bard":39,"Warrior":40,"Alchemist":7}.get(h["class"],12)
		var gear: int=5+4*h.get("tier",0) if h.weapon!="Training weapon" and h.get("durability",100)>0 else 0
		spawn(0,h.name,art,h.hp,10+h.level*3+h.skills.size()*3+gear+h.bond/20,260 if art in [13,14,38,44,7] else 68,108,"hero",i)
	for ally in c.realms.realms:
		if ally.pact=="Alliance" and ally.army>8 and mission in ["Siege","Civil war"]:
			spawn(0,ally.name,41,68,14,88,95,"support")
	var deployed:=0
	for unit in (c.world.army if not alone else {}):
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
	if c.town.level("Watchtower") and c.world.place==0 and not alone:
		spawn(0,"Watch",13,70,12,435,0,"tower")
	if mission=="Civil war":
		spawn(1,"Claimant",39,135,15,92,93,"claimant")
		for i in clampi(c.realms.army/10+2,2,7):
			spawn(1,"Rebel",[41,13,40][i%3],47,11,240 if i%3==1 else 72,81,"rebel")
	elif mission=="Nemesis":
		var strong:=Saga.challenger(c)
		spawn(1,Saga.FOE,45,strong[0],strong[1],78,128,"nemesis")
		fighters.back()["learned"]=Saga.st(c).learned.duplicate()
	elif mission=="Ember":
		var beside: int=fighters.size()
		spawn(1,"Cinder Queen",19,roundi((390+28*beside)*(1.0-0.08*mini(5,Saga.st(c).tries))),24,245,65,"boss")
	elif mission=="Raid":
		var r: Dictionary=c.realms.realms[maxi(0,Moments.now(c).get("n",0))]
		var many:=clampi(2+r.army/6,3,8)
		if Wonders.guard(c)>0: many=maxi(2,many-2)
		for i in many: spawn(1,["Raider","Bowman","Lancer"][i%3],[40,13,41][i%3],46+r.army/2,10+r.army/12,235 if i%3==1 else 66,92,"foe")
		spawn(1,"Captain of the tents",42,150+r.army*2,17,90,84,"boss")
		fighters.back()["mind"]="brute"
	elif mission=="Tale":
		var w: Array=Tales.foe(c)
		var tries: int=Tales.st(c).tries
		spawn(1,w[0],w[1],roundi(w[2]*(1.0-0.10*mini(4,tries))),w[3],100 if w[4]=="brute" else 245,80 if w[4]=="brute" else 66,"boss")
		fighters.back()["mind"]=w[4]
		fighters[0]["land"]={"iron2":"Mountains","green2":"Forest","ash2":"Volcano","white2":"Snowlands"}.get(Tales.st(c).queue,"Mountains")
		terrain=fighters[0].land
		for i in w[5]: spawn(1,"Forgotten",[23,40,15][i%3],54,10,66,99,"foe")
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
				var w: Array=WARDENS.get(region.site,WARDENS.Dungeon)
				spawn(1,w[0],w[1],roundi((220+25*difficulty)*(1.35 if w[2]=="brute" else 1.0)),22 if w[2]!="caster" else 15,100 if w[2]=="brute" else 245,74 if w[2]=="brute" else 65,"boss")
				fighters.back()["mind"]=w[2]
			else:
				var art: int=[16,17,18,20,21,22,23,46][(enemy+i)%8]
				spawn(1,"Raider",art,53+8*difficulty,9+difficulty,190 if art==22 else 65,99,"foe")
	# Enemies grow with you, a little slower than you do, and as hard as you asked for.
	var trial: int=c.world.get("trial",1)
	var tall:=1.0+0.045*clampi(c.player.level-2,0,24)
	for f in fighters:
		if f.side==1:
			f.hp=maxi(1,roundi(f.hp*tall*[0.72,1.0,1.3][trial]))
			f.max=f.hp
			f.hit=maxi(1,roundi(f.hit*(1.0+(tall-1.0)*0.5)*[0.6,1.0,1.25][trial]))
	for f in fighters:
		if f.role in ["dog","pet"] and Kennel.knows(c,f.name,"Play dead"): f["again"]=true
		if f.role in ["dog","pet"] and Kennel.knows(c,f.name,"Speak"):
			for e in fighters:
				if e.side==1 and e.speed>0 and not e.has("stun"):
					e["stun"]=2.2
					break
	sound="march"

## One hero, one monster. `rival` is the hero; which monster is written on c.combat.enemy.
func single(c, who:int):
	enemy_realm=-1
	var h: Dictionary=c.heroes.roster[who]
	var form: Array=Champion.FORM.get(h["class"],Champion.FORM.Warrior)
	var far: bool=form[0]!="blade"
	h.mana=maxi(30,h.mana)
	spawn(0,h.name,c.Look.get(h["class"],12),h.hp,Champion.hit(h),260 if far else 78,150,"ruler",who)
	fighters[0].max=maxi(100,h.hp)
	if far: fighters[0].type="Magic" if form[0]=="spark" else "Pierce"
	terrain=Champion.PLACES.get(c.combat.enemy,"Forest")
	var m: Array=c.combat.MONSTERS[c.combat.enemy]
	var trial: int=c.world.get("trial",1)
	var tall:=1.0+0.08*clampi(int(h.level)-1,0,20)
	var queenly: bool=c.combat.enemy=="Young dragon"
	var art: int=Champion.ART[c.combat.enemy]
	spawn(1,c.combat.enemy,art,roundi(m[0]*2.3*tall*[0.75,1.0,1.3][trial]),roundi((5+m[1]*0.8)*(1.0+(tall-1.0)*0.5)*[0.6,1.0,1.25][trial]),245 if queenly else (190 if art==22 else 74),65 if queenly else 104,"boss" if queenly else "foe")
	fighters.back().at=Vector2(900,520)
	morale=80
	tune(c)
	sound="march"

## What charms, blades and trades change about the rules, looked up once a step.
func tune(c):
	window=PARRY
	boost=1.0
	var h:=Champion.hero(self,c)
	if h:
		window=Champion.form(self,c)[4]
		if h["class"]=="Bard": boost=2.0
		return
	if Loot.wears(c,"Watchful eye"): window=0.36
	if c.player.gear[0]=="Oathkeeper": boost=2.0

## Remembered for the next time Corvin comes round.
func habit(what:String):
	var h: Dictionary=fighters[0].get("habit",{})
	h[what]=h.get(what,0)+1
	fighters[0]["habit"]=h

func knows(f:Dictionary, what:String) -> bool:
	return what in f.get("learned",[])

## The next move of somebody who thinks about it.
func planned(f:Dictionary) -> Array:
	var n: int=f.get("turns",0)
	if f.role=="nemesis":
		var move: Array=DUEL[[0,1,0,2,1][n%5]].duplicate()
		if knows(f,"guard") and n%2==0: move[1]+=0.26        # he waits for your shield to come down
		if knows(f,"dodge") and n%3==0: move[3]=0.36
		if f.hp<f.max/2: move[3]*=0.8
		return move
	if f.get("mind","")=="brute" or (f.role=="boss" and f.reach<=100):
		var move: Array=BRUTE[n%3].duplicate()
		if f.hp<f.max/2: move[3]*=0.75
		return move
	return []

func command(c, action:String) -> bool:
	if not active:
		return false
	match action:
		"Retreat":
			finish(c,false)
		"Starfall":
			if kind=="Duel" or cooldown>0 or c.town.stock.mana<star_cost(c):
				return false
			c.town.stock.mana-=star_cost(c)
			cooldown=4
			habit("stars")
			for f in fighters:
				if f.side==1 and f.hp>0:
					missiles.append({"from":Vector2(f.at.x-150-f.id%3*30,40-f.id%4*70),"to":f.id,"damage":35 if "Starfall" in c.player.skills else 18,"magic":true,"star":true})
					if "Wildfire" in c.player.skills:
						f.burn=4
			sound="spell"
			events.append(["cast",fighters[0].at])
		"Dodge":
			if roll>0:
				return false
			var me: Dictionary=fighters[0]
			if me.get("stun",0.0)>0 or me.hp<=0:
				return false
			roll=0.9 if kind!="Duel" else maxf(0.62,Champion.form(self,c)[5])
			if me.get("swift",0.0)>0: roll=0.66
			var way:=steer.normalized() if steer.length()>0.25 else Vector2(-me.get("face",1.0),0)
			me["dash"]=0.24
			me["way"]=Vector2(way.x,way.y*0.6)
			me.erase("blow")
			me.swing=0.0
			events.append(["dust",me.at])
			sound="step"
		"Strike":
			pressed=0.28
			take_hand()
		"Pet Dante","Pet friend" when kind!="Duel":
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
			if action.begins_with("Potion "): return kind!="Duel" and Loot.use(self,c,action.substr(7))
			if action.begins_with("Skill "): return Champion.perform(self,c,action.substr(6))
			return false
	return true

func star_cost(c) -> int:
	if Loot.wears(c,"Rain drop"): return 3 if Pets.has(c,"Cinder") else 5
	if c.world.get("saga",{}).get("ending","")=="wear": return 2       # the crown lends a hand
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
	pet_wait[name]=9.0 if not Loot.wears(c,"Dinner bell") else 4.5
	me["swing"]=SWING
	me["len"]=SWING
	me["wind"]=SWING*0.5
	me.erase("blow")
	events.append(["shout",me.at,skill[0]])
	var foes:=fighters.filter(func(f):return f.side==1 and f.hp>0)
	foes.sort_custom(func(a,b):return me.at.distance_squared_to(a.at)<me.at.distance_squared_to(b.at))
	match skill[2]:
		"stun":
			for f in foes:
				f.delay=maxf(f.delay,0)
				f["stun"]=float(skill[3])
				drop(f)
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
				wound(foes[0],roundi(power),Vector2(signf(foes[0].at.x-me.at.x),0),true)
		"burn":
			if foes:
				foes[0].burn=5
				events.append(["fire",foes[0].at])
				wound(foes[0],roundi(power))
		"push":
			for f in foes:
				events.append(["dust",f.at])
				wound(f,roundi(power),Vector2(1,0),true)
				if f.role!="keep": f["knock"]=Vector2(820 if f.role!="boss" else 300,0)
		"wave":
			for f in foes:
				events.append(["fire" if name=="Cinder" else "burst",f.at])
				wound(f,roundi(power))
	sound="bark" if name=="Dante" else "crash"
	return true

## The player has touched something: from now on the ruler does only what he is told.
func take_hand():
	if hands<=0:
		quarry=-1
	hands=HANDS
	if order=="Move":
		order="Advance"

func block(on:bool):
	if on and not guarding:
		guard_time=0
	guarding=on
	take_hand()

func wound(f:Dictionary, amount:int, way:=Vector2.ZERO, heavy:=false):
	if f.hp<=0:
		return
	f.hp=maxi(0,f.hp-amount)
	if f.hp==0 and f.get("again",false):         # he was only playing
		f.erase("again")
		f.hp=maxi(1,f.max/3)
		events.append(["shout",f.at,"Only playing"])
	f.hurt=0.19
	marks.append({"at":f.at,"amount":amount,"life":0.6})
	events.append(["hit",f.at,amount,f.side,heavy or f.hp==0,way,f.id])
	if f.speed>0:
		f["knock"]=f.get("knock",Vector2.ZERO)+way*(330.0 if f.hp==0 else (250.0 if heavy else 95.0))*(0.22 if f.role=="boss" else 1.0)
		if heavy and f.role!="boss" and f.hp>0 and not (f.role=="nemesis" and f.has("blow")):     # Corvin does not lose his footing in mid-swing
			f["stun"]=maxf(f.get("stun",0.0),0.42 if f.role!="ruler" else 0.2)
			drop(f)
	if f.hp==0:
		f.fall=1.3
		drop(f)
		events.append(["fall",f.at,f.id])
		if f.side==0:
			morale=maxi(0,morale-12)
	sound="sword"+str(1+int(time*10)%3)

## A blow that was on its way is not coming any more.
func drop(f:Dictionary):
	f.erase("blow")
	f.erase("zones")
	f.swing=0.0

## Whatever is aimed at the ruler has to get past his feet and his guard first.
func reach_ruler(f:Dictionary, by, amount:int, way:Vector2, heavy:bool) -> bool:
	if roll>0.5:
		events.append(["miss",f.at])
		habit("dodge")
		rouse(f,10)
		return false
	if guarding and f.get("stun",0.0)<=0:
		habit("guard")
		if guard_time<window:
			events.append(["parry",f.at+Vector2(26*f.get("face",1.0),0)])
			rouse(f,25)
			if f.art==43: f.hp=mini(f.max,f.hp+6)          # a paladin takes heart
			sound="anvil"
			if by is Dictionary and by.get("reach",0)<=100 and by.role!="keep":
				by["stun"]=1.3 if by.role!="boss" else 0.6
				by["knock"]=-way*180.0
				drop(by)
			return false
		amount=maxi(1,ceili(amount*0.3))
		events.append(["block",f.at+Vector2(26*f.get("face",1.0),0)])
		rouse(f,5)
		f["knock"]=f.get("knock",Vector2.ZERO)+way*(170.0 if heavy else 80.0)
		f.hp=maxi(0,f.hp-amount)
		sound="anvil"
		if f.hp>0:
			return true
		f.hp=1
	wound(f,amount,way,heavy)
	return true

func rouse(f:Dictionary, amount:float):
	f["fury"]=clampf(f.get("fury",0.0)+amount*boost,0,100)

func step(c, dt:float):
	if not active:
		return
	time+=dt
	if time<0.8:          # both sides walk on before anybody swings
		return
	ward=maxf(0,ward-dt)
	sip=maxf(0,sip-dt)
	tune(c)
	var lead: Dictionary=fighters[0]
	for key in ["swift","hidden","strong","venom"]:
		if lead.has(key):
			lead[key]-=dt
			if lead[key]<=0: lead.erase(key)
	if Loot.wears(c,"Green leaf") and kind!="Duel" and lead.hp>0 and fmod(time,3.0)<dt: lead.hp=mini(lead.max,lead.hp+3)
	if kind=="Duel" and lead.hp>0 and fmod(time,1.0)<dt:
		var h:=Champion.hero(self,c)
		if h: h.mana=mini(50,h.mana+2)
	for name in pet_wait:
		pet_wait[name]=maxf(0,pet_wait[name]-dt)
	roll=maxf(0,roll-dt)
	cooldown=maxf(0,cooldown-dt)
	pressed=maxf(0,pressed-dt)
	guard_time+=dt
	if steer!=Vector2.ZERO or guarding:
		take_hand()
	hands=maxf(0,hands-dt)
	for i in range(marks.size()-1,-1,-1):
		marks[i].life-=dt
		if marks[i].life<=0:
			marks.remove_at(i)
	var alive:=[0,0]
	var summons: Array=[]
	for f in fighters:
		var stood: float=f.at.x
		f.hurt=maxf(0,f.hurt-dt)
		f.swing=maxf(0,f.swing-dt)
		f.fall=maxf(0,f.fall-dt)
		f["stun"]=maxf(0,f.get("stun",0.0)-dt)
		f.moving=false
		if f.hp>0:
			alive[f.side]+=1
			var want:=think(c,f,dt,summons)
			var speed: Vector2=f.get("vel",Vector2.ZERO)
			f["vel"]=speed.move_toward(want,dt*(1700.0 if f.role=="ruler" else 760.0))
			f.moving=f.vel.length()>16
			f.at+=f.vel*dt
		var knock: Vector2=f.get("knock",Vector2.ZERO)
		if knock!=Vector2.ZERO:
			f.at+=knock*dt
			f["knock"]=knock*exp(-7.5*dt) if knock.length()>6 else Vector2.ZERO
		if f.speed>0:
			# Nobody is knocked out of the picture, or in under the player's thumbs.
			f.at=f.at.clamp(Vector2(minf(stood,LEFT),TOP),Vector2(maxf(stood,RIGHT),LOW))
	while risen>0:
		risen-=1
		spawn(1,"Risen",17,38,8,65,99,"foe")
		events.append(["cast",fighters.back().at])
	for code in summons:
		spawn(0,"Familiar",code,35,8,64,128,"summon")
	fly(dt)
	# The last one is given time to fall before anybody cheers.
	var lost: bool=alive[0]==0 or fighters[0].hp<=0 or morale<=0 or time>150
	if lost or alive[1]==0:
		if not fighters[0].has("ending"):
			fighters[0]["ending"]=0.0
			events.append(["end",fighters[0].at,not lost])
		fighters[0].ending+=dt
		if fighters[0].ending>0.85:
			finish(c,not lost)

func fly(dt:float):
	for i in range(missiles.size()-1,-1,-1):
		var m: Dictionary=missiles[i]
		var gone:=true
		for foe in fighters:
			if foe.id==m.to:
				gone=false
				var end: Vector2=foe.at-Vector2(0,35)
				m.from=m.from.move_toward(end,dt*(760.0 if m.get("star",false) else 560.0))
				if m.from.distance_to(end)<4 or foe.hp==0:
					missiles.remove_at(i)
					var way:=Vector2(signf(end.x-m.get("start",m.from-Vector2(1 if foe.side else -1,0)).x),0)
					if foe.hp>0:
						events.append(["splash",end,m.magic,m.get("star",false)])
					if foe.role=="ruler" and foe.hp>0:
						var shooter=null
						for f in fighters:
							if f.id==m.get("by",-1): shooter=f
						var turned:=guarding and guard_time<window and roll<=0.5
						reach_ruler(foe,shooter,m.damage,way,false)
						if turned and shooter!=null and shooter.hp>0:      # caught in time, it goes back where it came from
							missiles.append({"from":end,"to":shooter.id,"damage":m.damage,"magic":m.magic,"start":end,"by":foe.id})
					else:
						if m.get("star",false) and knows(foe,"stars"):
							events.append(["block",foe.at])
							wound(foe,maxi(1,m.damage/2),way)
						else: wound(foe,m.damage,way,m.get("star",false))
				break
		if gone:
			missiles.remove_at(i)

func nearest(f:Dictionary) -> Dictionary:
	var near:={}
	var best:=INF
	for e in fighters:
		if e.side==f.side or e.hp<=0 or e.get("hidden",0.0)>0:
			continue
		var d: float=f.at.distance_to(e.at)
		if e.id==f.get("aim",-1): d-=44          # nobody changes his mind for a step's difference
		if f.role=="ruler" and e.id==quarry: d-=900
		if d<best:
			best=d
			near=e
	return near

## Where this fighter would like to be going, and whether it is time to swing. Returns the wished-for speed.
func think(c, f:Dictionary, dt:float, summons:Array) -> Vector2:
	f.delay-=dt
	if f.get("dash",0.0)>0:
		f["dash"]=maxf(0,f.dash-dt)
		f["vel"]=f.get("way",Vector2.LEFT)*560.0
		return f.vel
	var near:=nearest(f)
	if near.is_empty() or fighters[0].has("ending"):
		return Vector2.ZERO
	f["aim"]=near.id
	apart(f,dt)
	if f.stun>0:
		return Vector2.ZERO
	if f.side==1 and f.at.x>RIGHT+8 and f.speed>0 and f.swing<=0:
		return Vector2(-f.speed*1.3,0)
	var way: Vector2=near.at-f.at
	var best:=way.length()
	var by_hand: bool=f.role=="ruler" and hands>0
	if absf(way.x)>6 and not by_hand and f.swing<=0:
		f["face"]=signf(way.x)
	var length: float=f.get("len",SWING)
	var due: float=f.get("wind",SWING*0.5)
	if f.has("blow"):
		var gone: float=length-f.swing
		if gone>=due or f.swing<=0:
			land(c,f)
			f["back"]=0.42 if f.get("style","") in ["dart","pounce","rush"] else 0.0
			return Vector2.ZERO
		if f.get("style","") in ["pounce","rush"] and gone>due*0.62 and best>50:
			f["vel"]=way.normalized()*minf(best/0.12,640.0)
			return f.vel
		if by_hand:
			return steer*Vector2(46,30)
		return Vector2.ZERO
	if by_hand:
		return play(c,f,length,due)
	if f.swing>0:
		return Vector2.ZERO
	f["back"]=maxf(0,f.get("back",0.0)-dt)
	if f.role=="ruler" and order=="Move" and f.at.distance_to(target)>8:
		if absf(target.x-f.at.x)>6:
			f["face"]=signf(target.x-f.at.x)
		return (target-f.at).normalized()*minf(240.0,f.at.distance_to(target)*7.0)
	# The clever step aside when the ground is about to be hit.
	if f.role=="ruler" and roll<=0:
		for foe in fighters:
			if foe.side==1 and foe.has("zones") and foe.id%2==0 and foe.get("wind",0.0)-(foe.get("len",0.0)-foe.swing)<0.2 and inside(foe.zones,f.at):
				command(c,"Dodge")
				return Vector2.ZERO
	var style: Array=STYLE.get(f.art,[]) if f.side==1 and f.reach<=100 else []
	if f.role in ["boss","nemesis"]: style=planned(f)
	var arm: float=f.reach+(80.0 if style and style[0] in ["pounce","rush"] else 0.0)
	var stays: bool=f.speed<=0 or (order=="Hold" and f.side==0) or (order=="Move" and f.role=="ruler")
	if best>arm:
		if stays:
			return Vector2.ZERO
		var speed: float=f.speed*(1.55 if order=="Charge" and f.side==0 else 1.0)
		if terrain=="Swamp" or (terrain=="Mountains" and f.name=="Cavalry"):
			speed*=0.68
		if best>250 and f.role in ["army","foe","rebel","support","hero"]: speed*=1.55     # nobody strolls into a battle
		if f.role=="ruler" and order=="Advance" and c.realms.army>0 and quarry<0:
			speed=62.0
		var goal: Vector2=near.at if f.reach>100 else post_by(f,near)
		var walk: Vector2=goal-f.at
		if walk.length()<26: walk=way
		return walk.normalized()*speed
	if f.delay>0:
		if stays: return Vector2.ZERO
		if f.get("back",0.0)>0: return -way.normalized()*f.speed*1.15
		# Nobody stands and waits: they sidestep, give a little ground and watch.
		return Vector2(-signf(way.x)*(16.0 if best<f.reach*0.7 else -6.0),30.0*sin(time*1.5+f.id*1.9))
	if f.burn>0:
		wound(f,5)
		f.burn-=1
		if f.hp==0:
			return Vector2.ZERO
	# Around a ruler who fights by hand, two at a time. The rest wait for an opening.
	if f.side==1 and near.role=="ruler" and hands>0 and f.reach<=100:
		var busy:=0
		for e in fighters:
			if e.side==1 and e.has("blow") and e.reach<=100: busy+=1
		if busy>=2:
			f.delay=0.22
			return Vector2.ZERO
	attack(c,f,near,style,summons)
	return Vector2.ZERO

## Around a target there is room on both sides, and each comes to his own spot.
func post_by(f:Dictionary, near:Dictionary) -> Vector2:
	var rank:=0
	for e in fighters:
		if e.side==f.side and e.id<f.id and e.hp>0 and e.reach<=100 and e.get("aim",-1)==near.id: rank+=1
	var side:=1.0 if f.side==1 else -1.0
	var spots:=[[1,0],[1,38],[-1,6],[1,-38],[-1,-34],[-1,42]]
	var spot: Array=spots[rank%6]
	return Vector2(near.at.x+side*spot[0]*f.reach*0.74,clampf(near.at.y+(spot[1] if f.art!=46 else -30),TOP,LOW))

## Nobody stands inside anybody else.
func apart(f:Dictionary, dt:float):
	if f.speed<=0: return
	for other in fighters:
		if other.id==f.id or other.hp<=0: continue
		var gap: Vector2=f.at-other.at
		var room:=118.0 if other.role in ["boss","keep"] else (74.0 if other.side==f.side else (84.0 if 46 in [other.art,f.art] else 54.0))
		if absf(gap.x)<room and absf(gap.y)<26:
			var push:=signf(gap.x) if absf(gap.x)>1 else (1.0 if f.id>other.id else -1.0)
			var deep:=1.0-absf(gap.x)/room
			f.at.x+=push*dt*(40+90*deep)
			f.at.y+=(signf(gap.y) if absf(gap.y)>1 else (1.0 if f.id>other.id else -1.0))*dt*(26+50*deep)

## The thumbs decide: walk, strike, guard.
func play(c, f:Dictionary, length:float, due:float) -> Vector2:
	var free: bool=f.swing<=0 or length-f.swing>due+0.09
	if pressed>0 and free and not guarding:
		pressed=0
		swing_out(c,f)
		return f.vel
	if absf(steer.x)>0.2 and f.swing<=0:
		f["face"]=signf(steer.x)
	var speed:=64.0 if guarding else (90.0 if f.swing>0 else 232.0)
	if terrain=="Swamp": speed*=0.75
	if f.get("swift",0.0)>0: speed*=1.4
	return steer*Vector2(speed,speed*0.68)

func swing_out(c, f:Dictionary):
	var pick:={}
	var best:=150.0
	for e in fighters:
		if e.side==1 and e.hp>0:
			var gap: Vector2=e.at-f.at
			var d:=gap.length()-(46.0 if e.role in ["boss","keep"] else 0.0)
			if steer.x*gap.x<-0.2 and absf(steer.x)>0.3: d+=70       # the way he is pushed counts
			if d<best:
				best=d
				pick=e
	var way:=Vector2(f.get("face",1.0),0)
	if pick:
		way=(pick.at-f.at).normalized()
		if absf(pick.at.x-f.at.x)>4: f["face"]=signf(pick.at.x-f.at.x)
	elif absf(steer.x)>0.2:
		f["face"]=signf(steer.x)
		way=steer.normalized()
	var n: int=(int(f.get("combo",-1))+1)%3 if time-f.get("last",-9.0)<0.75 else 0
	var hit: Array=COMBO[n]
	var style:=["down","up","spin"][n] as String
	if f.get("fury",0.0)>=100:
		hit=[1.9,0.60,0.18]
		style="whirl"
		f["fury"]=0.0
		events.append(["whirl",f.at])
		n=2
	f["combo"]=n
	var quick:=1.0
	var far:=false
	if kind=="Duel":
		var form:=Champion.form(self,c)
		quick=form[1]
		far=form[0]!="blade" and style!="whirl"
	else: quick={"Moonblade":0.78,"Thunder hammer":1.12,"Twin axe":1.1}.get(c.player.gear[0],1.0)
	hit=[hit[0],hit[1]*quick,hit[2]*quick]
	f["last"]=time+hit[1]
	f["len"]=hit[1]
	f["wind"]=hit[2]
	f["style"]=style
	f.swing=hit[1]
	f.delay=0.3
	f["vel"]=way*Vector2(1,0.7)*clampf((best-(46.0 if pick and pick.art!=46 else 80.0))/0.12 if pick else 150.0,60.0,560.0) if not far else Vector2.ZERO
	f["blow"]=["bolt" if far else "arc",maxi(1,roundi(might(c,f)*hit[0]))]
	sound="arrow"

## What the ruler's arm is worth right now.
func might(c, f:Dictionary) -> int:
	var power: int=f.hit
	if kind=="Duel":
		if f.get("strong",0.0)>0: power=roundi(power*1.5)
		if f.art==42: power=roundi(power*(1.0+0.5*(1.0-float(f.hp)/f.max)))
		return power
	if f.hp<f.max/2 and Loot.wears(c,"Wolf tooth"): power+=8
	if morale<30: power=maxi(1,power-4)
	if order=="Charge" or c.world.formation=="Wedge": power+=4
	if "Royal charge" in c.player.skills: power+=6
	return power

static func inside(zones:Array, at:Vector2) -> bool:
	for z in zones:
		if ((at-z[0])*Vector2(1,2.1)).length()<z[1]: return true
	return false

func attack(c, f:Dictionary, near:Dictionary, style:Array, summons:Array):
	f.delay=1.35 if f.reach>100 else 0.94
	f["len"]=SWING
	f["wind"]=SWING*0.5
	f["style"]=["down","up"][int(time*3.0+f.id)%2]
	var power: int=f.hit
	if f.side==0:
		if f.role=="ruler":
			power=might(c,f)
		else:
			if morale<30:
				power=maxi(1,power-4)
			if order=="Charge" or c.world.formation=="Wedge":
				power+=4
		if f.name=="Pikemen": f["style"]="thrust"
		if f.name=="Pikemen" and near.name=="Rider":
			power*=2
		if f.name=="Ballista" and near.role=="keep":
			power*=3
		if f.role=="hero":
			power+=hero_skill(c,f,near,summons,power)
	else:
		if style:
			f["style"]=style[0]
			f["wind"]=style[1]
			f["len"]=style[1]+0.34
			f.delay=style[3]
			power=roundi(power*style[2])
			f["turns"]=int(f.get("turns",0))+1
			var broad:=1.3 if f.role=="boss" else 1.0
			if style[0]=="slam":
				f["zones"]=[[near.at,92.0*broad]]
			elif style[0]=="quake":           # three steps of broken ground, straight at you
				var line: Vector2=(near.at-f.at).normalized()
				f["zones"]=[]
				for i in 3:
					var z: Vector2=f.at+line*(90.0+i*135.0)
					f.zones.append([Vector2(clampf(z.x,80,1180),clampf(z.y,TOP,LOW)),78.0])
		elif f.role=="boss":
			power=queen(f,near,power) if f.get("mind","fire")!="caster" else conjurer(f,near,power)
		elif f.reach>100:
			f["wind"]=0.42
			f["len"]=0.72
		power-=c.town.level("Wall")+Wonders.guard(c) if c.world.place==0 and kind!="Duel" else 0
		if c.world.formation=="Shield" and f.type!="Magic" and kind!="Duel":
			power-=3
		if order=="Hold":
			power/=2
		if near.role=="ruler" and kind=="Duel":
			power-=Champion.form(self,c)[3]
		elif near.role=="ruler":
			power-=c.GEAR[c.player.gear[1]][1]+c.Estate.stat(c,"guard")
			if "Riposte" in c.player.skills and (order=="Hold" or guarding):
				wound(f,5)
				if f.hp<=0: return
	if terrain=="Forest" and f.type=="Pierce":
		power/=2
	if f.side==1 and near.role=="ruler" and ward>0:
		power/=3
	f.swing=f.len
	f["blow"]=[near.id,maxi(1,power)]

## The Cinder Queen does not do the same thing twice in a row.
func queen(f:Dictionary, near:Dictionary, power:int) -> int:
	var n: int=f.get("turns",0)
	f["turns"]=n+1
	var angry: bool=f.hp<f.max/2
	f.delay=1.55 if not angry else 1.2
	f["style"]="breath"
	f["wind"]=0.46
	f["len"]=0.80
	if f.at.distance_to(near.at)<150:
		f["style"]="sweep"
		f["wind"]=0.80
		f["len"]=1.15
		f["zones"]=[[f.at+Vector2(f.get("face",-1.0)*60,0),165.0]]
		f.delay=1.8
	elif n%3==2:
		f["style"]="rain"
		f["wind"]=1.05
		f["len"]=1.40
		f["zones"]=[[near.at,82.0],[Vector2(clampf(near.at.x-190,90,1190),TOP+30+(n*37)%90),74.0],[Vector2(clampf(near.at.x+170,90,1190),TOP+20+(n*61)%90),74.0]]
		if angry: f.zones.append([Vector2(clampf(near.at.x+20,90,1190),LOW-(n*29)%60),70.0])
		f.delay=2.1
	return power

## Those who fight with their sleeves: bolts by threes, falling fire, old bones, and never where you just hit them.
func conjurer(f:Dictionary, near:Dictionary, power:int) -> int:
	var n: int=f.get("turns",0)
	f["turns"]=n+1
	f.delay=1.7 if f.hp>f.max/2 else 1.35
	f["style"]="volley"
	f["wind"]=0.55
	f["len"]=0.95
	if f.at.distance_to(near.at)<135 and n-f.get("blinked",-9)>1:
		f["blinked"]=n
		events.append(["cast",f.at])
		f.at=Vector2(clampf(near.at.x+(330 if near.at.x<560 else -330),LEFT+40,RIGHT),TOP+20+(n*41)%100)
		events.append(["cast",f.at])
	if n%4==1:
		f["style"]="rain"
		f["wind"]=1.0
		f["len"]=1.35
		f["zones"]=[]
		for i in 4:
			f.zones.append([Vector2(clampf(near.at.x+[0,-165,165,0][i],90,1190),clampf(near.at.y+[0,-30,34,70][i],TOP,LOW)),70.0])
		f.delay=2.1
	elif n%4==2 and fighters.filter(func(q):return q.side==1 and q.hp>0).size()<4:
		risen+=1
	return power

func hero_skill(c, f:Dictionary, near:Dictionary, summons:Array, power:int) -> int:
	var more:=0
	var h: Dictionary=c.heroes.roster[f.index]
	if h["class"] in ["Cleric","Druid","Paladin"] and h.mana>=10 and fighters[0].hp<85 and fighters[0].hp>0:
		h.mana-=10
		fighters[0].hp+=18
		events.append(["heal",fighters[0].at])
	if h.mana>=10 and not h.skills.is_empty() and f.get("spell",0)<=time:
		f.spell=time+5
		h.mana-=10
		events.append(["shout",f.at,h.skills[int(time)%h.skills.size()]])
		match h["class"]:
			"Mage","Alchemist":
				near.burn=3
				more+=10
				events.append(["fire",near.at])
			"Warrior","Berserker":
				for foe in fighters:
					if foe.side==1 and foe.id!=near.id and foe.at.distance_to(near.at)<115:
						wound(foe,8,Vector2(f.get("face",1.0),0))
				events.append(["burst",near.at])
			"Knight","Paladin":
				morale=mini(100,morale+6)
				f.hp=mini(f.max,f.hp+14)
				events.append(["heal",f.at])
			"Summoner","Necromancer":
				if not f.get("called",false):
					f.called=true
					summons.append(47 if h["class"]=="Summoner" else 17)
				events.append(["cast",f.at])
			"Rogue":
				more+=power
				events.append(["leap",f.at,near.at,f.id])
			"Ranger":
				more+=14
			"Druid","Cleric":
				f.hp=mini(f.max,f.hp+18)
				events.append(["heal",f.at])
			"Bard":
				morale=mini(100,morale+12)
				near.delay+=1
				events.append(["cheer",f.at])
	if h.get("enchantment","")=="Flame":
		near.burn=2
	return more

## The wind-up is over. The arrow leaves, or the blade arrives.
func land(c, f:Dictionary):
	var blow: Array=f.blow
	f.erase("blow")
	if blow[0] is String and blow[0]=="bolt":
		Champion.loose(self,c,f,blow[1])
		return
	if blow[0] is String:
		cleave(c,f,blow[1])
		return
	if f.has("zones"):
		var zones: Array=f.zones
		f.erase("zones")
		for z in zones:
			events.append(["quake" if f.style!="rain" else "meteor",z[0],z[1]])
		for foe in fighters:
			if foe.side!=f.side and foe.hp>0 and inside(zones,foe.at):
				var out:=Vector2(signf(foe.at.x-f.at.x),0)
				if foe.role=="ruler": reach_ruler(foe,f,blow[1],out,true)
				else: wound(foe,blow[1],out,true)
		sound="crash"
		return
	for foe in fighters:
		if foe.id!=blow[0] or foe.hp<=0:
			continue
		var way: Vector2=(foe.at-f.at).normalized()
		if f.reach>100:
			sound="spell" if f.type=="Magic" else "arrow"
			var from: Vector2=f.at-Vector2(-30*f.get("face",1.0),42 if f.role!="boss" else 120)
			if f.get("style","")=="volley":
				for i in 3:
					var hand: Vector2=from+Vector2(-signf(way.x)*i*95,-26+i*26)
					missiles.append({"from":hand,"to":foe.id,"damage":maxi(1,roundi(blow[1]*0.38)),"magic":true,"start":hand,"by":f.id})
			else: missiles.append({"from":from,"to":foe.id,"damage":blow[1],"magic":f.type=="Magic","start":from,"by":f.id})
		elif way==Vector2.ZERO or f.at.distance_to(foe.at)<f.reach+44:      # still there? Then it lands.
			if foe.role=="ruler": reach_ruler(foe,f,blow[1],way,f.get("style","")=="cleave")
			else:
				wound(foe,blow[1],way,f.name in ["Cavalry","Knights"] and int(time*2)%3==0)
				if f.role=="ruler" and kind!="Duel": Loot.strike(self,c,f,foe,f.get("style",""))
		else:
			events.append(["miss",foe.at])

## A stroke by hand catches everybody it passes through.
func cleave(c, f:Dictionary, power:int):
	var style: String=f.get("style","down")
	var caught:=0
	var arm:=0.0
	if kind!="Duel": arm={"Long spear":46.0,"Twin axe":24.0,"Thunder hammer":10.0}.get(c.player.gear[0],0.0)
	var unseen: bool=f.get("hidden",0.0)>0
	if unseen:
		f.erase("hidden")
		power=roundi(power*2.2)
	var h:=Champion.hero(self,c)
	for foe in fighters:
		if foe.side!=1 or foe.hp<=0: continue
		var gap: Vector2=foe.at-f.at
		var more:=46.0 if foe.role in ["boss","keep"] else 0.0
		var ahead: float=gap.x*f.get("face",1.0)
		var there: bool=(gap*Vector2(1,1.6)).length()<175+more if style=="whirl" else ahead>-24 and ahead<(104.0 if style!="spin" else 126.0)+more+arm and absf(gap.y)<50+more+(16.0 if arm==24.0 else 0.0)
		if not there: continue
		caught+=1
		if style=="spin":
			habit("combo")
			if knows(foe,"combo") and not foe.has("blow") and foe.stun<=0 and int(f.habit.combo)%2==1:
				events.append(["block",foe.at])
				wound(foe,maxi(1,power/3),Vector2(f.get("face",1.0),0))
				continue
		wound(foe,power,Vector2(signf(gap.x) if style=="whirl" else f.get("face",1.0),0),style in ["spin","whirl"] or unseen)
		if h:
			h.mana=mini(50,h.mana+3)
			if f.get("venom",0.0)>0: foe.burn=4
		else: Loot.strike(self,c,f,foe,style)
		if style!="whirl": rouse(f,7)
	if caught:
		f["chain"]=int(f.get("chain",0))+caught if time-f.get("chained",-9.0)<2.2 else caught
		f["chained"]=time
	if caught>1:
		events.append(["burst",f.at+Vector2(f.get("face",1.0)*70,0)])

func finish(c, won:bool):
	if kind=="Duel":
		Champion.finish(self,c,won)
		return
	active=false
	c.player.hp=clampi(fighters[0].hp,20,120)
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
	var prize:=0
	if kind=="Raid": Moments.fought(c,won)
	if kind=="Tale": Tales.fought(c,won)
	if won: prize=25 if kind=="Nemesis" else 35+5*(c.world.place/4)
	if Loot.wears(c,"Lucky ring"): prize=roundi(prize*1.5)
	if fighters[0].get("lucky",false): prize*=2
	var found:=""
	if won and kind in ["Explore","Patrol","Ambush"]: found=Loot.find(c,c.town.rng)
	if kind in ["Nemesis","Ember"]:
		Saga.fought(c,kind,won,fighters[0].get("habit",{}))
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
		c.town.gold+=prize
		c.town.stock.leather+=2
		if kind in ["Explore","Boss"]:
			var r: Dictionary=c.world.regions[c.world.place]
			r.depth+=1
			if r.depth>=3:
				r.cleared=true
				c.town.stock.stardust+=5
				c.town.gold+=65
				Loot.fill(c,c.town.rng)
				var item: String="Dragon coat" if "Sunbreaker" in c.player.items else "Sunbreaker"
				if not item in c.player.items:
					c.player.items.append(item)
				c.world.legends.append(c.court.state.name+" took an ember from "+WARDENS.get(r.site,WARDENS.Dungeon)[0]+" at "+r.title+".")
	result=("Victory!  +%d gold, +45 XP"%prize if won else "Retreat to safety")+("   •   %d fallen"%losses if losses or not found else "")+("   •   Found: "+found if found else "")
	sound="victory" if won else "defeat"
	c.town.record({"Nemesis":"A duel with "+Saga.FOE,"Ember":"Ember Pass","Raid":"The battle at the gate","Tale":"The forgotten"}.get(kind,kind)+" · "+result)
