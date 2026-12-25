extends RefCounted
## People and animals of the paper-craft pack on the skeletons of the rig library (addons/sprite_rigs, from Sprite-studio).
## Speaks the puppet's language: the same poses, the same blow from 0 to 1, the same hands for whoever draws what they carry.
const Figure=preload("res://addons/sprite_rigs/figure.gd")
const Library=preload("res://addons/sprite_rigs/library.gd")
## Pictures of the pack that are animals: species, and how tall this one stands in its picture.
const BEASTS={"cat":["cat",1.0],"cow":["cow",1.0],"sheep":["sheep",1.0],"horse":["horse",1.0],"hen":["bird",1.0],"dragon":["dragon",1.0],"wolf":["wolf",1.0],"rabbit":["rabbit",1.0],"songbird":["bird",1.0]}
## As the pack painted them: the brown-and-white cow, the saddled horse, the armored wolf, the cat with her bell.
const KIND={"dragon":{"breed":"fire"},"cow":{"breed":"holstein","paint":{"mark":Color("9c6440"),"coat":Color("fff6e4")},"gear":["collar"]},"sheep":{"breed":"blackface"},"horse":{"breed":"riding","gear":["saddle","blanket","halter"]},
	"cat":{"gear":["collar"]},"wolf":{"gear":["barding"]},"songbird":{"breed":"pigeon","paint":{"coat":Color("8fb8dc"),"belly":Color("f6dcb0")}}}
## Which breed the coats of the farm are (Estate.COATS: plain, honey, dusky, silver, copper). It is inherited like them.
const HERD={"cow":["","jersey","angus","holstein","highland"],"sheep":["","merino","suffolk","merino",""]}
## Painted figures the library also has, by their old number.
const WILD={30:"rabbit",31:"songbird"}
const GEAR={"axe":"gear.axe","pick":"gear.pickaxe","hammer":"gear.hammer","hoe":"gear.hoe","basket":"gear.basket","broom":"gear.broom","rod":"gear.fishing_rod","mug":"gear.mug","bread":"gear.bread","book":"gear.book",
	"lantern":"gear.lantern","flowers":"gear.flowers","purse":"gear.money_bag","staff":"gear.magic_staff"}
const HEAVY=["logs","stone","sack","crate","apples2"]
const UPHELD=["umbrella","flowers","wheat","ring","book"]
const WORK={"axe":"chop","pick":"mine","hammer":"hammer","hoe":"hoe"}          # timed by the game: its chips fly when the tool lands
const CHORE={"broom":"sweep","basket":"plant","rod":"fish","":"cook"}
const PERSON={"Idle":"idle","Walking":"walk","Running":"run","Riding":"sit","Working":"idle","Eating":"eat","Talking":"talk","Listening":"idle","Reading":"read","Celebrating":"cheer","Playing":"dance","Sad":"sad",
	"Sleeping":"sleep","Blocking":"block","Dodging":"crouch","Casting":"cast","Waving":"wave","Sitting":"sit","Kneeling":"kneel","Dancing":"dance","Embrace":"hug","Ready":"ready","Crouched":"crouch","Staggered":"sad","Leaping":"jump","Rolling":"crouch","Fallen":"die"}
const ANIMAL={"Idle":"idle","Walking":"walk","Running":"run","Riding":"idle","Working":"eat","Eating":"graze","Talking":"idle","Listening":"idle","Reading":"idle","Celebrating":"play","Playing":"play","Sad":"idle",
	"Sleeping":"sleep","Blocking":"idle","Dodging":"run","Casting":"attack","Waving":"sit","Sitting":"sit","Kneeling":"sit","Dancing":"play","Embrace":"sit","Ready":"idle","Crouched":"idle","Staggered":"idle","Leaping":"run","Rolling":"sleep","Fallen":"sleep"}

static func has(name:String) -> bool:
	Library.open()
	return BEASTS.has(name) or Library.data.humans.figures.has(name)

## Who this picture shows: something to compare with next time, and how to dress a figure like it.
static func who(tex, baby:float) -> String:
	if tex is Dictionary: return tex.key
	var name: String=tex.get_meta("paper")
	return "%s|%d|%s"%[name,tex.get_meta("coat",0),baby>0.35]

static func dress(f:Figure, tex, baby:float):
	if tex is Dictionary:
		f.dress_human(tex.body,tex.wear,tex.age,tex.paint,tex.tool)
		return
	var name: String=tex.get_meta("paper")
	if not BEASTS.has(name):
		f.dress_human(name,{},"child" if baby>0.35 else "adult")
		return
	var v: Dictionary=KIND.get(name,{}).duplicate(true)
	var breed: String=HERD[name][tex.get_meta("coat",0)] if HERD.has(name) else ""
	if breed!="": v={"breed":breed}
	if baby>0.35: v["age"]="juvenile"
	f.dress_animal(BEASTS[name][0],v)

static func draw(p, canvas:CanvasItem, tex, at:Vector2, size:float, key, pose:String, face:float, tint:Color, swing:float, hurt:float, baby:float):
	var citizen: bool=tex is Dictionary
	Library.open()
	var look:=who(tex,baby)
	p.tex_id=tex.id if citizen else hash(look)%1000000
	p.gait=tex.pace if citizen else 1.0
	var s: Dictionary=p.recall(key,face,pose)
	var f: Figure=s.get("figure")
	var dt:=clampf(p.now-s.get("drawn",p.now),0.0,0.1)
	s["drawn"]=p.now
	var fresh:=f==null
	if fresh:
		f=Figure.new()
		s["figure"]=f
		f._seed=s.own
	if s.get("who","")!=look:
		s["who"]=look
		s.erase("tool")
		s.erase("paint")
		dress(f,tex,baby)
	var human:=f.kind=="humans"
	if human: hands(p,f,s,tex)
	f.lod=2 if size<50.0 else (1 if p.thrift or size<64.0 else 0)          # on the whole map twelve poses a second are plenty
	act(p,f,s,pose,swing,hurt)
	if fresh:          # no melting out of the painted pose
		f._blend=1.0
		f._over_w=1.0 if f.overlay!="" else 0.0
		f._grip=1.0
	f.advance(dt)

	var turn: float=s.face
	if absf(turn)<0.55: turn=0.55*(1.0 if face>=0 else -1.0)
	var k: float=size/254.0*(tex.size if citizen else 1.0)
	if not human:
		var name: String=tex.get_meta("paper")
		k*=BEASTS[name][1]*f.size/Library.catalog.animals[BEASTS[name][0]].size
	else: k*=tall(f)          # the game knows how big an orc is
	var tilt:=0.0
	match pose:
		"Dodging": tilt=-0.26
		"Leaping": tilt=0.16
		"Staggered": tilt=0.12*sin(s.wave)
		"Rolling": tilt=3.05
	s["tilt"]=lerp_angle(s.get("tilt",0.0),tilt,1.0-exp(-dt*14.0))
	tilt=s.tilt*signf(turn)
	at.x-=hurt*0.5*size*signf(turn)
	if absf(tilt)>1.5: at.y+=f.extent().position.y*k*(absf(tilt)-1.5)/1.55          # on its back, not under the floor
	var pop:=1.0-0.10*sin(s.pop*PI)
	var xf:=Transform2D(tilt,Vector2(turn,1.0/pop if pop<1.0 else 1.0)*Vector2(1.0,pop*pop)*f.squash*k,0.0,at)
	paint(p,canvas,f,s,xf,tint)
	p.hand=xf*f.spot("hand_r") if human else at-Vector2(0,size*0.3)
	p.near_hand=xf*f.spot("hand_l") if human else p.hand
	p.arm=f.W[f.at.hand_r]*signf(turn) if human else 0.0
	if not p.wear.is_empty() and not human: hats(p,canvas,f,tex.get_meta("paper"),xf,tint)

## Everybody is drawn as tall as asked for: how old somebody is shows in the size the town gives, and here in the build.
static func tall(f:Figure) -> float:
	return {0.6:1.34,0.84:1.1}.get(snappedf(f.scales[""].y,0.01),1.0)

static func paint(p, canvas:CanvasItem, f:Figure, s:Dictionary, xf:Transform2D, tint:Color):
	var shade:=Color(snappedf(tint.r,0.02),snappedf(tint.g,0.02),snappedf(tint.b,0.02),snappedf(tint.a,0.02))
	if s.get("shade")!=shade or not s.has("paint") or s.paint.size()!=f.colors.size() or s.get("from")!=f.colors:
		s["shade"]=shade
		s["from"]=f.colors
		var c:=f.colors.duplicate()
		if shade!=Color.WHITE:
			for i in c.size(): c[i]*=shade
		s["paint"]=c
	var on:=canvas.get_canvas_item()
	RenderingServer.canvas_item_add_set_transform(on,xf)
	p.paint(on,f.triangles(),f.points,s.paint,f.uvs,f.texture.get_rid(),xf)
	RenderingServer.canvas_item_add_set_transform(on,Transform2D.IDENTITY)

## What the hand holds: the library's own tool where it has one, otherwise the game draws it in the empty hand.
static func hands(p, f:Figure, s:Dictionary, tex):
	var tool=GEAR.get(p.manner)
	if p.manner=="":
		tool=tex.tool if tex is Dictionary else Library.data.humans.figures[tex.get_meta("paper")].tool
		if s.get("chore","")!="": tool=s.chore
	if not s.has("tool") or s.tool!=tool:
		s["tool"]=tool
		f.hold(tool)
	p.holds=GEAR.has(p.manner)

static func act(p, f:Figure, s:Dictionary, pose:String, swing:float, hurt:float):
	var human:=f.kind=="humans"
	var clip: String=(PERSON if human else ANIMAL).get(pose,"idle")
	if clip=="idle" and f.rig=="cat" and pose in ["Idle","Listening","Talking"]: clip="sit"          # as cats do
	var over:=""
	var manner: String=p.manner
	s["chore"]=""
	f.scrub=-1.0
	if human:
		if manner=="":
			if clip=="eat": s.chore="gear.bread"
			elif clip=="read": s.chore="gear.book"
		if clip in ["idle","walk","run"]:
			if manner in HEAVY: over="carry"
			elif manner=="basket" and clip=="walk": clip="carry"
			elif manner in UPHELD: over="read"
			elif clip=="idle" and manner=="mug" and fmod(p.now+s.own*3.0,7.0)<2.2: over="drink"
			elif clip=="idle" and manner=="bread" and fmod(p.now+s.own*3.0,6.0)<3.0: over="eat"
		if pose=="Leaping": f.scrub=0.5
		if swing>0.0:
			if CHORE.has(manner) and pose=="Working":
				clip=CHORE[manner]
				over=""
			elif not pose in ["Crouched","Leaping","Fallen"]:
				var blow: String=WORK.get(manner,"")
				if blow=="" or p.style!="": blow={"gear.bow":"shoot","gear.magic_staff":"cast","gear.healer_staff":"cast"}.get(f.slots.get("tool",""),"chop" if p.style in ["slam","cleave"] else "attack")
				if clip in ["walk","run"]: over=blow
				else:
					clip=blow
					over=""
				var hit: float=f.info(blow).hit
				f.scrub=swing*2.0*hit if swing<0.5 else hit+(swing-0.5)*2.0*(1.0-hit)
		elif pose=="Casting": f.scrub=0.4
	elif swing>0.0 and not pose in ["Fallen","Playing"]:
		clip="attack"
		f.scrub=swing
	elif pose=="Casting" and f.info("fly"): clip="fly"         # the Queen comes through the air
	elif pose=="Working": clip="eat"
	if hurt>0.0 and s.get("hurt",0.0)<=0.0 and swing<=0.0 and pose!="Fallen": s["flinch"]=0.4
	s["hurt"]=hurt
	s["flinch"]=s.get("flinch",0.0)-p.step_dt
	if s.flinch>0.0 and swing<=0.0 and not pose in ["Fallen","Walking","Running","Dodging"]: clip="hurt"
	f.play(clip)
	f.over(over)
	var natural: float=f.stride()/f.info().dur
	f.speed=natural*(1.15 if p.going<0.0 else clampf(p.going*254.0/maxf(natural,1.0),0.55,1.7))
	p.going=-1.0

## Hats and neckwear of the game's own wardrobe, on the socket every head of the library has for them.
static func hats(p, canvas:CanvasItem, f:Figure, name:String, xf:Transform2D, tint:Color):
	var head: Dictionary=Library.data.animals.parts.get(BEASTS[name][0]+".head",{})
	if not head.get("at",{}).has("hat"): return
	var up: Vector2=Vector2(head.at.hat[0],head.at.hat[1])-Vector2(head.at.head[0],head.at.head[1])
	var wide: float=clampf(head.get("span",60.0),58.0,72.0)
	var sheet: Vector2=p.HATS.get_size()
	var on:=canvas.get_canvas_item()
	for item in p.wear:
		var id: int=p.ORDER.find(item)
		var low:=id>=5
		var b: int=f.at.chest if low else f.at.head
		var by: Vector2=f.scales.get("head",Vector2.ONE)
		var w: float=wide*by.y*({"cape":1.5,"wreath":1.15,"bell2":0.95,"medal":0.8,"bow":0.8}.get(item,1.45))
		var o:=(Vector2(2,2)+f.rest[f.at.head]-f.rest[f.at.neck_0]+Vector2(2,20) if low else up+Vector2(0,6))*by
		if item=="cape": o+=Vector2(-30,4)*by
		var place:=xf*Transform2D(f.W[b],f.P[f.at.neck_0 if low else b])*Transform2D(0.0,o)
		var u:=Vector2(id%5*128,id/5*128)
		var pts:=PackedVector2Array()
		for q in [Vector2(-0.5,-0.5 if low else -0.76),Vector2(0.5,-0.5 if low else -0.76),Vector2(0.5,0.5 if low else 0.24),Vector2(-0.5,0.5 if low else 0.24)]: pts.append(place*(q*w))
		p.paint(on,p.FLAT,pts,PackedColorArray([tint]),PackedVector2Array([u/sheet,(u+Vector2(124,0))/sheet,(u+Vector2(124,124))/sheet,(u+Vector2(0,124))/sheet]),p.HATS.get_rid())
