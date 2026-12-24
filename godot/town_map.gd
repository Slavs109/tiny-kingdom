extends RefCounted
## The valley from above. Roads, doorsteps and trees; and what each person is doing about it right now.
const SIZE:=Vector2(2560,1760)
const Voices=preload("res://voices.gd")
const Talk=preload("res://talk.gd")
const WORKPLACE={"Baker":"Bakery","Innkeeper":"Tavern","Smith":"Forge","Healer":"Hospital","Merchant":"Market","Scholar":"Library","Farmer":"Farm","Lumberjack":"Sawmill","Miner":"Mine","Knight":"Barracks","Wizard":"Mage tower"}
const TOOL={"Baker":"sack","Innkeeper":"broom","Smith":"hammer","Healer":"basket","Merchant":"sack","Scholar":"","Farmer":"hoe","Lumberjack":"axe","Miner":"pick","Builder":"hammer","Settler":"axe","Wizard":"staff","Knight":""}
const GATHER={"wood":Vector2(935,1085),"stone":Vector2(1350,1140),"food":Vector2(1618,1085)}
const FIRE:=Vector2(1175,1125)
const FIELD:=Rect2(170,1120,190,190)
const PASTURE:=Rect2(130,1375,235,140)
var plots:={}
var homes: Array=[]
var nodes:={}
var graph:=AStar2D.new()
var ids:={}
var trees: Array=[]
var folk: Array=[]
var beasts: Array=[]
var talks: Array=[]
var talk_wait:=2.0
var rng:=RandomNumberGenerator.new()
var time:=0.0

func _init():
	var d: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://map.json"))
	for k in d.nodes:
		nodes[k]=Vector2(d.nodes[k][0],d.nodes[k][1])
		ids[k]=ids.size()
		graph.add_point(ids[k],nodes[k])
	for road in d.roads:
		for i in road.size()-1:
			graph.connect_points(ids[road[i]],ids[road[i+1]])
	for k in d.plots:
		plots[k]=[Vector2(d.plots[k][0],d.plots[k][1]),d.plots[k][2]]
	for h in d.homes:
		homes.append([Vector2(h[0],h[1]),h[2]])
	plant()

func road_near(p:Vector2, gap:float) -> bool:
	return graph.get_closest_position_in_segment(p).distance_to(p)<gap

func river_x(y:float) -> float:
	var line:=[Vector2(2240,-40),Vector2(2190,170),Vector2(2270,420),Vector2(2330,650),Vector2(2300,930),Vector2(2350,1180),Vector2(2290,1450),Vector2(2340,1800)]
	for i in line.size()-1:
		if y<=line[i+1].y:
			return lerpf(line[i].x,line[i+1].x,(y-line[i].y)/(line[i+1].y-line[i].y))
	return 2340

## Woods at the edges, a few trees between the houses, and wild growth on every plot until somebody builds there.
func plant():
	rng.seed=99
	for i in 420:
		var p:=Vector2(rng.randf_range(20,2540),rng.randf_range(90,1750))
		var deep:=minf(minf(p.x,SIZE.x-p.x)/250,minf(p.y-60,SIZE.y-p.y)/170)
		if deep>1 and rng.randf()>0.05:
			continue
		if road_near(p,82) or absf(p.x-river_x(p.y))<168 or p.distance_to(plots.Castle[0])<330 or near_plot(p,165) or crowded(p,62):
			continue
		trees.append([p,["oak","pine","oak","pine","apple","bush"][rng.randi_range(0,5)],rng.randf_range(0.8,1.18),""])
	for k in plots:
		if k in ["Bridge","Port","Wall","Gate"]:
			continue
		for i in 3:
			var p: Vector2=plots[k][0]+Vector2(rng.randf_range(-88,88),rng.randf_range(-105,-10))
			if not road_near(p,60) and not crowded(p,42):
				trees.append([p,["oak","bush","flowers","grass","rocks","bush"][rng.randi_range(0,5)],rng.randf_range(0.5,0.8),k])
	for i in 60:
		var p:=Vector2(rng.randf_range(120,2150),rng.randf_range(200,1700))
		if not road_near(p,52) and not near_plot(p,120) and absf(p.x-river_x(p.y))>120 and not crowded(p,50):
			trees.append([p,["grass","flowers","grass","bush"][rng.randi_range(0,3)],rng.randf_range(0.35,0.5),""])
	for i in 22:
		var y:=80+i*78.0
		trees.append([Vector2(river_x(y)+(-122 if i%2 else 122),y),"grass",0.5,""])

func near_plot(p:Vector2, gap:float) -> bool:
	for k in plots:
		if absf(p.x-plots[k][0].x)<gap*0.8 and p.y<plots[k][0].y+70 and p.y>plots[k][0].y-gap*1.25:
			return true
	for h in homes:
		if absf(p.x-h[0].x)<gap*0.7 and p.y<h[0].y+60 and p.y>h[0].y-gap:
			return true
	for g in GATHER.values():
		if g.distance_to(p)<115:
			return true
	return FIRE.distance_to(p)<90 or FIELD.grow(40).has_point(p) or PASTURE.grow(40).has_point(p)

func crowded(p:Vector2, gap:float) -> bool:
	for t in trees:
		if t[0].distance_squared_to(p)<gap*gap:
			return true
	return false

func reset(c):
	folk.clear()
	beasts.clear()
	talks.clear()
	time=0
	rng.seed=c.world.seed+c.town.day
	for i in c.town.people.size():
		folk.append(newcomer(i,c,false))

func home(i:int, c) -> Array:
	var n: int=c.town.level("House")
	if n==0:
		return [FIRE+Vector2(70*cos(i*1.3),34*sin(i*1.3)),"s1"]
	var k:=i%mini(n,1+homes.size())
	return [plots.House[0],plots.House[1]] if k==0 else homes[k-1]

func newcomer(i:int, c, walking:bool) -> Dictionary:
	var h:=home(i,c)
	return {"at":Vector2(1280,1735)+Vector2(i%3*24-24,0) if walking else h[0]+Vector2(rng.randf_range(-70,70),30),"path":PackedVector2Array(),"pose":"Idle","wait":0.0 if walking else rng.randf()*3,"face":1.0,"inside":false,"tool":"","carry":"","mood":"","key":"","name":c.town.people[i].name,"goal":""}

func route(from:Vector2, to:Vector2) -> PackedVector2Array:
	if from.distance_to(to)<300:
		return PackedVector2Array([to])
	var a:=graph.get_closest_point(from)
	var b:=graph.get_closest_point(to)
	var out:=graph.get_point_path(a,b)
	# Do not walk back to a crossing that is already behind you.
	if out.size()>1 and Geometry2D.get_closest_point_to_segment(from,out[0],out[1]).distance_to(from)<90:
		out.remove_at(0)
	for i in out.size():
		out[i]+=Vector2(rng.randf_range(-17,17),rng.randf_range(-12,12))
	out.append(to)
	return out

func door(kind:String) -> Vector2:
	return plots[kind][0]+Vector2(0,26)

func built(kind:String, c) -> bool:
	return c.town.level(kind)>0

## One small errand: where to go, what to do there, for how long, with what in hand.
func errand(i:int, p:Dictionary, c) -> Dictionary:
	var out:={"to":Vector2.ZERO,"pose":"Idle","time":rng.randf_range(2.5,5.5),"tool":"","carry":"","inside":false}
	match p.activity:
		"Sleeping","Recovering":
			out.to=home(i,c)[0]+Vector2(0,14)
			out.inside=built("House",c)
			out.pose="Sleeping"
			out.time=4.0
		"Eating":
			var spots: Array=[]
			if built("Tavern",c): spots.append(door("Tavern"))
			if built("Bakery",c): spots.append(door("Bakery"))
			out.to=(spots[i%spots.size()] if spots else FIRE)+Vector2(62*cos(i*1.7),26+20*sin(i*1.7))
			out.pose="Eating"
			out.carry="bread"
		"Socializing":
			var spot:=Vector2(1280,930) if c.town.level("Market")+c.town.level("Town hall")>0 else FIRE
			if i%3==2 and built("Tavern",c): spot=door("Tavern")+Vector2(0,34)
			var pair:=i/2
			out.to=spot+Vector2(130*cos(pair*2.1)+(-27 if i%2 else 27),30+62*sin(pair*2.1))
			out.pose="Talking"
			out.time=rng.randf_range(6,11)
		"Studying":
			out.to=door("School")+Vector2(rng.randf_range(-70,70),rng.randf_range(4,34))
			out.pose="Reading"
		"Playing":
			out.to=Vector2(1280,960)+Vector2(rng.randf_range(-230,230),rng.randf_range(-70,150))
			out.pose="Playing"
			out.time=rng.randf_range(0.6,2.0)
		_:
			work(i,p,c,out)
	return out

func work(i:int, p:Dictionary, c, out:Dictionary):
	var job: String=p.job
	# A building going up draws a crowd with hammers.
	if c.town.projects.size()>0 and (job in ["Builder","Settler"] or i%3==0):
		var spot:=plot_of(c.town.projects[i%c.town.projects.size()].kind,c)
		out.to=spot+Vector2(rng.randf_range(-92,92),rng.randf_range(6,30))
		out.pose="Working"
		out.tool="hammer"
		return
	var place: String=WORKPLACE.get(job,"")
	if job=="Miner" and not built("Mine",c): place="Quarry"
	if job=="Scholar" and not built("Library",c): place="School"
	if job=="Baker" and not built("Bakery",c): place="House"
	out.tool=TOOL.get(job,"")
	out.pose="Working"
	if job=="Farmer" and built("Farm",c):
		if rng.randf()<0.72:
			out.to=FIELD.position+Vector2(rng.randf()*FIELD.size.x,20+rng.randf()*(FIELD.size.y-20))
		else:
			out.to=door("Mill" if built("Mill",c) else "Farm")
			out.carry="wheat"
			out.tool=""
			out.pose="Idle"
		return
	if job in ["Lumberjack","Settler","Builder"] or (place!="" and not built(place,c) and i%3==1):
		if rng.randf()<0.7:
			var t:=grove(i)
			out.to=t+Vector2((-46 if i%2 else 46),9+i%3*9)
			out.tool="axe"
		else:
			out.to=door("Sawmill" if built("Sawmill",c) else "House")
			out.carry="logs"
			out.tool=""
			out.pose="Idle"
			out.time=1.6
		return
	if place=="" or not built(place,c):
		if i%5==0:
			out.to=GATHER.stone+Vector2(rng.randf_range(-82,-50) if i%2 else rng.randf_range(50,82),rng.randf_range(0,30))
			out.tool="pick"
		else:
			var bushes:=trees.filter(func(t):return t[1] in ["apple","bush","flowers"] and t[0].x<2100 and t[0].y>300 and t[0].y<1650)
			out.to=(bushes[rng.randi_range(0,bushes.size()-1)][0] if bushes else GATHER.food)+Vector2(36 if i%2 else -36,14)
			out.tool="basket"
		return
	out.to=door(place)+Vector2(rng.randf_range(-78,78),rng.randf_range(0,24))
	var walk_on:=rng.randf()
	match job:
		"Baker":
			if walk_on<0.3 and built("Mill",c):
				out.to=door("Mill")
				out.carry="sack"
				out.pose="Idle"
			elif walk_on<0.55 and built("Market",c):
				out.to=door("Market")
				out.carry="bread"
				out.pose="Talking"
			else:
				out.inside=true
		"Merchant":
			out.pose="Talking"
			out.tool=""
			if walk_on<0.25:
				out.to=nodes.gate
				out.carry="sack"
		"Scholar":
			out.pose="Reading"
			out.inside=walk_on<0.4
		"Wizard":
			out.pose="Casting"
		"Knight":
			out.to=[nodes.plaza,nodes.gate,nodes.keep,nodes.w3,nodes.e2][rng.randi_range(0,4)]
			out.pose="Idle"
		"Healer":
			if walk_on<0.5:
				out.to=Vector2(rng.randf_range(1420,1800),rng.randf_range(1090,1170))
		"Miner":
			out.inside=walk_on<0.35
			if walk_on>0.75:
				out.carry="stone"
				out.to=door("Warehouse" if built("Warehouse",c) else place)

func grove(i:int) -> Vector2:
	var wood: Array=[]
	for t in trees:
		if t[3]=="" and t[1] in ["oak","pine"] and t[0].x>90 and t[0].y>280 and t[0].y<1650 and t[0].x<2100:
			wood.append(t[0])
	return wood[(i*7+int(time/16)*3)%wood.size()] if wood else GATHER.wood

func plot_of(kind:String, _c=null) -> Vector2:
	return plots[kind][0]

func tick(dt:float, c, speed:float, talking:int, ruler:Vector2):
	time+=dt
	var people: Array=c.town.people
	# The list follows the town: somebody died or moved, somebody new is on the road.
	for i in range(folk.size()-1,-1,-1):
		if i>=people.size() or folk[i].name!=people[i].name:
			folk.remove_at(i)
	while folk.size()<people.size():
		folk.append(newcomer(folk.size(),c,time>1.0))
	for i in folk.size():
		var f: Dictionary=folk[i]
		var p: Dictionary=people[i]
		if i==talking:
			f.pose="Talking" if fmod(time,3.0)<1.6 else "Listening"
			f.inside=false
			f.face=signf(ruler.x-f.at.x)
			f.tool=""
			f.path=PackedVector2Array()
			f.wait=1.5
			continue
		if f.key!=p.activity:
			f.key=p.activity
			f.wait=minf(f.wait,rng.randf()*1.6)
		if f.path.size()>0:
			var to: Vector2=f.path[0]
			var pace: float=(118.0 if p.activity=="Playing" else 74.0+i%5*6)*clampf(speed,1.0,3.0)
			if absf(to.x-f.at.x)>3:
				f.face=signf(to.x-f.at.x)
			f.at=f.at.move_toward(to,pace*dt)
			f.pose="Running" if p.activity=="Playing" or speed>3 else "Walking"
			f.inside=false
			if f.at.distance_to(to)<3:
				f.path.remove_at(0)
				if f.path.is_empty():
					var e: Dictionary=f.next
					f.pose=e.pose
					f.wait=e.time/clampf(speed,1.0,2.5)
					f.tool=e.tool
					f.inside=e.inside
					if e.carry in ["logs","wheat","sack","stone"]:
						f.carry=""
					if e.pose=="Talking":
						f.face=1.0 if i%2 else -1.0
		else:
			f.wait-=dt
			if f.wait<=0:
				var e:=errand(i,p,c)
				if f.inside and e.inside and f.at.distance_to(e.to)<120:
					f.wait=e.time
					continue
				f.next=e
				f.path=route(f.at,e.to.clamp(Vector2(40,120),SIZE-Vector2(40,20)))
				f.carry=e.carry
				f.tool=""
	animals(dt,c,ruler)
	chatter(dt,c,talking,speed)

## Animals live where they belong: cattle inside the fence, hens by the barn, rabbits and deer at the wood's edge.
func animals(dt:float, c, ruler:Vector2):
	var want: Array=[]
	if built("Farm",c):
		want.append_array([["cow",PASTURE,25,66],["cow",PASTURE,25,64],["sheep",PASTURE,26,52],["sheep",PASTURE,26,50],["lamb",PASTURE,26,34]])
		for i in 4: want.append(["hen%d"%i,Rect2(470,1262,150,36),27,34])
	if built("Stables",c): want.append(["horse",Rect2(720,1272,140,26),24,86])
	if built("House",c): want.append(["cat",Rect2(980,1248,150,30),3,36])
	want.append_array([["rabbit0",Rect2(130,1590,240,90),30,34],["rabbit1",Rect2(1580,1010,250,120),30,32],["rabbit2",Rect2(700,250,320,130),30,34],["deer",Rect2(160,220,300,170),28,84],["doe",Rect2(1650,180,330,150),28,72]])
	if beasts.size()!=want.size():
		var old:={}
		for b in beasts: old[b.id]=b
		beasts.clear()
		for w in want:
			beasts.append(old.get(w[0],{"id":w[0],"pen":w[1],"art":w[2],"size":w[3],"at":w[1].position+Vector2(rng.randf()*w[1].size.x,rng.randf()*w[1].size.y),"to":w[1].get_center(),"wait":rng.randf()*5,"face":1.0,"pose":"Idle"}))
	for b in beasts:
		var shy: bool=b.art in [28,30]
		if shy and b.at.distance_to(ruler)<150 and b.pose!="Running":
			b.to=(b.at+(b.at-ruler).normalized()*300).clamp(b.pen.position-Vector2(40,40),b.pen.end+Vector2(40,40))
			b.pose="Running"
			b.wait=0
		if b.wait>0:
			b.wait-=dt
			b.pose="Eating" if b.art!=3 and fmod(b.wait,4.0)<2.4 else "Idle"
			if b.wait<=0:
				b.to=b.pen.position+Vector2(rng.randf()*b.pen.size.x,rng.randf()*b.pen.size.y)
		else:
			if b.pose!="Running": b.pose="Walking"
			if absf(b.to.x-b.at.x)>2: b.face=signf(b.to.x-b.at.x)
			b.at=b.at.move_toward(b.to,dt*(230 if b.pose=="Running" else 30))
			if b.at.distance_to(b.to)<2:
				b.wait=rng.randf_range(2,9)
				b.pose="Idle"

## Neighbours who meet, talk. One says something true, the other answers.
func chatter(dt:float, c, talking:int, speed:float):
	for i in range(talks.size()-1,-1,-1):
		talks[i].age+=dt
		if talks[i].age>talks[i].life or talks[i].who>=folk.size():
			talks.remove_at(i)
	talk_wait-=dt
	if talk_wait>0 or folk.is_empty() or talking>=0 or speed>4:
		return
	talk_wait=rng.randf_range(2.6,5.0)
	var i:=rng.randi_range(0,folk.size()-1)
	var f: Dictionary=folk[i]
	if f.inside or talks.any(func(t):return t.who==i):
		return
	var line: String=""
	for n in 6:
		var all:=Voices.lines(c.town.people[i],c)
		var pick: String=all[rng.randi_range(0,all.size()-1)]
		if pick.length()<58:
			line=Talk.tidy(pick,c)
			break
	if line=="":
		return
	talks.append({"who":i,"text":line,"age":0.0,"life":3.4+line.length()*0.035})
	for j in folk.size():
		if j!=i and not folk[j].inside and folk[j].at.distance_to(f.at)<130:
			f.face=signf(folk[j].at.x-f.at.x)
			if folk[j].path.is_empty(): folk[j].face=-f.face
			talks.append({"who":j,"text":Talk.REPLIES[rng.randi_range(0,Talk.REPLIES.size()-1)],"age":-3.0-line.length()*0.02,"life":2.6})
			break
