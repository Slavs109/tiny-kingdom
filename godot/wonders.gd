extends RefCounted
## The great works: paid for in three parts, a day apart, and seen from everywhere in the valley.
## world.wonders = {kind: {stage, put:[wood,stone,gold], day}}. Older saves have none.
const ORDER=["Cathedral","Lighthouse harbor","Great wall","Observatory","Colossus"]
const COST=[[250,400,60],[450,700,120],[700,1100,250]]          # wood, stone, gold for each part
const SHARE={"Cathedral":[1.0,1.2,1.0],"Lighthouse harbor":[1.4,0.9,1.0],"Great wall":[0.6,1.6,0.8],"Observatory":[0.9,0.9,1.4],"Colossus":[0.7,1.2,1.2]}
const PARTS=["The ground is laid","The walls go up","Finished"]
const TALE={"Cathedral":"Two towers and a window full of colors. The pigeons have already moved in.","Lighthouse harbor":"A light for the river, and a ship that knows the way home.","Great wall":"From one side of the valley to the other. The goats are furious.",
	"Observatory":"A very large eye, pointed politely at the stars.","Colossus":"Forty tons of good boy, looking out over the valley."}
const GIVES={"Cathedral":["+5 happiness a day for everyone","Its windows glow at night"],"Lighthouse harbor":["+40 gold a day from ships","The merchant comes twice as often"],"Great wall":["Raiders steal nothing","Enemy blows are 6 softer at home"],
	"Observatory":["+2 stardust and +10 mana a day","+15% experience for you"],"Colossus":["+20 gold a day from visitors","+4 morale a day, and Dante is very proud"]}
## Where they stand: [foot, how wide on the map]
const PLACE={"Cathedral":[Vector2(800,352),400.0],"Lighthouse harbor":[Vector2(2188,1590),380.0],"Observatory":[Vector2(1625,345),320.0],"Colossus":[Vector2(1925,350),310.0],"Great wall":[Vector2(920,1722),200.0]}
const NORTH:=176.0
const SOUTH:=1722.0

static func all(c) -> Dictionary:
	return c.world.get("wonders",{})

static func stage(c, kind:String) -> int:
	return all(c).get(kind,{}).get("stage",0)

static func done(c, kind:String) -> bool:
	return stage(c,kind)>=3

static func open(c) -> bool:
	return c.town.level("Town hall")>0 or c.town.people.size()>=10 or not all(c).is_empty()

static func cost(kind:String, part:int) -> Array:
	var out:=[]
	for i in 3: out.append(int(round(COST[part][i]*SHARE[kind][i]/10.0)*10))
	return out

static func entry(c, kind:String) -> Dictionary:
	if not c.world.get("wonders") is Dictionary: c.world["wonders"]={}
	if not c.world.wonders.has(kind): c.world.wonders[kind]={"stage":0,"put":[0,0,0],"day":-1}
	return c.world.wonders[kind]

static func put(c, kind:String) -> Array:
	return all(c).get(kind,{}).get("put",[0,0,0])

## The builders sleep on it: one part a day.
static func resting(c, kind:String) -> bool:
	return stage(c,kind) in [1,2] and all(c)[kind].day>=c.town.day

## Hand over what there is. Returns 0 nothing, 1 given, 2 a part is finished.
static func give(c, kind:String) -> int:
	if stage(c,kind)>=3 or resting(c,kind) or not open(c): return 0
	var need:=cost(kind,stage(c,kind))
	var have: Array=[c.town.wood,c.town.stone,c.town.gold]
	var already:=put(c,kind)
	var given:=0
	for i in 3: given+=mini(have[i],need[i]-already[i])
	if given<=0: return 0
	var w:=entry(c,kind)
	var full:=true
	for i in 3:
		var n:=mini(have[i],need[i]-int(w.put[i]))
		w.put[i]+=n
		c.town.set(["wood","stone","gold"][i],have[i]-n)
		if w.put[i]<need[i]: full=false
	if not full: return 1
	w.stage+=1
	w.put=[0,0,0]
	w.day=c.town.day
	c.town.record("%s: %s."%[kind,PARTS[w.stage-1].to_lower()])
	for p in c.town.people: p.happiness=mini(100,p.happiness+(4 if w.stage<3 else 12))
	c.town.walled=done(c,"Great wall")
	if w.stage==3:
		c.world.legends.append("%s raised the %s in the year %d."%[c.court.state.name,kind,c.world.year])
		c.court.state.legitimacy=mini(100,c.court.state.legitimacy+10)
	return 2

static func dawn(c):
	c.town.walled=done(c,"Great wall")
	if all(c).is_empty(): return
	if done(c,"Cathedral"):
		for p in c.town.people: p.happiness=mini(100,p.happiness+5)
	if done(c,"Lighthouse harbor"):
		c.town.gold+=40
		if c.town.day%2==1: c.world.merchant=true
	if done(c,"Observatory"):
		c.town.stock.stardust+=2
		c.town.stock.mana=mini(100,c.town.stock.mana+10)
	if done(c,"Colossus"):
		c.town.gold+=20
		c.world.morale=mini(100,c.world.morale+4)
		c.player.bond=mini(100,c.player.bond+1)

static func guard(c) -> int:
	return 6 if done(c,"Great wall") else 0

## Every piece that has to be drawn or walked around: [kind, stage, foot, width]
static func pieces(c) -> Array:
	var out:=[]
	for kind in all(c):
		var n:=stage(c,kind)
		if n<=0: continue
		if kind!="Great wall":
			out.append([kind,n,PLACE[kind][0],PLACE[kind][1]])
			continue
		for i in 10: out.append([kind,n,Vector2(110+i*220,NORTH),221.0])
		var south:=[520,720,920,1690,1890,2090]
		if c.town.level("Wall")==0: south.append(1110)
		if c.town.level("Watchtower")==0: south.append(1500)
		for x in south: out.append([kind,n,Vector2(x,SOUTH),201.0])
	return out

static func covers(c, at:Vector2) -> bool:
	for w in pieces(c):
		if absf(at.x-w[2].x)<w[3]*0.5+24 and at.y>w[2].y-w[3]*0.42 and at.y<w[2].y+46: return true
	return false

static func valid(w) -> bool:
	if not w is Dictionary: return false
	for k in w:
		if not k in ORDER or not w[k] is Dictionary: return false
		var e: Dictionary=w[k]
		if not e.get("stage") is int or e.stage not in range(4) or not e.get("day") is int or not e.get("put") is Array or e.put.size()!=3: return false
		for n in e.put:
			if not n is int or n<0: return false
	return true
