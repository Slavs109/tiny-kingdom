extends RefCounted
## The insides of buildings. Whoever works here comes in by the door, goes from one station to the next and changes it: the oven
## glows, the shelf fills, the anvil rings. What is made here is really made: it comes out of the stores and goes into them.
const Estate=preload("res://estate.gd")
const Looks=preload("res://looks.gd")
const Works=preload("res://works.gd")
const BACK:=486.0          # where things against the wall stand
const FRONT:=636.0         # and the counter, nearest to us
const DOOR:=Vector2(96,500)
## shell, [station, x, size, what is done there], counters in front, what hangs on the wall
const ROOMS={
	"Bakery":["timber",[["oven",330,270,"bake"],["table",600,200,"knead"],["shelf",1010,250,"stock"]],[["counter",760,250]],[["pots",600,190]]],
	"Tavern":["timber",[["kegs",300,230,"pour"],["cauldron",560,190,"stir"],["shelf",1010,240,"stock"]],[["counter",420,250],["table",900,240]],[["pots",560,180]]],
	"Mill":["plank",[["millstone",420,250,"grind"],["shelf",760,240,"stock"],["hay",1080,230,"haul"]],[],[]],
	"Farm":["plank",[["press",330,220,"churn"],["stall",640,240,"feed"],["hay",890,220,"haul"],["shelf",1130,230,"stock"]],[],[]],
	"House":["timber",[["bed",330,230,"sleep"],["bed",590,230,"sleep"],["shelf",1000,220,"tidy"]],[["table",820,250]],[["pots",820,170]]],
	"Forge":["stone",[["hearth",330,260,"heat"],["anvil",610,190,"hammer"],["rack",890,230,"stock"],["armor",1110,220,"polish"]],[],[]],
	"Sawmill":["plank",[["table",380,250,"saw"],["crane",720,250,"haul"],["crate",1040,200,"haul"]],[],[]],
	"Quarry":["stone",[["ore",380,260,"mine"],["crane",720,250,"haul"],["ore",1060,220,"mine"]],[],[]],
	"Mine":["stone",[["ore",340,250,"mine"],["ore",660,270,"mine"],["crate",980,200,"haul"]],[],[]],
	"Market":["timber",[["shelf",330,250,"stock"],["shelf",610,250,"stock"],["barrel",880,190,"haul"],["crate",1090,200,"haul"]],[["counter",620,270],["scale",800,160]],[]],
	"Church":["stone",[["brazier",330,180,"pray"],["altar",640,280,"pray"],["brazier",950,180,"pray"]],[["stool",400,150],["stool",640,150],["stool",880,150]],[]],
	"Hospital":["timber",[["bed",330,230,"nurse"],["bed",590,230,"nurse"],["cauldron",850,180,"stir"],["shelf",1100,220,"stock"]],[],[["herbs",850,220]]],
	"School":["timber",[["books",330,230,"read"],["globe",560,160,"read"],["desk",1060,210,"write"]],[["desk",420,210],["desk",700,210]],[["board",760,270]]],
	"Library":["fine",[["books",300,250,"read"],["books",550,250,"read"],["globe",800,180,"read"],["books",1050,250,"read"]],[["desk",660,240]],[]],
	"Town hall":["fine",[["desk",400,240,"write"],["chest",690,190,"count"],["books",980,240,"read"]],[["scale",640,170]],[["banner",690,170]]],
	"Castle":["fine",[["armor",320,220,"guard"],["throne",640,290,"guard"],["armor",960,220,"guard"],["chest",1130,180,"count"]],[],[["banner",480,170],["banner",800,170]]],
	"Barracks":["stone",[["rack",330,240,"train"],["armor",600,220,"polish"],["bed",860,230,"sleep"],["bed",1110,230,"sleep"]],[],[]],
	"Stables":["plank",[["stall",340,250,"feed"],["hay",660,240,"haul"],["stall",980,250,"feed"]],[],[]],
	"Warehouse":["plank",[["loom",330,250,"weave"],["shelf",610,250,"stock"],["crane",890,250,"haul"],["barrel",1120,190,"haul"]],[["crate",740,190]],[]],
	"Mage tower":["stone",[["books",310,240,"read"],["orb",590,220,"gaze"],["cauldron",860,200,"stir"],["crystal",1100,190,"gaze"]],[],[]],
	"Port":["plank",[["crane",340,260,"haul"],["barrel",640,190,"haul"],["shelf",900,240,"stock"],["crate",1120,200,"haul"]],[],[]],
	"Watchtower":["stone",[["rack",340,240,"polish"],["brazier",640,190,"guard"],["table",930,220,"write"]],[],[]]}
## what is done: pose, what is in the hand, how long
const ACTS={"bake":["Working","bread",3.4],"knead":["Working","",3.0],"stock":["Working","sack",1.6],"pour":["Working","mug",2.6],"stir":["Working","broom",3.2],"grind":["Working","sack",3.2],"haul":["Working","sack",2.0],"churn":["Working","",3.0],
	"feed":["Working","basket",2.6],"sleep":["Sleeping","",9.0],"tidy":["Working","broom",3.0],"heat":["Working","",2.4],"hammer":["Working","hammer",4.4],"polish":["Working","",2.6],"saw":["Working","hammer",3.6],"mine":["Working","pick",4.0],"pray":["Kneeling","",5.0],
	"nurse":["Working","flowers",3.0],"read":["Reading","book",4.6],"write":["Reading","book",3.6],"count":["Working","purse",2.6],"guard":["Idle","",4.0],"train":["Working","stick",4.0],"weave":["Working","",3.6],"gaze":["Casting","",3.4]}
const TALL={"counter":0.45,"bed":0.55,"table":0.42,"anvil":0.52,"desk":0.52,"altar":0.8,"hay":0.42,"cauldron":0.5,"chest":0.6,"millstone":0.86,"kegs":0.62,"scale":0.62,"globe":0.78,"orb":0.76,"ore":0.54,"crate":0.5,"barrel":0.55,"brazier":0.45,"crystal":0.85}
const MAKERS=["bake","stir","pour","grind","churn","weave","knead"]

static func has(kind:String) -> bool:
	return ROOMS.has(kind)

static func enter(c, kind:String) -> Dictionary:
	var r:={"kind":kind,"t":0.0,"look":0.0,"folk":[],"heat":{},"helped":{},"made":0,"bit":0.0,"hammer":0.0,"rng":RandomNumberGenerator.new(),"me":{"at":DOOR+Vector2(44,66),"to":DOOR+Vector2(190,80),"face":1.0,"go":[],"busy":0.0,"act":"","pace":0.0},"pup":DOOR+Vector2(0,74)}
	r.rng.seed=hash([kind,c.town.day,c.town.hour])
	muster(r,c,true)
	return r

## Who ought to be here at this hour: [index, working here?]
static func roll(r:Dictionary, c) -> Array:
	var out:=[]
	var kind: String=r.kind
	var t=c.town
	var staff: Array=Works.staff(kind,t)
	if kind=="House":
		for i in t.people.size():
			var p: Dictionary=t.people[i]
			if out.size()<5 and (p.activity in ["Sleeping","Recovering","Eating"] or p.age<3): out.append([i,true])
		return out
	if c.town.shut.has(kind): return []
	for i in staff:
		if out.size()<4 and t.people[i].activity in ["Working","Learning","Studying"]: out.append([i,true])
	var guests: int={"Tavern":4,"Market":3,"Bakery":2,"Church":3,"Hospital":2,"Library":1,"School":5,"Town hall":1}.get(kind,0)
	if Estate.state(c,kind) in ["open","empty"] and guests>0:
		for k in t.people.size():
			var i: int=(k*7+t.hour*3)%t.people.size() if t.people.size()%7 else k
			var p: Dictionary=t.people[i]
			if guests<=0: break
			if out.any(func(o):return o[0]==i): continue
			var fits: bool=p.activity in ["Socializing","Eating"]
			if kind=="Hospital": fits=p.health<70 or p.activity=="Recovering"
			if kind=="School": fits=p.activity=="Studying"
			if fits:
				out.append([i,false])
				guests-=1
	return out

static func muster(r:Dictionary, c, at_once:=false):
	var want:=roll(r,c)
	var names:={}
	for w in want: names[c.town.people[w[0]].name]=w
	for a in r.folk:
		a.leaving=not names.has(a.name)
		names.erase(a.name)
	var n:=0
	for name in names:
		var w: Array=names[name]
		var here: Dictionary={"i":w[0],"name":name,"own":w[1],"at":Vector2(r.rng.randf_range(260,1040),r.rng.randf_range(540,600)) if at_once else DOOR+Vector2(-50-n*46,56),"to":Vector2.ZERO,"act":"","station":-1,"wait":r.rng.randf()*1.5,"pose":"Idle","hold":"","face":1.0,"leaving":false,"carry":""}
		here.to=here.at
		r.folk.append(here)
		n+=1

## The ruler walks about in here too, by stick or by tap, and Dante comes along.
const FLOOR_:=Rect2(104,514,1092,92)
static func steer(r:Dictionary, dt:float, stage):
	var me: Dictionary=r.me
	var game=stage.get("game")
	me.busy=maxf(0,me.busy-dt)
	var push:=Vector2.ZERO
	if game and game.active_stick and game.book.page=="": push=game.stick
	if me.busy>0: me.pace=0.0
	else:
		if push.length()>0.15:
			me.go=[]
			me.to=(me.at+push*Vector2(60,36)).clamp(FLOOR_.position,FLOOR_.end)
		var gap: Vector2=me.to-me.at
		var top:=236.0*(push.length() if push.length()>0.15 else 1.0)
		me.pace=lerpf(me.pace,top if gap.length()>5 else 0.0,1.0-exp(-dt*11.0))
		if gap.length()>5:
			if absf(gap.x)>4: me.face=signf(gap.x)
			me.at=me.at.move_toward(me.to,me.pace*dt)
		elif me.go:
			var go: Array=me.go
			me.go=[]
			if game: game.room_do(go)
	var heel: Vector2=me.at+Vector2(-84*me.face,10)
	var far: float=r.pup.distance_to(heel)
	r["trot"]=far>26 if r.get("trot",false) else far>74
	if r.trot: r.pup=r.pup.move_toward(heel,dt*clampf(far*3.4,90,290))

## What the round button would do here: the nearest station, person or the door.
static func near(r:Dictionary, c) -> Dictionary:
	if not r.has("me") or r.me.busy>0: return {}
	var best:={}
	var least:=1.0
	var at: Vector2=r.me.at
	for k in ROOMS[r.kind][1].size():
		var f: Array=ROOMS[r.kind][1][k]
		var d: float=absf(at.x-f[1])/(f[2]*0.62)
		if d<least:
			least=d
			best={"kind":"station","id":k,"at":Vector2(f[1],BACK),"say":WORDS.get(f[3],"Help"),"icon":5}
	for a in r.folk:
		var d: float=at.distance_to(a.at)/104.0-0.1
		if d<least and a.pose!="Sleeping":
			least=d
			best={"kind":"person","id":a.i,"at":a.at,"say":"Talk","icon":10}
	var door:=at.distance_to(DOOR+Vector2(20,56))/110.0
	if door<least: best={"kind":"out","id":0,"at":DOOR,"say":"Leave","icon":9}
	return best
const WORDS={"bake":"Bake","knead":"Knead","stock":"Stack","pour":"Pour","stir":"Stir","grind":"Grind","haul":"Haul","churn":"Churn","feed":"Feed","sleep":"Tuck in","tidy":"Tidy","heat":"Stoke","hammer":"Hammer","polish":"Polish","saw":"Saw","mine":"Dig","pray":"Pray","nurse":"Nurse","read":"Read","write":"Write","count":"Count","guard":"Inspect","train":"Train","weave":"Weave","gaze":"Gaze"}

static func seat(r:Dictionary, a:Dictionary) -> Vector2:
	var spots: Array=ROOMS[r.kind][2].filter(func(f):return f[0] in ["table","stool","desk"])
	if spots.is_empty(): return Vector2(r.rng.randf_range(300,1000),584)
	var f: Array=spots[a.i%spots.size()]
	return Vector2(f[1]+(-96 if a.i%2 else 96),582+a.i%3*5)

static func tick(r:Dictionary, dt:float, c, stage):
	r.t+=dt
	r.look-=dt
	r.hammer=maxf(0,r.hammer-dt)
	if r.has("me") and c.world.mode!="Observer": steer(r,dt,stage)
	if r.look<=0:
		r.look=1.6
		muster(r,c)
	var set_: Array=ROOMS[r.kind][1]
	for k in r.heat: r.heat[k]=maxf(0,r.heat[k]-dt*0.035)
	for n in range(r.folk.size()-1,-1,-1):
		var a: Dictionary=r.folk[n]
		if a.i>=c.town.people.size() or c.town.people[a.i].name!=a.name:
			r.folk.remove_at(n)
			continue
		if stage.selected==a.i:
			a.pose="Talking" if fmod(r.t,3.0)<1.6 else "Listening"
			a.wait=1.0
			continue
		if a.leaving and a.to!=DOOR+Vector2(-60,56):
			a.to=DOOR+Vector2(-60,56)
			a.hold=""
			a.act=""
			a.wait=0.0
		var gap: Vector2=a.to-a.at
		if gap.length()>4:
			a.at=a.at.move_toward(a.to,dt*(118.0 if c.town.people[a.i].age<60 else 84.0))
			if absf(gap.x)>4: a.face=signf(gap.x)
			a.pose="Walking"
			a.hold=a.carry
			continue
		if a.leaving:
			r.folk.remove_at(n)
			continue
		a.wait-=dt
		if a.act!="":
			var act: Array=ACTS[a.act]
			a.pose=act[0]
			a.hold=act[1]
			a.face=1.0 if a.station<0 or set_[a.station][1]>=a.at.x else -1.0
			if a.act in ["bake","heat","stir","hammer","pray","gaze"]: r.heat[a.station]=minf(1.0,r.heat.get(a.station,0.0)+dt*0.45)
			if a.act in ["hammer","mine","saw"] and fmod(r.t+a.i,0.74)<dt:
				for i in 5: stage.bit(Vector2(set_[a.station][1]+stage.rng_f(-20,20),BACK-70),Vector2(stage.rng_f(-150,150),stage.rng_f(-210,-60)),0.5,{"hammer":"spark","mine":"stone","saw":"wood"}[a.act],6)
		if a.wait<=0:
			if a.act!="": done(r,a,c,stage)
			next(r,a,c)

static func next(r:Dictionary, a:Dictionary, c):
	var set_: Array=ROOMS[r.kind][1]
	a.act=""
	a.station=-1
	var home_eats: bool=r.kind=="House" and not c.town.people[a.i].activity in ["Sleeping","Recovering"] and c.town.people[a.i].age>=3
	if not a.own or home_eats:    # visitors sit, look around, and go
		var p: Dictionary=c.town.people[a.i]
		a.to=seat(r,a)
		a.wait=r.rng.randf_range(4,8)
		a.pose="Reading" if r.kind=="School" else ("Sitting" if r.kind in ["Tavern","Church"] else ("Kneeling" if r.kind=="Church" else "Talking"))
		a.hold={"Tavern":"mug","Bakery":"bread","School":"book","Library":"book","Market":"purse"}.get(r.kind,"")
		a.carry=""
		if r.kind=="Hospital":
			a.pose="Sitting"
		if p.age<12 and not r.kind in ["School","House"]: a.pose="Playing"
		if home_eats:
			a.pose="Sitting"
			a.hold=["bread","mug","bread"][a.i%3]
		a["still"]=[a.pose,a.hold]
		return
	var pick: int=r.rng.randi_range(0,set_.size()-1)
	if a.carry!="":
		for k in set_.size():
			if set_[k][3]=="stock": pick=k
	if r.kind=="House":
		var beds:=[]
		for k in set_.size():
			if set_[k][3]=="sleep": beds.append(k)
		pick=beds[a.i%beds.size()] if c.town.people[a.i].activity in ["Sleeping","Recovering"] or c.town.people[a.i].age<3 else set_.size()-1
	elif set_[pick][3]=="sleep": pick=0
	a.station=pick
	a.act=set_[pick][3]
	a.to=Vector2(set_[pick][1]+(-64 if a.i%2 else 64),BACK+44+a.i%3*14)
	if a.act=="sleep": a.to=Vector2(set_[pick][1]-18+a.i%2*30,BACK+3)
	a.wait=ACTS[a.act][2]*r.rng.randf_range(0.8,1.3)

## A job at a station is finished: now and then something comes of it.
static func done(r:Dictionary, a:Dictionary, c, stage):
	if a.carry!="" and a.act=="stock": a.carry=""
	if a.act in MAKERS and Estate.state(c,r.kind)=="open":
		var s:=Estate.st(c)
		var stamp: int=c.town.day*24+c.town.hour
		if stamp-int(s.made.get(r.kind,-9))>=2:
			var got:=Estate.craft(c,r.kind)
			if got:
				s.made[r.kind]=stamp
				pop(r,a.station,got,stage)
				a.carry="bread" if got[0] in ["cornbread","pie"] else "sack"

static func pop(r:Dictionary, station:int, got:Array, stage):
	var x: float=ROOMS[r.kind][1][station][1] if station>=0 else 640.0
	stage.reward(got[0],got[1],Vector2(x,BACK-150))

## A tap on a station: a hand from above. Once an hour each, and only where there is something to work with.
static func help(r:Dictionary, k:int, c, stage) -> String:
	var act: String=ROOMS[r.kind][1][k][3]
	r.heat[k]=1.0
	var x: float=ROOMS[r.kind][1][k][1]
	for i in 9: stage.bit(Vector2(x+stage.rng_f(-50,50),BACK-90),Vector2(stage.rng_f(-90,90),stage.rng_f(-190,-60)),0.7,"star" if act in ["read","gaze","pray","write"] else "spark",9)
	var stamp: int=c.town.day*24+c.town.hour
	if int(r.helped.get(k,-1))==stamp: return ""
	r.helped[k]=stamp
	if act in MAKERS or (act=="stock" and Estate.recipe(c,r.kind)!=""):
		var got:=Estate.craft(c,r.kind)
		if got:
			pop(r,k,got,stage)
			return "made"
		return "short"
	match act:
		"hammer","heat":
			if c.town.stock.ore>=2:
				c.town.stock.ore-=2
				c.town.stock.metal+=1
				stage.reward("hammer",1,Vector2(x,BACK-150))
				return "made"
			return "short"
		"saw","haul":
			if r.kind in ["Sawmill","Port","Warehouse"]:
				c.town.wood+=2
				stage.reward("wood",2,Vector2(x,BACK-150))
		"mine":
			c.town.stone+=2
			stage.reward("stone",2,Vector2(x,BACK-150))
		"nurse","pray","sleep":
			for a in r.folk:
				var p: Dictionary=c.town.people[a.i]
				p.health=mini(100,p.health+4)
				p.happiness=mini(100,p.happiness+2)
			stage.reward("heart",1,Vector2(x,BACK-150))
		"read","write","train":
			for a in r.folk: c.town.people[a.i].skill=mini(100,c.town.people[a.i].skill+1)
			stage.reward("learn",1,Vector2(x,BACK-150))
		"feed":
			for a in Estate.st(c).herd: a.fed=mini(100,a.fed+4)
			stage.reward("grass",1,Vector2(x,BACK-150))
		"count":
			c.town.gold+=2
			stage.reward("gold",2,Vector2(x,BACK-150))
		"gaze":
			c.town.stock.mana=mini(100,c.town.stock.mana+2)
			stage.reward("star",2,Vector2(x,BACK-150))
	return "done"

## What stands on the shelves: things made here, or for the market everything there is.
static func goods(kind:String, c) -> Array:
	var out:=[]
	for g in Estate.st(c).store:
		if kind in ["Market","Port","Warehouse"] or (Estate.GOODS.has(g) and Estate.GOODS[g][1]==kind) or (kind=="Farm" and not Estate.GOODS.has(g)):
			for i in mini(5,Estate.has(c,g)): out.append(g)
	return out

static func draw(r:Dictionary, c, s):
	var kind: String=r.kind
	var room: Array=ROOMS[kind]
	var worn:=Estate.wear(c,kind)
	var night: float=s.light
	var full:=Rect2(-s.margin-Vector2(40,40),Vector2(1280,720)+s.margin*2+Vector2(80,80))
	var sky:=Color("8fd0f2").lerp(Color("141a44"),clampf(night*1.35,0,1))
	if c.town.weather in ["Rain","Thunder","Fog","Snow"]: sky=sky.lerp(Color("8b97a8").darkened(night*0.7),0.6)
	s.draw_rect(full,sky)
	var need:=maxf(1.0,(1280+s.margin.x*2+40)/1410)
	var size:=Vector2(1410,740)*need
	var org:=Vector2(640-size.x/2,BACK-52-430*need)
	for side in [-1,1]:           # weather and sky at the windows
		var w:=org+Vector2(705+side*509,150)*need
		s.draw_circle(w+Vector2(16,-12)*need,17*need,Color("fff3c2") if night<0.4 else Color("f3efe0"),true,-1,true)
		if c.town.weather in ["Rain","Thunder"]:
			for i in 7:
				var q:=Vector2(fposmod(i*31.0,110)-55,fposmod(i*47+s.elapsed*330,136)-68)*need
				s.draw_line(w+q,w+q+Vector2(-2,13)*need,Color(0.85,0.93,1,0.6),2)
	s.draw_texture_rect(s.art.shell(room[0]),Rect2(org,size),false)
	s.draw_rect(Rect2(full.position.x,org.y+size.y-4,full.size.x,300),Color("241a2c"))
	s.ambient=Color.WHITE.lerp(Color(0.94,0.90,1.0),night)
	# the door
	s.sprite(s.art.piece("door"),DOOR+Vector2(0,4),Vector2(168,214),0,s.ambient)
	s.hits.append([Rect2(DOOR+Vector2(-78,-210),Vector2(156,224)),"out",0])
	# cracks, and what drips through them
	var cracks:=0 if worn<30 else (1 if worn<50 else (2 if worn<75 else 3))
	for i in cracks:
		var at: Vector2=[Vector2(480,190),Vector2(860,170),Vector2(720,250)][i]
		var line:=PackedVector2Array()
		for k in 7: line.append(at+Vector2((k%2*2-1)*(9+k*3)+k*5,k*17-40))
		s.draw_polyline(line,Color("2b1a26"),7,true)
		s.draw_polyline(PackedVector2Array([line[2],line[2]+Vector2(34,14),line[2]+Vector2(50,34)]),Color("2b1a26"),5,true)
		s.balloon(at+Vector2(8,-54),"hammer",23)
		s.hits.append([Rect2(at-Vector2(60,110),Vector2(130,210)),"mend",i])
		if c.town.weather in ["Rain","Thunder"]:
			var k:=fposmod(s.elapsed*1.1+i*0.4,1.0)
			s.draw_circle(at+Vector2(10,70+k*k*360),5,Color("8fd0f2"),true,-1,true)
	for h in room[3]:
		s.sprite(s.art.piece(h[0]) if h[0]=="banner" else s.art.station(h[0]),Vector2(h[1],BACK-222+h[2]*0.62),Vector2.ONE*h[2],0,s.ambient)
	if kind in ["House","Library","Castle","Town hall","Tavern"]:
		s.sprite(s.art.station("rug"),Vector2(660,632),Vector2(520,330),0,s.ambient)
	var stockpile:=goods(kind,c)
	var line:=[]
	for k in room[1].size(): line.append([BACK,k,"station"])
	for n in r.folk.size(): line.append([r.folk[n].at.y+0.5,n,"folk"])
	for k in room[2].size(): line.append([FRONT-26,k,"front"])
	if kind=="Stables" and c.town.level("Stables")>0: line.append([BACK+6,0,"horse"])
	if r.has("me") and c.world.mode!="Observer":
		line.append([r.me.at.y+0.7,0,"me"])
		if not c.Kennel.away(c,"Dante"): line.append([r.pup.y+0.6,0,"pup"])
	line.sort_custom(func(a,b):return a[0]<b[0] or (a[0]==b[0] and a[1]<b[1]))
	var shelved:=0
	for item in line:
		match item[2]:
			"station":
				var f: Array=room[1][item[1]]
				var at:=Vector2(f[1],BACK)
				s.shade(at,f[2]*0.42,0.4)
				var pic=s.art.piece(f[0]) if f[0] in s.art.PIECES else s.art.station(f[0])
				var beat:=1.0+0.03*sin(r.t*18)*float(r.heat.get(item[1],0.0)>0.6 and f[3] in ["churn","weave","grind"])
				s.sprite(pic,at+Vector2(0,6),Vector2(f[2],f[2]*beat),0,s.ambient)
				var hot: float=r.heat.get(item[1],0.0)
				match f[0]:
					"oven":
						if hot>0.05:
							for q in 3: s.flame(at+Vector2(-30+q*30,-24),24*hot)
							s.lamp(at-Vector2(0,60),190*hot,Color(1,0.5,0.18,0.6*hot))
							if fmod(s.elapsed,0.5)<0.02: s.bit(at+Vector2(0,-262),Vector2(10,-50),1.6,"smoke",14)
					"hearth":
						for q in 4: s.flame(at+Vector2(-54+q*34,-f[2]*0.42),13+19*hot)
						s.lamp(at-Vector2(0,f[2]*0.5),150+120*hot,Color(1,0.45,0.15,0.4+0.3*hot))
					"cauldron":
						if hot>0.05:
							for q in 4:
								var k:=fposmod(s.elapsed*0.7+q*0.27,1.0)
								s.draw_circle(at+Vector2(-40+q*26,-f[2]*0.47-k*46),(4+q%2*3)*(1-k)*hot+1,Color("d9a6ff"),true,-1,true)
							s.flame(at+Vector2(0,2),16*hot)
					"brazier": s.flame(at-Vector2(0,f[2]*0.52),f[2]*0.16)
					"altar": s.lamp(at-Vector2(0,f[2]*0.66),110+90*hot,Color(1,0.8,0.4,0.35+0.3*hot))
					"orb","crystal": s.lamp(at-Vector2(0,f[2]*0.45),f[2]*(0.7+0.3*hot),Color(0.6,0.5,1,0.3+0.4*hot))
					"shelf":
						for row in 3:
							for col in 5:
								if shelved<stockpile.size():
									s.sprite(s.art.mark(stockpile[shelved]),at+Vector2((-0.31+col*0.155)*f[2],(-0.665+row*0.29)*f[2]+6),Vector2.ONE*f[2]*0.17,0,s.ambient)
									shelved+=1
				if int(r.helped.get(item[1],-1))!=c.town.day*24+c.town.hour and c.world.mode!="Observer" and s.selected<0:
					s.sky.queue.append(["star",[Vector2(f[1],BACK-f[2]*TALL.get(f[0],0.98)-20+4*sin(s.elapsed*2.6+item[1])),13.0]])
				s.hits.append([Rect2(at-Vector2(f[2]*0.45,f[2]*0.98),Vector2(f[2]*0.9,f[2])),"station",item[1]])
			"front":
				var f: Array=room[2][item[1]]
				s.shade(Vector2(f[1],FRONT),f[2]*0.42,0.35)
				s.sprite(s.art.piece(f[0]) if f[0] in s.art.PIECES else s.art.station(f[0]),Vector2(f[1],FRONT+4),Vector2.ONE*f[2],0,s.ambient)
				if f[0]=="counter":
					for q in 4:
						if q<stockpile.size(): s.sprite(s.art.mark(stockpile[(q*3)%stockpile.size()]),Vector2(f[1]-78+q*50,FRONT-f[2]*0.40+4),Vector2.ONE*42,0,s.ambient)
			"horse":
				s.facing["stabled"]=1.0
				s.actor(s.art.frame(24),Vector2(510,BACK+40),200,"stabled","Idle" if fmod(s.elapsed,8)<5 else "Eating")
			"folk": person(r,r.folk[item[1]],c,s)
			"me":
				var me: Dictionary=r.me
				var act: Array=ACTS.get(me.act,["Idle","",1.0]) if me.busy>0 else ["Idle","",1.0]
				var pose: String=act[0] if me.busy>0 else ("Running" if me.pace>150 else ("Walking" if me.pace>20 else "Idle"))
				if s.selected>=0: pose="Listening"
				s.facing["ruler"]=me.face
				s.actor(s.art.ruler(c),me.at,172,"ruler",pose,s.art.COLORS[c.player.color],fmod(s.elapsed*1.3,1.0) if me.busy>0 and pose=="Working" else 0.0,0,0,act[1] if me.busy>0 else "")
			"pup":
				if absf(r.me.at.x-r.pup.x)>8: s.facing["dog"]=signf(r.me.at.x-r.pup.x)
				s.dante(r.pup,96,"Running" if r.get("trot",false) else "Idle")
				s.hits.append([Rect2(r.pup-Vector2(46,86),Vector2(92,92)),"dog",0])
	if night>0.15 or room[0]=="stone":
		for x in [470,860]:
			s.sprite(s.art.good("lantern"),Vector2(x,112),Vector2.ONE*56,0.05*sin(s.elapsed+x))
			s.lamp(Vector2(x,96),250,Color(1,0.72,0.34,0.30+0.35*night))
	s.draw_marks()

static func person(_r:Dictionary, a:Dictionary, c, s):
	var p: Dictionary=c.town.people[a.i]
	var size:=158.0*clampf(0.42+p.age*0.036,0.5,1.0)
	var key: String="p"+p.name
	s.facing[key]=a.face
	var pose: String=a.pose
	var swing:=0.0
	if a.station<0 and a.has("still") and not a.leaving and a.at.distance_to(a.to)<5 and s.selected!=a.i:
		pose=a.get("still",["Idle",""])[0]
		a.hold=a.get("still",["Idle",""])[1]
	if pose=="Working" and a.at.distance_to(a.to)<5: swing=fmod(s.elapsed*0.95+a.i*0.37,1.0)
	if pose=="Sleeping":
		s.draw_set_transform(Vector2.ZERO)
		s.actor(Looks.of(p),a.at+Vector2(0,-34),size*0.86,key,"Sleeping",Color.WHITE,0,0,0,"")
		s.word("z",a.at+Vector2(24+5*sin(s.elapsed*2),-150-8*sin(s.elapsed*2)),28)
	else:
		s.actor(Looks.of(p),a.at,size,key,pose,Color.WHITE,swing,0,0.35 if p.age<8 else 0.0,a.hold)
	s.needs(p,a.at-Vector2(0,size*1.1),46.0)
	s.hits.append([Rect2(a.at-Vector2(size*0.4,size),Vector2(size*0.8,size*1.04)),"person",a.i])
