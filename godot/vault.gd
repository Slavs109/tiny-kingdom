extends RefCounted
## Three pages about things: the great works, the satchel, and the chest that has just been opened.
const Pages=preload("res://pages.gd")
const Scrolls=preload("res://scrolls.gd")
const Loot=preload("res://loot.gd")
const Wonders=preload("res://wonders.gd")
const INK=Color("442436")
const PAPER=Color("fff2c9")
const GREEN=Color("2c6b3f")
const RED=Color("b43538")

static func open(b, page:String) -> bool:
	match page:
		"Works": works(b)
		"Satchel": satchel(b)
		_: return false
	return true

static func works(b):
	var c=b.c
	var finished:=Wonders.ORDER.filter(func(k):return Wonders.done(c,k)).size()
	var cast: Array=[]
	for i in 3:
		var kind: String=["Lighthouse harbor","Cathedral","Colossus"][i]
		cast.append([b.art.wonder(kind,3),[0.17,0.5,0.83][i],[1.0,1.12,0.98][i],0])
	Scrolls.opening(b,"Grasslands",cast,"The great works","%d of 5 finished. Each takes more than a town should have, and gives more than it took."%finished if finished<5 else "All five stand. People come from far away just to look up.",0.55,Color.WHITE,250)
	if not Wonders.open(c):
		Scrolls.strip(b,"mlock","The builders want a town hall first, or ten people to carry things.")
		return
	Scrolls.tally(b,[["mwood",c.town.wood,"wood"],["mstone",c.town.stone,"stone"],["mcoin",c.town.gold,"gold"]])
	for kind in Wonders.ORDER: great(b,kind)

static func great(b, kind:String):
	var c=b.c
	var n:=Wonders.stage(c,kind)
	var k:=Panel.new()
	k.custom_minimum_size=Vector2(924,226)
	k.mouse_filter=Control.MOUSE_FILTER_IGNORE
	k.add_theme_stylebox_override("panel",Scrolls.rounded(Color("dfe8c2") if n==3 else Color("f7e3b0"),Color("8a5f3c"),18,3))
	b.rows.add_child(k)
	var frame:=Panel.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel",Scrolls.rounded(Color("a9cfe0"),INK,14,3))
	k.add_child(frame)
	frame.position=Vector2(10,10)
	frame.size=Vector2(206,206)
	var p: TextureRect=b.picture(frame,b.art.wonder(kind,maxi(1,n) if n else 3),0)
	b.fixed(p,3,3,200,200)
	if n==0: p.modulate=Color(0.25,0.32,0.46,0.55)          # a plan, not a building yet
	var title: Label=Pages.put(b,b.label(k,kind,29,RED,true),232,8,440,40)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var tale: Label=Pages.put(b,b.label(k,Wonders.TALE[kind],19,INK,false,true),232,46,670,54)
	tale.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	tale.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	var y:=96.0
	for line in Wonders.GIVES[kind]:
		Pages.put(b,Pages.tag(b,k,"check" if n==3 else "star",line,19,GREEN if n==3 else INK),232,y,440 if n<3 else 660,30)
		y+=29
	for i in 3:
		var pip:=Panel.new()
		pip.mouse_filter=Control.MOUSE_FILTER_IGNORE
		pip.add_theme_stylebox_override("panel",Scrolls.rounded(Color("5fae5a") if i<n else Color("d9c59a"),INK,9,3))
		k.add_child(pip)
		pip.position=Vector2(800+i*34,16)
		pip.size=Vector2(26,20)
	if n==3:
		var done_: Label=Pages.put(b,b.label(k,"Finished",22,GREEN,true),232,170,300,36)
		done_.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		return
	var need:=Wonders.cost(kind,n)
	var have: Array=[c.town.wood,c.town.stone,c.town.gold]
	var gave:=Wonders.put(c,kind)
	var x:=232.0
	for i in 3:
		var v:=HBoxContainer.new()
		v.mouse_filter=Control.MOUSE_FILTER_IGNORE
		k.add_child(v)
		v.position=Vector2(x,168)
		v.size=Vector2(140,40)
		b.picture(v,b.art.mark(["wood","stone","coin"][i]),36)
		var l: Label=b.label(v,"%d/%d"%[gave[i],need[i]],20,GREEN if gave[i]+have[i]>=need[i] else RED,true)
		l.size_flags_horizontal=Control.SIZE_FILL
		x+=148
	var btn: Button=b.button(k,"Build "+kind,func():
		var what:=Wonders.give(c,kind)
		c.refill()
		if what==2:
			b.game.sound.cue("upgrade")
			b.game.raised(kind)
			return
		b.refresh()
		b.toast("The builders thank you." if what==1 else "You have nothing they need right now.")
		b.game.sound.cue("build" if what==1 else "error"),RED,-1,214,64)
	btn.text="Start" if n==0 and gave==[0,0,0] else "Give materials"
	btn.add_theme_font_size_override("font_size",23)
	b.fixed(btn,694,150,216,64)
	if Wonders.resting(c,kind):
		btn.text="Builders resting"
		btn.disabled=true
	if c.world.mode=="Observer": btn.disabled=true

static func satchel(b):
	var c=b.c
	var s:=Loot.st(c)
	Scrolls.opening(b,b.art.shell("stone"),[[b.art.loot("heal"),0.12,0.62,0],[b.art.loot("fire"),0.24,0.56,0],[b.art.ruler(c),0.5,0.92],[b.art.loot("chest"),0.76,0.66,0],[b.art.loot("swift"),0.9,0.56,0]],"The satchel","Everything clinks. Do not sit on it.",0.6)
	b.heading("Potions, for a fight")
	var g:=Pages.grid(b,2)
	for key in Loot.POTIONS:
		var p: Array=Loot.POTIONS[key]
		var n:=Loot.held(c,key)
		var k:=Scrolls.deed(b,g,p[0],b.art.loot(key),p[1]+". "+p[2],Loot.brew.bind(c,key),p[0]+" brewed","That is plenty of those." if n>=Loot.MOST else "Missing something to brew it with",Vector2(456,142),Color("dfe8c2") if n else Color("f7e3b0"),"%s   ×%d"%[p[0],n])
		var x:=112.0
		for need in p[3]:
			var have: int=c.town.stock.get(need,0)
			Pages.put(b,Pages.tag(b,k,{"herbs":"grass","water":"water","coal":"fire","ore":"stone","leather":"box","gems":"star"}.get(need,"box"),"%d %s"%[p[3][need],need],17,GREEN if have>=p[3][need] else RED),x,102,150,32)
			x+=124
		var brew: Label=Pages.put(b,b.label(k,"Brew",20,RED,true),378,102,70,32)
		brew.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
	b.heading("Charms   •   wear two")
	if s.charms.is_empty():
		Scrolls.strip(b,b.art.loot("chest"),"None yet. The wardens of the deep places keep them in chests.")
		return
	g=Pages.grid(b,2)
	for name in s.charms:
		var on: bool=name in s.worn
		var k:=Scrolls.deed(b,g,name,b.art.loot(Loot.CHARMS[name][0]),Loot.CHARMS[name][1],Loot.wear.bind(c,name),name+(" put away" if on else " on"),"",Vector2(456,112),Color("dfe8c2") if on else Color("f7e3b0"))
		if on: Pages.put(b,Pages.tag(b,k,"check","Wearing it",18,GREEN),112,76,200,30)

## ---- the chest, a screen of its own: it shakes, it opens, things fly out

static func chest(b):
	var c=b.c
	var veil:=ColorRect.new()
	veil.color=Color(0.10,0.05,0.13,0.90)
	veil.position=Vector2(-900,-900)
	veil.size=Vector2(3080,2520)
	b.ui.add_child(veil)
	var glow:=TextureRect.new()
	glow.texture=b.art.GLOW
	glow.modulate=Color(1,0.76,0.3,0.0)
	glow.mouse_filter=Control.MOUSE_FILTER_IGNORE
	glow.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	b.ui.add_child(glow)
	b.fixed(glow,240,60,800,640)
	var head: Label=b.fixed(b.label(b.ui,"The warden's chest",44,Color("ffe0a0"),true),140,40,1000,60)
	b.typography(head,44,true,Color("ffe0a0"),8)
	var box: TextureRect=b.fixed(b.picture(b.ui,b.art.loot("chest"),0),500,290,280,280)
	box.pivot_offset=Vector2(140,260)
	var hint: Label=b.fixed(b.label(b.ui,"Tap to open",30,PAPER,true),390,590,500,46)
	b.typography(hint,30,true,PAPER,6)
	var sway:=box.create_tween().set_loops()
	for a in [0.05,-0.05,0.03,0.0]: sway.tween_property(box,"rotation",a,0.09)
	sway.tween_interval(0.8)
	var cover: Button=b.button(b.ui,"Open chest",func():pass,RED,-1,10,10)
	for state in ["normal","pressed","hover","focus","disabled"]: cover.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	cover.text=""
	cover.position=Vector2(-600,-300)
	cover.size=Vector2(2480,1400)
	cover.pressed.connect(func():
		if cover.disabled: return
		cover.disabled=true
		hint.hide()
		sway.kill()
		b.game.sound.cue("chest")
		b.game.buzz(60,0.9)
		var t:=box.create_tween()
		t.tween_property(box,"scale",Vector2(1.16,0.78),0.12)
		t.tween_callback(func():
			box.texture=b.art.loot("open")
			b.game.sound.cue("coin"))
		t.tween_property(box,"scale",Vector2(0.9,1.2),0.10)
		t.tween_property(box,"scale",Vector2.ONE,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		glow.create_tween().tween_property(glow,"modulate:a",0.62,0.5)
		spill(b,box,Loot.open(c)))

static func spill(b, box:Control, got:Dictionary):
	var c=b.c
	if got.is_empty():
		b.show_page("")
		return
	var prizes: Array=[]
	if got.weapon!="": prizes.append([b.art.loot(Loot.WEAPONS[got.weapon][0]),got.weapon,"%+d attack. %s"%[Loot.WEAPONS[got.weapon][1],Loot.WEAPONS[got.weapon][2]]])
	if got.charm!="": prizes.append([b.art.loot(Loot.CHARMS[got.charm][0]),got.charm,Loot.CHARMS[got.charm][1]])
	prizes.append([b.art.loot(got.potion),"2 × "+Loot.POTIONS[got.potion][0],Loot.POTIONS[got.potion][1]])
	prizes.append([b.art.mark("coin"),"%d gold"%got.gold,"And %d gem%s, slightly sticky."%[got.gems,"" if got.gems==1 else "s"]])
	var wide:=284.0
	var left:=640.0-(prizes.size()*wide+(prizes.size()-1)*18)/2
	box.create_tween().tween_property(box,"position:y",400.0,0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	for i in prizes.size():
		var k:=Panel.new()
		k.mouse_filter=Control.MOUSE_FILTER_IGNORE
		k.add_theme_stylebox_override("panel",Scrolls.rounded(Color("f7e3b0") if i else Color("ffe9a8"),Color("dca54a"),20,5))
		b.ui.add_child(k)
		k.size=Vector2(wide,292)
		k.pivot_offset=Vector2(wide/2,146)
		b.fixed(b.picture(k,prizes[i][0],0),wide/2-68,12,136,136)
		var l: Label=b.fixed(b.label(k,prizes[i][1],24,RED,true),8,150,wide-16,38)
		l.clip_text=true
		var w: Label=b.fixed(b.label(k,prizes[i][2],19,INK,false,true),14,190,wide-28,94)
		w.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		k.position=Vector2(640-wide/2,330)
		k.scale=Vector2.ZERO
		var t:=k.create_tween().set_parallel()
		var wait:=0.35+i*0.22
		t.tween_property(k,"scale",Vector2.ONE,0.4).set_delay(wait).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(k,"position",Vector2(left+i*(wide+18),116),0.4).set_delay(wait).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_callback(b.game.sound.cue.bind("achievement" if i==0 else "coin",0.8)).set_delay(wait)
	if got.weapon!="":
		var take: Button=b.bar("Take it in hand",func():
			c.equip(got.weapon)
			b.show_page("")
			b.toast(got.weapon+" in hand"),350,628,280,72,-1,RED)
		take.add_theme_font_size_override("font_size",24)
	var on: Button=b.bar("Carry on",func():b.show_page(""),650 if got.weapon!="" else 500,628,280,72,-1,Color("146468"))
	on.add_theme_font_size_override("font_size",24)
	b.game.store_game()
