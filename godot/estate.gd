extends RefCounted
## The living side of the town: herds and their families, crops, goods and what they fetch, wear on the buildings,
## what the ruler and the pets are good at, and what people make of it all. Everything is kept in the optional
## world.estate, so older saves simply begin with an empty one. Numbers move by the hour, from hour().
const CROPS={"wheat":[3,3,"Autumn"],"turnip":[2,2,"Winter"],"corn":[3,4,"Summer"],"pumpkin":[4,8,"Autumn"],"berries":[3,5,"Summer"],"grapes":[5,8,"Autumn"],"flax":[3,5,"Spring"],"sunflower":[3,5,"Summer"]}   # days, price, best season
const LINES={"wheat":"Bread begins here","turnip":"Quick, and shrugs off winter","corn":"Loves the summer","pumpkin":"Slow, heavy, worth it","berries":"Jam, and purple fingers","grapes":"Patience, then wine","flax":"Becomes linen","sunflower":"Turns into oil"}
const RAW={"milk":4,"goatmilk":5,"wool":7,"egg":2}
## good: [price, made where, from what, how many come out]
const GOODS={"flour":[5,"Mill",{"wheat":2},2],"oil":[14,"Mill",{"sunflower":2},1],"cornbread":[12,"Bakery",{"corn":1,"flour":1},2],"pie":[26,"Bakery",{"pumpkin":1,"egg":1,"flour":1},1],"jam":[17,"Bakery",{"berries":2},1],
	"stew":[11,"Tavern",{"turnip":2},2],"wine":[30,"Tavern",{"grapes":2},1],"cheese":[13,"Farm",{"milk":2},1],"goatcheese":[17,"Farm",{"goatmilk":2},1],"linen":[17,"Warehouse",{"flax":2},1],"cloth":[23,"Warehouse",{"wool":2},1]}
const TITLES={"goatmilk":"Goat's milk","egg":"Eggs","goatcheese":"Goat's cheese","sunflower":"Sunflowers","turnip":"Turnips","pumpkin":"Pumpkins"}
const ROTS=["turnip","corn","pumpkin","berries","grapes","milk","goatmilk","egg","stew","pie","cornbread"]
const SUPPER=["cornbread","pie","jam","stew","cheese","goatcheese","egg","milk","turnip","corn","berries"]
## kind: [grown in days, carries for, gives, price, eats, art, size, lives]
const KINDS={"cow":[6,4,"milk",60,3,25,90,70],"sheep":[4,3,"wool",35,2,26,55,50],"goat":[4,3,"goatmilk",32,2,80,66,50],"hen":[2,1,"egg",10,0,27,25,26]}
const COATS=[Color.WHITE,Color(1.0,0.86,0.70),Color(0.78,0.70,0.66),Color(0.92,0.92,1.0),Color(1.0,0.78,0.62)]
const COAT_NAMES=["Plain","Honey","Dusky","Silver","Copper"]
const PETNAMES={"cow":["Clover","Buttercup","Marigold","Dolly","Mabel","Truffle","Hazel","Biscuit"],"sheep":["Cotton","Nimbus","Pudding","Woolly","Dumpling","Misty","Tuft","Snowy"],"goat":["Bandit","Pepper","Nettle","Juniper","Rascal","Thistle","Olive","Sorrel"],"hen":["Henrietta","Peck","Saffron","Ginger","Dot","Maple","Pip","Omelette"]}
const TRAITS=["yield","hardy","growth"]
const STATS={"might":["Might","Hits harder, gathers more"],"guard":["Guard","Takes less harm"],"wit":["Wit","Learns faster"],"charm":["Charm","Wins trust, sells dearer"],"luck":["Luck","Better rewards"]}
const PET_STATS={"might":["Power","Bites harder"],"guard":["Toughness","Lasts longer"],"speed":["Speed","Strikes sooner"],"luck":["Nose","Finds more"]}
const TOP:=10
const HOURS={"Bakery":[5,15],"Market":[8,18],"Tavern":[12,24],"Forge":[7,17],"Mill":[6,17],"Farm":[5,18],"School":[8,14],"Library":[9,19],"Hospital":[0,24],"Church":[6,21],"Town hall":[9,17],"Warehouse":[7,18],"Sawmill":[7,17],"Quarry":[7,17],"Mine":[7,17],"Mage tower":[10,24],"Barracks":[0,24],"House":[0,24],"Castle":[8,20],"Stables":[6,19],"Port":[6,18],"Watchtower":[0,24]}

static func fresh() -> Dictionary:
	var beds:=[]
	for i in 6: beds.append({"crop":"","plan":["wheat","turnip","corn","berries","flax","pumpkin"][i],"age":0.0,"wet":0,"soil":90,"last":""})
	return {"herd":[],"next":1,"fields":beds,"store":{},"demand":{},"grass":[90,90],"wear":{},"stats":{},"pets":{},"tasks":[],"serial":1,"deeds":[],"rep":{"kind":0,"order":0,"trade":0},
		"caravan":{},"made":{},"day":-1,"spoiled":0,"earned":0,"calm":4,"hatched":0,"last":{}}

static func st(c) -> Dictionary:
	if not c.world.get("estate") is Dictionary:
		c.world["estate"]=fresh()
	return c.world.estate

## A save may be from another day or have been meddled with. Anything that does not fit is put back to its beginning.
static func mend(c):
	if not c.world.has("estate"): return
	var f:=fresh()
	if not c.world.estate is Dictionary:
		c.world.estate=f
		return
	var s: Dictionary=c.world.estate
	for k in f:
		if not s.has(k) or typeof(s[k])!=typeof(f[k]): s[k]=f[k]
	for k in s.keys():
		if not f.has(k): s.erase(k)
	if s.fields.size()!=6 or not s.fields.all(func(b):return b is Dictionary and b.has_all(["crop","plan","age","wet","soil","last"]) and (b.crop is String and (b.crop=="" or CROPS.has(b.crop))) and CROPS.has(b.plan) and b.age is float and b.wet is int and b.soil is int): s.fields=f.fields
	if s.grass.size()!=2 or not s.grass.all(func(g):return g is int): s.grass=f.grass
	s.herd=s.herd.filter(func(a):return a is Dictionary and a.has_all(["id","kind","name","sex","days","coat","yield","hardy","growth","mother","father","fed","love","due","pen","ready"]) and KINDS.has(a.kind) and a.coat is int and a.coat in range(5) and a.pen is int and a.pen in range(2) and a.days is int and a.days>=0)
	for box in ["store","wear","stats"]:
		for k in s[box].keys():
			if not k is String or not s[box][k] is int or s[box][k]<0: s[box].erase(k)
	for k in s.demand.keys():
		if not s.demand[k] is float or not is_finite(s.demand[k]): s.demand.erase(k)
	for k in s.pets.keys():
		if not s.pets[k] is Dictionary: s.pets.erase(k)
	s.tasks=s.tasks.filter(func(t):return t is Dictionary and t.has_all(["id","type","at","to","icon","who","other","left","all","step","need","gold","ref","n"]) and t.at is Vector2 and t.at.is_finite() and t.to is Vector2)
	s.deeds=s.deeds.filter(func(d):return d is Dictionary and d.has_all(["type","how","who","other","day","due"]) and d.day is int and d.due is int)
	if not s.rep.has_all(["kind","order","trade"]): s.rep=f.rep

static func title(k:String) -> String:
	return TITLES.get(k,k.capitalize())

static func dice(c, salt:int) -> RandomNumberGenerator:
	var r:=RandomNumberGenerator.new()
	r.seed=hash([c.world.seed,c.town.day,c.town.hour,salt])
	return r

static func has(c, good:String) -> int:
	return st(c).store.get(good,0)

static func put(c, good:String, n:int) -> int:
	var s:=st(c)
	var room: int=maxi(0,capacity(c)-held(c))
	var fits:=mini(n,room)
	if fits>0: s.store[good]=has(c,good)+fits
	return fits

static func take(c, good:String, n:int) -> bool:
	if has(c,good)<n: return false
	var s:=st(c)
	s.store[good]-=n
	if s.store[good]<=0: s.store.erase(good)
	return true

static func held(c) -> int:
	return st(c).store.values().reduce(func(a,b):return a+b,0)

static func capacity(c) -> int:
	return 40+40*c.town.level("Warehouse")

static func worth(good:String) -> int:
	if GOODS.has(good): return GOODS[good][0]
	if CROPS.has(good): return CROPS[good][1]
	return RAW.get(good,3)

## What the season wants: 1.0 is an ordinary day.
static func mood(c, good:String) -> float:
	var out:=1.0
	if c.town.season=="Winter" and good in ["cloth","linen","stew","wine"]: out=1.35
	if c.town.season=="Summer" and good in ["berries","jam","linen"]: out=1.2
	if c.town.season=="Autumn" and good in ["pumpkin","pie"]: out=1.25
	if c.town.food<15 and good in SUPPER: out+=0.3
	return out

static func price(c, good:String) -> int:
	var s:=st(c)
	var regional:=1.25 if good==c.PROVINCES[c.world.place%5][1] else 1.0
	return maxi(1,roundi(worth(good)*regional*float(s.demand.get(good,1.0))*(1.0+0.02*stat(c,"charm")+0.002*s.rep.trade)))

static func sell(c, good:String, n:int=1) -> int:
	n=mini(n,has(c,good))
	var got:=0
	for i in n:
		got+=price(c,good)
		take(c,good,1)
		st(c).demand[good]=maxf(0.45,float(st(c).demand.get(good,1.0))*0.965)
	c.town.gold+=got
	st(c).earned+=got
	return got

## ---- stats

static func stat(c, key:String) -> int:
	return int(st(c).stats.get(key,0))

static func points(c) -> int:
	return 2*c.player.level-st(c).stats.values().reduce(func(a,b):return a+b,0)

static func raise_stat(c, key:String) -> bool:
	if not STATS.has(key) or points(c)<=0 or stat(c,key)>=TOP: return false
	st(c).stats[key]=stat(c,key)+1
	return true

static func pet_stat(c, pet:String, key:String) -> int:
	return int(st(c).pets.get(pet,{}).get(key,0))

static func pet_points(c, pet:String) -> int:
	return 2*c.Pets.level(c,pet)-st(c).pets.get(pet,{}).values().reduce(func(a,b):return a+b,0)

static func raise_pet(c, pet:String, key:String) -> bool:
	if not PET_STATS.has(key) or not c.Pets.has(c,pet) or pet_points(c,pet)<=0 or pet_stat(c,pet,key)>=TOP: return false
	if not st(c).pets.has(pet): st(c).pets[pet]={}
	st(c).pets[pet][key]=pet_stat(c,pet,key)+1
	return true

## ---- the herd

static func animal(c, id:int) -> Dictionary:
	for a in st(c).herd:
		if a.id==id: return a
	return {}

static func grown(a:Dictionary) -> bool:
	return a.days>=KINDS[a.kind][0]

## 0.45 newborn to 1.0 grown.
static func size(a:Dictionary) -> float:
	return 0.45+0.55*clampf(float(a.days)/KINDS[a.kind][0],0,1)

static func room_for(c) -> int:
	return 8+4*c.town.level("Farm")-st(c).herd.size()

static func newborn(c, kind:String, sex:String, days:int, pen:int, r:RandomNumberGenerator) -> Dictionary:
	var s:=st(c)
	var used: Array=s.herd.map(func(a):return a.name)
	var pool: Array=PETNAMES[kind].filter(func(n):return not n in used)
	var called: String=pool[r.randi_range(0,pool.size()-1)] if pool else PETNAMES[kind][r.randi_range(0,7)]+" "+["II","III","IV","V"][r.randi_range(0,3)]
	var a:={"id":s.next,"kind":kind,"name":called,"sex":sex,"days":days,"coat":r.randi_range(0,4) if r.randf()<0.5 else 0,"yield":r.randi_range(1,3),"hardy":r.randi_range(1,3),"growth":r.randi_range(1,3),"mother":"","father":"","fed":80,"love":30,"due":-1,"pen":pen,"ready":false,"sire":0}
	s.next+=1
	s.herd.append(a)
	return a

static func first_herd(c):
	var r:=dice(c,1)
	for a in [["cow","f"],["cow","m"],["sheep","f"],["sheep","m"],["goat","f"],["hen","f"],["hen","f"],["hen","m"]]:
		newborn(c,a[0],a[1],KINDS[a[0]][0]+r.randi_range(0,4),0,r)

static func kin(a:Dictionary, b:Dictionary) -> bool:
	return a.mother!="" and (a.mother==b.mother or a.father==b.father) or a.name in [b.mother,b.father] or b.name in [a.mother,a.father]

## Why these two cannot have young, or nothing.
static func no_match(c, a:Dictionary, b:Dictionary) -> String:
	if a.is_empty() or b.is_empty() or a.kind!=b.kind or a.sex==b.sex: return "They are no pair."
	if not grown(a) or not grown(b): return "Too young yet."
	var she: Dictionary=a if a.sex=="f" else b
	if she.due>=0: return "Already expecting."
	if she.fed<40: return "Too hungry."
	if room_for(c)<=0: return "No room. Upgrade the farm."
	return ""

static func pair(c, a:Dictionary, b:Dictionary) -> bool:
	if no_match(c,a,b)!="": return false
	var she: Dictionary=a if a.sex=="f" else b
	var he: Dictionary=b if a.sex=="f" else a
	she.due=KINDS[she.kind][1]
	she["sire"]=he.id
	return true

static func birth(c, she:Dictionary, r:RandomNumberGenerator) -> Dictionary:
	var he:=animal(c,she.get("sire",0))
	if he.is_empty(): he=she
	var young:=newborn(c,she.kind,"f" if r.randf()<0.55 else "m",0,she.pen,r)
	young.mother=she.name
	young.father=he.name
	for t in TRAITS:
		var base: int=[she[t],he[t]][r.randi_range(0,1)]
		if r.randf()<0.4: base+=1 if r.randf()<0.62+0.02*stat(c,"luck") else -1
		if kin(she,he): base-=1
		young[t]=clampi(base,1,5)
	young.coat=r.randi_range(0,4) if r.randf()<0.12 else [she.coat,he.coat][r.randi_range(0,1)]
	she.due=-1
	c.town.record("%s the %s had a little one: %s."%[she.name,she.kind,young.name])
	return young

static func animal_price(a:Dictionary) -> int:
	return maxi(3,roundi(KINDS[a.kind][3]*size(a)*(0.55+0.10*(a["yield"]+a.hardy+a.growth))))

static func buy_animal(c, a:Dictionary) -> bool:
	var cost:=animal_price(a)*13/10
	if c.town.gold<cost or room_for(c)<=0: return false
	c.town.gold-=cost
	a.id=st(c).next
	st(c).next+=1
	st(c).herd.append(a)
	return true

static func sell_animal(c, id:int) -> int:
	var a:=animal(c,id)
	if a.is_empty(): return 0
	var got:=animal_price(a)
	st(c).herd.erase(a)
	c.town.gold+=got
	st(c).earned+=got
	return got

static func gives(a:Dictionary) -> int:
	return 1+int(a["yield"]>=3)+int(a["yield"]>=5)

static func producer(a:Dictionary) -> bool:
	return grown(a) and (a.sex=="f" or a.kind=="sheep")

static func collect(c, a:Dictionary) -> int:
	if a.is_empty() or not a.ready: return 0
	a.ready=false
	a.love=mini(100,a.love+3)
	return put(c,KINDS[a.kind][2],gives(a))

static func pet(c, a:Dictionary):
	a.love=mini(100,a.love+6)

## ---- the fields

static func plots(c) -> int:
	return 0 if c.town.level("Farm")==0 else mini(6,1+c.town.level("Farm"))

static func ripe(b:Dictionary) -> bool:
	return b.crop!="" and b.age>=CROPS[b.crop][0]*24.0

static func sow(c, i:int, crop:String) -> bool:
	if i<0 or i>=plots(c) or not CROPS.has(crop): return false
	var b: Dictionary=st(c).fields[i]
	b.plan=crop
	if b.crop=="" or not ripe(b):
		if b.crop!=crop:
			b.crop=crop
			b.age=0.0
	return true

static func water(c, i:int) -> bool:
	var b: Dictionary=st(c).fields[i]
	if b.wet>=18 or c.town.stock.water<=0: return false
	c.town.stock.water-=1
	b.wet=26
	return true

static func reap(c, i:int, by_hand:=false) -> Array:
	var b: Dictionary=st(c).fields[i]
	if not ripe(b): return []
	var n:=roundi(6.0*(0.5+b.soil/200.0)*(1.0+0.12*(c.town.level("Farm")-1))*(1.35 if by_hand else 1.0))
	if b.age>CROPS[b.crop][0]*24.0+72: n=maxi(1,n/2)
	var crop: String=b.crop
	var got:=put(c,crop,n)
	b.soil=clampi(b.soil+(-14 if b.last==crop else 6),30,100)
	b.last=crop
	b.crop=b.plan
	b.age=0.0
	return [crop,got]

## ---- wear and opening hours

static func wear(c, kind:String) -> int:
	return int(st(c).wear.get(kind,0))

static func repair_cost(c, kind:String) -> Array:
	var w:=wear(c,kind)
	return [ceili(w/9.0),ceili(w/18.0)]

static func repair(c, kind:String) -> bool:
	var cost:=repair_cost(c,kind)
	if wear(c,kind)<=0 or c.town.wood<cost[0] or c.town.stone<cost[1]: return false
	c.town.wood-=cost[0]
	c.town.stone-=cost[1]
	st(c).wear[kind]=0
	c.town.shut.erase(kind)
	return true

static func hands(c, kind:String) -> Array:
	return preload("res://works.gd").staff(kind,c.town)

## open, or why not
static func state(c, kind:String) -> String:
	if c.town.level(kind)==0: return "none"
	if c.town.shut.has(kind): return "broken"
	var h: Array=HOURS.get(kind,[0,24])
	if c.town.hour<h[0] or c.town.hour>=h[1]: return "closed"
	if kind in ["Bakery","Mill","Tavern","Forge","Market"] and hands(c,kind).is_empty(): return "empty"
	return "open"

## What could be made here right now: the dearest thing there is something for.
static func recipe(c, kind:String) -> String:
	var best:=""
	for g in GOODS:
		if GOODS[g][1]!=kind: continue
		var able:=true
		for k in GOODS[g][2]:
			if has(c,k)<GOODS[g][2][k]: able=false
		if able and (best=="" or price(c,g)*GOODS[g][3]>price(c,best)*GOODS[best][3]): best=g
	return best

static func craft(c, kind:String) -> Array:
	var g:=recipe(c,kind)
	if g=="": return []
	for k in GOODS[g][2]: take(c,k,GOODS[g][2][k])
	var skill:=0
	for i in hands(c,kind): skill=maxi(skill,c.town.people[i].skill)
	var n: int=GOODS[g][3]+int(skill>=60)
	put(c,g,n)
	return [g,n]

## ---- the hours

static func hour(c):
	var s:=st(c)
	var t=c.town
	if t.level("Farm")==0 and s.herd.is_empty() and t.buildings.is_empty(): return
	if t.level("Farm")>0 and s.hatched==0:
		s.hatched=1
		first_herd(c)
		for i in plots(c): sow(c,i,s.fields[i].plan)
	var r:=dice(c,3)
	var hands_: int=t.people.filter(func(p):return p.job=="Farmer" and p.age>=12).size()
	var working: bool=t.hour>=6 and t.hour<17
	var pace:=(0.8+0.12*mini(4,hands_))*(0.55 if t.season=="Winter" and c.world.get("saga",{}).get("ending","")!="share" else 1.0)
	for i in plots(c):
		var b: Dictionary=s.fields[i]
		if b.crop=="":
			sow(c,i,b.plan)
			continue
		if t.weather in ["Rain","Thunder"]: b.wet=maxi(b.wet,8)
		elif working and hands_>0 and b.wet<=2 and t.stock.water>4: water(c,i)
		var best: bool=CROPS[b.crop][2]==t.season
		var own: float=1.0 if b.crop=="turnip" and t.season=="Winter" else pace
		b.age+=own*(1.0 if b.wet>0 else 0.45)*(0.7+b.soil/300.0)*(1.25 if best else 1.0)
		b.wet=maxi(0,b.wet-1)
		# Farmers bring it in by themselves, but not at once: a hand from above gets more out of it.
		if working and hands_>0 and b.age>CROPS[b.crop][0]*24.0+14: reap(c,i)
	if t.hour==15 and t.weather=="Thunder": hail(c,r)
	if t.hour==16 and t.people.size()>0:
		for a in s.herd: collect(c,a)
	if t.hour in [9,11,13,15]:
		for kind in ["Mill","Bakery","Tavern","Farm","Warehouse"]:
			if t.level(kind)>0 and state(c,kind)=="open" and (kind!="Warehouse" or t.people.size()>5):
				for n in ceili(t.level(kind)/2.0): craft(c,kind)
	if t.hour in [12,18] and t.level("Market")>0: shoppers(c,r)
	if t.hour==14: menders(c)
	if t.hour==0: day(c,r)
	load("res://tasks.gd").hour(c)

## A storm can flatten a bed. A better farm has covers for them.
static func hail(c, r:RandomNumberGenerator):
	if load("res://tasks.gd").away or c.town.bare or r.randf()>0.55-0.18*(c.town.level("Farm")-1): return
	var s:=st(c)
	var worst:=-1
	for i in plots(c):
		if s.fields[i].crop!="" and (worst<0 or s.fields[i].age>s.fields[worst].age): worst=i
	if worst<0 or s.fields[worst].age<12: return
	s.fields[worst].age*=0.45
	c.world["echo"]="Hail flattened the %s. It will grow back, slower. A bigger farm has covers."%title(s.fields[worst].crop).to_lower()
	c.town.record("Hail flattened the %s."%title(s.fields[worst].crop).to_lower())

## People buy their supper and their shirts. Nobody has to press a button for it.
static func shoppers(c, r:RandomNumberGenerator):
	var s:=st(c)
	for i in ceili(c.town.people.size()/5.0):
		var p: Dictionary=c.town.people[r.randi_range(0,c.town.people.size()-1)]
		var like: Array=s.store.keys().filter(func(g):return (g in SUPPER or g in ["wine","cloth","linen"]) and s.store[g]>2)
		if like.is_empty(): return
		var g: String=like[r.randi_range(0,like.size()-1)]
		if p.wealth<price(c,g): continue
		p.wealth-=price(c,g)
		p.happiness=mini(100,p.happiness+3)
		if g in SUPPER: p.hunger=maxi(0,p.hunger-20)
		sell(c,g,1)

## Neighbours patch up whatever looks worst.
static func menders(c):
	var s:=st(c)
	var builders: int=c.town.people.filter(func(p):return p.job in ["Builder","Lumberjack"] and p.age>=16).size()
	for i in 1+builders:
		var worst:=""
		for kind in s.wear:
			if s.wear[kind]>=45 and (worst=="" or s.wear[kind]>s.wear[worst]): worst=kind
		if worst=="" or c.town.wood<2: return
		c.town.wood-=2
		s.wear[worst]=maxi(0,s.wear[worst]-18)
		if s.wear[worst]<90: c.town.shut.erase(worst)

static func day(c, r:RandomNumberGenerator):
	var s:=st(c)
	var t=c.town
	if s.day==t.day: return
	s.day=t.day
	# prices drift home
	for g in GOODS.keys()+CROPS.keys()+RAW.keys():
		var d: float=s.demand.get(g,1.0)
		s.demand[g]=clampf(lerpf(d,mood(c,g),0.3)+r.randf_range(-0.05,0.05),0.45,1.9)
	for k in s.rep: s.rep[k]=int(move_toward(s.rep[k],0,1))
	# what does not keep
	var keeps: float=1.0-[0.14,0.07,0.03,0.0][mini(3,t.level("Warehouse"))]
	s.spoiled=0
	for g in s.store.keys():
		if g in ROTS:
			var lost: int=s.store[g]-int(floor(s.store[g]*keeps+0.35))
			if lost>0:
				take(c,g,lost)
				s.spoiled+=lost
	# buildings
	for kind in t.buildings:
		if t.buildings[kind]<=0: continue
		s.wear[kind]=mini(100,wear(c,kind)+r.randi_range(1,4)+(6 if t.weather=="Thunder" else 0))
		if s.wear[kind]>=97: t.shut[kind]=true
	# the herd: grass first, then grain
	for i in 2:
		s.grass[i]=clampi(s.grass[i]+{"Spring":20,"Summer":15,"Autumn":11,"Winter":2}[t.season]+(5 if t.weather=="Rain" else 0),0,100)
	for a in s.herd.duplicate():
		var eats: int=KINDS[a.kind][4]
		if s.grass[a.pen]>=eats:
			s.grass[a.pen]-=eats
			a.fed=mini(100,a.fed+20)
		elif t.stock.grain>0:
			t.stock.grain-=1
			a.fed=mini(100,a.fed+12)
		else: a.fed=maxi(0,a.fed-(18-2*a.hardy))
		a.days+=1+int(a.days<KINDS[a.kind][0] and r.randf()<0.12*(a.growth-1))
		if producer(a) and a.fed>35: a.ready=true
		if a.due>0: a.due-=1
		if a.due==0:
			if room_for(c)>0:
				birth(c,a,r)
				if a.kind=="hen" and room_for(c)>1: 
					a["sire"]=a.get("sire",0)
					birth(c,a,r)
			else: a.due=1
		elif a.due<0 and a.sex=="f" and grown(a) and r.randf()<0.11 and room_for(c)>2:
			for b in s.herd:
				if b.kind==a.kind and b.sex=="m" and b.pen==a.pen and pair(c,a,b): break
		if a.days>KINDS[a.kind][7]+a.hardy*6 or (a.fed<=0 and r.randf()<0.15):
			s.herd.erase(a)
			t.record("%s the %s fell asleep in the long grass, and did not wake."%[a.name,a.kind])
	# a cart on the road
	if not s.caravan.is_empty() and s.caravan.day!=t.day: s.caravan={}
	if t.day%4==2 and not t.bare and t.level("Market")>0:
		var all: Array=GOODS.keys()
		var offer:=[]
		for k in ["cow","sheep","goat","hen"]:
			if r.randf()<0.55:
				var keep: Array=s.herd.duplicate()
				var n: int=s.next
				var a:=newborn(c,k,"f" if r.randf()<0.5 else "m",KINDS[k][0]+1,0,r)
				s.herd=keep
				s.next=n
				for q in TRAITS: a[q]=clampi(a[q]+r.randi_range(0,2),1,5)
				offer.append(a)
		s.caravan={"day":t.day,"want":[all[r.randi_range(0,5)],all[r.randi_range(6,10)]],"offer":offer}
		t.record("A caravan has pulled up on the square.")

static func caravan_here(c) -> bool:
	return not st(c).caravan.is_empty() and st(c).caravan.day==c.town.day and c.town.hour>=7 and c.town.hour<20

static func caravan_price(c, g:String) -> int:
	return roundi(worth(g)*1.8*(1.0+0.02*stat(c,"charm")))

static func sell_caravan(c, g:String) -> bool:
	if not caravan_here(c) or not g in st(c).caravan.want or not take(c,g,1): return false
	var p:=caravan_price(c,g)
	c.town.gold+=p
	st(c).earned+=p
	st(c).rep.trade=mini(100,st(c).rep.trade+1)
	return true

## ---- people

static func rank(p:Dictionary) -> String:
	if p.age<3: return "Baby"
	if p.age<12: return "Child"
	if p.age<16: return "Apprentice"
	if p.age>=64: return "Elder"
	return "Novice" if p.skill<25 else ("Journeyman" if p.skill<60 else "Master")

## Give somebody a trade, by hand. Returns what they became, or nothing.
static func hire(c, i:int, kind:String) -> String:
	var p: Dictionary=c.town.people[i]
	var jobs: Array=preload("res://works.gd").HANDS.get(kind,[]).filter(func(j):return j!="Child")
	if p.age<12 or jobs.is_empty() or c.town.level(kind)==0: return ""
	var job: String=jobs[0]
	if p.age<16:
		p["trade"]=job
		for q in c.town.people:
			if q.job==job and q.age>=16: p["master"]=q.name
		c.town.remember(p,"started learning the trade of a %s."%job.to_lower())
		return "Apprentice "+job.to_lower()
	p["appointed"]=true
	if p.job==job: return ""
	p.job=job
	p.skill=maxi(1,p.skill/2)
	p.trust=mini(100,p.trust+3)
	c.town.remember(p,"was given work as a %s, by you."%job.to_lower())
	return job

## Two people talked. How it went depends on who they are; what they think of you rubs off.
static func mingle(c, i:int, j:int) -> int:
	var p: Dictionary=c.town.people[i]
	var q: Dictionary=c.town.people[j]
	var clash: bool=[p.trait,q.trait] in [["Greedy","Generous"],["Generous","Greedy"],["Paranoid","Curious"],["Curious","Paranoid"],["Ambitious","Ambitious"],["Sarcastic","Paranoid"]]
	var good: int=(-3 if clash else 3)+(2 if p.happiness+q.happiness>120 else -2 if p.happiness+q.happiness<70 else 0)
	for two in [[p,q],[q,p]]:
		two[0].bonds[two[1].name]=clampi(int(two[0].bonds.get(two[1].name,40))+good,0,100)
		if two[0].bonds.size()>14:
			var least: String=two[0].bonds.keys()[0]
			for n in two[0].bonds:
				if absi(two[0].bonds[n]-45)<absi(two[0].bonds[least]-45): least=n
			two[0].bonds.erase(least)
	if absi(p.trust-q.trust)>24:
		var wise: Dictionary=p if c.town.rng.randf()<0.5 else q
		var other: Dictionary=q if wise==p else p
		other.trust=clampi(other.trust+signi(wise.trust-other.trust)*2,0,100)
	return good

static func renown(c, key:String, by:int):
	st(c).rep[key]=clampi(int(st(c).rep[key])+by,-100,100)

## What somebody would say with their hands: one to three pictures.
static func thoughts(c, i:int) -> Array:
	var p: Dictionary=c.town.people[i]
	var own:=need(c,p)
	if own!="": return [own]
	var r:=dice(c,i+int(Time.get_ticks_msec()/900))
	var at: String=preload("res://town_map.gd").WORKPLACE.get(p.job,"")
	var out:=[]
	if p.has("partner"): out.append(["home","heart"])
	if p.age<12: out.append_array([["paw","happy"],["learn"],["star"]])
	elif p.age<16: out.append(["learn","hammer"])
	if at!="":
		for g in GOODS:
			if GOODS[g][1]==at: out.append([g,"coin"])
	if c.town.weather in ["Rain","Thunder"]: out.append(["water","low"])
	if c.town.season=="Winter": out.append(["cloth"])
	if p.get("feud",false): out.append(["angry"])
	if wear(c,"House")>60: out.append(["home","hammer"])
	for t in st(c).tasks: out.append([{"fire":"fire","fox":"fox","child":"baby","stray":"paw"}.get(t.type,"pin")])
	if p.age>=64: out.append(["elder","sun"])
	out.append([["talk"],["sun"],["star"],["luck"]][r.randi_range(0,3)])
	return out[r.randi_range(0,out.size()-1)]

## The one thing somebody is short of, as a picture, or nothing.
static func need(_c, p:Dictionary) -> String:
	if p.health<45: return "sick"
	if p.hunger>=70: return "stew"
	if p.happiness<28: return "sad"
	if p.energy<12 and p.activity!="Sleeping": return "sleep"
	return ""
