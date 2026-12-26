extends RefCounted
## The builders, the settings and a citizen's own page, in the same dress as all the others.
const Pages=preload("res://pages.gd")
const Scrolls=preload("res://scrolls.gd")
const Works=preload("res://works.gd")
const Wonders=preload("res://wonders.gd")
const Estate=preload("res://estate.gd")
const Voices=preload("res://voices.gd")
const Talk=preload("res://talk.gd")
const GREEN=Color("2c6b3f")
const RED=Color("b43538")
const INK=Color("442436")
const TEAL=Color("146468")
const DULL=Color("d9ccae")
const SHELVES={"All":[],"Food":["House","Farm","Bakery","Mill","Tavern","Hospital"],"Work":["Sawmill","Quarry","Mine","Forge","Market","Warehouse","Port","Bridge","Stables"],"Crown":["Castle","Town hall","Church","School","Library","Mage tower"],"Walls":["Barracks","Wall","Gate","Watchtower"]}

static func tabs(b, all:Array, here:String, what:Callable):
	var h=b.line()
	h.add_theme_constant_override("separation",8)
	for t in all:
		var btn: Button=b.button(h,t,what.bind(t),RED if t==here else TEAL,-1,0,56)
		btn.add_theme_font_size_override("font_size",20 if all.size()>4 else 22)

static func build(b):
	var c=b.c
	var t=c.town
	var busy: int=t.projects.size()
	Scrolls.tally(b,[["mwood",mini(t.wood,99999),"wood"],["mstone",mini(t.stone,99999),"stone"],["mcoin",mini(t.gold,99999),"gold"],["msleep",maxi(0,t.beds()-t.people.size()),"free beds"]])
	if busy:
		var active: Array[String]=[]
		for job in t.projects: active.append("%s (%dh)"%[job.kind,job.remaining])
		b.label(b.rows,"Crews: "+", ".join(active),21,INK,true)
	var here: String=b.get_meta("shelf","All")
	if not t.bare or t.buildings.size()>=5:
		tabs(b,SHELVES.keys(),here,func(s):
			b.set_meta("shelf",s)
			b.set_meta("build_page",0)
			b.refresh())
	else: here="All"
	var plans: Array=(t.FIRST+t.PLANS.keys().filter(func(k):return k not in t.FIRST) if t.bare else t.PLANS.keys())
	if here!="All": plans=plans.filter(func(k):return k in SHELVES[here])
	if c.world.get("farmstead",false)==true and t.level("House")==0: plans=["House","Farm"] # earn, then expand
	var pages_: int=maxi(1,ceili(plans.size()/3.0))
	var page_: int=clampi(int(b.get_meta("build_page",0)),0,pages_-1)
	if b.goal().get("build","") in plans and b.c.world.tutor and b.get_meta("build_page",-1)==-1: page_=plans.find(b.goal().build)/3
	var nav=b.line()
	var prev: Button=b.button(nav,"Previous",func():
		b.set_meta("build_page",maxi(0,page_-1))
		b.refresh(),TEAL,-1,0,52)
	prev.disabled=page_==0
	b.label(nav,"Page %d / %d"%[page_+1,pages_],23,INK,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var next: Button=b.button(nav,"Next",func():
		b.set_meta("build_page",mini(pages_-1,page_+1))
		b.refresh(),TEAL,-1,0,52)
	next.disabled=page_>=pages_-1
	var g:=Pages.grid(b,3)
	for plan in plans.slice(page_*3,page_*3+3):
		var lvl: int=t.level(plan)
		var price: Array=t.price(plan)
		var have: Array=[t.wood,t.stone,t.gold]
		var enough: bool=t.unlimited or (price[0]<=t.wood and price[1]<=t.stone and price[2]<=t.gold)
		var job:={}
		for q in t.projects:
			if q.kind==plan: job=q
		var key: String=("Upgrade" if lvl else "Build")+("  •  %d gold"%price[2] if price[2] else "  •  %dw %ds"%[price[0],price[1]])
		if b.menu_buttons.has(key): key+=" "+plan
		var k:=Pages.card(b,g,key,Vector2(300,190),b.open_site.bind(plan),Scrolls.MOSS if job else (Scrolls.CREAM if enough else DULL))
		var pic: TextureRect=Pages.put(b,b.picture(k,b.art.stage_of(plan,maxi(1,lvl)),0),6,6,112,112)
		if lvl==0: pic.modulate=Color(1,1,1,0.55)
		var l: Label=Pages.put(b,b.label(k,plan,23,RED,true),120,8,174,32)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		l=Pages.put(b,b.label(k,t.BENEFIT[plan],18,INK,false,true),120,38,174,50)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		l.add_theme_constant_override("line_spacing",-4)
		Pages.put(b,Pages.tag(b,k,"up" if lvl else "hammer","Level %d"%lvl if lvl else "New",18,GREEN if lvl else INK),120,90,160,30)
		if job: Pages.put(b,Pages.tag(b,k,"time","%d hours left"%job.remaining,20,GREEN),16,142,260,34)
		else:
			var x:=12.0
			for i in 3:
				if price[i]<=0: continue
				Pages.put(b,Pages.tag(b,k,["wood","stone","coin"][i],str(price[i]),19,GREEN if have[i]>=price[i] or t.unlimited else RED),x,142,96,34)
				x+=94
		if b.goal().get("build","")==plan and c.world.tutor: b.wanted=k
	if Wonders.open(c): b.button(b.rows,"Great works",b.show_page.bind("Works"),TEAL,-1,0,52)

## ---- settings

static func settings(b):
	var game=b.game
	Scrolls.opening(b,b.art.shell("fine"),[[b.art.station("globe"),0.14,0.74,0],[b.art.frame(9),0.36,0.84],[b.art.dog("Sleeping",1.0),0.52,0.42],[b.art.frame(39),0.68,0.84,-1],[b.art.station("books"),0.87,0.94,0]],"Turn it up, turn it down","The bard would like it noted that he is never too loud.",0.6)
	b.heading("Sound")
	for key in game.sound.levels:
		var k:=Panel.new()
		k.custom_minimum_size=Vector2(924,72)
		k.mouse_filter=Control.MOUSE_FILTER_IGNORE
		k.add_theme_stylebox_override("panel",Scrolls.rounded(Scrolls.CREAM,Color("8a5f3c"),16,3))
		b.rows.add_child(k)
		Pages.put(b,b.picture(k,b.art.mark({"Music":"talk","Effects":"hammer","Ambience":"grass"}[key]),0),14,10,52,52)
		var l: Label=Pages.put(b,b.label(k,key,24,RED,true),80,18,170,36)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		for i in 10:
			var pip:=Panel.new()
			pip.mouse_filter=Control.MOUSE_FILTER_IGNORE
			pip.add_theme_stylebox_override("panel",Scrolls.rounded(Color("eba63a") if i<roundi(game.sound.levels[key]*10) else Color("d9c59a"),INK,8,3))
			k.add_child(pip)
			pip.position=Vector2(360+i*42,20)
			pip.size=Vector2(34,32)
		for d in [-0.1,0.1]:
			var btn: Button=b.button(k,("Quieter " if d<0 else "Louder ")+key,func():
				game.sound.levels[key]=clampf(game.sound.levels[key]+d,0,1)
				game.settings(true)
				game.sound.cue("pop")
				b.refresh(),TEAL,-1,64,56)
			btn.text="−" if d<0 else "+"
			btn.add_theme_font_size_override("font_size",32)
			b.fixed(btn,280 if d<0 else 844,8,66,56)
	b.heading("Picture and thumbs")
	var g:=Pages.grid(b,3)
	switch(b,g,"Graphics","star",["Auto","High","Low"][game.graphics],["Eases off when it gets slow.","Everything, always.","Fewer extras, longer battery."][game.graphics],func():
		game.graphics=(game.graphics+1)%3
		game.apply_graphics())
	switch(b,g,"Art style","home","Paper craft" if game.Paper.on else "Painted","Cut-outs with thick outlines." if game.Paper.on else "The storybook paintings.",func():
		game.dress_world(not game.Paper.on))
	switch(b,g,"3D town art","home","On" if game.stage.spatial_art else "Off","Original 3D village preview; classic rigs remain for unsupported roles.",func():
		game.stage.spatial_art=not game.stage.spatial_art)
	switch(b,g,"Frame limit","speed",str(game.frame_limit) if game.frame_limit else "Auto","Low graphics caps play at 30 FPS." if game.graphics==2 else "Auto adapts to screen and load.",func():
		game.frame_limit={0:30,30:60,60:120,120:0}[game.frame_limit]
		game.auto_limit=0
		game.clock_.clear())
	switch(b,g,"Reduce motion","star","On" if game.reduced_motion else "Off","Disable camera jolts, battle zoom and impact flashes.",func():
		game.reduced_motion=not game.reduced_motion)
	switch(b,g,"Speed readout","time","On" if game.gauge else "Off","Shows pictures per second in the corner.",func():
		game.gauge=not game.gauge)
	switch(b,g,"Joystick","pin","On" if game.joystick else "Off","Walk with a stick, or by tapping.",func():
		game.joystick=not game.joystick)
	switch(b,g,"Vibration","might","On" if game.vibration else "Off","A small thump when something lands.",func():
		game.vibration=not game.vibration
		game.buzz(40,0.7))
	switch(b,g,"Text contrast","star","On" if game.contrast else "Off","Black or white text with a contrasting outline.",func():
		game.contrast=not game.contrast)
	switch(b,g,"Battle pads","speed",str(game.layout_index+1)+"/6","Large, lower, upper: "+", ".join(game.LAYOUTS[game.layout_index]),func():
		game.layout_index=(game.layout_index+1)%game.LAYOUTS.size())
	switch(b,g,"Tips","talk","On" if game.tutorial else "Off","Hints and glowing buttons.",func():
		game.tutorial=not game.tutorial
		if b.c: b.c.world.tutor=game.tutorial)
	var c=b.c
	if c and not c.battle.active:
		b.heading("Fights")
		g=Pages.grid(b,3)
		for i in 3:
			var on: bool=c.world.get("trial",1)==i
			Scrolls.tile(b,g,b.TRIALS[i][0],["mheart","mguard","mmight"][i],b.TRIALS[i][1],func():
				c.world["trial"]=i
				b.refresh(),Vector2(300,112),Scrolls.MOSS if on else Scrolls.CREAM)
	event_packs(b)
	b.link("Credits and licenses","Credits",8)

static func switch(b, g:Control, title:String, icon:String, state:String, words:String, what:Callable):
	var k:=Scrolls.tile(b,g,title,"m"+icon,words,func():
		what.call()
		b.game.settings(true)
		b.refresh(),Vector2(300,124),Scrolls.MOSS if state in ["On","Auto","High","120"] else Scrolls.CREAM)
	Pages.put(b,Pages.tag(b,k,"check" if state!="Off" else "lock",state,19,GREEN if state!="Off" else INK),108,88,170,30)

## ---- a person

static func citizen(b):
	var c=b.c
	var p: Dictionary=c.town.people[b.index]
	var k:=Control.new()
	k.custom_minimum_size=Vector2(924,252)
	k.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.rows.add_child(k)
	var home: String={"Baker":"timber","Innkeeper":"timber","Smith":"stone","Healer":"timber","Merchant":"timber","Scholar":"fine","Knight":"stone","Wizard":"stone"}.get(p.job,"plank")
	Scrolls.painting(k,b.art.shell(home),[],Rect2(0,0,300,248),0.75)
	var f=b.portrait(k,p,236,true,true)
	f.position=Vector2(32,8)
	f.bare=true
	f.size=Vector2(236,236)
	var name_: Label=Pages.put(b,b.label(k,p.name,32,RED,true),320,0,600,44)
	name_.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	name_.clip_text=true
	var what: Label=Pages.put(b,b.label(k,"%s, %d   •   %s   •   %s"%[p.job if p.age>=16 else Estate.rank(p),p.age,p.trait,p.activity.to_lower()],21,INK,true),320,44,600,32)
	what.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	what.clip_text=true
	var cloud:=Panel.new()
	cloud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	cloud.add_theme_stylebox_override("panel",Scrolls.rounded(Color("fffaf0"),INK,18,3))
	k.add_child(cloud)
	cloud.position=Vector2(320,82)
	cloud.size=Vector2(596,106)
	var quote: Label=Pages.put(b,b.label(cloud,"“%s”"%Talk.tidy(Voices.say(p,c,b.chat),c),21,INK,false,true),16,8,564,92)
	quote.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	quote.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	Pages.put(b,Pages.tag(b,k,"heart","Trust %d"%p.trust,20),320,202,140,36)
	Pages.put(b,Pages.bar(b,k,"",p.trust/100.0,Color("ff7d98"),420,20),470,208,440,26)
	var g:=Pages.grid(b,2)
	if c.world.place==0: Scrolls.tile(b,g,"Go and talk","mtalk","About the weather, the neighbors, and whatever is in the soup.",func():b.game.meet(b.index),Vector2(456,104),Scrolls.CREAM)
	Scrolls.deed(b,g,"Give a gift   •   10 gold","mheart","Something small, wrapped badly, remembered for years.",c.town.gift.bind(b.index),"A gesture remembered.","You need 10 gold",Vector2(456,104),Scrolls.ROSE,"Give a gift")
	b.heading("How they are")
	Pages.person(b,p)
	b.heading("What they want")
	Scrolls.strip(b,"mstar","To %s."%p.ambition.to_lower())
	if p.age>=16:
		b.button(b.rows,"Job: "+("Ruler appointed" if p.get("appointed",false) else "Self-directed"),func():
			p["appointed"]=not p.get("appointed",false)
			b.game.store_game()
			b.refresh(),TEAL)
	Scrolls.strip(b,"mmoon","Keeps the faith of the %s."%p.belief)
	if p.memories:
		b.heading("What they remember")
		for memory in p.memories: Scrolls.strip(b,Scrolls.omen(memory) if Scrolls.omen(memory)!="" else "mdeed",p.name.split(" ")[0]+" "+memory)

static func event_packs(b):
	var c=b.c
	if not c or c.world.mode!="Sandbox" or not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): return
	b.heading("Sandbox event packs")
	b.prose("%d custom events. Copy a template, edit the JSON offline and paste it to replace this kingdom’s pack."%c.director.custom.size())
	b.button(b.rows,"Copy current pack or example",func():
		DisplayServer.clipboard_set(c.world.get("events_json",JSON.stringify({"version":1,"events":[{"tone":"calm","story":"A miller offers to teach the village.","choices":[{"label":"Hold a class","effects":{"gold":-5,"happiness":4},"result":"The first loaf goes to the teacher."},{"label":"Wait","effects":{},"result":"The miller heads home."}]}]})))
		b.toast("Event pack copied."))
	if c.director.pending:
		b.prose("Resolve the current crisis before changing packs.")
		return
	b.button(b.rows,"Import from clipboard",func():
		var source:=DisplayServer.clipboard_get()
		var cards:Array=c.director.parse_pack(source)
		if not cards:
			b.toast("Invalid pack. Existing events kept.")
			return
		c.world["events_json"]=source
		c.director.custom=cards
		b.refresh())
	if c.director.custom:
		b.button(b.rows,"Remove custom events",func():
			c.world.erase("events_json")
			c.director.custom=[]
			b.refresh())
