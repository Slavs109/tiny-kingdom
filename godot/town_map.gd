extends RefCounted
## The valley from above. Roads, doorsteps and trees; and what each person is doing about it right now.
const SIZE:=Vector2(2560,1760)
const Voices=preload("res://voices.gd")
const Talk=preload("res://talk.gd")
const WORKPLACE={"Baker":"Bakery","Innkeeper":"Tavern","Smith":"Forge","Healer":"Hospital","Merchant":"Market","Scholar":"Library","Farmer":"Farm","Lumberjack":"Sawmill","Miner":"Mine","Knight":"Barracks","Wizard":"Mage tower"}
const TOOL={"Baker":"sack","Innkeeper":"broom","Smith":"hammer","Healer":"basket","Merchant":"sack","Scholar":"","Farmer":"hoe","Lumberjack":"axe","Miner":"pick","Builder":"hammer","Settler":"axe","Wizard":"staff","Knight":""}
const GATHER={"wood":Vector2(935,1085),"stone":Vector2(1350,1140),"food":Vector2(1618,1085)}
const FIRE:=Vector2(1175,1125)
const FIELD:=Rect2(48,1046,294,252)
const PASTURE:=Rect2(130,1375,200,140)
const MEADOW:=Rect2(74,1604,300,92)      # the second paddock, from farm level 2
const PEN2:=Rect2(48,1562,352,152)
const BOARD:=Vector2(1108,1018)          # the notice board, by the square
const CART:=Vector2(1440,1016)           # where caravans pull up
## Everything is measured against a grown villager: 64 on the map, about 1.7 metres.
const ADULT:=64.0
const HOUSE:={"Castle":390.0,"Bridge":310.0,"Port":270.0,"Gate":270.0,"Town hall":285.0,"Church":280.0,"Wall":200.0,"Watchtower":230.0,"Mill":262.0}
const PEN:=Rect2(104,1331,251,202)
const GATE_Y:=Vector2(1405,1475)
const DECK:=Vector2(895,972)
const CELL:=20
var grid:=AStarGrid2D.new()
var lanes:={}
var buckets:={}
var signature:=""
var cleared:={}               # trees that had to go for a great work
const Wonders=preload("res://wonders.gd")
var bridge:=false
var wide:=false             # the second paddock is fenced
var plots:={}
var homes: Array=[]
var nodes:={}
var graph:=AStar2D.new()
var ids:={}
var trees: Array=[]
var folk: Array=[]
var beasts: Array=[]
var pack:=""
var talks: Array=[]
var lately: Array=[]
var talk_wait:=2.0
var held:=-1                # somebody is in the hand from above
var pairs: Array=[]         # who just talked, and how it went: read by the stage
var rng:=RandomNumberGenerator.new()
var time:=0.0

var original_plots:={}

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
	original_plots=plots.duplicate(true)
	for h in d.homes:
		homes.append([Vector2(h[0],h[1]),h[2]])
	plant()
	grid.region=Rect2i(0,0,int(SIZE.x)/CELL,int(SIZE.y)/CELL)
	grid.cell_size=Vector2(CELL,CELL)
	grid.offset=Vector2(CELL,CELL)*0.5
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id:=Vector2i(x,y)
			if road_near(grid.get_point_position(id),30):
				lanes[id]=true
			else:
				grid.set_point_weight_scale(id,2.3)      # people keep to the road when there is one

func house_size(kind:String, rank:int) -> float:
	if kind=="Bridge": return HOUSE.get(kind,256.0)+4      # it has to meet both banks
	return HOUSE.get(kind,256.0)*[0.88,0.88,0.95,1.0,1.03,1.07,1.10,1.12,1.14][clampi(rank,0,8)]

## ---- what is solid

## Called often; only does work when something was built.
func settle(c):
	var works: Array=Wonders.pieces(c)
	var now: String=str(c.town.buildings)+str(c.town.projects.map(func(q):return q.kind))+str(works.size())
	if now==signature:
		return
	signature=now
	bridge=c.town.level("Bridge")>0
	wide=c.town.level("Farm")>1
	buckets.clear()
	var solid: Array=[]                      # [centre, half size, round?]
	var up: Array=c.town.projects.map(func(q):return q.kind)
	for kind in plots:
		if kind=="Bridge" or (c.town.level(kind)==0 and not kind in up):
			continue
		var at: Vector2=plots[kind][0]
		var w:=house_size(kind,c.town.level(kind))
		if kind=="Gate":                     # two towers, and a way through
			for side in [-1,1]:
				solid.append([at+Vector2(side*w*0.33,-20),Vector2(w*0.13,20),false])
		elif kind=="Watchtower":
			solid.append([at+Vector2(0,-22),Vector2(w*0.22,22),false])
		else:
			solid.append([at+Vector2(0,-w*0.13),Vector2(w*0.39,w*0.13),false])
	for i in mini(homes.size(),c.town.level("House")-1):
		solid.append([homes[i][0]+Vector2(0,-30),Vector2(90,30),false])
	cleared.clear()
	for w in works: solid.append([w[2]+Vector2(0,-w[3]*0.10),Vector2(w[3]*(0.40 if w[0]!="Great wall" else 0.5),w[3]*(0.10 if w[0]!="Great wall" else 0.06)),false])
	for t in trees:
		for kind in up+c.town.buildings.keys():
			if not plots.has(kind) or plots[kind][0]==original_plots[kind][0]: continue
			var delta:Vector2=t[0]-plots[kind][0]
			if absf(delta.x)<house_size(kind,8)*0.5 and absf(delta.y)<110:
				cleared[t[0]]=true
				break
		if cleared.has(t[0]): continue
		if not works.is_empty() and Wonders.covers(c,t[0]):
			cleared[t[0]]=true
			continue
		if t[3]!="" and (c.town.buildings.has(t[3]) or t[3] in up):
			continue
		match t[1]:
			"oak","pine","apple": solid.append([t[0]+Vector2(0,-3),Vector2(19,9)*t[2],true])
			"rocks": solid.append([t[0]+Vector2(0,-8),Vector2(52,19)*t[2],true])
			"bush": solid.append([t[0]+Vector2(0,-5),Vector2(30,11)*t[2],true])
	solid.append([GATHER.wood+Vector2(0,-3),Vector2(22,10),true])
	solid.append([GATHER.food+Vector2(0,-3),Vector2(19,9),true])
	solid.append([GATHER.stone+Vector2(0,-10),Vector2(50,20),true])
	solid.append([FIRE,Vector2(27,11),true])
	if c.town.buildings.size()+c.town.projects.size()>=3:
		solid.append([Vector2(1280,944),Vector2(66,31),true])
	if c.town.buildings.size()>0: solid.append([BOARD+Vector2(0,-6),Vector2(46,12),false])
	if c.town.level("Farm")>0:
		for bar_ in fence():
			solid.append([(bar_[0]+bar_[1])*0.5,((bar_[1]-bar_[0])*0.5).abs()+Vector2(4,5),false])
	for s in solid:
		var from:=Vector2i(((s[0]-s[1]-Vector2(20,20))/160).floor())
		var to:=Vector2i(((s[0]+s[1]+Vector2(20,20))/160).floor())
		for x in range(from.x,to.x+1):
			for y in range(from.y,to.y+1):
				var key:=Vector2i(x,y)
				if not buckets.has(key): buckets[key]=[]
				buckets[key].append(s)
	for x in grid.region.size.x:
		for y in grid.region.size.y:
			var id:=Vector2i(x,y)
			var p:=grid.get_point_position(id)
			grid.set_point_solid(id,wet(p) or p.y<110 or hit(p,9.0).size()>0)

## The pasture fence as pieces, with the gate left out.
func fence() -> Array:
	var a:=PEN.position
	var b:=PEN.end
	var out:=[[a,Vector2(b.x,a.y)],[Vector2(a.x,b.y),b],[a,Vector2(a.x,b.y)],[Vector2(b.x,a.y),Vector2(b.x,GATE_Y.x)],[Vector2(b.x,GATE_Y.y),b]]
	if wide:
		a=PEN2.position
		b=PEN2.end
		out.append_array([[a,Vector2(290,a.y)],[Vector2(360,a.y),Vector2(b.x,a.y)],[Vector2(a.x,b.y),b],[a,Vector2(a.x,b.y)],[Vector2(b.x,a.y),b]])
	return out

func wet(p:Vector2) -> bool:
	if absf(p.x-river_x(p.y))>108:
		return false
	return not (bridge and p.y>DECK.x and p.y<DECK.y)

## The bridge is arched: how far above the water somebody on it stands.
func lift(p:Vector2) -> float:
	if not bridge or p.y<DECK.x-12 or p.y>DECK.y+12:
		return 0.0
	return 68.0*sin(PI*clampf((p.x-2140)/304.0,0,1))

## The solid thing at p, if any.
func hit(p:Vector2, r:float) -> Array:
	for s in buckets.get(Vector2i((p/160).floor()),[]):
		var d: Vector2=p-s[0]
		var half: Vector2=s[1]+Vector2(r,r*0.6)
		if s[2]:
			if (d/half).length_squared()<1.0: return s
		elif absf(d.x)<half.x and absf(d.y)<half.y:
			return s
	return []

func solid_at(p:Vector2) -> bool:
	var id:=Vector2i((p/CELL).floor())
	return not grid.is_in_boundsv(id) or grid.is_point_solid(id)

## Pushes a body out of whatever it walked into, along the shortest way, so it slides past corners.
func clear(p:Vector2, r:=11.0) -> Vector2:
	for n in 3:
		var s:=hit(p,r)
		if s.is_empty():
			break
		var d: Vector2=p-s[0]
		var half: Vector2=s[1]+Vector2(r,r*0.6)
		if s[2]:
			var k: Vector2=d/half
			if k.length()<0.01: k=Vector2(0,1)
			p=s[0]+k.normalized()*half*1.002
		else:
			var gx:=half.x-absf(d.x)
			var gy:=half.y-absf(d.y)
			if gx<gy: p.x=s[0].x+(half.x+0.1)*(1.0 if d.x>=0 else -1.0)
			else: p.y=s[0].y+(half.y+0.1)*(1.0 if d.y>=0 else -1.0)
	var bank:=river_x(p.y)
	if absf(p.x-bank)<108:
		if bridge and p.y>DECK.x-30 and p.y<DECK.y+30:
			p.y=clampf(p.y,DECK.x+4,DECK.y-4)      # on the bridge, between the rails
		else:
			p.x=bank+108*(1.0 if p.x>=bank else -1.0)
	return p

## The nearest open ground.
func opening(p:Vector2) -> Vector2:
	p=p.clamp(Vector2(30,130),SIZE-Vector2(30,30))
	if not solid_at(p):
		return p
	var id:=Vector2i((p/CELL).floor())
	for ring in range(1,16):
		var best:=Vector2.INF
		for x in range(-ring,ring+1):
			for y in range(-ring,ring+1):
				if maxi(absi(x),absi(y))==ring:
					var q:=id+Vector2i(x,y)
					if grid.is_in_boundsv(q) and not grid.is_point_solid(q):
						var at:=grid.get_point_position(q)
						if best==Vector2.INF or at.distance_squared_to(p)<best.distance_squared_to(p): best=at
		if best!=Vector2.INF:
			return best
	return p

func open_line(a:Vector2, b:Vector2) -> bool:
	var n:=int(a.distance_to(b)/10)+1
	for i in n+1:
		if solid_at(a.lerp(b,float(i)/n)):
			return false
	return true

## A way round everything solid, along the roads where that is not much longer.
func path(from:Vector2, to:Vector2) -> PackedVector2Array:
	from=opening(from)
	to=opening(to)
	if from.distance_to(to)<170 and open_line(from,to):
		return PackedVector2Array([to])
	var raw:=grid.get_point_path(Vector2i((from/CELL).floor()),Vector2i((to/CELL).floor()),true)
	if raw.size()<2:
		return PackedVector2Array([from])
	var out:=PackedVector2Array()
	var last:=from
	var i:=1
	while i<raw.size()-1:
		# Cut a corner only where nothing solid is in the way and the road is not being left for it.
		var far:=i
		var lane: bool=lanes.has(Vector2i((raw[i]/CELL).floor()))
		while far+1<raw.size() and far-i<14 and lanes.has(Vector2i((raw[far+1]/CELL).floor()))==lane and open_line(last,raw[far+1]):
			far+=1
		last=raw[far]
		out.append(last)
		i=far+1
	if grid.get_point_position(Vector2i((to/CELL).floor())).distance_to(raw[-1])<2:
		if out.size()>0 and open_line(out[out.size()-2] if out.size()>1 else from,to) and out[-1].distance_to(to)<60:
			out.remove_at(out.size()-1)
		out.append(to)
	elif out.is_empty() or out[-1]!=raw[-1]:
		out.append(raw[-1])
	return out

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
	return FIRE.distance_to(p)<90 or FIELD.grow(40).has_point(p) or PASTURE.grow(40).has_point(p) or PEN2.grow(24).has_point(p) or BOARD.distance_to(p)<90

func crowded(p:Vector2, gap:float) -> bool:
	for t in trees:
		if t[0].distance_squared_to(p)<gap*gap:
			return true
	return false

## Fixed infrastructure must meet the bridge, riverbank or city wall.
func movable(kind:String) -> bool:
	return plots.has(kind) and kind not in ["Bridge","Gate","Wall","Port","Watchtower"]

func fits_site(kind:String, at:Vector2) -> bool:
	if not movable(kind) or not at.is_finite(): return false
	if at==original_plots[kind][0]: return true
	var half:=house_size(kind,8)*0.42
	if at.y<300 or at.y>1570 or at.x<half+26 or at.x+half>river_x(at.y)-130: return false
	if at.x-half<410 and at.y>1010: return false
	for k in plots:
		if k==kind: continue
		for other in [plots[k][0],original_plots[k][0]]:
			if absf(at.x-other.x)<half+house_size(k,8)*0.42 and absf(at.y-other.y)<152: return false
	for home_ in homes:
		if absf(at.x-home_[0].x)<half+96 and absf(at.y-home_[0].y)<150: return false
	for site in Wonders.PLACE.values():
		if absf(at.x-site[0].x)<half+site[1]*0.46 and absf(at.y-site[0].y)<160: return false
	for spot in GATHER.values()+[BOARD,CART,FIRE]:
		if absf(at.x-spot.x)<half+60 and absf(at.y-spot.y)<110: return false
	for dx in range(-int(half),int(half)+1,24):
		for dy in [-80,-44,-8]:
			var probe:=at+Vector2(dx,dy)
			if wet(probe) or road_near(probe,24): return false
	return true

func relocate(c, kind:String, at:Vector2) -> bool:
	if c.world.mode=="Observer" or c.world.place!=0 or c.battle.active or not fits_site(kind,at): return false
	if c.town.projects.any(func(q):return q.kind==kind): return false
	if not c.world.get("sites") is Dictionary: c.world["sites"]={}
	c.world.sites[kind]=at
	reset(c)
	return true

func reset(c):
	plots=original_plots.duplicate(true)
	if c.world.get("sites") is Dictionary:
		for k in c.world.sites:
			var at=c.world.sites[k]
			if k is String and at is Vector2 and fits_site(k,at): plots[k][0]=at
	folk.clear()
	beasts.clear()
	talks.clear()
	time=0
	pack=""              # or the same herd, opened twice, would never be let out again
	signature=""
	settle(c)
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
	return {"at":opening(Vector2(1280,1735)+Vector2(i%3*24-24,0) if walking else h[0]+Vector2(rng.randf_range(-70,70),30)),"path":PackedVector2Array(),"pose":"Idle","wait":0.0 if walking else rng.randf()*3,"face":1.0,"inside":false,"place":"","tool":"","carry":"","mood":"","key":"","name":c.town.people[i].name,"goal":"","hold":"","bag":"","gest":"","gest_t":0.0,"speed":0.0,"met":0.0,"heart":0.0}

func route(from:Vector2, to:Vector2) -> PackedVector2Array:
	return path(from,to+Vector2(rng.randf_range(-6,6),rng.randf_range(-4,4)))

func door(kind:String) -> Vector2:
	if kind=="Bridge": return Vector2(2120,935)     # the near end, on dry land
	return plots[kind][0]+Vector2(0,26)

func built(kind:String, c) -> bool:
	return c.town.level(kind)>0

## One small errand: where to go, what to do there, for how long, with what in hand.
func errand(i:int, p:Dictionary, c) -> Dictionary:
	# carry: in the arms on the way. tool: in the hand once there. way: in the hand on the way. face: where to look.
	var out:={"to":Vector2.ZERO,"pose":"Idle","time":rng.randf_range(2.5,5.5),"tool":"","carry":"","way":"","inside":false,"look":Vector2.ZERO}
	var kid: bool=p.age<16
	var call: Dictionary=c.Moments.calls(c,i,p,rng)
	if not call.is_empty():
		if call.has("home"): call.to=home(i,c)[0]+Vector2(0,14)
		return call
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
			var by_fire: bool=spots.is_empty() or i%4==0
			var hub: Vector2=FIRE if by_fire else spots[i%spots.size()]
			out.to=hub+(Vector2(74*cos(i*1.7),12+30*sin(i*1.7)) if by_fire else Vector2(62*cos(i*1.7),26+20*sin(i*1.7)))
			out.pose="Sitting" if by_fire else "Eating"
			out.look=hub
			out.time=rng.randf_range(6,12)
			out.tool=["bread","mug","bread","apples"][(i+int(time/40))%4]
		"Socializing":
			var sights: Array=Wonders.pieces(c).filter(func(w):return w[1]==3 and w[0]!="Great wall")
			if sights and beloved(p,c)<0 and rng.randf()<0.22:        # an evening stroll, to look up at it
				var sight: Array=sights[rng.randi_range(0,sights.size()-1)]
				out.to=sight[2]+Vector2(rng.randf_range(-0.42,0.42)*sight[3],rng.randf_range(22,54))
				out.look=sight[2]-Vector2(0,80)
				out.pose="Celebrating" if rng.randf()<0.25 else "Idle"
				out.time=rng.randf_range(5,10)
				return out
			var spot:=Vector2(1280,930) if c.town.level("Market")+c.town.level("Town hall")>0 else FIRE
			if i%3==2 and built("Tavern",c): spot=door("Tavern")+Vector2(0,34)
			var pair:=i/2
			var with: int=beloved(p,c)
			var turn: int=mini(i,with)*2+3 if with>=0 else pair
			var left: bool=i<with if with>=0 else i%2==1
			var ring:=Vector2(140*cos(turn*2.1),34+66*sin(turn*2.1))
			out.to=spot+ring+Vector2(-19 if left else 19,0)*(0.75 if with>=0 else 1.0)
			out.look=spot+ring
			var fun:=rng.randf()
			out.pose="Talking"
			if spot==FIRE or fun<0.22:
				out.to=FIRE+Vector2(86*cos(turn*1.9)+(-17 if left else 17),14+34*sin(turn*1.9))
				out.look=FIRE
				out.pose="Sitting"
			elif fun<0.40 and built("Tavern",c): out.pose="Dancing"
			elif with>=0 and fun<0.62: out.pose="Embrace"
			out.time=rng.randf_range(7,13)
			out.tool="" if out.pose in ["Dancing","Embrace"] else (["ball","flowers","stick",""][rng.randi_range(0,3)] if kid else ["mug","","","mug" if built("Tavern",c) else "","apples","flowers"][rng.randi_range(0,5)])
		"Learning":
			var with: Dictionary={}
			for q in folk:
				if q.name==p.get("master",""): with=q
			var place: String=WORKPLACE.get(p.get("trade",""),"")
			if with and not with.inside: out.to=with.at+Vector2(-34 if i%2 else 34,10)
			elif place!="" and built(place,c): out.to=door(place)+Vector2(rng.randf_range(-50,50),18)
			else: out.to=GATHER.wood+Vector2(70,20)
			out.pose="Working"
			out.tool=TOOL.get(p.get("trade",""),"")
			out.time=rng.randf_range(4,8)
			out.inside=place!="" and built(place,c) and rng.randf()<0.4
			out["place"]=place
		"Studying":
			out["place"]="School"
			out.inside=built("School",c) and rng.randf()<0.75
			out.to=door("School")+Vector2(rng.randf_range(-70,70),rng.randf_range(4,34))
			out.pose="Reading"
			out.tool="book"
			out.way="book"
		"Playing":
			out.to=Vector2(1280,960)+Vector2(rng.randf_range(-230,230),rng.randf_range(-70,150))
			out.pose="Playing"
			out.time=rng.randf_range(0.6,2.0)
			out.way=["","ball","stick","flowers",""][(i+int(time/30))%5]
			out.tool=out.way
			if rng.randf()<0.25: out.pose="Dancing"; out.time=2.6
		_:
			if p.job=="Knight" or p.get("watch",false):
				patrol(i,c,out)
				return out
			work(i,p,c,out)
			if out.tool!="" and out.carry=="" and out.way=="": out.way=out.tool       # tools go along to work
	if p.age>=66 and out.way=="" and out.carry=="": out.way="stick"
	return out

## The index of the person this one shares a life with, or -1.
func beloved(p:Dictionary, c) -> int:
	if not p.has("partner"): return -1
	for j in c.town.people.size():
		if c.town.people[j].name==p.partner: return j
	return -1

## The guard goes from post to post, by day and by night, and looks around at each.
func patrol(i:int, _c, out:Dictionary):
	var posts:=["plaza","gate","w3","e2","n1","mid","l1","l4","u3","u5","keep","w1"]
	out.to=nodes[posts[(i*5+int(time/18))%posts.size()]]+Vector2(rng.randf_range(-16,16),10)
	out.pose="Idle"
	out.time=rng.randf_range(2,4)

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
			out.to=t+Vector2((-36 if i%2 else 36),8+i%3*7)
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
	out["place"]=place
	if rng.randf()<0.5: out.inside=true
	var walk_on:=rng.randf()
	match job:
		"Baker":
			if walk_on<0.3 and built("Mill",c):
				out.to=door("Mill")
				out.carry="sack"
				out.inside=false
				out.pose="Idle"
			elif walk_on<0.55 and built("Market",c):
				out.to=door("Market")
				out.carry="bread"
				out.inside=false
				out.pose="Waving"
			else:
				out.inside=true
		"Merchant":
			out.pose="Talking"
			out.tool=["purse","","apples"][rng.randi_range(0,2)]
			out.way="purse"
			if walk_on<0.25:
				out.to=nodes.gate
				out.carry="sack"
				out.inside=false
		"Scholar":
			out.pose="Reading"
			out.tool="book"
			out.inside=walk_on<0.4
		"Wizard":
			out.pose="Casting"
		"Healer":
			if walk_on<0.5:
				out.to=Vector2(rng.randf_range(1420,1800),rng.randf_range(1090,1170))
				out.inside=false
				out.tool="flowers"
				out.way="basket"
		"Miner":
			out.inside=walk_on<0.35
			if walk_on>0.75:
				out.carry="stone"
				out.inside=false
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
	settle(c)
	var people: Array=c.town.people
	var special: String=c.Moments.kind(c)
	# The list follows the town: somebody died or moved, somebody new is on the road.
	for i in range(folk.size()-1,-1,-1):
		if i>=people.size() or folk[i].name!=people[i].name:
			folk.remove_at(i)
	while folk.size()<people.size():
		folk.append(newcomer(folk.size(),c,time>1.0))
	for i in folk.size():
		var f: Dictionary=folk[i]
		var p: Dictionary=people[i]
		f.gest_t-=dt
		f.met-=dt
		f.heart=maxf(0.0,f.heart-dt*0.5)
		if f.gest_t<=0: f.gest=""
		var light: bool=c.town.hour>=20 or c.town.hour<6
		if i==talking:
			f.pose="Talking" if fmod(time,3.0)<1.6 else "Listening"
			f.inside=false
			if ruler.x>-9000: f.face=signf(ruler.x-f.at.x)
			f.path=PackedVector2Array()
			f.wait=1.5
			f.speed=0.0
			f.tool=f.tool if f.tool in ["mug","book","flowers","apples","purse","bread"] else ""
			f.hold=f.tool
			continue
		var about: String=p.activity+special
		if f.key!=about:
			f.key=about
			f.wait=minf(f.wait,rng.randf()*1.6)
		if f.path.size()>0:
			var to: Vector2=f.path[0]
			# Everybody has a pace of their own, starts and stops gently, and strolls rather than marches.
			var own:=0.86+0.30*float(absi(hash(f.name))%10)/9.0
			var top: float=(92.0 if p.activity=="Playing" else (44.0 if p.age>=58 else 58.0))*own*clampf(speed,1.0,3.0)
			var left: float=f.at.distance_to(to) if f.path.size()==1 else 999.0
			var goal: float=minf(top,10.0+left*2.4)*(0.25 if f.gest!="" else 1.0)
			f.speed+=(goal-f.speed)*(1.0-exp(-dt*(3.4 if goal>f.speed else 7.0)))
			if absf(to.x-f.at.x)>6:
				f.face=signf(to.x-f.at.x)
			f.at=f.at.move_toward(to,f.speed*dt)
			f.pose="Running" if p.activity=="Playing" or speed>3 else "Walking"
			f.inside=false
			f.hold=f.carry if f.carry!="" else (f.next.get("way","") if f.next is Dictionary else "")
			if f.hold in ["","stick","flowers","purse"]:
				if c.town.weather in ["Rain","Thunder"] and p.age>=8: f.hold="umbrella"
				elif light and i%3!=1: f.hold="lantern"
			if f.at.distance_to(to)<(9.0 if f.path.size()>1 else 2.5):      # round the corner rather than onto it
				f.path.remove_at(0)
				if f.path.is_empty():
					var e: Dictionary=f.next
					f.pose=e.pose
					f.speed=0.0
					f.wait=e.time/clampf(speed,1.0,2.5)
					f.tool=e.tool
					f.inside=e.inside
					f.place=e.get("place","") if e.inside else ""
					if e.carry in ["logs","wheat","sack","stone"]:
						f.carry=""
					if e.look!=Vector2.ZERO and absf(e.look.x-f.at.x)>4:
						f.face=signf(e.look.x-f.at.x)
					elif e.pose=="Talking":
						f.face=1.0 if i%2 else -1.0
					if e.pose=="Embrace": f.heart=1.0
		else:
			f.wait-=dt
			f.hold=f.carry if f.carry!="" else f.tool
			if f.hold=="" and c.town.weather in ["Rain","Thunder"] and f.pose in ["Talking","Idle"] and p.age>=8: f.hold="umbrella"
			if f.pose=="Embrace" and rng.randf()<dt*0.25: f.heart=1.0
			if f.wait<=0:
				var e:=errand(i,p,c)
				if f.inside and e.inside and f.at.distance_to(e.to)<120:
					f.wait=e.time
					continue
				f.next=e
				f.path=route(f.at,e.to.clamp(Vector2(40,120),SIZE-Vector2(40,20)))
				f.carry=e.carry
				f.tool=""
	if held>=0 and held<folk.size():
		folk[held].path=PackedVector2Array()
		folk[held].wait=1.2
		folk[held].pose="Celebrating"
		folk[held].inside=false
	turn_+=1
	if turn_%8==0: greetings(c,talking,ruler)
	elbow_room(minf(dt*3.0,maxf(dt,0.1)),talking,ruler)
	animals(dt,c,ruler)
	chatter(dt,c,talking,speed)

## People who pass each other lift a hand. So do people who like you, when you walk by.
func greetings(c, talking:int, ruler:Vector2):
	for i in folk.size():
		var f: Dictionary=folk[i]
		if f.inside or i==talking or f.met>0 or f.pose in ["Sleeping","Embrace","Dancing"]:
			continue
		if f.at.distance_to(ruler)<96 and c.town.people[i].trust>=55:
			f.met=rng.randf_range(14,26)
			f.gest="Waving"
			f.gest_t=1.3
			if absf(ruler.x-f.at.x)>4: f.face=signf(ruler.x-f.at.x)
			if c.world.get("love",{}) is Dictionary and c.world.get("love",{}).get("with","")==f.name: f.heart=1.0
			continue
		if f.path.is_empty(): continue
		for j in folk.size():
			var g: Dictionary=folk[j]
			if j!=i and not g.inside and g.met<=0 and g.path.size()>0 and f.at.distance_to(g.at)<62 and signf(g.at.x-f.at.x)==f.face:
				for one in [f,g]:
					one.met=rng.randf_range(16,34)
					one.gest="Waving"
					one.gest_t=1.0
				g.face=-f.face
				break

## Nobody stands inside anybody else, and people step aside for the ruler.
## A third of them at a time, each with three times the push.
var turn_:=0
func elbow_room(dt:float, talking:int, ruler:Vector2):
	var spots:=PackedVector2Array()
	spots.resize(folk.size())
	for i in folk.size(): spots[i]=folk[i].at if not folk[i].inside else Vector2(-99999,i*500.0)
	for i in range(turn_%3,folk.size(),3):
		var f: Dictionary=folk[i]
		if f.inside or i==talking:
			continue
		var push:=Vector2.ZERO
		var here:=spots[i]
		for j in spots.size():
			var gap:=here-spots[j]
			if j!=i and absf(gap.x)<34.0 and absf(gap.y)<34.0:
				push+=away(gap,34.0 if not (f.pose in ["Embrace","Sitting"] and folk[j].pose==f.pose) else 18.0,i-j)
		push+=away(f.at-ruler,36.0,1)*1.6
		if push!=Vector2.ZERO:
			var to: Vector2=f.at+push.limit_length(1.5)*dt*46
			if not solid_at(to):
				f.at=to

func away(gap:Vector2, room:float, tie:int) -> Vector2:
	gap.y*=2.0
	var d:=gap.length()
	if d>=room:
		return Vector2.ZERO
	if d<1.0:
		gap=Vector2(1.0 if tie>0 else -1.0,0.3)
	var v:=gap.normalized()*(1.0-d/room)
	return Vector2(v.x,v.y*0.5)*2.0

## Animals live where they belong: cattle inside the fence, hens by the barn, rabbits and deer at the wood's edge.
func animals(dt:float, c, ruler:Vector2):
	var want: Array=[]
	for a in c.Estate.st(c).herd:
		var k: Array=c.Estate.KINDS[a.kind]
		var pen: Rect2=Rect2(400,1284,290,40) if a.kind=="hen" else (MEADOW if a.pen==1 and wide else PASTURE)
		want.append(["a%d"%a.id,pen,k[5],k[6]*c.Estate.size(a)])
	if built("Stables",c): want.append(["horse",Rect2(720,1276,140,26),24,108])
	if built("House",c): want.append(["cat",Rect2(980,1256,150,30),3,26])
	want.append_array([["rabbit0",Rect2(420,1600,240,90),30,21],["rabbit1",Rect2(1580,1120,250,60),30,20],["rabbit2",Rect2(700,250,320,130),30,21],["deer",Rect2(160,220,300,170),28,98],["doe",Rect2(1650,180,330,150),28,82]])
	var key:=""
	for w in want: key+=w[0]+"|"+str(w[1].position.y)+";"
	if key!=pack:
		pack=key
		var old:={}
		for b in beasts: old[b.id]=b
		beasts.clear()
		for w in want:
			var b: Dictionary=old.get(w[0],{"id":w[0],"art":w[2],"at":w[1].position+Vector2(rng.randf()*w[1].size.x,rng.randf()*w[1].size.y),"to":w[1].get_center(),"wait":rng.randf()*5,"face":1.0,"pose":"Idle"})
			if b.get("pen",w[1])!=w[1]: b.wait=0.1
			b["pen"]=w[1]
			beasts.append(b)
	for n in want.size(): beasts[n]["size"]=want[n][3]
	var night: bool=c.town.hour>=21 or c.town.hour<5
	for b in beasts:
		var shy: bool=b.art in [28,30]
		if shy and b.at.distance_to(ruler)<150 and b.pose!="Running":
			b.to=(b.at+(b.at-ruler).normalized()*300).clamp(b.pen.position-Vector2(40,40),b.pen.end+Vector2(40,40))
			b.pose="Running"
			b.wait=0
		if night and not shy and b.id.begins_with("a") and b.wait<=0 and b.at.distance_to(b.to)<3: b.wait=6
		if b.wait>0:
			b.wait-=dt
			if night and b.id.begins_with("a"):
				b.pose="Sleeping"
				continue
			b.pose="Eating" if b.art!=3 and fmod(b.wait,4.0)<2.4 else "Idle"
			if b.wait<=0:
				b.to=b.pen.position+Vector2(rng.randf()*b.pen.size.x,rng.randf()*b.pen.size.y)
		else:
			if b.pose!="Running": b.pose="Walking"
			if absf(b.to.x-b.at.x)>2: b.face=signf(b.to.x-b.at.x)
			var step: Vector2=b.at.move_toward(b.to,dt*(190 if b.pose=="Running" else 26))
			if solid_at(step) and not solid_at(b.at):
				b.to=b.pen.position+Vector2(rng.randf()*b.pen.size.x,rng.randf()*b.pen.size.y)
				if b.pose=="Running": b.to=b.at+(b.at-ruler).normalized().rotated(rng.randf_range(-1.4,1.4))*160
			else:
				b.at=step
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
	talk_wait=rng.randf_range(5.0,9.0)
	var i:=rng.randi_range(0,folk.size()-1)
	var f: Dictionary=folk[i]
	if f.inside or talks.any(func(t):return t.who==i):
		return
	var line: String=""
	for n in 6:
		var all:=Voices.lines(c.town.people[i],c)
		var pick: String=all[rng.randi_range(0,all.size()-1)]
		if pick.length()<58 and not pick in lately:
			line=Talk.tidy(pick,c)
			break
	if line=="":
		return
	lately.append(line)
	if lately.size()>60: lately.pop_front()
	var near:=-1
	for j in folk.size():
		if j!=i and not folk[j].inside and folk[j].at.distance_to(f.at)<110: near=j
	if near<0 or rng.randf()<0.6:            # mostly pictures: what is on their mind
		var signs: Array=c.Estate.thoughts(c,i)
		if near>=0:
			var went: int=c.Estate.mingle(c,i,near)
			pairs.append([i,near,went])
			f.face=signf(folk[near].at.x-f.at.x)
			if folk[near].path.is_empty(): folk[near].face=-f.face
			talks.append({"who":near,"text":"","signs":["happy" if went>2 else ("fine" if went>=0 else "angry")],"age":-1.7,"life":2.2})
		talks.append({"who":i,"text":"","signs":signs,"age":0.0,"life":2.6})
		return
	talks.append({"who":i,"text":line,"age":0.0,"life":3.4+line.length()*0.035})
	for j in folk.size():
		if j!=i and not folk[j].inside and folk[j].at.distance_to(f.at)<100:
			f.face=signf(folk[j].at.x-f.at.x)
			if folk[j].path.is_empty(): folk[j].face=-f.face
			talks.append({"who":j,"text":Talk.REPLIES[rng.randi_range(0,Talk.REPLIES.size()-1)],"age":-3.0-line.length()*0.02,"life":2.6})
			break
