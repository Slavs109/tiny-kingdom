extends RefCounted
## Days the whole town remembers: a festival each season, weddings, the winter storm, and tents beyond the gate.
## world.moments is optional. One thing at a time; it stands in the world for some hours and can be joined.
const FULL={"now":{},"last":{},"pairs":[],"seen":0}
const SQUARE:=Vector2(1280,1010)
const CAMP:=Vector2(1280,1790)
static func altar(_c) -> Vector2: return Vector2(1280,1078)
const FEAST={"Spring":["The flower dance","Ribbons, bells, and somebody always gets tied to the pole.","maypole","dance"],"Summer":["The summer games","Arrows, straw targets and very loud cousins.","target","aim"],
	"Autumn":["The harvest feast","One long table. Nobody leaves until it creaks.","table","dance"],"Winter":["Lantern night","One light for everybody who is not here any more.","lantern","lights"]}
const HOURS={"festival":7,"wedding":5,"storm":10,"siege":30}

static func st(c) -> Dictionary:
	if not c.world.get("moments") is Dictionary: c.world["moments"]={}
	var s: Dictionary=c.world.moments
	for k in FULL:
		if not s.has(k): s[k]=FULL[k].duplicate() if FULL[k] is Array or FULL[k] is Dictionary else FULL[k]
	return s

static func now(c) -> Dictionary:
	return c.world.get("moments",{}).get("now",{})

static func kind(c) -> String:
	return now(c).get("kind","")

static func title(c) -> String:
	var n:=now(c)
	match n.get("kind",""):
		"festival": return FEAST[n.ref][0]
		"wedding": return "%s and %s marry"%[n.who.split(" ")[0],n.other.split(" ")[0]]
		"storm": return "Snowstorm"
		"siege": return "%s is at the gate"%c.realms.realms[n.n].name.split(" ")[0]
	return ""

static func icon(c) -> String:
	return {"festival":"star","wedding":"heart","storm":"low","siege":"might"}.get(kind(c),"star")

static func spot(c) -> Vector2:
	match kind(c):
		"wedding": return altar(c)
		"siege": return CAMP-Vector2(0,60)
		"storm":
			for d in now(c).get("drifts",[]):
				if d[1]>0: return Vector2(-1,-1)          # the stage knows where the houses are
	return SQUARE

static func begin(c, what:String, d:={}):
	var s:=st(c)
	var n:={"kind":what,"left":HOURS[what],"n":0,"who":"","other":"","ref":"","joined":[],"drifts":[]}
	n.merge(d,true)
	s.now=n
	s.last[what]=c.town.day
	s.seen=0
	print("TK_MOMENT ",what)

static func finish(c):
	st(c).now={}

static func away() -> bool:
	return load("res://tasks.gd").away

static func hour(c):
	var s:=st(c)
	var t=c.town
	for v in t.vows: s.pairs.append(v)
	t.vows.clear()
	while s.pairs.size()>3: s.pairs.pop_front()
	if away() or t.bare or c.world.mode=="Observer" or c.battle.active: return
	if not s.now.is_empty():
		s.now.left-=1
		if s.now.kind=="storm": t.weather="Snow"
		if s.now.left<=0: over(c)
		return
	var day: int=t.day
	var folk: int=t.people.size()
	if folk<6: return
	var part: int=day%3
	if part==1 and t.hour==15 and s.last.get("festival",-9)<day-1 and t.level("Market")+t.level("Town hall")>0:
		begin(c,"festival",{"ref":t.season})
		return
	if t.season=="Winter" and part==2 and t.hour==7 and s.last.get("storm",-9)<day-3 and t.buildings.size()>=5:
		var all: Array=t.buildings.keys().filter(func(k):return t.buildings[k]>0 and not k in ["Bridge","Wall","Gate","Quarry","Mine"])
		var r: RandomNumberGenerator=c.Estate.dice(c,31)
		var out:=[]
		for i in mini(6,all.size()):
			var k: String=all[r.randi_range(0,all.size()-1)]
			all.erase(k)
			out.append([k,4])
		begin(c,"storm",{"drifts":out})
		return
	if t.hour==13 and not s.pairs.is_empty():
		var v: Array=s.pairs.pop_front()
		if t.people.any(func(p):return p.name==v[0]) and t.people.any(func(p):return p.name==v[1]):
			begin(c,"wedding",{"who":v[0],"other":v[1]})
			return
	if t.hour==8 and part!=1 and day>=9 and day-int(s.last.get("siege",-3))>=9 and (c.realms.army>=5 or c.player.level>=4):
		for i in c.realms.realms.size():
			var r: Dictionary=c.realms.realms[i]
			if r.pact=="War" and r.army>=8:
				begin(c,"siege",{"n":i})
				t.record("Tents beyond the gate. %s has come to talk, loudly."%r.ruler)
				return

## Nobody stepped in, or the evening simply ended.
static func over(c):
	var s:=st(c)
	var n: Dictionary=s.now
	s.now={}
	var t=c.town
	match n.kind:
		"festival":
			var more:=0
			for pet in c.Pets.book(c): more+=2*int(c.Kennel.knows(c,pet,"Dance"))
			for p in t.people: p.happiness=mini(100,p.happiness+6+more)
			t.record("%s went on until the candles gave up."%FEAST[n.ref][0])
			c.world["echo"]="%s is over. People are humming on the way home."%FEAST[n.ref][0]
		"wedding":
			t.record("%s and %s were married in front of everybody."%[n.who,n.other])
			c.world["echo"]="%s and %s walked home together."%[n.who.split(" ")[0],n.other.split(" ")[0]]
		"storm":
			var still:=0
			for d in n.drifts:
				if d[1]>0:
					still+=1
					c.Estate.st(c).wear[d[0]]=mini(90,c.Estate.wear(c,d[0])+14)
			c.world["echo"]="The storm has passed. The roofs held." if still==0 else "The storm has passed. Snow broke something on %d roof%s."%[still,"" if still==1 else "s"]
			t.record(c.world.echo)
		"siege": assault(c,n.n)

## They came, and nobody went out to meet them.
static func assault(c, who:int):
	var r: Dictionary=c.realms.realms[who]
	var ours:=defence(c)
	if ours>=r.army:
		r.army=maxi(0,r.army-8)
		c.world.morale=mini(100,c.world.morale+8)
		c.world["echo"]="The walls held. %s went home without its tents."%r.name.split(" ")[0]
	else:
		var food: int=c.town.food/4
		var gold: int=c.town.gold/7
		c.town.food-=food
		c.town.gold-=gold
		c.world.morale=maxi(0,c.world.morale-10)
		r.army=maxi(0,r.army-3)
		var hurt:=0
		for k in c.town.buildings:
			if hurt<2 and c.town.buildings[k]>0 and k in ["Gate","Market","Warehouse","House","Barracks"]:
				c.Estate.st(c).wear[k]=mini(90,c.Estate.wear(c,k)+22)
				hurt+=1
		c.world["echo"]="%s broke in and took %d food and %d gold."%[r.name.split(" ")[0],food,gold]
	c.town.record(c.world.echo)

static func defence(c) -> int:
	return c.realms.army+c.town.level("Wall")*4+c.town.level("Watchtower")*4+c.town.level("Gate")*3+c.Wonders.guard(c)*3+c.heroes.roster.filter(func(h):return h.party and h.fate=="Active" and h.hp>0).size()*4

static func tribute(c) -> int:
	return 30+c.town.gold/8

## What can be done about it: [sign, word, what]
static func choices(c) -> Array:
	var n:=now(c)
	match n.get("kind",""):
		"festival":
			var out:=[]
			if not "play" in n.joined: out.append([{"dance":"happy","aim":"pin","lights":"fire"}[FEAST[n.ref][3]],{"dance":"Dance","aim":"Shoot","lights":"Light"}[FEAST[n.ref][3]],"play"])
			if not "treat" in n.joined: out.append(["wine","Drinks: 12","treat"])
			if not "speech" in n.joined: out.append(["talk","Speech","speech"])
			return out
		"wedding":
			var out:=[]
			if not "toast" in n.joined: out.append(["wine","Toast","toast"])
			if not "gift" in n.joined: out.append(["coin","Gift: 20","gift"])
			if not "play" in n.joined: out.append(["happy","Dance","play"])
			return out
		"storm": return [["home","Open hall","hall"]] if not "hall" in n.joined else []
		"siege": return [["might","Fight","fight"],["talk","Talk","talk"],["coin","Pay: %d"%tribute(c),"pay"]]
	return []

## Returns what to say about it. "play" and "fight" are for the caller to stage.
static func act(c, what:String) -> String:
	var n:=now(c)
	if n.is_empty() or what in n.joined: return ""
	var t=c.town
	match what:
		"treat":
			if t.gold<12: return "You need 12 gold."
			t.gold-=12
			cheer(c,7)
			n.joined.append(what)
			return "A round for everyone! The goose had two."
		"speech":
			n.joined.append(what)
			c.court.state.legitimacy=mini(100,c.court.state.legitimacy+3+c.Estate.stat(c,"charm"))
			cheer(c,2+c.Estate.stat(c,"charm"))
			return "Short, warm, and only one word wrong."
		"toast","gift":
			if what=="gift":
				if t.gold<20: return "You need 20 gold."
				t.gold-=20
			n.joined.append(what)
			for p in t.people:
				if p.name in [n.who,n.other]:
					p.trust=mini(100,p.trust+(12 if what=="gift" else 6))
					p.happiness=100
					t.remember(p,"%s at our wedding."%("got a purse from the crown" if what=="gift" else "heard the ruler speak kindly"))
					if what=="gift": p.wealth+=10
			return "They will never spend it. It is going in a frame." if what=="gift" else "\"To warm feet and short arguments!\""
		"hall":
			if t.wood<30: return "You need 30 wood for the fires."
			t.wood-=30
			n.joined.append(what)
			cheer(c,8)
			return "Everybody into the hall. 30 wood on the fire, and somebody has a fiddle."
		"pay":
			var gold:=tribute(c)
			if t.gold<gold: return "You need %d gold."%gold
			t.gold-=gold
			var r: Dictionary=c.realms.realms[n.n]
			r.pact="Neutral"
			r.relation=maxi(r.relation,-15)
			c.world.morale=maxi(0,c.world.morale-4)
			finish(c)
			return "They count it twice, and leave. There is peace, of a sort."
		"talk":
			n.joined.append(what)
			var r: Dictionary=c.realms.realms[n.n]
			var dice: RandomNumberGenerator=c.Estate.dice(c,53)
			if dice.randi_range(0,99)<18+c.Estate.stat(c,"charm")*9+c.Estate.stat(c,"wit")*4+(12 if c.court.state.legitimacy>60 else 0):
				r.pact="Neutral"
				r.relation=0
				finish(c)
				return "You talk until the soup is cold. %s laughs, once. The tents come down."%r.ruler
			return "%s listens politely, and sharpens something."%r.ruler
	return ""

static func cheer(c, n:int):
	for p in c.town.people: p.happiness=mini(100,p.happiness+n)

## How the dance, the arrows or the lanterns went, from 0 to 1.
static func played(c, score:float) -> String:
	var n:=now(c)
	if n.is_empty() or "play" in n.joined: return ""
	n.joined.append("play")
	cheer(c,2+roundi(score*8))
	c.player.bond=mini(100,c.player.bond+1)
	if n.kind=="wedding": return "The band asks you to stay." if score>0.7 else "Nobody minded your feet. Much."
	var prize:=roundi(score*30)
	c.town.gold+=prize
	if score>=0.8:
		c.Loot.add(c,"luck")
		return "Everybody is clapping! %d gold, and a fortune cordial."%prize
	return "Well tried! %d gold from the hat."%prize if prize else "It is the taking part that counts, says the goose."

## One more shovel of snow off a roof. True when it is clear.
static func shovel(c, house:String) -> bool:
	var n:=now(c)
	for d in n.get("drifts",[]):
		if d[0]==house and d[1]>0:
			d[1]-=1+int(c.Estate.stat(c,"might")>=4)
			if d[1]<=0:
				d[1]=0
				cheer(c,1)
				c.town.gold+=4
				if n.drifts.all(func(q):return q[1]<=0):
					cheer(c,5)
					c.gain(30)
					c.Loot.add(c,"heal")
					c.town.record("Every roof was cleared before the storm was done.")
				return true
	return false

static func fought(c, won:bool):
	var n:=now(c)
	if n.get("kind","")!="siege": return
	var r: Dictionary=c.realms.realms[n.n]
	finish(c)
	if won:
		r.army=maxi(0,r.army-12)
		r.relation=mini(100,r.relation+20)
		cheer(c,10)
		c.court.state.legitimacy=mini(100,c.court.state.legitimacy+8)
		if r.army<6:
			r.pact="Neutral"
			c.world["echo"]="%s has no army left to be angry with. The war is over."%r.name.split(" ")[0]
		else: c.world["echo"]="They ran, and left the tents. The children have already moved in."
		c.town.gold+=30
	else: assault(c,n.n)

## Where somebody goes because of it, instead of what they had planned. {} when it does not concern them.
static func calls(c, i:int, p:Dictionary, r:RandomNumberGenerator) -> Dictionary:
	var n:=now(c)
	if n.is_empty() or p.activity in ["Sleeping","Recovering"]: return {}
	var out:={"to":SQUARE,"pose":"Celebrating","time":r.randf_range(3,7),"tool":"","carry":"","way":"","inside":false,"look":SQUARE}
	var a:=i*2.4
	match n.kind:
		"festival":
			var what: String=FEAST[n.ref][2]
			var ring:=1.0+0.42*float(i%3)
			out.to=SQUARE+Vector2(cos(a)*165*ring,40+sin(a)*58*ring)
			match what:
				"maypole": out.pose="Dancing" if i%4 else "Celebrating"
				"table":
					out.pose="Eating" if i%3 else "Talking"
					out.tool=["bread","mug","apples"][i%3]
				"target": out.pose=["Celebrating","Talking","Idle","Waving"][i%4]
				"lantern":
					out.pose="Idle"
					out.tool="lantern"
					out.way="lantern"
			return out
		"wedding":
			var ALTAR:=altar(c)
			if p.name in [n.who,n.other]:
				out.to=ALTAR+Vector2(-17 if p.name==n.who else 17,12)
				out.look=ALTAR+Vector2(0,12)
				out.pose="Embrace" if n.left<=3 else "Talking"
				out.time=6
				if p.name==n.other: out.tool="flowers"; out.way="flowers"
				return out
			if i%5==4: return {}
			var side:=1.0 if i%2 else -1.0
			out.to=ALTAR+Vector2(side*(82+38*(i/2%4)),34+26*(i/8%3)+10*(i%3))
			out.look=ALTAR
			out.pose="Celebrating" if n.left<=3 and i%3 else ("Dancing" if n.left<=2 else "Idle")
			return out
		"storm","siege":
			if n.kind=="siege" and p.job=="Knight":
				out.to=Vector2(1180+i%5*50,1640)
				out.look=CAMP
				out.pose="Idle"
				return out
			if i%4==0 and n.kind=="siege": return {}
			out["home"]=true
			out.pose="Idle"
			out.time=9
			out.inside=true
			return out
	return {}

static func valid(s) -> bool:
	if not s is Dictionary: return false
	for k in s:
		if not FULL.has(k) or typeof(s[k])!=typeof(FULL[k]): return false
	for k in s.get("last",{}):
		if not k is String or not s.last[k] is int: return false
	for v in s.get("pairs",[]):
		if not v is Array or v.size()!=2 or not v[0] is String or not v[1] is String: return false
	var n: Dictionary=s.get("now",{})
	if n.is_empty(): return true
	if not HOURS.has(n.get("kind")) or not n.get("left") is int or not n.get("n") is int or n.n<0 or n.n>2 or not n.get("joined") is Array or not n.get("drifts") is Array: return false
	for k in ["who","other","ref"]:
		if not n.get(k) is String: return false
	if n.kind=="festival" and not FEAST.has(n.ref): return false
	for d in n.drifts:
		if not d is Array or d.size()!=2 or not d[0] is String or not d[1] is int: return false
	return true
