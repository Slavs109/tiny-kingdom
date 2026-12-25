extends RefCounted
## The pages of state: court, company, realms, lore. Every one opens on a picture, and everything on it says something.
const Pages=preload("res://pages.gd")
const Tableau=preload("res://tableau.gd")
const Pets=preload("res://pets.gd")
const Saga=preload("res://saga.gd")
const INK=Color("442436")
const SOFT=Color("6d4a55")
const PAPER=Color("fff2c9")
const TEAL=Color("146468")
const RED=Color("b43538")
const DARK=Color("39243c")
const CREAM=Color("f7e3b0")
const BLUE=Color("dfe9f2")
const ROSE=Color("f6d5cb")
const MOSS=Color("dfe8c2")
const MINE=["Court","Family","Decrees","People","Diplomacy","Realm","Journal","Quests","Chronicle","Company","Army","Heroes","Hero","Hunt","Skills","Gear","Explore","Atlas","Market","Guide","Ruler","Saga"]

static func open(b, page:String) -> bool:
	if not page in MINE: return false
	match page:
		"Court": court(b)
		"Family": family(b)
		"Decrees": decrees(b)
		"People": people(b)
		"Diplomacy": diplomacy(b)
		"Realm": realm(b)
		"Journal": journal(b)
		"Quests": quests(b)
		"Chronicle": chronicle(b)
		"Company": company(b)
		"Army": army(b)
		"Heroes": heroes(b)
		"Hero": hero(b)
		"Hunt": hunt(b)
		"Skills": skills(b)
		"Gear": gear(b)
		"Explore": explore(b)
		"Atlas": atlas(b)
		"Market": market(b)
		"Guide": guide(b)
		"Ruler": ruler(b)
		"Saga": saga(b)
	return true

## ---- pieces

## One letter says which sheet: f figures, i icons, s furniture, d dungeon things, t tools, m signs, h houses.
static func pic(b, key:String) -> Texture2D:
	var rest:=key.substr(1)
	match key[0]:
		"f": return b.art.frame(int(rest))
		"i": return b.art.icon(int(rest))
		"s": return b.art.station(rest)
		"d": return b.art.piece(rest)
		"t": return b.art.tool(rest)
		"h": return b.art.house(rest)
		"l": return b.art.backdrop(rest)
	return b.art.mark(rest)

static func rounded(back:Color, edge:Color, r:=18, wide:=0) -> StyleBoxFlat:
	var s:=StyleBoxFlat.new()
	s.bg_color=back
	s.border_color=edge
	s.set_corner_radius_all(r)
	s.set_border_width_all(wide)
	return s

## A painted place with figures in it, in a frame with round corners.
static func painting(parent:Control, land:Texture2D, cast:Array, at:Rect2, part:=0.42, tint:=Color.WHITE, lift:=0.0) -> Control:
	var mask:=Panel.new()
	mask.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mask.clip_children=CanvasItem.CLIP_CHILDREN_ONLY
	mask.add_theme_stylebox_override("panel",rounded(Color.WHITE,INK,17))
	mask.position=at.position
	mask.size=at.size
	parent.add_child(mask)
	var t:=Tableau.new()
	t.land=land
	t.cast=cast
	t.part=part
	t.tint=tint
	t.lift=lift
	t.mouse_filter=Control.MOUSE_FILTER_IGNORE
	t.size=at.size
	mask.add_child(t)
	var edge:=Panel.new()
	edge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var line:=rounded(Color(0,0,0,0),INK,17,4)
	line.draw_center=false
	edge.add_theme_stylebox_override("panel",line)
	edge.position=at.position
	edge.size=at.size
	parent.add_child(edge)
	return t

## The opening picture of a page, with what is going on written along the bottom.
static func opening(b, land, cast:Array, title:String, words:String, part:=0.42, tint:=Color.WHITE, tall:=214.0) -> Control:
	var k:=Control.new()
	k.custom_minimum_size=Vector2(924,tall)
	k.mouse_filter=Control.MOUSE_FILTER_IGNORE
	b.rows.add_child(k)
	var stage_:=painting(k,land if land is Texture2D else b.art.backdrop(land),cast,Rect2(0,0,924,tall-22),part,tint,44.0)
	var band:=Panel.new()
	band.mouse_filter=Control.MOUSE_FILTER_IGNORE
	band.add_theme_stylebox_override("panel",rounded(Color(0.20,0.11,0.22,0.95),Color("dca54a"),16,3))
	k.add_child(band)
	band.position=Vector2(44,tall-70)
	band.size=Vector2(836,68)
	var h: Label=b.fixed(b.label(band,title,25,Color("ffe0a0"),true),10,3,816,32)
	h.clip_text=true
	var l: Label=b.fixed(b.label(band,words,19,PAPER),10,33,816,29)
	l.clip_text=true
	return stage_

## A card with a picture, a name and a line about it. `key` is what the button is called.
static func tile(b, parent:Control, key:String, picture, words:String, what:Callable, size:=Vector2(300,128), color:=CREAM, title:="", hue:=RED) -> Button:
	var k:=Pages.card(b,parent,key,size,what,color)
	if color==MOSS: k.add_theme_stylebox_override("disabled",k.get_theme_stylebox("normal"))
	var tex: Texture2D=picture if picture is Texture2D else pic(b,picture)
	var side:=minf(size.y-20,92.0)
	Pages.put(b,b.picture(k,tex,0),8,(size.y-side)/2,side,side)
	var x:=side+14
	var name_:=title if title!="" else key
	var l: Label=Pages.put(b,b.label(k,name_,22 if name_.length()<18 else 19,hue,true),x,8,size.x-x-8,30)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.clip_text=true
	l=Pages.put(b,b.label(k,words,17,INK,false,true),x,38,size.x-x-10,size.y-46)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	l.add_theme_constant_override("line_spacing",-3)
	return k

## A tile that does something: it answers, or says why not.
static func deed(b, parent:Control, key:String, picture, words:String, what:Callable, done:String, why:="Not possible right now", size:=Vector2(300,128), color:=CREAM, title:="") -> Button:
	var k:=tile(b,parent,key,picture,words,func():
		if what.call():
			b.c.refill()
			b.refresh()
			b.toast(done)
		else:
			b.game.sound.cue("error")
			b.toast(why),size,color,title)
	k.disabled=b.c.world.mode=="Observer"
	return k

static func door(b, parent:Control, key:String, page:String, picture, words:String, size:=Vector2(300,128), color:=CREAM) -> Button:
	return tile(b,parent,key,picture,words,b.show_page.bind(page),size,color,"",TEAL)

static func price(b, k:Control, what:String, n:int, enough:bool, x:float, y:float):
	Pages.put(b,Pages.tag(b,k,what,str(n),18,Color("2c6b3f") if enough else RED),x,y,90,30)

## A strip of paper with a picture in front: for news, legends and old days.
static func strip(b, picture, words:String, color:=Color("fdf0cd"), small:=""):
	var p:=PanelContainer.new()
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var s:=rounded(color,Color("b98d55"),14,2)
	s.content_margin_left=12
	s.content_margin_right=14
	s.content_margin_top=5
	s.content_margin_bottom=5
	p.add_theme_stylebox_override("panel",s)
	b.rows.add_child(p)
	var h:=HBoxContainer.new()
	h.mouse_filter=Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation",14)
	p.add_child(h)
	var i: TextureRect=b.picture(h,picture if picture is Texture2D else pic(b,picture),50)
	i.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	if small!="":
		var d: Label=b.label(h,small,18,RED,true)
		d.size_flags_horizontal=Control.SIZE_FILL
		d.custom_minimum_size.x=104
	b.label(h,words,21,INK,false,true)

## Numbers with faces: [sign, value, what it is]
static func tally(b, all:Array):
	var h: HBoxContainer=b.line()
	h.alignment=BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation",26)
	for t in all:
		var v:=HBoxContainer.new()
		v.mouse_filter=Control.MOUSE_FILTER_IGNORE
		h.add_child(v)
		b.picture(v,t[0] if t[0] is Texture2D else pic(b,t[0]),40)
		var l: Label=b.label(v,"%s %s"%[t[1],t[2]],21,INK,true)
		l.size_flags_horizontal=Control.SIZE_FILL

static func pick(n:int, all:Array) -> String:
	return all[posmod(n,all.size())]

## ---- court

const STORY_PICS=["f34","hFarm","mfire","sherbs","mwater","ddoor","drock","stable","mfox","f39","f8","f9","mdeed","f27","skegs","f33","mspeed","f39","f31","f35","f25","i7","mwheat","sbooks","f3","f8","dcoffin","mfire","f47","f34"]
const TELLERS={"Gardener":"f7","Chronicler":"f9","Jester":"f39","Tyrant":"f32","Old Gods":"dshroom","Mad God":"sorb"}
static func throne(b) -> Texture2D:
	return b.art.shell("fine")

static func court(b):
	var c=b.c
	var s: Dictionary=c.court.state
	var mood:=2 if s.legitimacy>=66 else (1 if s.legitimacy>=36 else 0)
	opening(b,throne(b),[[pic(b,"dbanner"),0.10,0.62,0,46],[pic(b,"dbanner"),0.90,0.62,0,46],[b.art.piece("throne"),0.5,0.86,0,20],[b.art.ruler(c),0.5,0.70],[pic(b,"f38"),0.30,0.68],[pic(b,"f9"),0.20,0.62],[pic(b,"f43"),0.71,0.70,-1],[pic(b,"f39"),0.82,0.64,-1]],
		"House %s, year %d"%[s.house,c.world.year],
		[pick(c.town.day,["The crown sits loosely. Somebody has been trying it on.","People bow, but they take their time about it."]),pick(c.town.day,["The court is polite. It is keeping notes.","Nobody is plotting before lunch."]),pick(c.town.day,["They stand up when you come in, even the cat.","Your name is used to end arguments."])][mood],0.5)
	tally(b,[["f34",c.town.people.size(),"people"],["i7",c.realms.land,"land" if c.realms.land==1 else "lands"],["msad",s.crimes,"crime" if s.crimes==1 else "crimes"],["i4",s.legitimacy,"legitimacy"]])
	if c.world.get("dilemma",{}):
		var d: Dictionary=c.world.dilemma
		matter(b,{"claim":"f39","grain":"f35","mutiny":"mdeed","search":"f32","prophecy":"mlantern"}.get(d.type,"i9"),d.name,d.detail)
		var r=b.line()
		for yes in [true,false]:
			b.button(r,d.offer if yes else d.deny,b.resolve_story.bind(yes),TEAL if yes else RED,-1,0,66).disabled=c.world.mode=="Observer"
	if c.director.pending:
		var card: Array=c.director.card()
		matter(b,STORY_PICS[maxi(0,c.director.CARDS.find(card))],"A matter for you",c.director.event)
		var r=b.line()
		for i in 2:
			var cost: String=c.director.price(i)
			b.decision(r,card[4+i][0]+("   •   "+cost if cost else ""),c.director.resolve.bind(["Relief","Ignore"][i],c.town,c.court,c.player),card[4+i][2],-1,"Requirements not met",TEAL if i==0 else RED)
	var g:=Pages.grid(b,3)
	door(b,g,"Dynasty","Family","scradle","Your line, your heirs, and whoever wants to be you.")
	door(b,g,"Decrees","Decrees","i9","Say it once and it is law. Say it twice and it is a tax.")
	door(b,g,"Townfolk","People","f35","Everybody, by name. They all have opinions.")
	door(b,g,"Diplomacy","Diplomacy","sglobe","Three neighbors. One of them is smiling.")
	door(b,g,"Chronicle","Chronicle","i8","What really happened, according to the scribe.")
	b.heading("Who tells your story?")
	g=Pages.grid(b,3)
	for key in c.director.NARRATORS:
		var on: bool=key==c.director.mode
		tile(b,g,key,TELLERS.get(key,"f9"),c.director.NARRATORS[key][1],func():
			c.director.mode=key
			b.refresh(),Vector2(300,116),MOSS if on else CREAM,("✓ " if on else "")+key)

## Something is waiting for an answer: large, with its own picture.
static func matter(b, picture:String, title:String, words:String):
	var k:=Panel.new()
	k.custom_minimum_size=Vector2(924,132)
	k.mouse_filter=Control.MOUSE_FILTER_IGNORE
	k.add_theme_stylebox_override("panel",rounded(ROSE,RED,18,4))
	b.rows.add_child(k)
	Pages.put(b,b.picture(k,pic(b,picture),0),16,10,112,112)
	var l: Label=Pages.put(b,b.label(k,title,27,RED,true),146,10,760,36)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l=Pages.put(b,b.label(k,words,22,INK,false,true),146,48,760,78)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment=VERTICAL_ALIGNMENT_TOP

static func family(b):
	var c=b.c
	var s: Dictionary=c.court.state
	var cast: Array=[[b.art.ruler(c),0.42,0.82]]
	if s.spouse!="": cast.append([b.art.frame(33 if s.portrait==0 else 32),0.54,0.80,-1])
	cast.append([b.art.dog("Idle",1.0),0.30,0.46])
	for i in s.heirs.size():
		cast.append([b.art.frame(32+s.heirs[i].get("portrait",0)),0.65+i*0.085,0.36+0.36*clampf(s.heirs[i].age/16.0,0,1),-1])
	opening(b,"Grasslands",cast,"%s of House %s, age %d"%[s.name,s.house,s.age],
		("Married to %s."%s.spouse if s.spouse else "Unmarried. Several aunts have remarks about it.")+("" if s.heirs else "  The nursery is very tidy."),0.55)
	tally(b,[["melder",s.generation,"generation"+("" if s.generation==1 else "s")],["mbaby",s.heirs.size(),"heir"+("" if s.heirs.size()==1 else "s")],["i4",s.legitimacy,"legitimacy"]])
	if s.heirs:
		var g:=Pages.grid(b,2)
		for i in s.heirs.size():
			var child: Dictionary=s.heirs[i]
			tile(b,g,"Heir %d"%i,b.art.frame(32+child.get("portrait",0)),"Age %d.  %s\n%s"%[child.age,child.trait,"First in line, and knows it." if i==0 else pick(child.name.length(),["Collects beetles.","Has read the map upside down, twice.","Can whistle through a keyhole."])],func():pass,Vector2(456,112),BLUE,child.name)
	for rival in s.claims:
		strip(b,"mangry",rival.name+" says the throne is rightfully theirs, and has had it measured.",ROSE)
	var g:=Pages.grid(b,3)
	if b.Romance.st(c).with=="":
		deed(b,g,"Marry","mheart","A quiet match, arranged by the council. 30 gold.",c.court.act.bind("Marry",c.town),"Dynasty updated","You need 30 gold, and to be of age and unmarried")
	deed(b,g,"Welcome heir","mbaby","A small person arrives with a large title. 20 gold.",c.court.act.bind("Welcome heir",c.town),"Dynasty updated","You need a consort and 20 gold")
	deed(b,g,"Abdicate","i4","Hand it over and sleep until noon. The heir must be 18.",c.court.act.bind("Abdicate",c.town),"Dynasty updated","No grown heir to take the crown",Vector2(300,128),ROSE)
	strip(b,"mtime","At seventy the eldest takes over. If legitimacy falls under 35, rivals stop being polite.")
	if s.line:
		b.heading("Those who came before")
		for a in s.line:
			strip(b,"dstatue",a.name+(" and "+a.spouse if a.spouse else ", who married the job"),CREAM,"to day %d"%(a.day+1))

const LAWS={"Raise taxes":["i0","More coins for you. Fewer smiles for everyone."],"Lower taxes":["mhappy","Let them keep it. They will tell their friends."],
	"Merciful law":["mheart","Workers approve. Thieves approve more."],"Strict law":["sscale","Nobles approve. Everybody else stands up straighter."],
	"Resolve crime":["f43","Someone took a cheese. Justice will be fragrant."],"Festival":["skegs","15 food, 10 gold, and nobody remembers the ending."]}
const GUILDS={"Nobles":["f39","Own the hills, the views and the grudges."],"Merchants":["f8","Would sell you your own hat. Nicely."],
	"Clergy":["f38","Pray for you, with varying enthusiasm."],"Workers":["f11","Built everything you are standing on."]}
static func decrees(b):
	var c=b.c
	var s: Dictionary=c.court.state
	opening(b,throne(b),[[pic(b,"sdesk"),0.5,0.60,0,8],[b.art.ruler(c),0.40,0.74],[pic(b,"f9"),0.62,0.70,-1],[pic(b,"sbooks"),0.16,0.95,0],[pic(b,"sscale"),0.84,0.62,0]],
		"%s law, taxes %d of 3"%[s.law,s.tax],["No taxes at all. The treasury echoes.","A fair share. People grumble out of habit.","Heavy. The tax collector travels in pairs now.","Crushing. The merchants are looking at boats."][s.tax],0.5)
	var g:=Pages.grid(b,3)
	for key in LAWS:
		var on: bool=key.begins_with(s.law)
		deed(b,g,key,LAWS[key][0],LAWS[key][1],c.court.act.bind(key,c.town),"Decree sealed","No crimes to resolve" if key=="Resolve crime" else "You need 15 food and 10 gold",Vector2(300,124),MOSS if on else CREAM)
	b.heading("What they think of you")
	g=Pages.grid(b,2)
	for key in s.factions:
		var n: int=s.factions[key]
		var k:=tile(b,g,key,GUILDS.get(key,["f34",""])[0],GUILDS.get(key,["f34",""])[1],func():pass,Vector2(456,118))
		Pages.put(b,Pages.bar(b,k,"happy" if n>=60 else ("fine" if n>=30 else "angry"),n/100.0,Pages.health(n/100.0),250,17),112,80,320,30)

static func people(b):
	var c=b.c
	var t=c.town
	if t.people.is_empty():
		opening(b,"Grasslands",[[b.art.ruler(c),0.45,0.8],[b.art.dog("Idle",1.0),0.56,0.46,-1]],"Population: you, and a dog","Build a house and keep some food about. Somebody will see the smoke.",0.55)
		return
	b.heading("%d residents"%t.people.size())
	var council_on: bool=c.VillageAI.enabled(c)
	b.button(b.rows,"Village autonomy: "+("On" if council_on else "Off"),func():
		c.world["village_autonomy"]=not council_on
		b.game.store_game()
		b.refresh(),TEAL)
	b.prose(str(c.world.get("village_decision","Citizens choose needed jobs and invest surplus resources after the village is founded.")))
	var g:=Pages.grid(b,3)
	var page_: int=clampi(int(b.get_meta("folk_page",0)),0,maxi(0,ceili(t.people.size()/6.0)-1))
	for i in range(page_*6,mini(t.people.size(),page_*6+6)):
		var p: Dictionary=t.people[i]
		var k:=Pages.card(b,g,p.name,Vector2(300,96),func():
			b.index=i
			b.show_page("Record"))
		Pages.put(b,b.portrait(k,p,80),8,8,80,80)
		for row in [[p.name,20,RED,10],[p.job if p.age>=16 else "Age %d"%p.age,18,INK,36],[p.activity,17,SOFT,60]]:
			var l: Label=Pages.put(b,b.label(k,row[0],row[1],row[2],row[1]==20),94,row[3],162,26)
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			l.clip_text=true
		Pages.put(b,Pages.pic(b,k,"happy" if p.happiness>=66 else ("fine" if p.happiness>=33 else "sad"),0),256,30,36,36)
	var nav=b.line()
	var prev: Button=b.button(nav,"Previous people",func():
		b.set_meta("folk_page",maxi(0,page_-1))
		b.refresh(),TEAL,-1,0,50)
	prev.disabled=page_==0
	b.label(nav,"Page %d / %d"%[page_+1,maxi(1,ceili(t.people.size()/6.0))],21,INK,true).size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var next: Button=b.button(nav,"Next people",func():
		b.set_meta("folk_page",page_+1)
		b.refresh(),TEAL,-1,0,50)
	next.disabled=(page_+1)*6>=t.people.size()

## ---- the neighbors

const REALM_FACE=[1,0,8]
const REALM_LAND=["Mountains","Forest","Volcano"]
const REALM_SAY=["Her knights polish their armor twice a day. She counts them three times.","Plants trees, breaks bread, and remembers who came to dinner.","Has never lost a war he told anyone about."]
const PACT={"War":["mmight",ROSE],"Alliance":["mheart",MOSS],"Trade":["mcart",MOSS],"Vassal":["i4",MOSS],"Neutral":["mtalk",CREAM]}
static func diplomacy(b):
	var c=b.c
	opening(b,"Mountains",[[b.art.ruler(c),0.12,0.76],[pic(b,"dbanner"),0.24,0.7,0,40],[pic(b,"f1"),0.55,0.76,-1],[pic(b,"f0"),0.70,0.78,-1],[pic(b,"f39"),0.86,0.78,-1]],"The neighbors","Good fences make good neighbors. So do five hundred archers.",0.5)
	for i in c.realms.realms.size():
		var r: Dictionary=c.realms.realms[i]
		var k:=Pages.card(b,b.rows,"Audience" if i==0 else "Audience %d"%(i+1),Vector2(924,146),func():
			b.index=i
			b.show_page("Realm"),PACT.get(r.pact,PACT.Neutral)[1])
		painting(k,b.art.backdrop(REALM_LAND[i]),[[b.art.frame(REALM_FACE[i]),0.5,0.92]],Rect2(10,10,196,126),0.45)
		for row in [["%s   •   %s"%[r.name,r.ruler],25,RED,10,34],[REALM_SAY[i],19,INK,44,28]]:
			var l: Label=Pages.put(b,b.label(k,row[0],row[1],row[2],row[1]==25),222,row[3],660,row[4])
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		Pages.put(b,Pages.bar(b,k,"happy" if r.relation>=30 else ("fine" if r.relation>=-10 else "angry"),(r.relation+100)/200.0,Pages.health((r.relation+100)/200.0),200,18),222,92,240,34)
		Pages.put(b,b.picture(k,pic(b,PACT.get(r.pact,PACT.Neutral)[0]),0),492,88,38,38)
		Pages.put(b,b.label(k,r.pact,21,INK,true),534,90,110,34)
		Pages.put(b,Pages.tag(b,k,"might",str(r.army),21),660,90,100,36)
		Pages.put(b,Pages.tag(b,k,"pin",str(r.land),21),760,90,100,36)

const TREATY={"Gift":["mpurse","20 gold and a card with a horse on it. +15 favor."],"Trade":["mcart","Their caravans, your market. Needs 20 favor."],"Alliance":["mhappy","Their enemies become your problem. Needs 50 favor."],
	"Marriage":["mheart","Two houses, one very long dinner. 35 favor, 30 gold."],"Spy":["f45","12 gold. He was never here. Weakens the keep for 5 days."],"Vassal":["i4","They keep the crown. You keep the key. Only for the small."],
	"War":["mmight","Say it out loud, and there is no taking it back."],"Peace":["i9","30 gold, and everybody pretends it was their idea."],"Campaign":["f40","March! 5 troops and 15 food, while at war."]}
static func realm(b):
	var c=b.c
	var r: Dictionary=c.realms.realms[b.index]
	var i: int=b.index
	opening(b,REALM_LAND[i],[[pic(b,"hCastle"),0.82,1.1,0,10],[b.art.frame(REALM_FACE[i]),0.60,0.84,-1],[b.art.ruler(c),0.34,0.80],[pic(b,"f43"),0.70,0.68,-1],[b.art.dog("Idle",1.0),0.25,0.44]],"%s of %s"%[r.ruler,r.name],
		{"War":"You are not on speaking terms. You are on shouting terms.","Alliance":"An old friend by now. They still count the spoons.","Trade":"Business is good, and so are the manners.","Vassal":"They bow. They do it slowly."}.get(r.pact,"%s. What they want: to %s."%[r.culture,{"Expand":"grow","Trade":"get rich","Plunder":"get rich quickly"}.get(r.goal,"be left alone")]),0.5)
	tally(b,[["mpin",r.land,"lands"],["mmight",r.army,"troops"],["f34",r.population,"people"],["i0",r.wealth,""],["i1",r.food,""]])
	Pages.bar(b,b.line(),"happy" if r.relation>=30 else ("fine" if r.relation>=-10 else "angry"),(r.relation+100)/200.0,Pages.health((r.relation+100)/200.0),820,20)
	var g:=Pages.grid(b,3)
	for key in TREATY:
		tile(b,g,key,TREATY[key][0],TREATY[key][1],b.negotiate.bind(key),Vector2(300,124),ROSE if key in ["War","Campaign"] else (MOSS if r.pact==key else CREAM)).disabled=c.world.mode=="Observer"
	if r.history:
		b.heading("Remembered at their court")
		for e in r.history: strip(b,omen(e),e)

## ---- the journal

## The right little picture for a line of history.
static func omen(text:String) -> String:
	var s:=text.to_lower()
	for w in [["victory","toak"],["battle","mmight"],["married","mheart"],["marriage","mheart"],["wedding","mheart"],["in love","mheart"],["born","mbaby"],["heir","mbaby"],["died","dcoffin"],["buried","dcoffin"],["fell","dskull"],
			["dragon","f19"],["fire","mfire"],["flood","mwater"],["rain","mwater"],["storm","mwater"],["sick","msick"],["healer","sherbs"],["fox","mfox"],["wolf","f16"],["goose","f27"],["swan","f31"],["dante","f2"],
			["petition","i9"],["raise","i5"],["built","mhammer"],["finished","mhammer"],["construct","mhammer"],["repair","mhammer"],["market","mcart"],["caravan","mcart"],["trade","mcart"],["grain","mwheat"],["harvest","mwheat"],["food","i1"],["bread","mbread"],
			["tax","i0"],["gold","i0"],["thief","msad"],["stole","msad"],["crime","msad"],["war","mmight"],["raid","mmight"],["border","mpin"],["province","i7"],["discovered","i7"],["royal court","i4"],["crown","i4"],["founded","hHouse"],
			["school","mlearn"],["apprentice","mlearn"],["moved","mhome"],["arrived","mhome"],["settle","mhome"],["snow","mlow"],["spring","mluck"],["feast","skegs"],["festival","skegs"],["spirit","dshroom"],["stone","i3"],["wood","i2"]]:
		if s.contains(w[0]): return w[1]
	return "i8"

static func journal(b):
	var c=b.c
	opening(b,"Forest",[[pic(b,"dcampfire"),0.5,0.34,0,6],[b.art.ruler(c),0.36,0.76],[pic(b,"f13"),0.64,0.76,-1],[pic(b,"f8"),0.76,0.72,-1],[b.art.dog("Sleeping",1.0),0.45,0.36]],"Word from the road",c.world.rumor if c.world.rumor.length()<84 else "Somebody at the fire has a story. It gets longer each time.",0.6)
	if c.world.rumor.length()>=84: strip(b,"mtalk",c.world.rumor)
	if not c.town.bare and c.world.mode!="Observer":
		door(b,b.rows,"Your story","Saga","dstatue","Chapter %d: %s.  %s"%[Saga.chapter(c)+1,Saga.CHAPTERS[Saga.chapter(c)][0],Saga.CHAPTERS[Saga.chapter(c)][1]],Vector2(924,112),ROSE)
	var g:=Pages.grid(b,2)
	var open_: int=c.quests.quests.filter(func(q):return q.status=="Open").size()
	door(b,g,"Quests","Quests","i9","%s wants something, politely."%["Nobody","One person","Two people","Three people"][mini(3,open_)] if open_<4 else "There is a queue. It has a bench.",Vector2(456,118))
	door(b,g,"Chronicle","Chronicle","i8","Every birth, bargain and burnt pie, in good handwriting.",Vector2(456,118))
	b.heading("Legends of the realm")
	if not c.world.legends:
		strip(b,"f19","Every deep place has a warden in its third chamber. Nobody has asked one to leave. Not twice.")
	for l in c.world.legends: strip(b,"f19",l,MOSS)

const MEMORIES=[["Maren and the puppy","A patched coat, a good stick, and one very sure dog."],["The first crown","She put it in the fire, and the winter stood still."],["Sixty years","She was never coming to take the world. She was holding the door."]]
const HABIT={"stars":"tstar","combo":"toak","guard":"mguard","dodge":"mspeed"}
static func saga(b):
	var c=b.c
	var s:=Saga.st(c)
	var n:=Saga.chapter(c)
	var got:=Saga.embers(c)
	var lands:=["Grasslands","Grasslands","Snowlands","Snowlands","Blight","Grasslands"]
	var cast: Array=[[b.art.ruler(c),0.30,0.80],[b.art.dog("Idle",3.0),0.20,0.44]]
	if n in [0,2,3]: cast.append([pic(b,"f11"),0.70,0.78,-1])
	if n==1: cast.append([pic(b,"f45"),0.70,0.82,-1])
	if n==4: cast.append([pic(b,"f19"),0.72,1.06,-1])
	if n==5: cast.append([pic(b,"f35"),0.66,0.72,-1])
	opening(b,lands[n],cast,"Chapter %d   •   %s"%[n+1,Saga.CHAPTERS[n][0]],Saga.CHAPTERS[n][1],0.5,Color.WHITE,240.0).fx="ember" if n!=4 else "both"
	# what to do next
	if n in [2,3] and got<3:
		matter(b,"dember","Embers: %d of 3"%got,"Open the World map, travel to a new land and clear its three chambers. The warden in the last one carries an ember.")
		b.link("Open the map","Atlas",7)
	elif n==4 and s.ending=="":
		b.heading("Gather strength. Two of these will do.")
		var g:=Pages.grid(b,4)
		for q in Saga.strength(c):
			var done_: bool=q[2]>=q[3]
			var k:=Pages.card(b,g,"Need "+q[1],Vector2(221,132),func():pass,MOSS if done_ else CREAM)
			Pages.put(b,b.picture(k,pic(b,q[0]),0),72,6,76,70)
			Pages.put(b,b.label(k,("✓ " if done_ else "")+q[1],20,Color("2c6b3f") if done_ else RED,true),4,76,213,26)
			Pages.put(b,Pages.bar(b,k,"",clampf(float(q[2])/q[3],0,1),Color("56b56e"),190,16),14,104,196,22)
		var go: Button=b.button(b.rows,"Walk to Ember Pass",b.game.walk_to_pass,RED,7,0,82)
		go.disabled=not Saga.ready(c)
	elif s.ending=="":
		strip(b,"mtime",["Life goes on. Something is on its way over the hills.","Somebody in a red scarf has been asking for directions."][mini(n,1)])
	else:
		matter(b,{"break":"mhammer","wear":"i4","share":"mlantern"}[s.ending],{"break":"You broke the last crown","wear":"You wear the crown of fire","share":"The fire lives in every house"}[s.ending],{"break":"The winter came, and was shoveled. Every neighbor thinks better of you for it.","wear":"Starfall costs almost nothing now, and the snow keeps its distance.","share":"Winter fields grow as fast as summer ones, and no hearth goes out."}[s.ending])
	if Tales.did(c,"iron1") or Tales.st(c).ending!="":
		b.heading("Something is missing")
		var row_:=Pages.grid(b,2)
		for i in 4:
			var ids: Array=Tales.ORDER[i]
			var known_: bool=Tales.did(c,ids[0])
			var over_: bool=Tales.did(c,ids[2])
			var say: String=[["Astrid counts forty knights and forty-one beds.","Pim is home. Astrid counts to forty-one, and smiles."],["Rowan has one tablecloth too many.","Thistlecup is on the map again. So are the plums."],["Varek says good night to an empty picture frame.","The frame has a name now: Odile."],["One corner of the map is only white.",{"break":"The pen is broken. The river came back first.","home":"Odile draws roads that go somewhere.","father":"He said sorry. Quietly, even."}.get(Tales.st(c).ending,"She is still drawing.")]][i][int(over_)]
			tile(b,row_,"Tale %d"%(i+1),pic(b,["f1","f0","f8","f15"][i]) if known_ else b.art.mark("lock"),say if known_ else "Not yet.",func():pass,Vector2(456,122),MOSS if over_ else (CREAM if known_ else Color("d9ccae")),Tales.TITLE[i] if known_ else "Part %d"%(i+1))
	# the embers
	b.heading("What the embers showed you")
	var g:=Pages.grid(b,3)
	for i in 3:
		var seen: bool=Saga.has(c,"ember%d"%(i+1))
		var k:=Pages.card(b,g,"Memory %d"%i,Vector2(300,206),func():
			if seen: b.game.remember(i+1),MOSS if seen else Color("d9ccae"))
		if seen: painting(k,b.art.backdrop(["Grasslands","Snowlands","Volcano"][i]),[[b.art.outfit(1,"Patched shirt") if i==0 else pic(b,["","f33","f19"][i]),0.45,0.86],[b.art.dog("Idle",0.0),0.68,0.42,-1]],Rect2(8,8,284,104),0.5,Color(1.0,0.86,0.68))
		else: Pages.put(b,b.picture(k,b.art.mark("lock"),0),110,18,80,84)
		Pages.put(b,b.label(k,MEMORIES[i][0] if seen else "Not yet",20,RED if seen else SOFT,true),4,114,292,26)
		var l: Label=Pages.put(b,b.label(k,MEMORIES[i][1] if seen else "Ember %d is still out there."%(i+1),17,INK,false,true),10,140,280,44)
		l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	# the man with the scarf
	if Saga.has(c,"toll"):
		b.heading("Corvin Vale")
		var k:=Pages.card(b,b.rows,"Corvin",Vector2(924,150),func():pass,{"friend":MOSS,"":ROSE}.get(s.fate,CREAM))
		Pages.put(b,b.picture(k,pic(b,"f45"),0),14,10,130,130)
		var words: String={"friend":"Fights at your side now. Says it is temporary. Has a favorite chair.","free":"Out there somewhere, looking for a house that fits.","cell":"In the warm cell. Has asked for a window and a queen."}.get(s.fate,"Collects for the Queen. He remembers every fight, and learns from it.")
		var l: Label=Pages.put(b,b.label(k,"You beat him %d time%s. He beat you %d."%[s.won,"" if s.won==1 else "s",s.lost],22,RED,true),160,10,740,30)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		l=Pages.put(b,b.label(k,words+("  He has a %s, thanks to you."%s.scars.back().replace("my","his") if s.scars else ""),19,INK,false,true),160,42,740,52)
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		l.vertical_alignment=VERTICAL_ALIGNMENT_TOP
		var x:=160.0
		for q in s.learned:
			Pages.put(b,b.picture(k,pic(b,HABIT[q]),0),x,100,38,38)
			l=Pages.put(b,b.label(k,Saga.LESSONS[q][1],17,SOFT),x+42,104,230,30)
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			x+=250

static func quests(b):
	var c=b.c
	var goal: int=c.world.quest
	var steps:=[["Gather three times","i2","Sticks, stones, supper. It all starts somewhere.",c.player.gathered,3],["Befriend Dante","f2","He likes fetch, treats, and being told things.",c.player.bond,40],["Win two battles","toak","Come back with the same number of ears.",c.world.won,2],["Found six workplaces","mhammer","Idle hands build nothing. Six roofs, six trades.",c.town.buildings.size(),6]]
	if goal<4:
		b.heading("The royal trail")
		var r=b.line()
		for i in 4:
			var k:=Pages.card(b,r,"Step %d"%i,Vector2(221,150),func():pass,MOSS if i<goal else (CREAM if i==goal else Color("d9ccae")))
			Pages.put(b,b.picture(k,pic(b,steps[i][1]),0),70,8,80,80).modulate.a=1.0 if i<=goal else 0.45
			Pages.put(b,b.label(k,steps[i][0],18,RED if i==goal else SOFT,true),4,88,213,26)
			if i<goal: Pages.put(b,Pages.pic(b,k,"check",0),90,114,34,32)
			elif i==goal: Pages.put(b,Pages.bar(b,k,"",float(steps[i][3])/steps[i][4],Color("56b56e"),190,18),14,118,196,24)
		strip(b,steps[goal][1],"%s   %d of %d."%[steps[goal][2],mini(steps[goal][3],steps[goal][4]),steps[goal][4]])
		b.decision(b.rows,"Claim 25 gold and 30 XP",func():
			if steps[goal][3]<steps[goal][4] or goal!=c.world.quest: return false
			c.world.quest+=1
			c.town.gold+=25
			c.gain(30)
			return true,"Reward claimed",0,"Not there yet")
	b.heading("Petitions")
	if c.quests.quests.is_empty(): strip(b,"msleep","Nobody needs anything. Enjoy it. It never lasts.")
	for i in range(c.quests.quests.size()-1,-1,-1):
		var q: Dictionary=c.quests.quests[i]
		if q.status=="Open":
			matter(b,{"wood":"i2","stone":"i3","food":"i1"}.get(q.resource,"i9"),q.title,{"wood":"The roof leaks into the soup. They have started calling it seasoning.","food":"Three families, one turnip, and a very firm letter.","stone":"The wall has a hole. The hole has visitors."}.get(q.resource,"")+"  Until day %d."%(q.deadline+1))
			b.decision(b.rows,"Deliver %d %s   •   Earn %d gold"%[q.amount,q.resource,q.reward],c.quests.complete.bind(i,c.town,c.court),"Petition fulfilled",9,"You have %d %s"%[c.town.get(q.resource),q.resource])
		else:
			strip(b,"mcheck" if q.status=="Completed" else "mbroken","%s   •   %s"%[q.title,"Done, and spoken of kindly." if q.status=="Completed" else "Too late. They managed. They mention it."])

static func chronicle(b):
	var c=b.c
	opening(b,throne(b),[[pic(b,"sbooks"),0.14,1.0,0],[pic(b,"sbooks"),0.28,1.0,0],[pic(b,"sdesk"),0.56,0.60,0,6],[pic(b,"f9"),0.48,0.74],[pic(b,"f3"),0.68,0.42,-1],[pic(b,"sbooks"),0.86,1.0,0]],"The chronicle","Written by the royal scribe, who was there, or near there, or heard about it.",0.5)
	for i in range(c.town.chronicle.size()-1,-1,-1):
		var line: String=c.town.chronicle[i]
		var cut:=line.find(": ")
		strip(b,omen(line),line.substr(cut+2) if line.begins_with("Day ") and cut>0 else line,CREAM,line.left(cut) if line.begins_with("Day ") and cut>0 else "")

## ---- the company

const UNIT_SAY={"Infantry":"Cheerful, sturdy, and mostly facing the right way.","Archers":"Hit things from far away, then look innocent.","Pikemen":"A very long argument against horses.","Cavalry":"Arrives before the news of it does.",
	"Knights":"Slow to get up in the morning. Slower to fall down.","Ballista":"For when a door will not listen to reason.","Battle mages":"Please do not stand behind them. Or in front.","Royal guard":"Will not laugh. Has been tested.","Gryphons":"Part eagle, part lion, wholly in charge of the field."}
const SHAPES={"Line":["mfine","Shoulder to shoulder. Honest, simple, brave."],"Shield":["mguard","Blunts arrows and blades. Smells of leather."],"Wedge":["mmight","Points at the enemy. Hits harder."]}
static func company(b):
	var c=b.c
	var cast: Array=[[b.art.ruler(c),0.5,0.84],[b.art.dog("Idle",1.0),0.42,0.46],[pic(b,"dbanner"),0.06,0.74,0,30],[pic(b,"dbanner"),0.94,0.74,0,30]]
	var n:=0
	for u in c.world.army:
		if c.world.army[u]>0 and n<4:
			cast.append([b.art.frame(c.UNITS[u][6]),0.15+n*0.08,0.70])
			n+=1
	n=0
	for h in c.heroes.roster:
		if h.fate=="Active" and n<4:
			cast.append([b.art.frame(HERO.get(h["class"],HERO.Knight)[0]),0.62+n*0.085,0.76,-1])
			n+=1
	opening(b,"Grasslands",cast,"The royal company","Nobody yet. Dante has volunteered for everything." if cast.size()==4 else pick(c.town.day,["Ready for anything, after breakfast.","They have voted on a battle song. It is long.","Boots polished. Mostly in pairs."]),0.55)
	tally(b,[["f40","%d/%d"%[c.realms.army,c.town.army_limit()],"troops"],["f12",c.heroes.roster.size(),"heroes"],["mhappy" if c.world.morale>=60 else "mfine",c.world.morale,"morale"]])
	var g:=Pages.grid(b,2)
	var size:=Vector2(456,118)
	door(b,g,"Army","Army","f40","Recruit, drill and feed them. Especially feed them.",size)
	door(b,g,"Heroes","Heroes","f43","Names, grudges and excellent hats. Three may walk with you.",size)
	door(b,g,"Hero duels","Hunt","f18","One hero, one monster, one blow at a time.",size)
	door(b,g,"Diplomacy","Diplomacy","sglobe","Fighting, but with chairs.",size)
	door(b,b.rows,"Explore the wilds","Explore","i7","Out there: gold, glory, and something with too many teeth.",Vector2(924,112),ROSE)

static func army(b):
	var c=b.c
	var cast: Array=[]
	var all: Array=[]
	for u in c.world.army:
		for i in ceili(c.world.army[u]/5.0): all.append(u)
	for i in mini(11,all.size()): cast.append([b.art.frame(c.UNITS[all[i]][6]),0.08+i*0.084,0.62+0.12*(i%2),1,12.0*(1-i%2)])
	if all.is_empty(): cast=[[pic(b,"srack"),0.2,0.86,0],[pic(b,"sarmor"),0.36,0.8,0],[b.art.dog("Idle",1.0),0.52,0.5],[pic(b,"srack"),0.78,0.86,0]]
	opening(b,"Grasslands",cast,"%d of %d places filled"%[c.realms.army,c.town.army_limit()],"The barracks are spotless. Nobody lives there." if all.is_empty() else pick(c.world.rank,["They know left. Right is next week.","They march in step, and mostly in the same direction.","Feared by enemies, and by the pantry."]),0.6)
	tally(b,[["mstar",c.world.rank,"rank"],["mhappy" if c.world.morale>=60 else "mfine",c.world.morale,"morale"],["i1",c.town.food,"food"],["sanvil","%d/5"%c.world.get("armory",0),"armory"]])
	b.heading("Recruit five at a time")
	var g:=Pages.grid(b,3)
	for u in c.UNITS:
		var p: Array=c.UNITS[u]
		var k:=deed(b,g,u,b.art.frame(p[6]),UNIT_SAY.get(u,""),b.enlist.bind(u),"Five recruits joined","Need gold, food and five free places",Vector2(300,146),CREAM,u+("  × %d"%c.world.army[u] if c.world.army.get(u,0) else ""))
		price(b,k,"coin",p[0],c.town.gold>=p[0],108,112)
		price(b,k,"food",p[1],c.town.food>=p[1],194,112)
	b.heading("How they stand")
	g=Pages.grid(b,3)
	for shape in SHAPES:
		tile(b,g,shape,SHAPES[shape][0],SHAPES[shape][1],func():
			c.world.formation=shape
			b.refresh(),Vector2(300,112),MOSS if shape==c.world.formation else CREAM,("✓ " if shape==c.world.formation else "")+shape).disabled=c.world.mode=="Observer"
	g=Pages.grid(b,2)
	deed(b,g,"Train the company","mlearn","25 gold of running about and shouting. Everybody hits harder.",c.train,"The company trained","Need 25 gold and some troops",Vector2(456,116))
	deed(b,g,"Equip troops","sanvil","3 metal, 4 leather. +2 attack for all, and fewer splinters.",b.outfit,"Squad equipment improved","Need supplies, a forge and room to improve",Vector2(456,116))
	strip(b,"mtalk","Pikemen stop riders. Ballistae open keeps. Up to twelve squads go into one battle.")

## figure, one line, and what the skills are like
const HERO={"Warrior":[40,"Solves problems at arm's length."],"Paladin":[43,"Shines a little, even indoors."],"Necromancer":[44,"Lovely manners. Odd friends."],"Berserker":[42,"Calm, until the kettle whistles."],"Knight":[12,"Has a code. Will recite it."],
	"Mage":[14,"Reads in the bath. Boils it, too."],"Rogue":[45,"You did not see her take that."],"Ranger":[13,"Talks to trees. They answer."],"Cleric":[38,"Bandages, blessings, good soup."],"Alchemist":[7,"Has nearly all her eyebrows."],
	"Druid":[7,"Was a badger last Tuesday."],"Bard":[39,"Knows a song about you. Sorry."],"Summoner":[14,"Never travels alone, exactly."]}
const FATE={"Fallen":"Rests under the big tree. Dante visits.","Retired":"Keeps bees now. Is very happy about it."}
static func heroes(b):
	var c=b.c
	var cast: Array=[]
	for h in c.heroes.roster:
		if h.party: cast.append([b.art.frame(HERO.get(h["class"],HERO.Knight)[0]),0.34+cast.size()*0.10,0.84])
	cast.append([b.art.ruler(c),0.24,0.80])
	cast.append([pic(b,"dcampfire"),0.84,0.3,0])
	opening(b,"Magic woods",cast,"Heroes at your side" if cast.size()>2 else "Wanted: heroes",pick(cast.size(),["","","Must own a sword. Must not hum.","Two is company.","A proper trio. Somebody should paint this.","Three heroes, one tent. Pray for the tent."]),0.55)
	if c.heroes.roster:
		var g:=Pages.grid(b,3)
		for i in c.heroes.roster.size():
			var h: Dictionary=c.heroes.roster[i]
			var k:=tile(b,g,h.name,b.art.frame(HERO.get(h["class"],HERO.Knight)[0]),"%s, level %d\n%s"%[h.trait,h.level,"Walks with you" if h.party else ("Waits at the inn" if h.fate=="Active" else h.fate)],func():
				b.index=i
				b.school=h["class"]
				b.show_page("Hero"),Vector2(300,122),MOSS if h.party else CREAM)
			if h.fate=="Active": Pages.put(b,Pages.bar(b,k,"heart",h.hp/100.0,Pages.health(h.hp/100.0),130,14),108,88,180,26)
	b.heading("Looking for work   •   30 gold each")
	var g:=Pages.grid(b,3)
	for job in c.heroes.CLASSES:
		deed(b,g,job,b.art.frame(HERO[job][0]),HERO[job][1],c.heroes.recruit.bind(job,c.town),"A hero joined the company","You need 30 gold and room for one more",Vector2(300,108))

const SKILL_PIC={"Cleave":"toak","Rally":"dbanner","Whirlwind":"mspeed","Heal":"mheart","Valor":"i4","Radiance":"msun","Raise":"f17","Drain":"i12","Blight":"dshroom","Fury":"mangry","Rampage":"f46","Guard":"mguard","Shield Bash":"mguard","Firebolt":"mfire","Frost Ward":"dcrystal","Arcane Surge":"i13","Stealth":"mmoon","Poison Blade":"msick","Ambush":"f45","Marksmanship":"mpin","Beast Bond":"mpaw","Tracking":"mlens","Purify":"mwater","Brew":"scauldron","Antidote":"sherbs","Mutagen":"i13","Roots":"mgrass","Wild Shape":"f29","Spirit Call":"dember","Inspire":"mtalk","Illusion":"sorb","Charm":"mcharm","Familiar":"f47","Binding":"dchain","Conjure":"sorb"}
const SKILL_SAY={"Cleave":"Why hit one, when they stand so close?","Rally":"A short speech. Loud, mostly vowels.","Whirlwind":"Spins until it stops being funny.","Heal":"Kind hands and a firm tone.","Valor":"Stands where others would not.","Radiance":"Skeletons hate this one.","Raise":"Old bones, new job.","Drain":"Borrows a little life. Forgets to return it.","Blight":"Wilts flowers and confidence.","Fury":"Do not say \"calm down\".","Rampage":"The floor is replaced afterwards.","Guard":"Behind this shield: tea.","Shield Bash":"It is also a door knocker.","Firebolt":"Small sun, bad temper.","Frost Ward":"A coat made of winter.","Arcane Surge":"Hair stands up for days.","Stealth":"Was here the whole time.","Poison Blade":"Smells faintly of almonds.","Ambush":"Surprise is half the sword.","Marksmanship":"Apologizes to the target.","Beast Bond":"Wolves carry the luggage.","Tracking":"Reads mud like a letter.","Purify":"Out, out, whatever you are.","Brew":"Do not ask what is in it.","Antidote":"Tastes worse than poison.","Mutagen":"Temporary. Probably.","Roots":"The ground takes your side.","Wild Shape":"Bear now. Questions later.","Spirit Call":"The hill sends a cousin.","Inspire":"Three chords and the truth.","Illusion":"Now there are four of him.","Charm":"Enemies hesitate, blushing.","Familiar":"A small friend with a beak.","Binding":"Stay. Good demon.","Conjure":"From nothing, with interest."}
static func hero(b):
	var c=b.c
	var h: Dictionary=c.heroes.roster[b.index]
	var me: Array=HERO.get(h["class"],HERO.Knight)
	opening(b,"Forest",[[b.art.frame(me[0]),0.5,0.92],[b.art.ruler(c),0.30,0.72],[pic(b,"dcampfire"),0.72,0.28,0]] if h.fate=="Active" else [[pic(b,"dstatue"),0.5,0.9,0]],h.name,h.bio if h.fate=="Active" else FATE.get(h.fate,h.fate),0.6)
	if h.fate!="Active": return
	tally(b,[["mstar",h.level,"level"],["mup",h.points,"to learn"],["mheart",h.bond,"bond"],["mbroken","%d/3"%h.wounds,"wounds"]])
	var r=b.line()
	Pages.bar(b,r,"heart",h.hp/100.0,Pages.health(h.hp/100.0),250,20)
	Pages.bar(b,r,"energy",h.mana/100.0,Color("58a8ef"),250,20)
	Pages.bar(b,r,"star",float(h.xp)/(h.level*100),Color("eba63a"),250,20)
	strip(b,"mtalk","%s. %s"%[h.trait,me[1]])
	var g:=Pages.grid(b,3)
	deed(b,g,"Leave party" if h.party else "Join party","mspeed" if h.party else "mpaw","Back to the inn, with full pay." if h.party else "Walk with you. Five at most.",b.toggle_party.bind(h),"Party changed","Five already walk with you",Vector2(300,108),MOSS if h.party else CREAM)
	deed(b,g,"Train","mlearn","10 gold. Hits a straw man called Gerald.",c.heroes.train.bind(b.index,c.town),"Gained 25 XP","You need 10 gold",Vector2(300,108))
	deed(b,g,"Rest","sbed","5 food, one bed, no visitors.",c.combat.rest.bind(b.index,c.heroes,c.town),"Rested","You need 5 food",Vector2(300,108))
	if h.party:
		var lead: bool=c.world.commander==h.name
		deed(b,g,"Appoint commander","i4","Leads the company. +3 attack for every squad." if not lead else "Commands the company, and mentions it.",func():
			c.world.commander=h.name
			return true,"Commander appointed","",Vector2(300,108),MOSS if lead else CREAM)
	b.heading("%s   •   Tier %d   •   %s"%[h.weapon,h.get("tier",0),h.get("enchantment","Plain")])
	Pages.bar(b,b.line(),"hammer",h.get("durability",100)/100.0,Pages.health(h.get("durability",100)/100.0),820,18)
	g=Pages.grid(b,3)
	deed(b,g,"Forge","sanvil","A real blade. 20 gold, 5 wood, 5 stone.",c.heroes.equip.bind(b.index,c.town),"Weapon forged","Need 20 gold, 5 wood and 5 stone",Vector2(300,108))
	deed(b,g,"Upgrade","mup","Sharper, shinier, slightly smug. 30 gold and metal.",c.heroes.upgrade.bind(b.index,c.town),"Weapon enhanced","Need a forged weapon, 30 gold and 3 metal per tier",Vector2(300,108))
	deed(b,g,"Repair","mhammer","10 gold. Bang bang, good as new.",c.heroes.repair.bind(b.index,c.town),"Repaired","Nothing to mend, or no 10 gold",Vector2(300,108))
	b.heading("Skills, learned in order")
	var schools:Array=c.heroes.CLASSES.keys()
	if not b.school in schools: b.school=h["class"]
	b.button(b.rows,"Study "+b.school+"   •   Change school",func():
		b.school=schools[(schools.find(b.school)+1)%schools.size()]
		b.refresh())
	g=Pages.grid(b,3)
	var last:=true
	for skill in c.heroes.CLASSES[b.school]:
		var known: bool=skill in h.skills
		var k:=deed(b,g,skill,SKILL_PIC.get(skill,"mstar"),SKILL_SAY.get(skill,""),c.heroes.learn.bind(b.index,skill,b.school),"Mastered "+skill,"Learn the one before it, and have a point to spend",Vector2(300,108),MOSS if known else (CREAM if last else Color("d9ccae")),("✓ " if known else "")+skill)
		k.disabled=k.disabled or known
		last=known
	b.heading("A calling, from level three. Only one.")
	g=Pages.grid(b,2)
	for skill in c.heroes.SPECIALIZATIONS[h["class"]]:
		var on: bool=h.get("specialization","")==skill
		var k:=deed(b,g,skill,"i4","For life. It goes on the letterhead.",c.heroes.learn.bind(b.index,skill),"Mastered "+skill,"From level three, with a point, and only once",Vector2(456,96),MOSS if on else CREAM,("✓ " if on else "")+skill)
		k.disabled=k.disabled or on
	strip(b,"mbroken","Three wounds in the field are fatal. Retirement is not.")
	b.decision(b.rows,"Retire from the guard",func():
		h.party=false
		h.fate="Retired"
		if c.world.commander==h.name: c.world.commander=""
		c.town.record(h.name+" retired from the guard.")
		return true,"Service recorded",-1,"Unavailable",RED)

const Champion=preload("res://champion.gd")
const Tales=preload("res://tales.gd")
const BEASTS={"Orc captain":"Shouts first. Then the axe. In that order, always.","Stone gargoyle":"Spits fire from the back row. Block it home again.","Forest wolf":"Fast, hungry, and not a dog person.","Crypt skeleton":"All bone, no manners. Dislikes holy light.","Cave troll":"Thinks slowly. Swings quickly.","Young dragon":"Only two hundred. Already insufferable. Fire does not help."}
static func hunt(b):
	var c=b.c
	var fit: Array=[]
	for i in c.heroes.roster.size():
		if c.heroes.roster[i].fate=="Active": fit.append(i)
	var who: int=b.get_meta("fighter",-1)
	if not who in fit: who=fit[0] if fit else -1
	var cast: Array=[[pic(b,"dtorch"),0.06,0.5,0,60],[pic(b,"dtorch"),0.94,0.5,0,60],[pic(b,"f18"),0.68,0.98,-1]]
	if who>=0: cast.append([b.art.frame(HERO.get(c.heroes.roster[who]["class"],HERO.Knight)[0]),0.32,0.80])
	opening(b,b.art.room("cavern"),cast,"One against one",c.combat.log_line if c.combat.log_line else "You are the hero this time. Your thumbs, their moves.",0.75)
	if who<0:
		strip(b,"msad","No heroes yet, so nobody to do the duelling.")
		door(b,b.rows,"Recruit and train","Heroes","f43","Hire somebody brave. Or somebody loud.",Vector2(924,108))
		return
	b.heading("Who fights?")
	var g:=Pages.grid(b,3)
	for i in fit:
		var h: Dictionary=c.heroes.roster[i]
		var k:=tile(b,g,h.name,b.art.frame(HERO.get(h["class"],HERO.Knight)[0]),"Level %d"%h.level,func():
			b.set_meta("fighter",i)
			b.refresh(),Vector2(300,104),MOSS if i==who else CREAM)
		Pages.put(b,Pages.bar(b,k,"heart",h.hp/100.0,Pages.health(h.hp/100.0),130,14),104,66,180,28)
	var chosen: Dictionary=c.heroes.roster[who]
	strip(b,b.art.frame(HERO.get(chosen["class"],HERO.Knight)[0]),"%s  Moves: %s."%[Champion.FORM.get(chosen["class"],Champion.FORM.Warrior)[6],", ".join(Champion.moves(chosen))],MOSS)
	b.heading("Against what?")
	g=Pages.grid(b,2)
	for m in c.combat.MONSTERS:
		var s: Array=c.combat.MONSTERS[m]
		var k:=deed(b,g,m,b.art.frame(Champion.ART[m]),BEASTS[m],b.duel.bind(m,who),"Here we go","Too tired to fight. Rest first.",Vector2(456,128),ROSE)
		var x:=112.0
		for t in [["heart",s[0]],["might",s[1]],["coin",s[2]]]:
			Pages.put(b,Pages.tag(b,k,t[0],str(t[1]),18),x,94,90,30)
			x+=100
	deed(b,b.rows,"Rest   •   5 food","sbed","A bowl, a blanket, a long night. Back to full health.",c.combat.rest.bind(who,c.heroes,c.town),"Rested","You need 5 food",Vector2(924,96))

## ---- the ruler

const RISEN=["Owns one good stick and several plans.","People have started saying the name out loud.","Statues are being discussed. Budgets, too.","Songs exist. Some of them rhyme."]
static func ruler(b):
	var c=b.c
	var p: Dictionary=c.player
	var s: Dictionary=c.court.state
	var cast: Array=[[b.art.ruler(c),0.5,0.92],[b.art.dog("Idle",1.0),0.38,0.48]]
	if p.mount: cast.push_front([b.art.frame(24),0.64,0.92,-1])
	opening(b,"Grasslands",cast,"%s %s of House %s"%[c.title(),s.name,s.house],"%s by nature.  %s"%[s.trait,RISEN[clampi((p.level-1)/4,0,3)]],0.55,Color.WHITE,240.0)
	var r=b.line()
	r.alignment=BoxContainer.ALIGNMENT_CENTER
	Pages.tag(b,r,"star","Level %d"%p.level,22)
	Pages.bar(b,r,"",float(p.xp)/(50*p.level),Color("eba63a"),220,20)
	Pages.bar(b,r,"heart",p.hp/120.0,Pages.health(p.hp/120.0),220,20)
	Pages.tag(b,r,"might","%+d"%c.GEAR[p.gear[0]][0],22)
	Pages.tag(b,r,"guard","%+d"%c.GEAR[p.gear[1]][1],22)
	var g:=Pages.grid(b,3)
	var free: int=b.Estate.points(c)
	door(b,g,"Your talents","Stats","mup","%d to give. Somebody has been practicing."%free if free>0 else "Might, wit, charm and the rest of you.",Vector2(300,122),ROSE if free>0 else CREAM)
	door(b,g,"Satchel","Satchel",b.art.loot("heal"),"%d potion%s, %d charm%s. It clinks."%[Loot.st(c).potions.values().reduce(func(a,n):return a+n,0),"" if Loot.st(c).potions.values().reduce(func(a,n):return a+n,0)==1 else "s",Loot.st(c).charms.size(),"" if Loot.st(c).charms.size()==1 else "s"],Vector2(300,122))
	door(b,g,"Equipment","Gear",b.art.tool(b.art.BLADES[p.gear[0]]),p.gear[0]+" and "+p.gear[1].to_lower()+". Very dashing.",Vector2(300,122))
	door(b,g,"Skills","Skills","tstar","%d to choose!"%p.points if p.points else "Things you can do and others cannot.",Vector2(300,122),ROSE if p.points else CREAM)
	door(b,g,"Matters of the heart","Romance","mheart","Letters, glances, and one very long walk.",Vector2(300,122),ROSE)
	door(b,g,"Dante","Dante","f2","Good boy. Best boy. Has opinions about squirrels.",Vector2(300,122))
	deed(b,g,"Dismount" if p.mount else "Saddle up","f24","Back on your own two feet." if p.mount else "Needs stables, and a horse who likes you.",b.mount,"Ready for the road","Build stables first",Vector2(300,122))
	tile(b,b.rows,"Change colors","dbanner","New banners, same family. The tailor is ready.",func():
		p.color=(p.color+1)%4
		b.show_page(""),Vector2(924,96))
	b.prose("World seed %d   •   %s   •   %s"%[c.world.seed,c.world.mode,c.world.regions[c.world.place].title])

const TALENT={"Riposte":["mguard","Block, then teach manners. Whoever hits your guard is hurt."],"Royal charge":["f24","Everybody move! +6 attack for you."],
	"Starfall":["tstar","Bigger stars. Same aim: everywhere."],"Wildfire":["mfire","The stars are on fire now. You are welcome."],
	"Forager":["mbasket","You find more when you gather. Mostly on purpose."],"Prosperity":["i0","Coins seem to like you. More income every day."]}
const BRANCH={"Steel":"For those who like it close","Arcana":"For those who read the small print","Stewardship":"For those who own a ledger"}
static func skills(b):
	var c=b.c
	opening(b,"Magic woods",[[pic(b,"dstatue"),0.14,0.86,0],[b.art.ruler(c),0.5,0.86],[pic(b,"sorb"),0.70,0.5,0],[pic(b,"dstatue"),0.86,0.86,0]],"%d point%s to spend"%[c.player.points,"" if c.player.points==1 else "s"],"One for every level. Choose well. Or loudly." if c.player.points else "Level up to earn the next one. The statues are patient.",0.55)
	for branch in c.SKILLS:
		b.heading(branch+"   •   "+BRANCH[branch])
		var g:=Pages.grid(b,2)
		var last:=true
		for skill in c.SKILLS[branch]:
			var known: bool=skill in c.player.skills
			var k:=deed(b,g,skill,TALENT[skill][0],TALENT[skill][1],c.learn.bind(skill),"New talent learned","Learn the first talent and earn a point",Vector2(456,112),MOSS if known else (CREAM if last else Color("d9ccae")),("✓ " if known else "")+skill)
			k.disabled=k.disabled or known
			last=known

const Loot=preload("res://loot.gd")
const GEAR_SAY={"Walking stick":"Found by the road. Good for wolves and pointing.","Oak blade":"Carved by the fire. Splinters are extra.","Iron blade":"Heavy, honest, and rather loud.","Sunbreaker":"Took it from a queen. It is still warm.",
	"Patched shirt":"Four patches. One of them is original.","Wool cloak":"Smells of sheep and optimism.","Mail":"Ten thousand little rings. Jingles at weddings.","Plate":"You can stand up in it. Sitting is another matter.","Dragon coat":"Fireproof. The previous owner was not careful enough.","Founder's mantle":"For whoever built it all from nothing.","Royal robes":"Impossible to do the dishes in."}
static func gear(b):
	var c=b.c
	var s: Dictionary=c.court.state
	opening(b,b.art.shell("timber"),[[pic(b,"srack"),0.14,0.86,0],[pic(b,"sarmor"),0.28,0.80,0],[b.art.ruler(c),0.5,0.88],[b.art.tool(b.art.BLADES[c.player.gear[0]]),0.60,0.5,0,14],[pic(b,"schest"),0.76,0.52,0],[pic(b,"srack"),0.89,0.86,0]],"%s and %s"%[c.player.gear[0],c.player.gear[1]],"What you wear is what people see. Bosses keep the best of it.",0.5)
	for shelf in [["In your hand",false],["On your back",true]]:
		b.heading(shelf[0])
		var g:=Pages.grid(b,2)
		for item in c.GEAR:
			var armor: bool=item in c.ARMOR
			if armor!=shelf[1]: continue
			var buff: Array=c.GEAR[item]
			var worn: bool=item in c.player.gear
			var mine: bool=item in c.player.items
			var cost: Array=c.cost(item)
			var how: String={"legend":"Carried by a boss","rank":"Earned by rank","loot":"In boss chests"}.get(buff[2],"")
			var k:=deed(b,g,item,b.art.outfit(s.portrait,item) if armor else b.art.tool(b.art.BLADES[item]),GEAR_SAY[item] if GEAR_SAY.has(item) else Loot.WEAPONS[item][2],c.equip.bind(item),item+(", and it fits" if armor else " in hand"),how if how!="" and not mine else "Need the materials"+(", and a forge" if buff[2]=="smith" else ""),Vector2(456,136),MOSS if worn else (CREAM if mine or how=="" else Color("d9ccae")))
			k.disabled=k.disabled or worn or (not mine and cost.is_empty())
			Pages.put(b,Pages.tag(b,k,"guard" if armor else "might","%+d"%(buff[1] if armor else buff[0]),20),112,96,80,34)
			var x:=190.0
			if worn: Pages.put(b,Pages.tag(b,k,"check","Wearing it" if armor else "In hand",19,Color("2c6b3f")),x,96,220,34)
			elif mine: Pages.put(b,Pages.tag(b,k,"enter","Put it on" if armor else "Take it",19),x,96,220,34)
			elif how!="": Pages.put(b,Pages.tag(b,k,"lock",how,18,SOFT),x,96,240,34)
			else:
				for i in cost.size():
					if cost[i]:
						var have: int=[c.town.gold,c.town.wood,c.town.stock.iron,c.town.stock.metal][i]
						Pages.put(b,Pages.tag(b,k,["coin","wood","hammer","box"][i],"%d %s"%[cost[i],["","","iron","metal"][i]],18,Color("2c6b3f") if have>=cost[i] else RED),x,96,120,34)
						x+=76 if i<2 else 88

## ---- the wide world

const LAND_SAY={"Grasslands":"Soft hills, loud larks. A good place to forget your worries, or your hat.","Forest":"The trees lean in when you talk. Say nice things.","Mountains":"All uphill. In both directions.","Snowlands":"The cold has a sense of humor. You will not like it.",
	"Volcano":"The ground is warm. That is not a good sign.","Desert":"Sand in the bread, sand in the boots, sand in the songs.","Magic woods":"The mushrooms are watching. They approve, so far.","Islands":"Every path ends in water. Bring a dry book.","Swamp":"Something went \"blorp\". It was not Dante.","Blight":"Nothing grows here on purpose."}
const SITE_SAY={"Village":"Smoke, bread and gossip.","Cave":"Dark, damp, and somebody is snoring.","Ruins":"Somebody's kitchen, a thousand years ago.","Dungeon":"Bars on the inside. Think about that.","Lost temple":"It was never lost. It was hiding.","Old keep":"The roof left. The ghosts stayed.","Dragon lair":"Warm, golden, and very much occupied.","Buried vault":"They buried it for a reason. The reason was gold.","Fey court":"Do not eat the cake.","Sunken city":"The streets are all canals now."}
const FOES=[16,17,18,20,21,22,23,46]
const FOE_SAY={16:"Wolves: they crouch, then they leap. Step aside.",17:"Skeletons: steady swordsmen. Block to build fury.",18:"Trolls: dodge their heavy slams.",20:"Goblins: quick jab, quick exit. Catch them on the way out.",21:"Orcs: one big swing. It breaks a stance.",22:"Gargoyles: spit fire from afar. Block it back at them.",23:"Bandits: rush in with a blade. Sidestep.",46:"Giants: slow, enormous, and the floor shakes."}
static func explore(b):
	var c=b.c
	var r: Dictionary=c.world.regions[c.world.place]
	var foe: int=FOES[(r.enemy if c.world.place else 0)%8]
	var boss: bool=c.world.place!=0 and not r.cleared and r.depth==2
	var keeper: Array=c.battle.WARDENS.get(r.site,c.battle.WARDENS.Dungeon)
	opening(b,r.biome,[[b.art.ruler(c),0.28,0.70],[b.art.dog("Idle",1.0),0.19,0.42],[b.art.frame(keeper[1] if boss else foe),0.70,1.05 if boss else (0.92 if foe==46 else 0.72),-1]],"%s   •   %s"%[r.title,r.biome],LAND_SAY.get(r.biome,""),0.55,Color.WHITE,240.0)
	tally(b,[["i1",c.town.food,"food"],["i13",c.town.stock.mana,"mana"],["mheart","%d/120"%c.player.hp,"health"]])
	var watch: bool=c.world.mode=="Observer"
	if c.world.place==0 or r.cleared:
		tile(b,b.rows,"Fight a patrol",b.art.frame(foe),FOE_SAY[foe],b.fight.bind("Patrol"),Vector2(924,112),ROSE).disabled=watch
	else:
		var key: String="Challenge "+keeper[0] if boss else "Enter the next chamber"
		var k:=tile(b,b.rows,key,b.art.frame(keeper[1] if boss else foe),{"fire":"Breathes fire, sweeps a tail and calls down burning rocks. Bring everything.","brute":"Slams, charges, and breaks the ground in a line. Never stand still in front of him.","caster":"Bolts by threes, falling fire and old bones. Gone the moment you get close."}[keeper[2]] if boss else FOE_SAY[foe],b.fight.bind("Boss" if boss else "Explore"),Vector2(924,118),ROSE)
		k.disabled=watch
		var h:=HBoxContainer.new()
		h.mouse_filter=Control.MOUSE_FILTER_IGNORE
		k.add_child(h)
		Pages.put(b,h,740,82,170,26)
		Pages.pips(h,r.depth,3,Color("56b56e"),22)
	strip(b,"ddoor",r.site+".  "+SITE_SAY.get(r.site,"")+("  Cleared, and swept." if r.cleared and c.world.place else ""))
	var g:=Pages.grid(b,3 if c.world.place else 2)
	var size:=Vector2(300,112) if c.world.place else Vector2(456,112)
	deed(b,g,"Camp","dcampfire","5 food and a fire. Wake up whole.",b.camp,"Rested","You need 5 food",size)
	door(b,g,"World map","Atlas","i7","Here be dragons. Also cheese.",size)
	if c.world.place: tile(b,g,"Return home","mhome","Your own bed. Your own goose.",b.journey.bind(0),size,CREAM,"",TEAL)

	if c.world.place and not r.cleared and not boss:
		b.heading("Pass without fighting")
		b.prose("Advance one chamber without battle loot or combat experience.")
		var ways:=Pages.grid(b,2)
		for option in [["Stealth","i7","Travel at night or bring a Rogue or Ranger."],["Bribe","mcoin","Spend 20 gold. Crime rises by one."],["Truce","i1","Requires 55 legitimacy. Share 8 food for worker support."],["Veil","i13","Spend 25 mana to hide the party."]]:
			deed(b,ways,option[0],option[1],option[2],c.passage.bind(option[0],c.world.place,r.depth),"Passage secured",option[2],Vector2(456,128))

static func atlas(b):
	var c=b.c
	b.atlas()
	b.heading("Where next?   •   %d food a step"%(2 if c.town.level("Bridge") or c.world.mode=="Adventure" else 4))
	var g:=Pages.grid(b,2)
	for i in 20:
		if i==c.world.place or not (c.nearby(i) or i==0): continue
		var r: Dictionary=c.world.regions[i]
		var k:=Pages.card(b,g,"Go to %d"%i,Vector2(456,136),b.journey.bind(i),MOSS if r.cleared else CREAM)
		k.disabled=c.world.mode=="Observer"
		var foe: int=FOES[(r.enemy if i else 0)%8]
		if r.seen: painting(k,b.art.backdrop(r.biome),[[b.art.frame(foe),0.62,0.62,-1]] if not r.cleared else [[pic(b,"hHouse" if i==0 else "dbanner"),0.6,0.7,0]],Rect2(8,8,168,120),0.5)
		else: Pages.put(b,b.picture(k,b.art.part("cloud"),0),14,0,150,136)
		for row in [["Home" if i==0 else (r.title if r.seen else "Uncharted"),23,RED,8,30],[LAND_SAY.get(r.biome,"") if r.seen else pick(i,["Nobody has come back with a map. Yet.","The last scout drew only a question mark.","Smells of rain and adventure."]),17,INK,38,90]]:
			var l: Label=Pages.put(b,b.label(k,row[0],row[1],row[2],row[1]==23,row[1]!=23),186,row[3],260,row[4])
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment=VERTICAL_ALIGNMENT_TOP

	var province:Array=c.PROVINCES[c.world.place%5]
	b.heading(province[0])
	b.prose(province[2]+"  "+c.Estate.title(province[1])+" sells for 25% more.")
	b.heading("Express travel")
	b.prose("Return to known sites by ship from a port, by caravan from the stables or through a mage tower.")
	var routes:=Pages.grid(b,2)
	for i in 20:
		var route:String=c.route_to(i)
		if route=="": continue
		var fare:String={"Ship":"6 gold","Caravan":"6 food","Portal":"12 mana"}[route]
		var site:Dictionary=c.world.regions[i]
		tile(b,routes,route+" to "+site.title,"i7",c.PROVINCES[i%5][0]+" • "+fare,b.journey.bind(i,route),Vector2(456,108)).disabled=c.world.mode=="Observer"

## ---- the market

const WARES={"food":["i1","Five meals. Gone by Thursday."],"grain":["mwheat","Bread that has not happened yet."],"flour":["mflour","Gets everywhere. Everywhere."],"ore":["sore","A rock with prospects."],"metal":["sanvil","Ore, after a talking-to."],"tools":["i5","Borrowed often. Returned rarely."],
	"iron":["tpick","Strong, plain, dependable. Like Odo."],"coal":["drock","Black, warm, ruins curtains."],"water":["mwater","Wet. The good kind."],"leather":["i11","Used to be a cow. Do not tell Clover."],"herbs":["sherbs","Good for soup, wounds and excuses."],
	"gems":["dcrystal","Shiny. Attracts magpies and nobles."],"mana":["i13","Tingles. Do not spill on the cat."],"stardust":["tstar","Fell off the sky. Only the fair sells it."]}
const TRADES={"Mill":"Turns grain into flour and a breeze.","Bakery":"Turns flour into queues.","Forge":"Turns ore into metal, loudly."}
static func market(b):
	var c=b.c
	var t=c.town
	var fair: bool=c.world.merchant
	opening(b,"Grasslands",[[pic(b,"hMarket"),0.16,1.1,0,10],[pic(b,"f8"),0.36,0.74],[pic(b,"scounter"),0.60,0.72,0],[pic(b,"f39") if fair else pic(b,"f35"),0.76,0.70,-1],[pic(b,"f24") if fair else pic(b,"f26"),0.90,0.80 if fair else 0.5,-1]],"The traveling fair is here!" if fair else "Clover market","Better prices, stranger smells, and stardust under the counter." if fair else pick(t.day,["Fresh today. Fresher yesterday.","No haggling before noon. It is always before noon.","If you break it, it was already broken."]),0.55)
	tally(b,[["i0",t.gold,""],["i1",t.food,""],["i2",t.wood,""],["i3",t.stone,""]])
	b.button(b.rows,"Crops, food and cloth",b.show_page.bind("Goods"),RED,b.art.mark("cheese"))
	var g:=Pages.grid(b,2)
	for k_ in ["food"]+t.stock.keys():
		var each:=12 if k_ in ["gems","stardust","metal"] else 6
		var cost: int=t.food_price()*5 if k_=="food" else each
		var pay: int=maxi(1,t.food_price()-1)*5 if k_=="food" else each/2+int(fair)
		var have: int=t.food if k_=="food" else t.stock[k_]
		var k:=Pages.card(b,g,"Ware "+k_,Vector2(456,132),func():pass)
		k.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var ware: Array=WARES.get(k_,["mbox",""])
		Pages.put(b,b.picture(k,pic(b,ware[0]),0),8,14,84,84)
		Pages.put(b,b.label(k,"× "+b.compact(have),19,INK,true),4,98,94,28)
		for row in [[k_.capitalize(),22,RED,6,28],[ware[1],17,INK,34,26]]:
			var l: Label=Pages.put(b,b.label(k,row[0],row[1],row[2],row[1]==22),102,row[3],346,row[4])
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		var many:="5 " if k_=="food" else ""
		for side in [true,false]:
			var btn: Button=b.decision(k,("Buy " if side else "Sell ")+k_,c.trade.bind(k_,side),"Purchase complete" if side else "Sale complete",b.art.mark("coin"),("Need more gold or the traveling fair" if side else "Not enough stock"),TEAL if side else DARK)
			btn.text=("Buy %s• %d" if side else "Sell %s• %d")%[many,cost if side else pay]
			btn.add_theme_font_size_override("font_size",20)
			btn.add_theme_constant_override("icon_max_width",26)
			btn.custom_minimum_size=Vector2(168,52)
			Pages.put(b,btn,102 if side else 278,70,168,52)
	if t.businesses:
		b.heading("Guild accounts")
		for key in t.businesses:
			var firm: Dictionary=t.businesses[key]
			strip(b,b.art.house(key),"%s  %s   %d at work, %d in the till, %+d today."%[TRADES.get(key,""),{"Open":"Open.","Shortage":"Out of supplies!","Insolvent":"Out of money!"}.get(firm.status,firm.status),firm.workers,firm.cash,firm.profit],CREAM if firm.status=="Open" else ROSE,key)

## ---- how to play

const LESSONS=[["Inside","soven","Tap a building and choose Enter. Walk with the stick or by tapping. The round button works at whatever you stand beside."],["Chests and potions","schest","Clear all three chambers of a dungeon and its warden leaves a chest. Brew potions in your satchel, and use them from the round buttons in a fight."],
	["Great works","hCastle","Five enormous things under Kingdom. They swallow wood and stone by the cartload, one part a day, and pay the town back for good."],["Special days","mstar","Every season has a festival, and couples marry in the square. A red button at the top takes you there."],["The town","hHouse","You see it from above. Drag to look around, pinch to zoom, tap anything to see what you can do with it. Trees, rocks and the river can be gathered."],
	["Jobs","mtime","Round pictures are jobs, and the ring is the time left. Tap fires and foxes. Hammer what is broken. Hold crates and lost animals to carry them."],
	["People","f34","Hold someone to lift them, and drop them on a building to give them work. They remember what you decide, for days."],
	["Buildings","mhammer","Tap one and choose Enter to look inside. Touch the stars in there to help. Tap again to upgrade."],
	["The farm","f25","Ripe beds and full udders are quickest by hand. What you make sells in Stores, and a caravan pays double every fourth day."],
	["Fighting","toak","Tap a foe and choose one move. Allies act first, then enemies. Three consecutive strikes end with a spin. A full ring unleashes fury."],
	["Blocking","mguard","Block reduces damage and builds fury. Every third round it parries and reflects missiles. A Watchful eye grants this every round."],
	["Dodging","mspeed","Dodge avoids attacks for one round. You must wait one more round before dodging again. Beware rivals who know your tricks."],
	["Your story","dstatue","Find it in the Journal. It comes to you in its own time, and what you answer matters at the end."],
	["Hands off","msleep","Auto chooses strikes until you stop it. Switch between normal and triple animation speed at any time."],
	["Companions","f2","Pets start as babies and grow by fighting beside you. A stronger bond opens new abilities."],
	["Supplies","hMill","A sawmill and a quarry never sleep. A mill feeds a bakery. A forge turns ore into metal."],
	["The kingdom","i4","The Kingdom button holds the market, your company, the court, the journal, yourself and your pets. A red dot means somebody is waiting."],
	["Time","i15","Tap the clock for speed. A day lasts five minutes, a year twelve days. Open a book to pause. While you are away, up to eight hours pass."]]
static func guide(b):
	opening(b,"Grasslands",[[pic(b,"hHouse"),0.14,1.0,0,12],[b.art.outfit(0,"Patched shirt"),0.42,0.80],[b.art.dog("Idle",1.0),0.54,0.48,-1],[b.art.part("oak"),0.84,1.2,0]],"How to run a kingdom","Everything a peasant with a good stick needs to know.",0.55)
	for l in LESSONS: strip(b,l[1],l[2],CREAM,l[0])
