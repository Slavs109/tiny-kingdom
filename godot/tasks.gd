extends RefCounted
## Work that can be seen: a crate that must get somewhere, a fire, a lost lamb, two people shouting in the road. Tasks stand
## in the world, not in a list; the notice board only points at them. How they end is remembered as a deed, and deeds come back.
const Estate=preload("res://estate.gd")
## type: [picture, hours it waits, gold, what to do, renown]
const TYPES={"crate":["box",20,12,"Drag the crate",["trade",3]],"repair":["hammer",26,10,"Tap to mend it",["kind",4]],"stray":["paw",22,10,"Drag it home",["kind",3]],"fire":["fire",7,25,"Tap the flames",["kind",7]],
	"fox":["fox",6,8,"Tap the fox",["order",3]],"child":["baby",10,14,"Find the child",["kind",6]],"quarrel":["angry",14,0,"Tap and choose",["order",2]],"thief":["mask",5,0,"Catch the thief",["order",2]],"order":["cart",60,0,"Fill the order",["trade",5]]}
const NAMES={"crate":"A crate to deliver","repair":"Something is broken","stray":"A lost animal","fire":"Fire!","fox":"A fox in the dark","child":"A missing child","quarrel":"A quarrel","thief":"A thief","order":"An order"}
const SIGN={"mask":"charm"}
const HIDES=[Vector2(180,430),Vector2(1650,1120),Vector2(860,330),Vector2(1980,760),Vector2(720,1090),Vector2(1420,1080),Vector2(1840,360),Vector2(480,700)]

static func list(c) -> Array:
	return Estate.st(c).tasks

static func find(c, id:int) -> Dictionary:
	for t in list(c):
		if t.id==id: return t
	return {}

static func add(c, type:String, d:Dictionary) -> Dictionary:
	var s:=Estate.st(c)
	var k: Array=TYPES[type]
	var t:={"id":s.serial,"type":type,"at":Vector2.ZERO,"to":Vector2.ZERO,"icon":SIGN.get(k[0],k[0]),"who":"","other":"","left":k[1],"all":k[1],"step":0,"need":1,"gold":k[2],"ref":"","n":0}
	t.merge(d,true)
	t.all=t.left
	s.serial+=1
	s.tasks.append(t)
	print("TK_TASK ",type," ",t.ref)
	return t

static func adults(c) -> Array:
	return c.town.people.filter(func(p):return p.age>=16)

static func built(c, among:Array=[]) -> Array:
	return c.town.buildings.keys().filter(func(k):return c.town.buildings[k]>0 and not k in ["Bridge","Wall","Gate"] and (among.is_empty() or k in among))

## A thing that could happen now, or nothing.
static func offer(c, type:String, r:RandomNumberGenerator) -> Dictionary:
	var t=c.town
	var s:=Estate.st(c)
	var folk:=adults(c)
	if folk.is_empty() or list(c).any(func(q):return q.type==type) or t.day-int(s.last.get(type,-99))<REST[type]: return {}
	var one: Dictionary=folk[r.randi_range(0,folk.size()-1)]
	match type:
		"crate":
			var all:=built(c)
			if all.size()<2: return {}
			var a: String=all[r.randi_range(0,all.size()-1)]
			all.erase(a)
			var b: String=all[r.randi_range(0,all.size()-1)]
			var inside: String={"Farm":"turnip","Bakery":"cornbread","Mill":"flour","Tavern":"wine","Warehouse":"cloth","Market":"jam","Forge":"hammer","Sawmill":"hammer","Hospital":"sick"}.get(a,"box")
			return {"ref":a+">"+b,"icon":inside,"who":one.name}
		"repair":
			var all:=built(c)
			if all.is_empty(): return {}
			all.sort_custom(func(x,y):return Estate.wear(c,x)>Estate.wear(c,y))
			return {"ref":all[r.randi_range(0,mini(2,all.size()-1))],"need":4,"who":one.name}
		"stray":
			var all: Array=s.herd.filter(func(a):return a.kind!="hen")
			if all.is_empty(): return {}
			var a: Dictionary=all[r.randi_range(0,all.size()-1)]
			return {"ref":str(a.id),"n":r.randi_range(0,7),"who":one.name}
		"fire":
			var all:=built(c,["House","Bakery","Tavern","Forge","Mill","Warehouse","School"])
			if t.day<4 or all.size()<3 or t.weather in ["Rain","Snow"]: return {}
			return {"ref":all[r.randi_range(0,all.size()-1)],"need":7,"who":one.name}
		"fox":
			if not (t.hour>=21 or t.hour<3) or not s.herd.any(func(a):return a.kind=="hen"): return {}
			return {"need":3,"n":r.randi_range(0,3)}
		"child":
			var kids: Array=t.people.filter(func(p):return p.age>=3 and p.age<12)
			if kids.is_empty() or t.hour<8 or t.hour>15: return {}
			return {"who":kids[r.randi_range(0,kids.size()-1)].name,"n":r.randi_range(0,7)}
		"quarrel":
			if folk.size()<4 or t.hour<8 or t.hour>18: return {}
			var other: Dictionary=folk[(folk.find(one)+r.randi_range(1,folk.size()-1))%folk.size()]
			if other==one or one.get("partner","")==other.name: return {}
			return {"who":one.name,"other":other.name,"n":r.randi_range(0,2)}
		"thief":
			if not (t.hour>=22 or t.hour<3) or t.day<3 or folk.size()<5 or s.rep.order>60: return {}
			folk.sort_custom(func(x,y):return x.wealth+x.loyalty<y.wealth+y.loyalty)
			var all:=built(c,["Market","Bakery","Warehouse","Tavern","Farm"])
			return {} if all.is_empty() else {"who":folk[r.randi_range(0,1)].name,"ref":all[r.randi_range(0,all.size()-1)]}
		"order":
			if t.level("Market")==0: return {}
			var all: Array=Estate.GOODS.keys().filter(func(g):return t.level(Estate.GOODS[g][1])>0)+Estate.CROPS.keys().slice(0,2+t.level("Farm"))
			var g: String=all[r.randi_range(0,all.size()-1)]
			var n:=r.randi_range(2,5)
			return {"ref":g,"icon":g,"need":n,"gold":roundi(Estate.worth(g)*n*2.1)+4,"who":one.name}
	return {}

## How many days must pass before the same trouble comes round again.
const REST={"thief":7,"fire":9,"stray":3,"fox":4,"child":5,"quarrel":4,"order":2,"crate":1,"repair":1}
## Nothing goes wrong while nobody is there to see it.
static var away:=false

static func hour(c):
	if away: return
	var t=c.town
	var s:=Estate.st(c)
	if c.world.mode=="Observer": return
	for q in list(c).duplicate():
		q.left-=1
		if q.type=="fire":
			s.wear[q.ref]=mini(96,Estate.wear(c,q.ref)+9)
		if q.left<=0: lapse(c,q)
	if t.hour==10: echoes(c)
	s.calm-=1
	if s.calm>0 or t.people.size()<3 or t.level("House")==0 or list(c).size()>=(2 if t.bare else 4): return
	var r:=Estate.dice(c,7)
	var bag: Array=["crate","repair"] if t.bare else ["crate","crate","repair","repair","stray","stray","order","order","quarrel","child","fire"]
	if t.hour>=21 or t.hour<3: bag=["fox","fox","thief"]
	for i in 6:
		var type: String=bag[r.randi_range(0,bag.size()-1)]
		var d:=offer(c,type,r)
		if not d.is_empty():
			add(c,type,d)
			s.last[type]=t.day
			s.calm=r.randi_range(5,10)
			return
	s.calm=2

static func person(c, name:String) -> Dictionary:
	for p in c.town.people:
		if p.name==name: return p
	return {}

static func deed(c, type:String, how:String, who:String, other:="", after:=0):
	var s:=Estate.st(c)
	s.deeds.append({"type":type,"how":how,"who":who,"other":other,"day":c.town.day,"due":c.town.day+after if after>0 else -1,"told":[]})
	if s.deeds.size()>40: s.deeds.pop_front()

static func warm(p:Dictionary, trust:int, joy:=0):
	if p.is_empty(): return
	p.trust=clampi(p.trust+trust,0,100)
	p.happiness=clampi(p.happiness+joy,0,100)

## The task is done. Returns {gold, line}.
static func finish(c, t:Dictionary, how:="done") -> Dictionary:
	var s:=Estate.st(c)
	if not t in s.tasks: return {}
	var p:=person(c,t.who)
	var q:=person(c,t.other)
	var line:=""
	var gold: int=roundi(t.gold*(1.0+0.06*Estate.stat(c,"luck")))
	match t.type:
		"crate":
			warm(p,6,5)
			line="Delivered."
			deed(c,"crate","done",t.who)
			c.town.remember(p,"got a delivery, carried by you.")
		"repair":
			s.wear[t.ref]=0
			c.town.shut.erase(t.ref)
			warm(p,10,10)
			line="Good as new."
			deed(c,"repair","done",t.who,t.ref,2)
			if p: c.town.remember(p,"watched you mend the %s."%t.ref.to_lower())
		"stray":
			var a:=Estate.animal(c,t.ref.to_int())
			if a: a.love=mini(100,a.love+20)
			warm(p,6,6)
			line="Home again."
			deed(c,"stray","done",t.who,a.get("name",""))
		"fire":
			for one in c.town.people: warm(one,4,4)
			line="The fire is out!"
			deed(c,"fire","done",t.who,t.ref,3)
			if p: c.town.remember(p,"saw you put out the fire.")
		"fox":
			line="Off it goes."
			deed(c,"fox","done",adults(c)[0].name if adults(c) else "")
		"child":
			warm(p,20,15)
			for name in p.get("parents",[]): warm(person(c,name),22,20)
			line="Found you!"
			var mum: String=p.parents[0] if p and p.get("parents",[]) else t.who
			deed(c,"child","done",mum,t.who,2)
			if p: c.town.remember(p,"was found by you, up a tree.")
		"order":
			if not Estate.take(c,t.ref,t.need): return {}
			warm(p,5)
			line="Order filled."
			deed(c,"order","done",t.who,t.ref)
		"quarrel":
			match how:
				"first":
					warm(p,14,8)
					warm(q,-14,-12)
					if q: q["feud"]=true
					line="%s was right, you said."%t.who
				"second":
					warm(q,14,8)
					warm(p,-14,-12)
					if p: p["feud"]=true
					line="%s was right, you said."%t.other
				"peace":
					warm(p,5,6)
					warm(q,5,6)
					if p and q:
						p.bonds[q.name]=mini(100,int(p.bonds.get(q.name,40))+22)
						q.bonds[p.name]=mini(100,int(q.bonds.get(p.name,40))+22)
					line="They shook hands. Slowly."
					Estate.renown(c,"kind",3)
			deed(c,"quarrel",how,t.who,t.other,3)
		"thief":
			match how:
				"forgive":
					warm(p,18,5)
					Estate.renown(c,"kind",7)
					Estate.renown(c,"order",-5)
					line="You let %s go."%t.who
				"work":
					warm(p,-2,-6)
					if p: p.job="Builder"
					Estate.renown(c,"order",4)
					line="%s will work it off."%t.who
				"banish":
					Estate.renown(c,"order",9)
					Estate.renown(c,"kind",-8)
					line="%s was sent away."%t.who
					send_away(c,p)
			deed(c,"thief",how,t.who,t.ref,4)
	s.tasks.erase(t)
	var k: Array=TYPES[t.type][4]
	Estate.renown(c,k[0],k[1])
	c.town.gold+=gold
	c.gain(8)
	print("TK_TASK_DONE ",t.type," ",how)
	return {"gold":gold,"line":line}

static func send_away(c, p:Dictionary):
	if p.is_empty() or c.town.people.size()<2: return
	var i: int=c.town.people.find(p)
	c.town.record(p.name+" was banished, and took the east road.")
	c.town.departed.append(p.name+" was banished.")
	c.town.people.remove_at(i)
	for q in c.town.people:
		if q.get("partner","")==p.name:
			q.erase("partner")
			warm(q,-30,-35)
		if p.name in q.get("parents",[]) or q.name in p.get("parents",[]): warm(q,-20,-25)
		if q.friend==i: q.friend=(c.town.people.find(q)+1)%c.town.people.size()
		elif q.friend>i: q.friend-=1

## Nobody came.
static func lapse(c, t:Dictionary):
	var s:=Estate.st(c)
	var p:=person(c,t.who)
	match t.type:
		"repair":
			s.wear[t.ref]=mini(100,Estate.wear(c,t.ref)+30)
			warm(p,-10,-12)
			deed(c,"repair","missed",t.who,t.ref,3)
			c.town.record("Nobody mended the %s. %s noticed."%[t.ref.to_lower(),t.who])
		"fire":
			s.wear[t.ref]=100
			c.town.shut[t.ref]=true
			for one in c.town.people: warm(one,-6,-10)
			deed(c,"fire","missed",t.who,t.ref,3)
			c.town.record("The %s burned until the rain came."%t.ref.to_lower())
		"stray":
			var a:=Estate.animal(c,t.ref.to_int())
			if a and s.herd.filter(func(b):return b.kind==a.kind).size()>3:
				s.herd.erase(a)
				c.town.record("%s the %s was never found."%[a.name,a.kind])
				deed(c,"stray","missed",t.who,a.name)
			elif a:
				a.fed=20
				a.love=maxi(0,a.love-20)
				c.town.record("%s the %s walked home alone, thin and offended."%[a.name,a.kind])
		"fox":
			var hens: Array=s.herd.filter(func(a):return a.kind=="hen")
			if hens.size()>3:
				s.herd.erase(hens[0])
				c.town.record("In the morning there were feathers, and no %s."%hens[0].name)
		"child":
			warm(p,-6,-8)
			for name in p.get("parents",[]): warm(person(c,name),-14,-10)
			c.town.record("%s came home alone, after dark."%t.who)
			deed(c,"child","missed",p.parents[0] if p and p.get("parents",[]) else t.who,t.who)
		"quarrel":
			var q:=person(c,t.other)
			for two in [[p,q],[q,p]]:
				if two[0] and two[1]:
					two[0]["feud"]=true
					two[0].bonds[two[1].name]=10
			c.town.record("%s and %s stopped speaking."%[t.who,t.other])
			deed(c,"quarrel","missed",t.who,t.other)
		"thief":
			var lost: int=mini(c.town.gold,8+c.town.gold/20)
			c.town.gold-=lost
			c.court.state.crimes+=1
			Estate.renown(c,"order",-6)
			c.town.record("Something was taken in the night: %d gold."%lost)
			if p: p.wealth+=lost
		"crate","order":
			warm(p,-5,-4)
			Estate.renown(c,"trade",-1)
	s.tasks.erase(t)
	print("TK_TASK_LOST ",t.type)

## What you did some days ago comes back up the road.
static func echoes(c):
	var s:=Estate.st(c)
	for d in s.deeds:
		if d.due<0 or d.due>c.town.day: continue
		d.due=-1
		var p:=person(c,d.who)
		var q:=person(c,d.other)
		var line:=""
		match d.type+":"+d.how:
			"repair:done":
				if p.is_empty(): continue
				c.town.food+=10
				line="%s left 10 food at the gate. \"For the roof,\" says the note."%p.name
			"repair:missed":
				if p.is_empty(): continue
				p.loyalty=maxi(0,p.loyalty-18)
				line="%s is telling people nobody mends anything here."%p.name
				for one in c.town.people:
					if one.get("friend",-1)>=0 and one.friend<c.town.people.size() and c.town.people[one.friend]==p: warm(one,-6)
			"fire:done":
				c.town.wood+=25
				line="The neighbours stacked 25 wood by the %s. \"In case,\" they said."%d.other.to_lower()
			"fire:missed": line="People still walk the long way round the burned %s."%d.other.to_lower()
			"child:done":
				if p.is_empty(): continue
				warm(p,8)
				Estate.put(c,"pie",1)
				line="%s baked you a pie. It has a small thumbprint in it."%p.name
			"quarrel:first","quarrel:second":
				var sore: Dictionary=q if d.how=="first" else p
				if sore.is_empty(): continue
				if sore.trust<25:
					var lost: int=mini(c.town.gold,15)
					c.town.gold-=lost
					line="%s has not forgotten. The till was %d gold short this morning."%[sore.name,lost]
				else: line="%s nods at you again. Barely."%sore.name
			"quarrel:peace":
				if p.is_empty() or q.is_empty(): continue
				p["feud"]=false
				q["feud"]=false
				c.town.gold+=20
				line="%s and %s have opened a stall together. Your share: 20 gold."%[p.name,q.name]
			"thief:forgive":
				if p.is_empty(): continue
				if p.trust>=45:
					p.job="Knight" if c.town.level("Barracks") else p.job
					p.loyalty=100
					Estate.renown(c,"order",6)
					line="%s, the one you let go, now walks the night watch."%p.name
				else:
					c.court.state.crimes+=1
					line="%s was seen near the stores again."%p.name
			"thief:work":
				if p.is_empty(): continue
				c.town.stone+=20
				warm(p,8,10)
				line="%s has worked it off, and laid 20 stone on top."%p.name
			"thief:banish":
				c.world.regions[1].enemy=c.world.regions[1].enemy
				c.world.morale=maxi(0,c.world.morale-6)
				line="A letter from %s, from the next valley. It isn't kind."%d.who
			_: continue
		if line!="":
			c.town.record(line)
			c.world["echo"]=line

## ---- where things are. The map is needed for that, so the stage calls this.

static func door(map, kind:String) -> Vector2:
	return map.opening(map.door(kind)+Vector2(0,10)) if map.plots.has(kind) else Vector2(1280,1010)

static func settle(c, map):
	for t in list(c):
		if t.at!=Vector2.ZERO: continue
		match t.type:
			"crate":
				var way: PackedStringArray=t.ref.split(">")
				t.at=map.opening(door(map,way[0])+Vector2(58,22))
				t.to=door(map,way[1])+Vector2(0,14)
			"repair","fire": t.at=map.plots[t.ref][0]
			"stray":
				t.at=map.opening(HIDES[t.n])
				t.to=map.PEN.get_center()
			"child": t.at=map.opening(HIDES[t.n])
			"fox":
				t.at=Vector2(560,1600)
				t.to=Vector2(520,1290)
			"quarrel": t.at=map.opening([Vector2(1160,1020),Vector2(1420,1000),Vector2(1290,1180)][t.n])
			"thief": t.at=door(map,t.ref)+Vector2(70,0)
			"order": t.at=Vector2(1418,1010)
