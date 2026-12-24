extends SceneTree
## The world is solid: nobody walks through a wall, a fence or the river, and everywhere can still be reached.
const Campaign=preload("res://campaign.gd")
var bad:=0
var total:=0
func check(ok:bool, title:String):
	total+=1
	if not ok:
		push_error(title)
		bad+=1

## Walk straight at something the way the joystick does. Returns where that ends and whether a solid was ever entered.
func push(map, from:Vector2, to:Vector2) -> Array:
	var p:=from
	var inside:=false
	for i in 900:
		p=map.clear(p.move_toward(to,5.0))
		if map.hit(p,8.0).size()>0 or (map.wet(p) and absf(p.x-map.river_x(p.y))<104): inside=true
		if p.distance_to(to)<6: break
	return [p,inside]

func start():
	var c=Campaign.new()
	c.start(77,"Kingdom","Wren",0,false,true)
	var map=preload("res://town_map.gd").new()
	map.reset(c)
	map.settle(c)
	check(map.fence().size()==5 and map.hit(Vector2(250,1331),9).is_empty(),"No fence before there is a farm")
	var bank:=Vector2(map.river_x(700)-200,700)
	check(push(map,bank,bank+Vector2(500,0))[0].x<map.river_x(700)-90,"The river stops you")
	for kind in map.plots: c.town.buildings[kind]=3 if kind=="Castle" else 1
	c.town.buildings.House=map.homes.size()+1
	c.town.food=5000
	map.settle(c)
	# the fence
	for way in [[Vector2(250,1290),Vector2(250,1420)],[Vector2(60,1440),Vector2(250,1440)],[Vector2(250,1590),Vector2(250,1430)],[Vector2(400,1360),Vector2(250,1360)]]:
		var r:=push(map,way[0],way[1])
		check(not map.PEN.grow(-6).has_point(r[0]) and not r[1],"Fence holds from %s, ended %s"%[way[0],r[0]])
	var out:=push(map,Vector2(250,1440),Vector2(250,1200))
	check(map.PEN.has_point(out[0]),"And holds from inside")
	check(push(map,Vector2(390,1440),Vector2(240,1440))[0].distance_to(Vector2(240,1440))<8,"The gate is open")
	# every building, from every side
	for kind in map.plots:
		if kind in ["Bridge","Gate"]: continue
		var at: Vector2=map.plots[kind][0]-Vector2(0,map.house_size(kind,1)*0.13)
		for k in 8:
			var r:=push(map,at+Vector2.from_angle(k*TAU/8)*260,at)
			check(not r[1] and map.hit(r[0],8).is_empty(),"%s is solid from side %d"%[kind,k])
	# and every door, home and resource can be walked to from the square
	var from:=Vector2(1235,1010)
	var goals: Array=[map.GATHER.wood+Vector2(42,12),map.GATHER.stone+Vector2(68,12),map.GATHER.food+Vector2(-42,12),Vector2(250,1440)]
	for kind in map.plots: goals.append(map.door(kind))
	for h in map.homes: goals.append(h[0]+Vector2(0,20))
	for goal in goals:
		var way: PackedVector2Array=map.path(from,goal)
		check(way.size()>0 and way[-1].distance_to(goal)<48,"Can reach %s, got %s"%[goal,way[-1] if way.size() else "nothing"])
		var p:=from
		for q in way:
			var r:=push(map,p,q)
			if r[0].distance_to(q)>12:
				check(false,"Stuck at %s on the way to %s"%[r[0],goal])
				break
			p=r[0]
	var over:=Vector2(map.river_x(930)+170,935)
	var way: PackedVector2Array=map.path(from,over)
	check(way[-1].distance_to(over)<48,"The bridge crosses the river")
	# a whole day and more: people and animals keep to open ground, and to themselves
	c.town.people.resize(mini(c.town.people.size(),40))
	var walls:=0
	var steps:=0
	for i in 5000:
		if i%60==0: c.advance()
		map.tick(0.05,c,1,-1,Vector2(1235,1010))
		if i<100: continue
		for f in map.folk:
			steps+=1
			if map.hit(f.at,4).size()>0 or (map.wet(f.at) and absf(f.at.x-map.river_x(f.at.y))<100): walls+=1
		for b in map.beasts:
			steps+=1
			if map.hit(b.at,3).size()>0: walls+=1
	check(walls<steps/500,"Bodies inside walls: %d of %d"%[walls,steps])
	check(steps>5000,"There was somebody to watch: %d"%steps)
	# sizes against a grown person
	for b in map.beasts:
		check(b.size<map.ADULT*1.8 and (b.kind!="hen" or b.size<map.ADULT*0.5) if b.has("kind") else b.size<map.ADULT*1.8,"Animal is a believable size")
	check(map.house_size("Farm",1)>map.ADULT*3.5,"Houses tower over people")
	print("Solid checks: ",total," failed: ",bad," folk ",map.folk.size()," beasts ",map.beasts.size()," in walls ",walls,"/",steps)
	quit(1 if bad else 0)

func _initialize():
	start()
