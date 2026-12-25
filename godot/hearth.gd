extends RefCounted
## The page of the animals: care, tricks, clothes, and what they get up to on their own.
const Pages=preload("res://pages.gd")
const Scrolls=preload("res://scrolls.gd")
const Pets=preload("res://pets.gd")
const Kennel=preload("res://kennel.gd")
const View=preload("res://petview.gd")
const GREEN=Color("2c6b3f")
const RED=Color("b43538")
const INK=Color("442436")
const TABS={"Care":"heart","Tricks":"star","Clothes":"charm","Trips":"pin","Friends":"paw"}

static func pets(b):
	var c=b.c
	if not Pets.has(c,b.companion): b.companion="Dante"
	var pet: String=b.companion
	var info: Dictionary=Pets.KINDS[pet]
	var grown:=Pets.stage(c,pet)
	var step:=Pets.progress(c,pet)
	var k:=Control.new()
	k.custom_minimum_size=Vector2(924,214)
	k.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.rows.add_child(k)
	var mask:=Panel.new()
	mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mask.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	mask.add_theme_stylebox_override("panel",Scrolls.rounded(Color.WHITE,INK,17))
	mask.size=Vector2(400,210)
	k.add_child(mask)
	var v:=View.new()
	v.land=b.art.backdrop({"Dante":"Grasslands","Marmalade":"Grasslands","Bramble":"Forest","Ash":"Snowlands","Sky":"Mountains","Cinder":"Volcano"}[pet])
	v.glow=b.art.GLOW
	v.tex=(func(pose):return b.art.dog(pose,3.0)) if pet=="Dante" else (func(_pose):return b.art.frame(info.art))
	v.wear=Kennel.worn(c,pet)
	v.tall=[0.66,0.76,0.86,0.94][grown]
	v.young=[1.0,0.45,0.0,0.0][grown]
	v.font=b.art.TITLE
	if Kennel.away(c,pet): v.gone="Out. Back in %d hours."%Kennel.hours_left(c,pet)
	v.size=Vector2(400,210)
	mask.add_child(v)
	var edge:=Panel.new()
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var line:=Scrolls.rounded(Color(0,0,0,0),INK,17,4)
	line.draw_center=false
	edge.add_theme_stylebox_override("panel",line)
	edge.size=Vector2(400,210)
	k.add_child(edge)
	var name_: Label=Pages.put(b,b.label(k,pet,34,RED,true),424,0,490,44)
	name_.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	var what: Label=Pages.put(b,b.label(k,"%s %s, level %d.  %s."%[Pets.STAGES[grown],info.kind.to_lower(),Pets.level(c,pet),info.gift],20,INK,false,true),424,44,490,56)
	what.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	what.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	Pages.put(b,Pages.tag(b,k,"heart","Bond %d"%Pets.bond(c,pet),20),424,104,150,34)
	Pages.put(b,Pages.bar(b,k,"",Pets.bond(c,pet)/100.0,Color("ff7d98"),290,20),584,110,310,24)
	Pages.put(b,Pages.tag(b,k,"up","%d / %d"%[step[0],step[1]],20),424,140,150,34)
	Pages.put(b,Pages.bar(b,k,"",float(step[0])/step[1],Color("eba63a"),290,20),584,146,310,24)
	Pages.put(b,Pages.tag(b,k,"star","%d trick%s"%[Kennel.of(c,pet).tricks.size(),"" if Kennel.of(c,pet).tricks.size()==1 else "s"],20),424,176,170,34)
	Pages.put(b,Pages.tag(b,k,"pin","%d adventure%s"%[Kennel.of(c,pet).trips,"" if Kennel.of(c,pet).trips==1 else "s"],20),624,176,240,34)
	var here: String=b.get_meta("den","Care")
	var h=b.line()
	h.add_theme_constant_override("separation",8)
	for t in TABS:
		var btn: Button=b.button(h,t,func():
			b.set_meta("den",t)
			b.refresh(),RED if t==here else Color("146468"),-1,0,58)
		btn.icon=b.art.mark(TABS[t])
		btn.add_theme_constant_override("icon_max_width",32)
		btn.add_theme_font_size_override("font_size",21)
	match here:
		"Care": care(b,pet)
		"Tricks": tricks(b,pet)
		"Clothes": clothes(b,pet)
		"Trips": trips(b,pet)
		"Friends": friends(b,pet)

static func care(b, pet:String):
	var c=b.c
	var h=b.line()
	for play in [true,false]:
		b.button(h,("Play fetch" if pet=="Dante" else "Play together") if play else "Give a treat   •   2 food",b.pet.bind(play),RED if play else Color("146468"),12 if play else 1).disabled=c.world.mode=="Observer" or Kennel.away(c,pet)
	b.heading("In a fight   •   pick one")
	var pick:=Pets.ability(c,pet)
	var g:=Pages.grid(b,3)
	for i in 3:
		var s: Array=Pets.KINDS[pet].skills[i]
		var open_: bool=Pets.bond(c,pet)>=s[1]
		var on: bool=pick and pick[0]==s[0]
		var k:=Scrolls.tile(b,g,s[0],{"stun":"mangry","guard":"mguard","heal":"mheart","strike":"mmight","burn":"mfire","wave":"mspeed","morale":"mhappy","push":"mspeed"}[s[2]],s[4],func():
			Pets.book(c)[pet]["pick"]=i
			b.refresh(),Vector2(300,124),Scrolls.MOSS if on else (Scrolls.CREAM if open_ else Color("d9ccae")))
		k.disabled=not open_ or on
		if not open_: Pages.put(b,Pages.tag(b,k,"lock","Bond %d"%s[1],17),108,88,150,30)
		elif on: Pages.put(b,Pages.tag(b,k,"check","Chosen",17,GREEN),108,88,150,30)
	Pages.pet_stats(b,pet)

static func tricks(b, pet:String):
	var c=b.c
	var next:=Kennel.next(c,pet)
	b.prose("Teach him by tapping in time. Tap a pet in town and choose Trick to show it off." if next!="" else "%s knows everything. It is a little annoying."%pet)
	var g:=Pages.grid(b,2)
	for t in Kennel.TRICKS:
		var q: Array=Kennel.TRICKS[t]
		var mine:=Kennel.knows(c,pet,t)
		var ready_: bool=t==next and Pets.bond(c,pet)>=q[0] and not Kennel.away(c,pet)
		var k:=Scrolls.tile(b,g,"Teach "+t,b.art.mark(q[1]),q[2],func():
			b.revel("trick",func(score:float):
				var ok:=Kennel.teach(c,pet,t,score)
				b.set_meta("den","Tricks")
				b.show_page("Dante")
				b.toast("%s can %s now!"%[pet,t.to_lower()] if ok else "Almost! %s wants to try again."%pet)
				b.game.sound.cue("upgrade" if ok else "close"),q[3],pet),Vector2(456,120),Scrolls.MOSS if mine else (Scrolls.CREAM if ready_ else Color("d9ccae")),t)
		k.disabled=not ready_
		if mine: Pages.put(b,Pages.tag(b,k,"check","Knows it",18,GREEN),108,84,170,30)
		elif ready_: Pages.put(b,Pages.tag(b,k,"enter","Teach it now",18,RED),108,84,200,30)
		else: Pages.put(b,Pages.tag(b,k,"lock","Bond %d"%q[0] if Pets.bond(c,pet)<q[0] else "One at a time",18),108,84,200,30)

static func clothes(b, pet:String):
	var c=b.c
	var owned: Array=Kennel.st(c).owned
	var d:=Kennel.of(c,pet)
	var g:=Pages.grid(b,2)
	for item in Kennel.WARDROBE:
		var w: Array=Kennel.WARDROBE[item]
		var mine: bool=item in owned
		var on: bool=d[w[1]]==item
		var why: String="Three adventures first" if w[3]=="trips" else "Not enough gold"
		var k:=Scrolls.deed(b,g,item,b.art.hat(w[0]),w[4],(func():return Kennel.put_on(c,pet,item)) if mine else (func():return Kennel.buy(c,item) and (Kennel.put_on(c,pet,item) or true)),(item+(" off" if on else " on")),why,Vector2(456,112),Scrolls.MOSS if on else (Scrolls.CREAM if mine or w[2]<=c.town.gold else Color("d9ccae")))
		if on: Pages.put(b,Pages.tag(b,k,"check","Wearing it",18,GREEN),108,76,180,30)
		elif mine: Pages.put(b,Pages.tag(b,k,"enter","Put it on",18),108,76,180,30)
		elif w[3]=="trips": Pages.put(b,Pages.tag(b,k,"pin","%d of 3 adventures"%mini(3,Kennel.trips(c)),18),108,76,240,30)
		else: Pages.put(b,Pages.tag(b,k,"coin",str(w[2]),18,GREEN if c.town.gold>=w[2] else RED),108,76,120,30)

static func trips(b, pet:String):
	var c=b.c
	if Kennel.away(c,pet):
		var t: Array=Kennel.TRIPS[Kennel.of(c,pet).trip]
		Scrolls.matter(b,"mpin",t[0],"%s left a while ago. Back in %d hours. If there is a fight he will come running anyway."%[pet,Kennel.hours_left(c,pet)])
	else: b.prose("Small errands, done alone. He always comes back.")
	var g:=Pages.grid(b,2)
	for id in Kennel.TRIPS:
		var t: Array=Kennel.TRIPS[id]
		var ok:=Kennel.can_go(c,pet,id)
		var k:=Scrolls.deed(b,g,t[0],{"truffle":"mturnip","fox":"mfox","post":"mdeed","moon":"mmoon","bear":"f29","star":"tstar"}[id],t[3]%pet,Kennel.send.bind(c,pet,id),"%s trots off."%pet,"Not today",Vector2(456,134),Scrolls.CREAM if ok else Color("d9ccae"))
		k.disabled=k.disabled or not ok
		Pages.put(b,Pages.tag(b,k,"time","%d hours"%t[1],18),108,98,140,30)
		if Pets.stage(c,pet)<t[2]: Pages.put(b,Pages.tag(b,k,"lock","When %s"%Pets.STAGES[t[2]].to_lower(),18),250,98,190,30)
		elif ok: Pages.put(b,Pages.tag(b,k,"enter","Send",18,RED),250,98,130,30)

static func friends(b, pet:String):
	var c=b.c
	var g:=Pages.grid(b,3)
	for name in Pets.KINDS:
		var mine: bool=Pets.has(c,name)
		var k:=Scrolls.tile(b,g,name if mine else "Somebody new "+name,b.art.frame(Pets.KINDS[name].art),"%s, bond %d"%[Pets.STAGES[Pets.stage(c,name)],Pets.bond(c,name)] if mine else Pets.KINDS[name].home,func():
			b.companion=name
			b.set_meta("den","Care")
			b.show_page("Dante"),Vector2(300,122),(Scrolls.MOSS if name==pet else Scrolls.CREAM) if mine else Color("d9ccae"),name if mine else "Not met yet")
		if not mine:
			k.disabled=true
			for q in k.get_children():
				if q is TextureRect: q.modulate=Color(0.12,0.07,0.14,0.5)
	if pet!="Dante":
		var walks: bool=c.world.get("friend","")==pet
		b.button(b.rows,"Stay at home" if walks else "Walk with me",func():
			c.world["friend"]="" if walks else pet
			b.refresh(),Color("146468"),12)
