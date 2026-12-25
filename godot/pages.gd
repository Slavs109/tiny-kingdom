extends RefCounted
## Pages made of pictures: the farm, the stores, the notice board, talents. b is the book they are written in.
const Paper=preload("res://papercraft.gd")
const Estate=preload("res://estate.gd")
const Tasks=preload("res://tasks.gd")
const Rooms=preload("res://rooms.gd")
const Works=preload("res://works.gd")
const INK=Color("442436")
const PAPER=Color("fff2c9")
const TEAL=Color("146468")
const RED=Color("b43538")
const DARK=Color("39243c")
const SEASONS={"Spring":"luck","Summer":"sun","Autumn":"pumpkin","Winter":"water"}

static func open(b, page:String):
	match page:
		"Herd": herd(b)
		"Animal": animal(b)
		"Fields": fields(b)
		"Crop": crop(b)
		"Goods": goods(b)
		"Board": board(b)
		"Caravan": caravan(b)
		"Stats": stats(b)
		"Deeds": deeds(b)

## ---- bits and pieces

static func pic(b, parent:Control, key:String, size:float) -> TextureRect:
	return b.picture(parent,b.art.mark(key),size)

## A picture with a few words after it.
static func tag(b, parent:Control, key:String, text:String, size:=22, color:=INK) -> HBoxContainer:
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",5)
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	pic(b,h,key,size*1.55)
	var l: Label=b.label(h,text,size,color,true)
	l.size_flags_horizontal=Control.SIZE_FILL
	return h

static func bar(b, parent:Control, key:String, value:float, color:Color, wide:=150.0, tall:=17.0) -> Control:
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",7)
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	if key!="": pic(b,h,key,tall*1.75)
	var back:=Panel.new()
	back.custom_minimum_size=Vector2(wide,tall)
	back.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var s:=StyleBoxFlat.new()
	s.bg_color=Color("3a2438")
	s.set_corner_radius_all(int(tall/2))
	back.add_theme_stylebox_override("panel",s)
	h.add_child(back)
	var f:=Panel.new()
	var k:=clampf(value,0,1)
	f.position=Vector2(3,3)
	f.size=Vector2(maxf(tall-6,(wide-6)*k),tall-6)
	f.visible=k>0.01
	f.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var q:=StyleBoxFlat.new()
	q.bg_color=color
	q.set_corner_radius_all(int(tall/2)-2)
	f.add_theme_stylebox_override("panel",q)
	back.add_child(f)
	return h

static func health(v:float) -> Color:
	return Color("d9473f") if v<0.3 else (Color("eba63a") if v<0.6 else Color("56b56e"))

## Little squares, filled as far as one has got.
static func pips(parent:Control, n:int, most:int, color:Color, size:=17.0):
	var h:=HBoxContainer.new()
	h.add_theme_constant_override("separation",4)
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	parent.add_child(h)
	for i in most:
		var p:=Panel.new()
		p.custom_minimum_size=Vector2(size,size)
		p.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var s:=StyleBoxFlat.new()
		s.bg_color=color if i<n else Color("d9c79a")
		s.border_color=INK
		s.set_border_width_all(2)
		s.set_corner_radius_all(int(size*0.3))
		p.add_theme_stylebox_override("panel",s)
		h.add_child(p)

static func grid(b, columns:int) -> GridContainer:
	var g:=GridContainer.new()
	g.columns=columns
	g.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation",12)
	g.add_theme_constant_override("v_separation",12)
	b.rows.add_child(g)
	return g

## A card one can press.
static func card(b, parent:Control, title:String, size:Vector2, what:Callable, color:=Color("f7e3b0")) -> Button:
	var c: Button=b.button(parent,title,what,color,-1,int(size.x),int(size.y))
	c.text=""
	c.size_flags_horizontal=Control.SIZE_FILL
	for state in ["normal","pressed","hover","disabled"]:
		var s: StyleBoxFlat=b.leather({"normal":color,"pressed":color.darkened(0.12),"hover":color.lightened(0.05),"disabled":Color("d3c6a6")}[state],Color("8a5f3c"),16,3)
		s.shadow_size=2
		c.add_theme_stylebox_override(state,s)
	return c

static func column(parent:Control, gap:=6) -> VBoxContainer:
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	v.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	v.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(v)
	return v

static func lines(text:String, wide:int) -> String:
	var out:=""
	var row:=0
	for w in text.split(" "):
		if row>0 and row+w.length()>wide:
			out+="\n"
			row=0
		elif row>0: out+=" "
		out+=w
		row+=w.length()+1
	return out

static func put(b, c:Control, x:float, y:float, w:float, h:float):
	if c is Label and c.autowrap_mode!=TextServer.AUTOWRAP_OFF:      # its width first, then its lines
		c.autowrap_mode=TextServer.AUTOWRAP_OFF
		b.fixed(c,x,y,w,h)
		c.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	return b.fixed(c,x,y,w,h)

static func tabs(b, here:String):
	var r=b.line()
	for t in [["Herd","Animals","paw"],["Fields","Fields","wheat"],["Goods","Stores","box"]]:
		b.button(r,t[1],b.show_page.bind(t[0]),RED if t[0]==here else TEAL,b.art.mark(t[2]),0,60)

## The animal itself, as it stands in the pasture.
static func animal_pic(b, parent:Control, a:Dictionary, size:float) -> Control:
	var tex=Paper.coated(b.art.beast(Estate.KINDS[a.kind][5]),a.coat)
	var p: Control
	if Paper.rigged(tex):
		p=b.Face.new()
		p.ruler=tex
		p.bare=true
		p.whole=true
		p.custom_minimum_size=Vector2.ONE*size
		parent.add_child(p)
	else: p=b.picture(parent,tex,size)
	p.modulate=Paper.hide(tex,Estate.COATS[a.coat])
	return p

## ---- the farm

static func herd(b):
	var c=b.c
	var s:=Estate.st(c)
	tabs(b,"Herd")
	if c.town.level("Farm")==0:
		b.prose("Build a farm first. The animals come with it.")
		return
	var r=b.line()
	tag(b,r,"paw","%d / %d"%[s.herd.size(),8+4*c.town.level("Farm")])
	for i in 2 if c.town.level("Farm")>1 else 1: bar(b,r,"grass",s.grass[i]/100.0,health(s.grass[i]/100.0),120)
	tag(b,r,"wheat","%d"%c.town.stock.grain)
	var g:=grid(b,4)
	var all: Array=s.herd.duplicate()
	all.sort_custom(func(x,y):return Estate.KINDS.keys().find(x.kind)*1000-x.days<Estate.KINDS.keys().find(y.kind)*1000-y.days)
	for a in all:
		var k:=card(b,g,a.name,Vector2(222,146),b.open_animal.bind(a.id),Color("f7e3b0") if a.pen==0 or a.kind=="hen" else Color("dcebc4"))
		var big:=92.0*(0.62+0.38*Estate.size(a))
		put(b,animal_pic(b,k,a,0),8+(92-big)/2,8+92-big,big,big)
		var name_=put(b,b.label(k,a.name,20,INK,true),8,106,206,32)
		name_.clip_text=true
		put(b,pic(b,k,"male" if a.sex=="m" else "female",0),104,8,28,28)
		if not Estate.grown(a): put(b,pic(b,k,"baby",0),136,8,30,30)
		elif a.due>=0: put(b,pic(b,k,"heart",0),136,8,30,30)
		if a.ready: put(b,pic(b,k,Estate.KINDS[a.kind][2],0),172,6,38,38)
		var v:=column(k,3)
		put(b,v,104,46,112,60)
		bar(b,v,"stew",a.fed/100.0,health(a.fed/100.0),74,13)
		bar(b,v,"star",(a["yield"]+a.hardy+a.growth)/15.0,Color("eba63a"),74,13)
	if s.herd.is_empty(): b.prose("The meadow is empty. Caravans bring animals every fourth day.")

static func animal(b):
	var c=b.c
	var a:=Estate.animal(c,b.beast)
	if a.is_empty():
		b.prose("Not here any more.")
		b.link("All animals","Herd",1)
		return
	var k: Array=Estate.KINDS[a.kind]
	var r=b.line()
	animal_pic(b,r,a,176)
	var v:=column(r,5)
	var top:=HBoxContainer.new()
	v.add_child(top)
	b.label(top,a.name,32,RED,true).size_flags_horizontal=Control.SIZE_FILL
	pic(b,top,"male" if a.sex=="m" else "female",34)
	b.label(top,"%s %s   •   %d days"%[Estate.COAT_NAMES[a.coat],a.kind,a.days],22,INK)
	bar(b,v,"stew",a.fed/100.0,health(a.fed/100.0),260)
	bar(b,v,"heart",a.love/100.0,Color("ff5f86"),260)
	if not Estate.grown(a): bar(b,v,"baby",float(a.days)/k[0],Color("5aa2e8"),260)
	elif a.due>=0: tag(b,v,"baby","in %d days"%a.due)
	var side:=column(r,6)
	for t in [["yield",k[2]],["hardy","guard"],["growth","up"]]:
		var h:=HBoxContainer.new()
		h.add_theme_constant_override("separation",8)
		side.add_child(h)
		pic(b,h,t[1],32)
		pips(h,a[t[0]],5,Color("eba63a"),20)
	var act=b.line()
	var free: bool=c.world.mode!="Observer"
	b.button(act,"Pet",func():
		Estate.pet(c,a)
		b.game.sound.cue("tap")
		b.refresh(),RED,b.art.mark("heart"))
	if a.ready:
		b.button(act,"Collect",func():
			Estate.collect(c,a)
			b.refresh(),TEAL,b.art.mark(k[2])).disabled=not free
	if c.town.level("Farm")>1 and a.kind!="hen":
		b.button(act,"Move",func():
			a.pen=1-a.pen
			b.refresh()
			b.toast("Off to the %s meadow."%["north","south"][a.pen]),TEAL,b.art.mark("grass")).disabled=not free
	b.button(act,"Sell  %d"%Estate.animal_price(a),func():
		var got:=Estate.sell_animal(c,a.id)
		b.game.sound.cue("coin")
		b.show_page("Herd")
		b.toast("%s has a new home. +%d gold."%[a.name,got]),DARK,b.art.mark("coin")).disabled=not free
	# the family
	var kin: Array=[]
	for q in Estate.st(c).herd:
		if q.name in [a.mother,a.father]: kin.append([q,"Parent"])
		elif a.name in [q.mother,q.father]: kin.append([q,"Young"])
		elif q!=a and a.mother!="" and q.mother==a.mother: kin.append([q,"Sibling"])
	if kin or a.mother!="":
		b.heading("Family")
		if a.mother!="": b.prose("Born to %s and %s."%[a.mother,a.father])
		faces(b,kin.map(func(q):return [q[0],q[0].name,q[1]]),func(q):b.open_animal(q.id))
	if Estate.grown(a):
		var likes: Array=[]
		for q in Estate.st(c).herd:
			if q!=a and Estate.no_match(c,a,q)=="": likes.append([q,q.name,"★ %d%s"%[q["yield"]+q.hardy+q.growth,"  kin" if Estate.kin(a,q) else ""]])
		b.heading("Choose a mate")
		if likes.is_empty(): b.prose("Nobody suitable just now. It takes two grown ones, fed, and room on the farm.")
		else:
			b.prose("Young ones take after both. Close kin make weaker young.")
			faces(b,likes,func(q):
				if free and Estate.pair(c,a,q):
					b.game.sound.cue("achievement")
					b.refresh()
					b.toast("%s and %s. Give it %d days."%[a.name,q.name,k[1]]))
	b.link("All animals","Herd",1)

static func faces(b, all:Array, what:Callable):
	var g:=grid(b,6)
	for q in all.slice(0,18):
		var k:=card(b,g,q[1],Vector2(144,136),what.bind(q[0]))
		put(b,animal_pic(b,k,q[0],0),34,6,76,76)
		put(b,b.label(k,q[1],19,INK,true),2,80,140,26)
		put(b,b.label(k,q[2],17,Color("6d4a55")),2,104,140,24)

static func fields(b):
	var c=b.c
	tabs(b,"Fields")
	if c.town.level("Farm")==0:
		b.prose("Build a farm first.")
		return
	var r=b.line()
	tag(b,r,SEASONS[c.town.season],c.town.season)
	tag(b,r,"water","%d in the well"%c.town.stock.water)
	tag(b,r,"hoe","Your own farm" if c.world.get("farmstead",false)==true and c.town.people.is_empty() else "%d farmers"%c.town.people.filter(func(p):return p.job=="Farmer").size())
	if c.world.get("farmstead",false)==true:
		var actions=b.line()
		b.button(actions,"Harvest ripe crops",func():
			var total:=0
			for i in Estate.plots(c):
				if Estate.ripe(Estate.st(c).fields[i]):
					var got:=Estate.reap(c,i,true)
					total+=got[1]
			print("TK_FARM_HARVEST ",total)
			b.toast("Harvested %d crops"%total if total>0 else "Nothing ripe yet.")
			b.game.store_game()
			b.refresh(),TEAL)
		b.button(actions,"Water fields",func():
			var total:=0
			for i in Estate.plots(c):
				if Estate.water(c,i): total+=1
			b.toast("Watered %d fields"%total)
			b.game.store_game()
			b.refresh(),TEAL)
		b.button(actions,"Sell produce",b.show_page.bind("Goods"),TEAL)
	var g:=grid(b,3)
	for i in (Estate.plots(c) if c.world.get("farmstead",false)==true else 6):
		var open_: bool=i<Estate.plots(c)
		var f: Dictionary=Estate.st(c).fields[i]
		var k:=card(b,g,"Field %d"%(i+1),Vector2(300,164),b.open_field.bind(i),Color("e8c99a") if open_ else Color("cbbd9b"))
		k.disabled=not open_
		if not open_:
			put(b,pic(b,k,"lock",0),118,24,64,64)
			put(b,b.label(k,"Farm level %d"%i,21,INK,true),0,98,300,36)
			continue
		var crop_: String=f.crop if f.crop else f.plan
		var full: float=Estate.CROPS[crop_][0]*24.0
		put(b,b.picture(k,b.art.plant(crop_,2 if Estate.ripe(f) else (1 if f.age>full*0.35 else 0)),0),10,8,104,104)
		put(b,pic(b,k,crop_,0),4,112,44,44)
		put(b,b.label(k,Estate.title(crop_),20,INK,true),46,116,124,34).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var v:=column(k,5)
		put(b,v,122,14,170,96)
		bar(b,v,"time",f.age/full,Color("56b56e"),122)
		bar(b,v,"water",f.wet/26.0,Color("4aa3e0"),122)
		bar(b,v,"grass",f.soil/100.0,Color("a86f3a"),122)
		if Estate.ripe(f): put(b,tag(b,k,"check","Ripe",20),180,114,112,36)
		else: put(b,tag(b,k,"time","%d h"%ceili((full-f.age)/(1.0 if f.wet>0 else 0.45)),20),180,114,112,36)
	b.prose("The same crop twice tires the soil. Tap a ripe bed in the world to bring in a third more than the farmers do.")

static func crop(b):
	var c=b.c
	var f: Dictionary=Estate.st(c).fields[b.bed]
	var r=b.line()
	tag(b,r,"grass","Soil %d%%"%f.soil)
	tag(b,r,SEASONS[c.town.season],c.town.season)
	if f.last!="": tag(b,r,f.last,"last here")
	var g:=grid(b,4)
	for k_ in Estate.CROPS:
		var d: Array=Estate.CROPS[k_]
		var k:=card(b,g,Estate.title(k_),Vector2(222,196),func():
			if c.world.mode=="Observer": return
			Estate.sow(c,b.bed,k_)
			b.game.sound.cue("food")
			b.show_page("")
			b.toast(Estate.title(k_)+" sown."),Color("dcebc4") if k_==f.crop else Color("f7e3b0"))
		put(b,pic(b,k,k_,0),12,8,88,88)
		put(b,b.label(k,Estate.title(k_),22,RED,true),4,96,214,32)
		put(b,b.label(k,lines(Estate.LINES[k_],22),17,Color("6d4a55")),4,126,214,56)
		var v:=column(k,1)
		put(b,v,108,10,110,90)
		tag(b,v,"time","%d days"%d[0],17)
		tag(b,v,"coin",str(Estate.price(c,k_)),17)
		tag(b,v,SEASONS[d[2]],d[2],17,Color("2c6b3f") if d[2]==c.town.season else INK)

## ---- the stores

static func trend(c, g:String) -> Array:
	var d: float=Estate.st(c).demand.get(g,1.0)
	return ["↑",Color("2c6b3f")] if d>1.08 else (["↓",RED] if d<0.92 else ["",INK])

static func goods(b):
	var c=b.c
	var s:=Estate.st(c)
	tabs(b,"Goods")
	var r=b.line()
	tag(b,r,"box","%d / %d"%[Estate.held(c),Estate.capacity(c)])
	tag(b,r,"coin","%d earned"%s.earned)
	if s.spoiled>0: tag(b,r,"low","%d spoiled last night"%s.spoiled,22,RED)
	if Estate.caravan_here(c): b.button(r,"Caravan",b.show_page.bind("Caravan"),RED,b.art.mark("cart"),0,54)
	var keys: Array=s.store.keys()
	keys.sort_custom(func(x,y):return Estate.price(c,x)>Estate.price(c,y))
	if keys.is_empty(): b.prose("The shelves are bare. Crops, milk and wool land here, and the shops turn them into better things.")
	else: b.prose("Tap to sell one. The more you sell of a thing, the less it fetches, until tomorrow.")
	var g:=grid(b,5)
	for k_ in keys:
		var k:=card(b,g,Estate.title(k_),Vector2(176,172),func():
			if c.world.mode=="Observer" or Estate.has(c,k_)==0: return
			var got:=Estate.sell(c,k_,1)
			b.game.sound.cue("coin")
			b.refresh()
			b.toast("+%d gold"%got)
			print("TK_FARM_SALE ",got))
		put(b,pic(b,k,k_,0),12,8,78,78)
		put(b,b.label(k,"×%d"%s.store[k_],27,INK,true),88,12,84,36)
		var t:=trend(c,k_)
		put(b,b.label(k,"%d%s"%[Estate.price(c,k_),t[0]],25,t[1],true),100,48,72,34)
		put(b,b.label(k,Estate.title(k_),18,INK,true),2,84,172,28)
		if k_ in Estate.ROTS and c.town.level("Warehouse")<3: put(b,pic(b,k,"time",0),6,4,24,24)
		var all: Button=b.button(k,"Sell all "+k_,func():
			if c.world.mode=="Observer": return
			var got:=Estate.sell(c,k_,999)
			b.game.sound.cue("coin")
			b.refresh()
			b.toast("+%d gold"%got)
			print("TK_FARM_SALE ",got),TEAL,-1,0,44)
		all.text="All"
		put(b,all,18,116,140,44)
	b.heading("What becomes what")
	for k_ in Estate.GOODS:
		var d: Array=Estate.GOODS[k_]
		var h=b.line()
		var lit: bool=c.town.level(d[1])>0
		for q in d[2]: tag(b,h,q,"×%d"%d[2][q],21,Color("2c6b3f") if Estate.has(c,q)>=d[2][q] else INK)
		b.label(h,"→",28,INK,true).size_flags_horizontal=Control.SIZE_FILL
		b.picture(h,b.art.stage_of(d[1],3),52).modulate=Color.WHITE if lit else Color(0.3,0.25,0.3,0.6)
		b.label(h,"→",28,INK,true).size_flags_horizontal=Control.SIZE_FILL
		tag(b,h,k_,"%s   •   %d gold%s"%[Estate.title(k_),Estate.price(c,k_),"" if lit else "   •   needs a "+d[1].to_lower()],21)
	b.link("Wood, stone and metals","Market",0)

static func caravan(b):
	var c=b.c
	if not Estate.caravan_here(c):
		b.prose("The caravan comes every fourth day, from seven in the morning until eight at night.")
		return
	var s:=Estate.st(c)
	b.heading("They will pay double for")
	var r=b.line()
	for g in s.caravan.want:
		var k:=card(b,r,"Sell "+g,Vector2(440,120),func():
			if c.world.mode!="Observer" and Estate.sell_caravan(c,g):
				b.game.sound.cue("coin")
				b.refresh()
				b.toast("+%d gold"%Estate.caravan_price(c,g))
			else: b.toast("You have none."))
		put(b,pic(b,k,g,0),16,12,96,96)
		put(b,b.label(k,"%s\n%d gold each   •   you have %d"%[Estate.title(g),Estate.caravan_price(c,g),Estate.has(c,g)],22,INK,true),116,12,316,96)
	b.heading("And they have brought")
	if s.caravan.offer.is_empty(): b.prose("Nothing with legs, this time.")
	var g:=grid(b,3)
	for a in s.caravan.offer:
		var cost:=Estate.animal_price(a)*13/10
		var k:=card(b,g,"Buy "+a.name,Vector2(300,136),func():
			if c.world.mode=="Observer": return
			if Estate.buy_animal(c,a):
				s.caravan.offer.erase(a)
				b.game.sound.cue("coin")
				b.refresh()
				b.toast(a.name+" is yours.")
			else: b.toast("Not enough gold." if c.town.gold<cost else "No room on the farm."))
		put(b,animal_pic(b,k,a,0),8,10,108,108)
		put(b,pic(b,k,"male" if a.sex=="m" else "female",0),256,8,32,32)
		put(b,b.label(k,a.name,24,RED,true),116,8,140,34)
		var v:=column(k,2)
		put(b,v,124,46,168,84)
		bar(b,v,"star",(a["yield"]+a.hardy+a.growth)/15.0,Color("eba63a"),110,15)
		tag(b,v,"coin",str(cost),24,INK if c.town.gold>=cost else RED)

## ---- the notice board

static func board(b):
	var c=b.c
	var all:=Tasks.list(c)
	var open_: Array=c.quests.quests.filter(func(q):return q.status=="Open")
	if all.is_empty() and open_.is_empty(): b.prose("Nothing pinned up. Enjoy it while it lasts.")
	var g:=grid(b,3)
	for t in all:
		var k:=card(b,g,"Show %d"%t.id,Vector2(300,196),func():
			b.show_page("")
			if t.type!="order" and b.game.stage.over(): b.game.stage.fly_to(t.at,1.5),Color("fff6de"))
		put(b,b.label(k,Tasks.NAMES[t.type],21,RED,true),6,4,288,32)
		scene(b,k,t)
		var left: float=float(t.left)/maxf(1,t.all)
		put(b,bar(b,k,"time",left,health(left),104,14),10,160,150,26)
		if t.gold>0: put(b,tag(b,k,"coin","+%d"%t.gold,21),176,154,110,36)
		if t.type=="order":
			var fill: Button=b.button(k,"Deliver %d"%t.id,func():
				var r:=Tasks.finish(c,t)
				if r.is_empty(): b.toast("You have %d of %d."%[Estate.has(c,t.ref),t.need])
				else:
					b.game.sound.cue("coin")
					b.refresh()
					b.toast("+%d gold"%r.gold),RED if Estate.has(c,t.ref)>=t.need else DARK,-1,0,44)
			fill.text="Deliver"
			fill.disabled=c.world.mode=="Observer"
			put(b,fill,150,104,140,44)
	for q in open_:
		var i: int=c.quests.quests.find(q)
		var k:=card(b,g,"Petition %d"%i,Vector2(300,196),func():
			if c.world.mode!="Observer" and c.quests.complete(i,c.town,c.court):
				b.game.sound.cue("coin")
				b.refresh()
				b.toast("Thank you!")
			else: b.toast("Not enough %s yet."%q.resource),Color("e6eef7"))
		put(b,b.label(k,q.title,19,RED,true),6,4,288,32)
		put(b,pic(b,k,q.resource,0),20,44,86,86)
		put(b,b.label(k,"%d / %d"%[c.town.get(q.resource),q.amount],25,Color("2c6b3f") if c.town.get(q.resource)>=q.amount else INK,true),104,58,180,44)
		put(b,bar(b,k,"time",clampf((q.deadline-c.town.day+1)/4.0,0,1),Color("56b56e"),104,14),10,160,150,26)
		put(b,tag(b,k,"coin","+%d"%q.reward,21),176,154,110,36)
	b.link("What your choices led to","Deeds",8)

## A job in pictures: who or what, an arrow, where or how.
static func scene(b, k:Control, t:Dictionary):
	var c=b.c
	var one:=func(x:float):
		var p:=Tasks.person(c,t.who)
		if p: put(b,b.portrait(k,p,92),x,46,92,92)
	var arrow:=func(): put(b,b.label(k,"→",40,INK,true),118,64,64,54)
	match t.type:
		"crate":
			var way: PackedStringArray=t.ref.split(">")
			put(b,b.picture(k,b.art.stage_of(way[0],3),0),6,40,104,104)
			arrow.call()
			put(b,pic(b,k,"box",0),126,34,44,44)
			put(b,b.picture(k,b.art.stage_of(way[1],3),0),190,40,104,104)
		"repair","fire":
			put(b,b.picture(k,b.art.stage_of(t.ref,3),0),16,40,108,108)
			arrow.call()
			put(b,pic(b,k,"hammer" if t.type=="repair" else "water",0),196,50,84,84)
			put(b,pic(b,k,"low" if t.type=="repair" else "fire",0),84,92,48,48)
		"stray":
			var a:=Estate.animal(c,t.ref.to_int())
			if a: put(b,animal_pic(b,k,a,0),16,44,96,96)
			arrow.call()
			put(b,pic(b,k,"home",0),192,48,86,86)
		"fox":
			put(b,pic(b,k,"moon",0),20,44,60,60)
			put(b,pic(b,k,"fox",0),104,48,90,90)
			put(b,b.picture(k,b.art.frame(27),0),206,60,74,74)
		"child":
			one.call(24.0)
			arrow.call()
			put(b,pic(b,k,"lens",0),192,48,84,84)
		"quarrel":
			one.call(14.0)
			put(b,pic(b,k,"angry",0),116,58,66,66)
			var q:=Tasks.person(c,t.other)
			if q: put(b,b.portrait(k,q,92),192,46,92,92)
		"thief":
			put(b,pic(b,k,"moon",0),20,44,60,60)
			put(b,pic(b,k,"charm",0),100,50,86,86)
			put(b,pic(b,k,"coin",0),206,60,68,68)
		"order":
			put(b,pic(b,k,t.ref,0),16,40,96,96)
			put(b,b.label(k,"%d / %d"%[mini(Estate.has(c,t.ref),t.need),t.need],27,Color("2c6b3f") if Estate.has(c,t.ref)>=t.need else INK,true),150,48,140,46)

static func deeds(b):
	var c=b.c
	var s:=Estate.st(c)
	b.heading("What they call you")
	for r_ in [["kind","heart","Kindness"],["order","guard","Order"],["trade","coin","Trade"]]:
		var h=b.line()
		var v: int=s.rep[r_[0]]
		tag(b,h,r_[1],r_[2],23)
		bar(b,h,"",(v+100)/200.0,Color("56b56e") if v>=0 else RED,430,20)
		b.label(h,"%+d"%v,23,INK,true)
	b.heading("What you did")
	if s.deeds.is_empty(): b.prose("Nothing yet that anybody would tell their children.")
	for i in range(s.deeds.size()-1,maxi(-1,s.deeds.size()-13),-1):
		var d: Dictionary=s.deeds[i]
		var h=b.line()
		var p:=Tasks.person(c,d.who)
		if p: b.portrait(h,p,60)
		else: pic(b,h,"star",60)
		pic(b,h,{"crate":"box","repair":"hammer","stray":"paw","fire":"fire","fox":"fox","child":"baby","quarrel":"angry","thief":"charm","order":"cart"}[d.type],48)
		pic(b,h,{"missed":"broken","done":"check","peace":"heart","forgive":"heart","banish":"speed","work":"hammer"}.get(d.how,"talk"),40)
		b.label(h,line_of(d)+("   More will come of it." if d.due>c.town.day else ""),21,INK,false,true)

static func line_of(d:Dictionary) -> String:
	var w: String=d.who.split(" ")[0]
	var o: String=str(d.other).split(" ")[0]
	return "Day %d. "%(d.day+1)+{"crate:done":"Carried a crate for %s."%w,"repair:done":"Mended the %s for %s."%[d.other.to_lower(),w],"repair:missed":"The %s was never mended. %s waited."%[d.other.to_lower(),w],"stray:done":"Brought %s home."%d.other,"stray:missed":"%s was never found."%d.other,
		"fire:done":"Put out the fire at the %s."%d.other.to_lower(),"fire:missed":"Let the %s burn."%d.other.to_lower(),"fox:done":"Chased off the fox.","child:done":"Found %s."%o,"child:missed":"%s came home alone, in the dark."%o,"order:done":"Filled an order of %s."%Estate.title(d.other).to_lower(),
		"quarrel:first":"Took %s's side against %s."%[w,o],"quarrel:second":"Took %s's side against %s."%[o,w],"quarrel:peace":"Made peace between %s and %s."%[w,o],"quarrel:missed":"Let %s and %s fall out."%[w,o],"thief:forgive":"Caught %s stealing, and let it go."%w,"thief:work":"Set %s to work it off."%w,"thief:banish":"Sent %s away for good."%w}.get(d.type+":"+d.how,"Something happened.")

## ---- talents

static func stats(b):
	var c=b.c
	var left:=Estate.points(c)
	var r=b.line()
	b.picture(r,b.art.ruler(c),150)
	var v:=column(r,7)
	b.label(v,"%s, level %d"%[c.court.state.name,c.player.level],30,RED,true)
	bar(b,v,"star",float(c.player.xp)/(50*c.player.level),Color("eba63a"),330,20)
	bar(b,v,"heart",c.player.hp/120.0,Color("ff5f86"),330,20)
	tag(b,v,"up","%d to give"%left,25,Color("2c6b3f") if left>0 else INK)
	for k in Estate.STATS:
		row(b,k,Estate.STATS[k],Estate.stat(c,k),left,func():
			if Estate.raise_stat(c,k):
				b.game.sound.cue("upgrade")
				b.refresh())
	b.prose("Two points with every level. Levels come from gathering, helping, exploring and winning.")

static func pet_stats(b, name:String):
	var c=b.c
	var left:=Estate.pet_points(c,name)
	b.heading("What %s is good at%s"%[name,"   •   %d to give"%left if left>0 else ""])
	for k in Estate.PET_STATS:
		row(b,k,Estate.PET_STATS[k],Estate.pet_stat(c,name,k),left,func():
			if Estate.raise_pet(c,name,k):
				b.game.sound.cue("upgrade")
				b.refresh())

static func row(b, key:String, words:Array, n:int, left:int, what:Callable):
	var h=b.line()
	pic(b,h,key,58)
	var l: Label=b.label(h,"%s\n%s"%[words[0],words[1]],21,INK,false,true)
	l.size_flags_stretch_ratio=1.1
	pips(h,n,Estate.TOP,Color("eba63a"),22)
	var p: Button=b.button(h,"Raise "+words[0],what,RED,-1,76,56)
	p.text="+"
	p.size_flags_horizontal=Control.SIZE_FILL
	p.add_theme_font_size_override("font_size",34)
	p.disabled=left<=0 or n>=Estate.TOP or b.c.world.mode=="Observer"

## ---- a person, in pictures

static func person(b, p:Dictionary):
	var c=b.c
	var h=b.line()
	var one:=column(h,6)
	for q in [["heart",p.happiness/100.0],["sick",p.health/100.0],["stew",1.0-p.hunger/100.0]]: bar(b,one,q[0],q[1],health(q[1]),220)
	var two:=column(h,6)
	for q in [["energy",p.energy/100.0],["guard",p.loyalty/100.0],["learn",p.skill/100.0]]: bar(b,two,q[0],q[1],health(q[1]),220)
	var r=b.line()
	tag(b,r,{"Baby":"baby","Child":"baby","Apprentice":"learn","Elder":"elder"}.get(Estate.rank(p),"star"),"%s%s"%[Estate.rank(p)," to "+p.master.split(" ")[0] if p.age>=12 and p.age<16 and p.has("master") else ""])
	tag(b,r,"coin",str(p.wealth))
	tag(b,r,"hammer",p.job if p.age>=16 else p.get("trade","Too young"))
	var kin:=[]
	for i in c.town.people.size():
		var q: Dictionary=c.town.people[i]
		if q.name==p.get("partner",""): kin.append([i,q,"Partner"])
		elif p.name in q.parents: kin.append([i,q,"Child"])
		elif q.name in p.parents: kin.append([i,q,"Parent"])
		elif q.name==p.get("master","") and p.age<16: kin.append([i,q,"Master"])
	for n in p.bonds:
		for i in c.town.people.size():
			if c.town.people[i].name==n and not kin.any(func(k):return k[0]==i):
				if p.bonds[n]>=60: kin.append([i,c.town.people[i],"Friend"])
				elif p.bonds[n]<=20: kin.append([i,c.town.people[i],"Feud"])
	if kin:
		b.heading("Their people")
		var g:=grid(b,7)
		for q in kin.slice(0,14):
			var k:=card(b,g,"See "+q[1].name,Vector2(122,136),func():
				b.index=q[0]
				b.show_page("Record"),{"Feud":Color("f0c4b8"),"Partner":Color("f7d3dc")}.get(q[2],Color("f7e3b0")))
			put(b,b.portrait(k,q[1],72),25,8,72,72)
			put(b,b.label(k,q[1].name.split(" ")[0],18,INK,true),2,82,118,24)
			put(b,b.label(k,q[2],16,Color("6d4a55")),2,104,118,24)

## ---- inside a building

static func room_hud(b):
	var c=b.c
	var r: Dictionary=b.game.stage.parlor
	var kind: String=r.kind
	var panel:=Panel.new()
	panel.add_theme_stylebox_override("panel",b.leather(DARK,Color("e6ad59"),20))
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.ui.add_child(panel)
	b.fixed(panel,18,14,560,92)
	b.fixed(b.picture(panel,b.art.stage_of(kind,c.town.level(kind)),0),8,4,84,84)
	b.fixed(b.label(panel,"%s   •   level %d"%[kind,c.town.level(kind)],25,PAPER,true),94,6,300,36).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	r["state"]=b.fixed(b.label(panel,"",19,Color("ffd88a"),true),396,8,156,32)
	b.fixed(pic(b,panel,"home",0),94,46,36,36)
	r["here"]=b.fixed(b.label(panel,"",23,PAPER,true),128,46,60,36)
	b.fixed(pic(b,panel,"hammer",0),200,46,36,36)
	b.meters.clear()
	b.meter("Wear",258,66,150,20,Color("56b56e"))
	r["shelf"]=b.fixed(b.label(panel,"",23,PAPER,true),460,46,90,36)
	b.fixed(pic(b,panel,"box",0),424,46,36,36)
	b.bar("Outside",func():b.game.leave_room(),1096,16,166,62,b.art.mark("enter"),RED)
	b.bar("Upgrade it",b.open_site.bind(kind),18,640,196,66,b.art.mark("up"),TEAL)
	if c.world.mode!="Observer": b.bar("Mend",func():b.game.mend(kind),226,640,150,66,b.art.mark("hammer"),DARK)
	if not c.town.shut.has(kind): b.bar("Stores",b.show_page.bind("Goods"),388,640,160,66,b.art.mark("box"),DARK)
	room_update(b)

static func room_update(b):
	var c=b.c
	var r: Dictionary=b.game.stage.parlor
	if not r.has("state") or not is_instance_valid(r.state): return
	var how:=Estate.state(c,r.kind)
	r.state.text={"open":"Open","closed":"Closed","broken":"Broken","empty":"Nobody works here"}.get(how,"")
	r.state.add_theme_font_size_override("font_size",15 if how=="empty" else 19)
	r.here.text=str(r.folk.size())
	r.shelf.text=str(Rooms.goods(r.kind,c).size())
	var good:=1.0-Estate.wear(c,r.kind)/100.0
	if b.meters.has("Wear"):
		b.meters.Wear[0].size.x=b.meters.Wear[1]*good
		b.meters.Wear[0].color=health(good)
		b.meters.Wear[2].text=""
