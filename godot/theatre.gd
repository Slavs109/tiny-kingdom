extends Node2D
## World-space art and hit targets share one camera transform.
const INK=Color("39243c")
var art=preload("res://art.gd").new()
var c
var elapsed:=0.0
var camera:=Vector2(640,360)
var magnify:=1.0
var desired:=1.0
var center:=Vector2(640,360)
var cards: Array=[]
var walk: Array=[]
var hits: Array=[]
var facing:={}
var going:=false
var dog_run:=false
var low:=false
var action_time:=0.0
var action:=""
var switches:={}
var sectors:={}
var next_tick:=0.0
var frame_time:=0.0
var selected:=-1
var limit:=1280.0
var positions:={}
var light:=0.0
var margin:=Vector2.ZERO

func ground(at:Vector2) -> Vector2:
	return (at-center)/magnify+camera

func reset(game):
	c=game
	cards=[]
	walk=[]
	facing.clear()
	switches.clear()
	sectors.clear()
	next_tick=0
	camera=center
	limit=1280
	action_time=0
	desired=1
	magnify=1
	light=0
	hits.clear()
	positions.clear()

func site_x(n:int) -> float:
	return 310.0+n*215+(403 if n>=3 else 0)

func lots() -> Array:
	var sites: Array=c.town.buildings.keys()
	for project in c.town.projects:
		if project.kind not in sites:
			sites.append(project.kind)
	return sites

func tick(dt:float, destination:Vector2, frozen:bool):
	elapsed+=dt
	frame_time+=dt
	if frozen and frame_time<0.066:
		return
	frame_time=0
	if c==null:
		queue_redraw()
		return
	var fight: bool=c.battle.active
	if not frozen and not fight:
		var p: Dictionary=c.player
		var foot: Vector2=p.pos
		going=foot.distance_to(destination)>1
		p.pos=foot.move_toward(destination,(370 if p.mount else 218)*dt)
		if going:
			look("ruler",destination.x-foot.x)
		var seek: Vector2=p.pos+Vector2(91*signf(facing.get("ruler",1.0)),11)
		if p.dante=="Playing":
			seek=p.pos+Vector2(107*cos(elapsed*3),42*sin(elapsed*3))
		elif c.town.hour==18 and cards:
			seek=cards[0]+Vector2(46,3)
		dog_run=p.dog.distance_to(seek)>5 and (p.dante!="Sleeping" or going)
		if dog_run:
			look("dog",seek.x-p.dog.x)
			p.dog=p.dog.move_toward(seek,dt*(400 if p.mount else 264))
		action_time=maxf(0,action_time-dt)
		update_citizens(dt)
	light=move_toward(light,0.54 if c.town.hour<6 or c.town.hour>=20 else (0.21 if c.town.hour in [6,18,19] else 0.0),dt*0.29)
	magnify=lerpf(magnify,1.0 if fight else desired,1-exp(-6*dt))
	var edge:=640/magnify
	var target:=center
	if not fight:
		target.x=clampf(c.player.pos.x,edge,maxf(edge,limit-edge))
		target.y=clampf(c.player.pos.y-80,360/magnify,720-360/magnify)
	camera=camera.lerp(target,1-exp(-6*dt))
	queue_redraw()

func look(key, dx:float):
	if absf(dx)>5:
		if facing.get(key,1.0)!=signf(dx):
			switches[key]=elapsed
		facing[key]=signf(dx)

func update_citizens(dt:float):
	if c.world.place!=0:
		return
	var count: int=c.town.people.size()
	var rebuild: bool=elapsed>=next_tick or cards.size()!=count
	if rebuild:
		sectors.clear()
		next_tick=elapsed+0.4
	if cards.size()>count:
		cards.resize(count)
		walk.resize(count)
	while cards.size()<count:
		var n:=cards.size()
		cards.append(Vector2(170+fmod(n*179,maxf(1050,limit-205)),422+n%2*38))
		walk.append(false)
	for i in count:
		var p: Dictionary=c.town.people[i]
		var at: Vector2=cards[i]
		if rebuild:
			var key:=floori(at.x/320.0)
			if not sectors.has(key):
				sectors[key]=[]
			sectors[key].append(i)
		var distant: bool=absf(at.x-camera.x)>790
		if distant and not rebuild:
			continue
		var x:=148+fmod(i*180.0,maxf(1050,limit-205))+sin(i*16.0)*25
		var to:=Vector2(x,420+42*(i%2)+sin(i)*18)
		match p.activity:
			"Sleeping": to=Vector2(positions.get("House",Vector2(490,385)).x,390)
			"Working":
				var building: String={"Baker":"Bakery","Miner":"Mine","Smith":"Forge","Lumberjack":"Sawmill","Farmer":"Farm","Merchant":"Market"}.get(p.job,"")
				if positions.has(building):
					to=positions[building]+Vector2(35,45)
				to.x+=52*sin(elapsed*0.32+i)
			"Eating": to=Vector2(x,558)
			"Socializing": to=Vector2(120+fmod(i*109,maxf(1060,limit-180)),515+sin(i)*37)
			"Playing": to.x+=90*sin(elapsed+i)
		walk[i]=at.distance_to(to)>3
		look(i,to.x-at.x)
		cards[i]=at.move_toward(to,(0.4 if distant else dt)*(40+i%5*7))

func sprite(tex, at:Vector2, size:Vector2, tilt:=0.0, tint:=Color.WHITE, flip:=1.0):
	draw_set_transform(at,tilt,Vector2(flip,1))
	draw_texture_rect(tex,Rect2(Vector2(-size.x/2,-size.y),size),false,tint)
	draw_set_transform(Vector2.ZERO)

func shade(at:Vector2,w:float):
	draw_set_transform(at,0,Vector2(w,w*0.24))
	draw_circle(Vector2.ZERO,1,Color(0.14,0.09,0.06,0.21),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func puppet(code:int, at:Vector2, size:float, pose:String, key, tint:=Color.WHITE, swing:=0.0, hurt:=0.0):
	var phase: float=elapsed*3+float(hash(key)%99)
	var sy:=1+0.021*sin(phase)
	var dx:=0.0
	var lift:=0.0
	var angle:=0.02*sin(phase)
	var flip: float=facing.get(key,1.0)
	var phase_turn: float=elapsed-switches.get(key,-1.0)
	if phase_turn<0.2:
		flip*=clampf(-cos(phase_turn*5*PI),-1,1)
	match pose:
		"Walking","Running","Playing","Riding":
			var beat: float=phase*(5 if pose=="Running" else 3.3)
			lift=absf(sin(beat))*size*0.095
			angle=0.10*cos(beat)
			sy+=0.06*sin(beat*2)
		"Sleeping":
			sy=0.8+0.03*cos(phase)
			angle=0.45
		"Working","Building","Gathering","Eating":
			angle=0.13+0.15*sin(phase*2.4)
			sy-=0.05*(1+sin(phase*2.4))
		"Talking","Socializing","Studying":
			angle=0.075*sin(phase*1.7)
		"Celebrating":
			lift=22*absf(sin(phase*2))
		"Crying","Recovering":
			sy*=0.85
			dx=sin(phase*5)*2
		"Blocking": sy=0.78
		"Dodging": angle=phase*3
		"Casting": lift=12+sin(phase)*6
		"Fallen": angle=1.35
	if swing>0:
		var t:=1.0-swing/0.32
		dx+=(-7 if t<0.27 else sin((t-0.27)*PI/0.73)*21)*flip
		angle+=dx*0.012
	if hurt>0:
		dx-=hurt*60*flip
		tint=Color(1.5,0.46,0.44)
	shade(at,size*0.35)
	sprite(art.dog(pose,elapsed) if code==2 else art.frame(code),at+Vector2(dx,-lift),Vector2(size/sy,size*sy),angle,tint,flip)
	if pose=="Sleeping":
		word("z",at+Vector2(11,-size-4),24)
	if pose in ["Working","Gathering","Building"] and sin(phase*2.4)>0.73:
		sprite(art.part("puff"),at+Vector2(26,-7),Vector2(26,20))

func word(s:String, point:Vector2, size:int):
	var f=art.TITLE
	draw_string_outline(f,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,Color("412237"))
	draw_string(f,point,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color("fff3ce"))

func _draw():
	hits.clear()
	var biome: String="Grasslands" if not c else c.world.regions[c.world.place].biome
	var weather: String="Clear" if not c else c.town.weather
	var season: String="Spring" if not c else c.town.season
	var tint: Color={"Winter":Color("cbe5ff"),"Autumn":Color("ffcd9e"),"Summer":Color("fff4d2")}.get(season,Color.WHITE)
	if biome=="Volcano":
		tint=Color("ff8368")
	if biome=="Magic woods":
		tint=Color("e7baff")
	var drift:=sin(elapsed*0.14)*6 if not c else -minf(110,(camera.x-640)*0.09)
	scenery(art.backdrop(biome),drift,tint)
	if biome=="Grasslands" and not low:
		for i in 12:
			var pos:=Vector2(819+drift+fmod(41*i+elapsed*8,254),289+(i*17)%27)
			var shimmer:=0.21+sin(elapsed*2.3+i)*0.19
			draw_line(pos,pos+Vector2(12+sin(i+elapsed)*6,0),Color(1,1,0.9,shimmer),1.5,true)
	for i in 3:
		var x:=fposmod(elapsed*(6+i)+i*498+drift,1570)-130
		sprite(art.part("cloud"),Vector2(x,132+i*19),Vector2(148,136),0,Color(1,1,1,0.65))
	if not c:
		puppet(0,Vector2(245,578),256,"Idle","ruler")
		puppet(2,Vector2(408,592),142,"Playing","dog")
		puppet(1,Vector2(992,580),249,"Idle","queen")
		sprite(art.part("logo"),Vector2(645,316+sin(elapsed*1.7)*6),Vector2(495,267),sin(elapsed)*0.02)
		return
	var matrix:=Transform2D(0.0,Vector2.ONE*magnify,0.0,center-camera*magnify)
	# World layers are drawn on the same canvas, with projection in stage coordinates.
	if c.battle.active:
		draw_fight()
	else:
		if c.world.place==0:
			draw_town(matrix)
		else:
			draw_wild(matrix)
		draw_ruler(matrix)
		var spare:=ceili(margin.x/172)
		for i in range(-spare,9+spare):
			var pos:=Vector2(i*172-25-(camera.x-640)*0.16,734+cos(i)*12)
			sprite(art.part("snow" if season=="Winter" else "bush"),pos,Vector2(178,144),0.03*sin(elapsed+i))
	weather_fx(weather)

## The painted valley, folded out at the sides like the wings of a toy theatre.
func scenery(tex:Texture2D, drift:float, tint:Color):
	var tall:=1.0+margin.y*2/720
	var size:=Vector2(1410,740)*tall
	var at:=Vector2(-12+drift-(size.x-1410)/2,732+margin.y-size.y)
	draw_texture_rect(tex,Rect2(at,size),false,tint)
	if margin.x>0:
		draw_texture_rect(tex,Rect2(at-Vector2(size.x-1,0),Vector2(-size.x,size.y)),false,tint)
		draw_texture_rect(tex,Rect2(at+Vector2(size.x-1,0),Vector2(-size.x,size.y)),false,tint)

func draw_town(m:Transform2D):
	var buildings:=lots()
	limit=maxf(1280,site_x(buildings.size()-1)+240)
	positions.clear()
	for i in buildings.size():
		var kind: String=buildings[i]
		var at:=Vector2(site_x(i),398+cos(i*4.0)*12)
		positions[kind]=at
		var pt:=m*at
		if pt.x< -200-margin.x or pt.x>1480+margin.x:
			continue
		var rank: int=c.town.level(kind)
		var building=art.house(kind)
		var size: float=(189+mini(50,rank*10))*magnify
		for task in c.town.projects:
			if task.kind==kind:
				building=art.house("Frame")
				size*=1.0-0.48*task.remaining/task.hours
				crane(pt+Vector2(-86,-6)*magnify,magnify,i)
				word("%dh"%task.remaining,pt+Vector2(-14,30),26)
		shade(pt,size*0.45)
		sprite(building,pt,Vector2.ONE*size)
		if rank>1:
			sprite(art.part("flag"),pt+Vector2(17,-size*0.78),Vector2(62+5*sin(elapsed*4),65),0.07*sin(elapsed*6))
			word("+"+str(rank),pt+Vector2(46,-14),21)
		hits.append([Rect2(pt-Vector2(size*0.46,size*0.84),Vector2(size*0.92,size*0.83)),"build",kind])
	var tree: String="autumn" if c.town.season=="Autumn" else "oak"
	for i in 3:
		var pt:=m*Vector2([103,963,1150][i], [410,411,423][i])
		var size: Vector2=Vector2.ONE*[194,124,163][i]*magnify
		sprite(art.part([tree,"rocks","apple"][i]),pt,size,sin(elapsed*1.3+i)*0.028)
		var label: String=["wood","stone","food"][i]
		var icon_pt:=pt-Vector2(0,size.y*0.64+sin(elapsed*2+i)*4)
		sprite(art.icon([2,3,1][i]),icon_pt,Vector2.ONE*50)
		hits.append([Rect2(pt-Vector2(size.x/2,size.y),size),"gather",label])
	for i in 7:
		var pt:=m*Vector2(80+i*185,460+cos(i*7.2)*45)
		sprite(art.part("grass"),pt,Vector2(48,43),sin(i+elapsed*3.0)*0.13)
	if not low:
		for i in 5:
			var pos:=m*Vector2(90+i*251+42*sin(elapsed*0.6+i),474+sin(i*13.5)*48)
			puppet([27,26,3,25,30][i],pos,[40,61,55,71,47][i]*magnify,"Walking",str(i)+"pet")
	var visible_ids: Array=[]
	var cell:=floori(camera.x/320)
	for k in range(cell-3,cell+4):
		if sectors.has(k):
			visible_ids.append_array(sectors[k].slice(0,4 if low else 8))
	for i in visible_ids:
		if i>=c.town.people.size():
			continue
		var pt: Vector2=m*cards[i]
		if pt.x< -100-margin.x or pt.x>1380+margin.x:
			continue
		var person: Dictionary=c.town.people[i]
		if person.activity=="Sleeping" and i>1:
			continue
		var size:=float(68 if person.age<16 else 94)*magnify
		var code: int=35 if person.age>65 else art.JOBS.get(person.job,10)
		var pose: String="Walking" if walk[i] else person.activity
		if selected==i:
			pose="Talking"
		puppet(code,pt,size,pose,i,art.COLORS[i%4])
		hits.append([Rect2(pt-Vector2(size/2,size),Vector2.ONE*size),"person",i])
	if not low:
		for i in 5:
			sprite(art.part("fly"),Vector2(fposmod(254*i+elapsed*14,1280),350+90*sin(elapsed+i)),Vector2(19+8*sin(elapsed*18+i),24))

## A mast, an arm that swings over the work, and whatever it is lifting.
func crane(foot:Vector2, k:float, n:int):
	sprite(art.part("crane"),foot,Vector2(76,154)*k)
	var top:=foot+Vector2(-9,-146)*k
	var turn:=0.75+0.25*sin(elapsed*0.8+n)
	var tip:=top+Vector2(112*turn,-14)*k
	var tail:=top+Vector2(-34*turn,6)*k
	var load_at:=tip+Vector2(3*sin(elapsed*1.6+n),(46+18*sin(elapsed*0.6+n)))*k
	for pass_ in [[INK,1.0],[Color("e9a95a"),0.0]]:
		var extra: float=pass_[1]*5*k
		draw_line(tail,tip,pass_[0],7*k+extra,true)
		if extra:
			draw_line(tip,load_at,INK,2.5*k,true)
		draw_rect(Rect2(load_at-Vector2(16*k+extra/2,extra/2),Vector2(32*k+extra,15*k+extra)),pass_[0])
	draw_line(top+Vector2(0,-14)*k,tip,INK,2*k,true)

func draw_ruler(m:Transform2D):
	var p: Dictionary=c.player
	var pt: Vector2=m*p.pos
	var dog: Vector2=m*p.dog
	if p.mount:
		puppet(24,pt,134*magnify,"Riding","ruler")
		pt.y-=60
	puppet(c.court.state.portrait,pt,125*magnify,action if action_time>0 else ("Running" if going else "Idle"),"ruler",art.COLORS[p.color])
	puppet(2,dog,85*magnify,"Running" if dog_run else p.dante,"dog")
	hits.append([Rect2(dog-Vector2(43,85)*magnify,Vector2(86,92)*magnify),"dog",0])

func draw_wild(m:Transform2D):
	limit=1280
	var r: Dictionary=c.world.regions[c.world.place]
	for i in 5:
		puppet([28,29,30,31,47][i],m*Vector2(145+i*225+cos(elapsed+i)*29,420+sin(i)*42),75,"Walking",i)
	var landmark: String={"Village":"House","Cave":"Mine","Ruins":"Gate","Dungeon":"Mine","Lost temple":"Church","Old keep":"Castle","Dragon lair":"Mine","Buried vault":"Quarry","Fey court":"Mage tower","Sunken city":"Port"}[r.site]
	sprite(art.house(landmark if r.depth<2 else "Castle"),m*Vector2(873,468),Vector2.ONE*245)
	if r.cleared:
		sprite(art.part("chest"),m*Vector2(962,494),Vector2.ONE*97)
	word(r.site,m*Vector2(804,246),30)
	hits.append([Rect2(m*Vector2(751,236),Vector2.ONE*255*magnify),"site",0])

func draw_fight():
	var b=c.battle
	for f in b.fighters:
		if f.hp<=0 and f.fall<=0:
			continue
		var at: Vector2=f.at
		var side:=1.0 if f.side==0 else -1.0
		facing["war"+str(f.id)]=side
		var size:=float(160 if f.role=="boss" else 90)
		var pose: String="Walking" if f.moving else "Idle"
		if f.role=="ruler":
			size=122
			if b.roll>1:
				pose="Dodging"
			elif b.order=="Hold":
				pose="Blocking"
		if f.swing>0 and f.type=="Magic":
			pose="Casting"
		if f.hp<=0:
			pose="Fallen"
		if f.name in ["Cavalry","Rider"]:
			puppet(24,at,108,pose,"war"+str(f.id))
			at.y-=40
		if f.name=="Ballista":
			sprite(art.part("siege"),at,Vector2.ONE*120)
		elif f.role=="keep":
			sprite(art.house("Castle"),at,Vector2.ONE*174)
		else:
			puppet(f.art,at,size,pose,"war"+str(f.id),Color.WHITE if side>0 else Color("ffbba5"),f.swing,f.hurt)
		var p:=at-Vector2(35,size+14)
		draw_rect(Rect2(p,Vector2(70,9)),Color("412537"))
		draw_rect(Rect2(p+Vector2(2,2),Vector2(66.0*f.hp/f.max,5)),Color("6ceabe" if side>0 else "ff5e3b"))
	for m in b.missiles:
		sprite(art.icon(14) if m.magic else art.part("arrow"),m.from,Vector2(44,44 if m.magic else 14))
	for mark in b.marks:
		var at: Vector2=mark.at-Vector2(0,80+(0.6-mark.life)*110)
		sprite(art.part("boom"),at+Vector2(0,42),Vector2.ONE*mark.life*150)
		word("-"+str(mark.amount),at,25)

func weather_fx(weather:String):
	var full:=Rect2(-margin,Vector2(1280,720)+margin*2)
	draw_rect(full,Color(0.08,0.09,0.27,light))
	if light>0.3:
		sprite(art.part("moon"),Vector2(1030,193),Vector2.ONE*98)
	if weather=="Fog":
		draw_rect(full,Color(0.82,0.89,0.9,0.33))
	if weather in ["Rain","Snow","Thunder"]:
		var snow:=weather=="Snow"
		for i in (47 if low else 128):
			var pt:=Vector2(fposmod(i*145.3-elapsed*70,full.size.x)-margin.x,fposmod(i*47.9+elapsed*(63 if snow else 500),full.size.y)-margin.y)
			if snow:
				draw_circle(pt,3,Color.WHITE)
			else:
				draw_line(pt,pt+Vector2(-3,18),Color(0.76,0.87,1,0.62),2)
		if weather=="Thunder" and fmod(elapsed,9.0)<0.14:
			draw_rect(full,Color(1,1,1,0.33))
