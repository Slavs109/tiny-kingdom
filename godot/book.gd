extends CanvasLayer
const INK=Color("442436")
const PAPER=Color("fff2c9")
const TEAL=Color("146468")
const RED=Color("b43538")
const DARK=Color("39243c")
const GOLD=Color("e6ad59")
const NAV={"Build":5,"Market":0,"Company":6,"Atlas":7,"Court":4,"Journal":8,"Ruler":11}
var game
var art
var c
var page:=""
var ui:Control
var rows:VBoxContainer
var scroll:ScrollContainer
var note:Label
var note_time:=0.0
var index:=0
var kind:="Farm"
var profile:=0
var mode:=0
var royal:="Bram"
var number:=""
var abundant:=false
var slot:=0
var stats:=[]
var clock:Control
var badge:Label
var joystick:Label
var previous:=""
var menu_buttons:={}
var chat:=0
const Voices=preload("res://voices.gd")

func init(root):
	game=root
	art=root.stage.art
	note=Label.new()
	add_child(note)
	note.position=Vector2(160,104)
	note.size=Vector2(960,48)
	note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	note.mouse_filter=Control.MOUSE_FILTER_IGNORE
	typography(note,27,true,PAPER,6)
	note.z_index=10
	fit_safe_area()
	get_viewport().size_changed.connect(fit_safe_area)

func fit_safe_area():
	# The interface is 1280 by 720. It sits in the middle of the safe part of whatever screen this is.
	var view:=get_viewport().get_visible_rect().size
	var safe:=Rect2(Vector2.ZERO,view)
	var screen:=Vector2(DisplayServer.window_get_size())
	if OS.get_name()=="Android" and screen.x>0 and screen.y>0:
		var bounds:=Rect2(DisplayServer.get_display_safe_area())
		var part:=Rect2(bounds.position*view/screen,bounds.size*view/screen).intersection(safe)
		if part.has_area():
			safe=part
	var factor:=minf(safe.size.x/1280,safe.size.y/720)
	transform=Transform2D(0,Vector2.ONE*factor,0,safe.get_center()-Vector2(640,360)*factor)

func _process(dt):
	note_time-=dt
	note.modulate.a=clampf(note_time*3,0,1)
	if is_instance_valid(badge): # The same strip of sky holds both, so the news goes first.
		badge.visible=note_time<=0

func toast(text:String):
	note.text=text
	note_time=2.9
	note.modulate.a=1

func typography(control:Control, size:int, title:=false, color:=INK, outline:=0):
	control.add_theme_font_override("font",art.TITLE if title else art.TEXT)
	control.add_theme_font_size_override("font_size",size)
	control.add_theme_color_override("font_color",color)
	control.add_theme_constant_override("outline_size",outline)
	control.add_theme_color_override("font_outline_color",INK)

func leather(color:Color, edge:Color, radius:=20, width:=3):
	var box:=StyleBoxFlat.new()
	box.bg_color=color
	box.border_color=edge
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	box.shadow_color=Color(0.13,0.06,0.12,0.35)
	box.shadow_size=3
	box.shadow_offset=Vector2(0,4)
	box.content_margin_left=12
	box.content_margin_right=12
	return box

func label(parent:Control, text:String, size:=24, color:=INK, title:=false, wrap:=false) -> Label:
	var l:=Label.new()
	l.text=text
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	if wrap:
		l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	typography(l,size,title,color)
	parent.add_child(l)
	return l

func fixed(l:Control,x:float,y:float,w:float,h:float):
	l.position=Vector2(x,y)
	l.size=Vector2(w,h)
	if l is Label:
		l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	return l

func picture(parent:Control, texture, size:float):
	var pic:=TextureRect.new()
	pic.texture=texture
	pic.custom_minimum_size=Vector2.ONE*size
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.mouse_filter=Control.MOUSE_FILTER_IGNORE
	parent.add_child(pic)
	return pic

func button(parent:Control, title:String, callback:Callable, color:=TEAL, icon=-1, width:=0, height:=67) -> Button:
	var btn:=Button.new()
	btn.text=title
	btn.custom_minimum_size=Vector2(width,height)
	btn.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	btn.focus_mode=Control.FOCUS_NONE
	btn.clip_text=true
	btn.tooltip_text=title
	var size:=22 if width==168 or title.length()>=18 else 25
	typography(btn,size,true,PAPER,3)
	if icon is int and icon>=0:
		btn.icon=art.icon(icon)
	elif icon is Texture2D:
		btn.icon=icon
	if btn.icon:
		btn.expand_icon=true
		btn.add_theme_constant_override("icon_max_width",mini(height-16,49))
		btn.add_theme_constant_override("h_separation",3)
	for state in ["normal","pressed","hover","disabled"]:
		var shade: Color={"normal":color,"pressed":color.darkened(0.2),"hover":color.lightened(0.1),"disabled":Color("877674")}[state]
		btn.add_theme_stylebox_override(state,leather(shade,GOLD if color==DARK else INK,18))
		btn.add_theme_color_override("font_"+state+"_color",PAPER)
	btn.pressed.connect(func():
		game.sound.cue("tap")
		callback.call())
	parent.add_child(btn)
	menu_buttons[title]=btn
	return btn

func bar(title:String, callback:Callable,x:float,y:float,w:float,h:float,icon=-1,color:=DARK):
	var btn:=button(ui,title,callback,color,icon,w,h)
	if w==168:
		btn.add_theme_constant_override("icon_max_width",39)
		btn.add_theme_font_size_override("font_size",21)
	return fixed(btn,x,y,w,h)

func link(title:String, target:String,icon=-1,color:=TEAL):
	return button(rows,title,show_page.bind(target),color,icon)

func line():
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",13)
	rows.add_child(row)
	return row

func prose(text:String):
	return label(rows,text,25,INK,false,true)

func heading(text:String):
	return label(rows,text,30,RED,true,true)

func pair(options:Dictionary):
	var r=line()
	for title in options:
		var t: String=options[title]
		button(r,title,show_page.bind(t),TEAL,NAV.get(t,-1))

func decision(parent:Control,title:String,cb:Callable,success:String,icon=-1,reason:="Requirements not met",color:=TEAL):
	var btn:=button(parent,title,func():
		if cb.call():
			c.refill()
			refresh()
			toast(success)
		else:
			game.sound.cue("error")
			toast(reason),color,icon)
	btn.disabled=c.world.mode=="Observer"
	return btn

func back():
	if page=="Start":
		return
	if page=="":
		show_page("Pause")
		return
	var pages={"Site":"Build","Hero":"Heroes","Heroes":"Company","Hunt":"Company","Army":"Company",
		"People":"Court","Diplomacy":"Court","Realm":"Diplomacy","Family":"Court","Chronicle":"Journal",
		"Quests":"Journal","Decrees":"Court","Gear":"Ruler","Skills":"Ruler","Credits":"Settings",
		"Settings":"Pause" if c else "Start","Saves":"Pause" if c else "Start","Create":"Start",
		"Guide":"Pause","Import":"Start","Leave":"Pause","Replace":"Saves"}
	show_page(pages.get(page,"" if c else "Start"))

func refresh():
	var pos:=scroll.scroll_vertical if is_instance_valid(scroll) else 0
	show_page(page,true)
	if is_instance_valid(scroll):
		scroll.set_deferred("scroll_vertical",pos)

func show_page(to:String, redraw:=false):
	if is_instance_valid(ui):
		# The button that asked for this page is still handling its press, so it leaves at the end of the frame.
		ui.hide()
		ui.queue_free()
	scroll=null
	ui=Control.new()
	ui.size=Vector2(1280,720)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	menu_buttons.clear()
	stats.clear()
	note_time=0
	previous=page
	if to!=page:
		chat=0
	page=to
	c=game.c
	game.active_stick=false
	game.stage.selected=index if to=="Audience" else -1
	game.update_audio()
	if to=="Start":
		start_screen()
		return
	if not to:
		hud()
		print("TK_HUD")
		return
	var veil:=ColorRect.new()
	veil.color=Color("23173091")
	veil.position=Vector2(-900,-900)
	veil.size=Vector2(3080,2520)
	ui.add_child(veil)
	var paper:=NinePatchRect.new()
	paper.texture=art.part("panel")
	paper.patch_margin_left=54
	paper.patch_margin_right=54
	paper.patch_margin_top=54
	paper.patch_margin_bottom=54
	fixed(paper,110,37,1060,657)
	ui.add_child(paper)
	var ribbon=picture(ui,art.part("ribbon"),0)
	fixed(ribbon,394,10,492,111)
	var title: String={"Audience":"Townfolk","Create":"A new reign","Saves":"The royal archive","Site":kind,
		"Hero":"Hero record","Realm":"Royal audience","Atlas":"The known world","Hunt":"Hero duels","Gear":"Equipment",
		"Build":"The builders","Import":"Old kingdom","Dante":"Dante","Leave":"Return to title?"}.get(to,to)
	var heading_label=label(ui,title,39,PAPER,true)
	typography(heading_label,39,true,PAPER,5)
	fixed(heading_label,406,24,468,74)
	bar("Back",back,1011,69,115,62,-1,RED)
	if c:
		var funds=label(ui,"%s gold"%compact(c.town.gold),24,INK,true)
		fixed(funds,151,78,206,48)
	scroll=ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	fixed(scroll,172,142,936,488)
	ui.add_child(scroll)
	rows=VBoxContainer.new()
	rows.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",14)
	scroll.add_child(rows)
	populate()
	var bottom:=Control.new()
	bottom.custom_minimum_size.y=14
	rows.add_child(bottom)
	if not redraw:
		var tween:=ui.create_tween()
		ui.position.y=22
		tween.tween_property(ui,"position:y",0,0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	print("TK_PAGE ",page)

func free_slot():
	for i in 3:
		if not game.archive.occupied(i):
			return i
	return -1

func start_screen():
	var latest:=-1
	var stamp:=-1
	for i in 3:
		for suffix in ["",".tmp",".bak"]:
			var file: String=game.archive.path(i)+suffix
			if FileAccess.file_exists(file) and int(FileAccess.get_modified_time(file))>stamp:
				stamp=FileAccess.get_modified_time(file)
				latest=i
	bar("New kingdom",func():
		number=str(randi_range(1000,999999))
		slot=free_slot()
		show_page("Create"),490,333,300,78,4,RED)
	var cont=bar("Continue",resume.bind(latest),490,425,300,78,8,TEAL)
	cont.disabled=latest<0
	bar("Saved games",show_page.bind("Saves"),490,517,300,73,9)
	bar("Settings",show_page.bind("Settings"),536,612,208,67,10)
	print("TK_TITLE")

func resume(i:int):
	if i<0:
		return
	var save=game.archive.restore(i)
	if save:
		game.enter(save)
	toast(game.archive.message)

func start_new():
	if slot<0:
		toast("All slots in use. Archive a world in Saved games.")
		return
	if not number.is_valid_int() or number.length()>12:
		toast("Enter a whole seed up to 12 digits.")
		return
	var fresh=game.Campaign.new()
	fresh.start(number.to_int(),fresh.MODES[mode],royal,profile,abundant,mode==0)
	fresh.world.tutor=game.tutorial
	if not game.archive.save(fresh,slot):
		toast(game.archive.message)
		return
	game.enter(fresh)

func field(parent:Control,text:String,hint:String,length:int,callback:Callable):
	var edit:=LineEdit.new()
	edit.placeholder_text=hint
	edit.text=text
	edit.max_length=length
	edit.custom_minimum_size=Vector2(190,64)
	edit.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	typography(edit,26,false,INK)
	edit.add_theme_stylebox_override("normal",leather(Color("fff7dd"),Color("996541"),15))
	edit.add_theme_color_override("caret_color",INK)
	edit.text_changed.connect(callback)
	parent.add_child(edit)

func create():
	var r=line()
	label(r,"Ruler",26,INK,true)
	field(r,royal,"Your name",18,func(s):royal=s)
	label(r,"World seed",26,INK,true)
	field(r,number,"Seed",12,func(s):number=s)
	var looks=line()
	for i in 2:
		button(looks,["King","Queen"][i],func():
			profile=i
			refresh(),RED if i==profile else TEAL,art.frame(i),0,76)
	var modes=line()
	for i in 4:
		button(modes,game.Campaign.MODES[i],func():
			mode=i
			refresh(),RED if mode==i else TEAL)
	prose(["Start with nothing at all. Gather by hand, raise the first roof, and people will come.",
		"Experiment with construction and laws. Choose whether supplies run out.",
		"Explore with a ranger, an iron blade and an extra skill point.",
		"Watch the council build, recruit and govern at four times normal speed."][mode])
	if mode==1:
		button(rows,"Unlimited resources   "+("On" if abundant else "Off"),func():
			abundant=not abundant
			refresh(),DARK)
	if slot<0:
		link("Archive a world first","Saves",8)
	else:
		button(rows,"Begin reign",start_new,RED,4,0,74)

func compact(n:int):
	return str(n) if n<10000 else ("%.1fk"%(n/1000.0) if n<1000000 else "%.1fm"%(n/1000000.0))

func hud():
	if c.battle.active:
		clock=fixed(label(ui,"",28,PAPER,true),80,20,1120,57)
		typography(clock,28,true,PAPER,6)
		var actions:=["Charge","Hold","Rally","Starfall","Dodge","Retreat"]
		for i in actions.size():
			var command: String=actions[i]
			bar(command,order.bind(command),28+i*205,619,194,78,[6,4,1,13,14,9][i],RED if i==5 else DARK)
		bar("II",show_page.bind("Pause"),1175,16,80,65)
		hud_update()
		return
	for i in 4:
		var item=bar("0",show_page.bind("Market"),22+i*154,18,145,65,i)
		stats.append(item)
	clock=bar("",change_speed,646,18,352,65,14)
	bar("Dante",show_page.bind("Dante"),1010,18,152,65,art.frame(2))
	bar("II",show_page.bind("Pause"),1176,18,80,65)
	var tabs: Array=NAV.keys()
	for i in tabs.size():
		var t: String=tabs[i]
		var cb=show_page.bind(t)
		bar(t,cb,19+179*i,621,168,77,NAV[t],RED if t=="Build" else DARK)
	bar("+",zoom,1182,105,72,62)
	if joystick_enabled():
		joystick=fixed(label(ui,"+",70,PAPER,true),53,424,146,146)
		joystick.add_theme_stylebox_override("normal",leather(Color("32274392"),PAPER,73))
	badge=label(ui,"",22,PAPER,true)
	typography(badge,22,true,PAPER,5)
	badge.add_theme_stylebox_override("normal",leather(Color(0.22,0.14,0.24,0.78),Color(0,0,0,0),21,0))
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	badge.size_flags_horizontal=Control.SIZE_SHRINK_CENTER
	if c.world.place!=0:
		bar("Explore",show_page.bind("Explore"),993,517,237,77,7,TEAL)
	hud_update()

func joystick_enabled():
	return game.joystick and c.world.mode!="Observer"

func zoom():
	game.stage.desired=1.0 if game.stage.desired>1.25 else 1.42
	menu_buttons["+"].text="−" if game.stage.desired>1 else "+"

func change_speed():
	game.speed={1:2,2:4,4:10,10:1}[game.speed]

func order(command:String):
	if not c.battle.command(c,command):
		toast("Check mana, supplies and cooldown.")
	if not c.battle.active:
		show_page("")
		toast(c.battle.result)
		game.store_game()

func hud_update():
	if page!="" or not c:
		return
	if c.battle.active:
		clock.text="%s  •  %s     HP %d     Mana %d     Morale %d     %s"%[c.battle.kind,c.battle.order,c.battle.fighters[0].hp,c.town.stock.mana,c.battle.morale,c.battle.terrain]
		menu_buttons.Starfall.disabled=c.battle.cooldown>0 or c.town.stock.mana<10
		return
	for i in stats.size():
		stats[i].text=compact(c.town.get(["gold","food","wood","stone"][i]))
	clock.text="%s   %d   •   %02d:00    %dx"%[c.town.season,c.town.day+1,c.town.hour,game.speed]
	badge.text="%s   •   %s"%[c.world.regions[c.world.place].title,c.town.weather]
	if c.town.bare:
		badge.text=first_steps()
	elif c.world.tutor and c.player.gathered==0 and c.world.place==0 and c.world.mode!="Observer":
		badge.text="Tap a tree or rocks to gather   •   Tap the road to walk   •   Tap a neighbor to talk"
	elif c.director.pending or c.world.get("dilemma",{}):
		badge.text+="   •   A petition awaits in Court"
	# Wrapped tight around the words, centered under the clock.
	var wide: float=art.TITLE.get_string_size(badge.text,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x+44
	badge.position=Vector2(640-wide/2,90)
	badge.size=Vector2(wide,42)

## One plain sentence about what to do next, until the first village stands.
func first_steps() -> String:
	var t=c.town
	var busy:={}
	for task in t.projects:
		busy[task.kind]=true
	if t.level("House")==0:
		if busy.has("House"):
			return "The first roof is going up   •   Gather some food meanwhile"
		return "Build the first house" if t.wood>=14 and t.stone>=6 else "Tap the tree and the rocks   •   A house needs 14 wood and 6 stone"
	if t.people.size()<6 and t.food<6:
		return "Pick some apples   •   People stay where there is supper"
	if t.level("Farm")==0 and not busy.has("Farm"):
		return "Now a farm   •   20 wood and 10 stone"
	return "%d of 6 settlers have come down the road"%t.people.size()

func populate():
	match page:
		"Create": create()
		"Pause":
			if not c.battle.active:
				button(rows,"Save now",func():game.store_game(true),TEAL,8)
				pair({"Saved games":"Saves","How to play":"Guide"})
			link("Settings","Settings",10)
			link("Return to title","Leave",9,RED)
		"Leave":
			prose("Your current kingdom will be saved before returning.")
			button(rows,"Save and return",func():
				if game.store_game():
					game.c=null
					game.stage.reset(null)
					show_page("Start")
				else:
					toast("Save to a free slot first."),RED)
		"Settings": preferences()
		"Saves": saves()
		"Replace":
			prose("Keep the current save and its backup in a dated archive, then free slot %d for a new reign?"%(slot+1))
			button(rows,"Archive and free this slot",func():
				if game.archive.retire(slot):
					show_page("Saves")
				else:
					toast("Could not archive the slot."),RED)
		"Credits":
			prose("Tiny Kingdom  •  built with Godot 4.5.1")
			prose("Original art and music for Tiny Kingdom. Illustrated paper cast and scenery created with OpenAI ImageGen.")
			prose("Music uses FluidR3 GM samples by Frank Wen via Benjamin Gleitzman’s midi-js-soundfonts, under CC BY 3.0 US. Samples arranged and mixed for the game. creativecommons.org/licenses/by/3.0/us/")
			prose("Lilita One by Juan Montoreano and Baloo 2 by Ek Type. SIL Open Font License 1.1")
			for file in ["Baloo-2-OFL.txt","Lilita-One-OFL.txt"]:
				prose(FileAccess.get_file_as_string("res://licenses/"+file))
			prose(Engine.get_license_text())
		"Guide":
			heading("Your first morning")
			prose("Walk by tapping the road. Tap the tree, rocks or apples and your ruler will collect supplies. Meet your neighbors and play with Dante once each hour.")
			prose("Build a sawmill and quarry for steady supplies. A mill feeds the bakery. Forge metal from the quarry or mine. Build homes for new families and troops.")
			prose("Tap the clock for speed. Each day lasts two minutes at normal speed. Open a book to pause. One year takes twelve days.")
			prose("Company raises troops and recruits heroes. Tap Atlas to travel, then enter each site three times. Tap a battlefield to reposition. Hold reduces damage and Rally costs five food.")
			prose("Court sets laws, handles crises and names heirs. Check Journal for petitions and the chronicle. Offline time is capped at eight hours.")
		_: play_pages()

func preferences():
	for key in game.sound.levels:
		var r=line()
		label(r,"%s  %d%%"%[key,roundi(100*game.sound.levels[key])],25,INK,true)
		for amount in [-0.1,0.1]:
			button(r,"−" if amount<0 else "+",func():
				game.sound.levels[key]=clampf(game.sound.levels[key]+amount,0,1)
				game.settings(true)
				refresh())
	var options=line()
	button(options,"Graphics • "+("Low" if game.stage.low else "High"),func():
		game.stage.low=not game.stage.low
		game.settings(true)
		refresh(),TEAL)
	button(options,"Joystick • "+("On" if game.joystick else "Off"),func():
		game.joystick=not game.joystick
		game.settings(true)
		refresh(),TEAL)
	button(options,"Tips • "+("On" if game.tutorial else "Off"),func():
		game.tutorial=not game.tutorial
		if c:
			c.world.tutor=game.tutorial
		game.settings(true)
		refresh(),TEAL)
	link("Credits and licenses","Credits",8)

func saves():
	for i in 3:
		var r=line()
		if game.archive.occupied(i):
			var tmp=game.archive.restore(i,false)
			if tmp:
				picture(r,art.frame(tmp.court.state.portrait),78)
				label(r,"%d   %s   •   Day %d"%[i+1,tmp.court.state.name,tmp.town.day+1],25,INK,true,true)
				button(r,"Recover" if tmp.protected else "Load",func():
					if not c or c.protected or game.store_game():
						resume(i))
			else:
				label(r,"Slot %d   •   Unreadable"%(i+1),23,RED)
			if not c or i!=c.slot:
				button(r,"Archive",func():
					slot=i
					show_page("Replace"),RED)
		else:
			label(r,"Slot %d   •   Empty"%(i+1),24)
			if c:
				button(r,"Save here",func():
					if game.archive.save(c,i):
						refresh()
					toast(game.archive.message))
			else:
				button(r,"New kingdom",func():
					slot=i
					number=str(randi_range(1000,999999))
					show_page("Create"))
	if not c and free_slot()>=0:
		var xml: String=game.archive.legacy_android()
		if FileAccess.file_exists(xml):
			button(rows,"Import Android kingdom",func():import_legacy(game.archive.migrate_xml(xml)))
		if FileAccess.file_exists("user://town_v1.save"):
			button(rows,"Import Godot v1",func():import_legacy(game.archive.migrate_v1()))
		for file in DirAccess.get_files_at(game.archive.folder):
			if file.begins_with("retired-") and file.ends_with(".sav"):
				button(rows,"Restore "+file,func():
					if game.archive.recover(file,free_slot()):
						refresh()
					else:
						toast("Archive unreadable. Original preserved."))

func import_legacy(fresh):
	if fresh and game.archive.save(fresh,free_slot()):
		game.enter(fresh)
	else:
		toast("Cannot import. Original files were kept.")

func play_pages():
	var t=c.town
	var s: Dictionary=c.court.state
	var p: Dictionary=c.player
	match page:
		"Build":
			prose("Three crews   •   %d busy      %d wood     %d stone     %d beds"%[t.projects.size(),t.wood,t.stone,t.beds()])
			for plan in (t.FIRST+t.PLANS.keys().filter(func(k):return k not in t.FIRST) if t.bare else t.PLANS.keys()):
				var r=line()
				picture(r,art.house(plan),94)
				var lvl: int=t.level(plan)
				var price: Array=t.price(plan)
				var desc: String=t.BENEFIT[plan]
				var title: String=plan+("  •  Lv %d"%lvl if lvl else "")
				var info=label(r,title+"\n"+desc,23,INK,false,true)
				info.size_flags_stretch_ratio=1.65
				var btn=button(r,("Upgrade" if lvl else "Build")+("  •  %d gold"%price[2] if price[2] else "  •  %dw %ds"%[price[0],price[1]]),open_site.bind(plan),TEAL,5,270)
				for job in t.projects:
					if job.kind==plan:
						btn.text="%dh left"%job.remaining
		"Site":
			var price: Array=t.price(kind)
			var r=line()
			picture(r,art.house(kind),174)
			label(r,"%s   •   Level %d\n%s\n%d wood, %d stone, %d gold   •   %dh"%[kind,t.level(kind),t.BENEFIT[kind],price[0],price[1],price[2],price[3]],27,INK,false,true)
			for task in t.projects:
				if task.kind==kind:
					prose("Under construction   •   %d hours left"%task.remaining)
					link("Return to town","",7)
					return
			var b=button(rows,"Start upgrade" if t.level(kind)>0 else "Begin construction",build,RED,5)
			b.disabled=c.world.mode=="Observer"
			link("All buildings","Build",5)
		"Market":
			heading("The traveling fair" if c.world.merchant else "Clover market")
			prose("Food %d    •    Wood %d    •    Stone %d    •    Gold %d"%[t.food,t.wood,t.stone,t.gold])
			var stock: Array=["food"]+t.stock.keys()
			for k in stock:
				var r=line()
				var price:=12 if k in ["gems","stardust","metal"] else 6
				var cost: int=t.food_price()*5 if k=="food" else price
				var pay: int=maxi(1,t.food_price()-1)*5 if k=="food" else price/2+int(c.world.merchant)
				label(r,k.capitalize()+"  × "+compact(t.food if k=="food" else t.stock[k]),24,INK,true)
				decision(r,"Buy %s• %dg"%["5 " if k=="food" else "",cost],c.trade.bind(k,true),"Purchase complete",0,"Need more gold or the traveling fair")
				decision(r,"Sell %s• %dg"%["5 " if k=="food" else "",pay],c.trade.bind(k,false),"Sale complete",-1,"Not enough stock",DARK)
			heading("Guild accounts")
			for k in t.businesses:
				var b=t.businesses[k]
				prose("%s   %s   •   %d workers   •   Cash %d   •   Profit %d"%[k,b.status,b.workers,b.cash,b.profit])
		"Dante":
			var r=line()
			picture(r,art.frame(2),182)
			label(r,"Royal companion   •   "+p.dante+"\nBond %d / 100     Loyalty %d / 100\nAt bond 50, Dante can dig up gems while gathering."%[p.bond,p.loyalty],25,INK,false,true)
			var options=line()
			for play in [true,false]:
				decision(options,"Play fetch" if play else "Give a treat   •   2 food",pet.bind(play),"Dante wags his tail!",12,"Play again next hour or bring food.")
			prose("Dante joins adventures at 30 loyalty. He visits the neighbors each evening and sleeps when the bells fall silent.")
		"Audience":
			var person: Dictionary=t.people[index]
			var r=line()
			picture(r,art.frame(art.JOBS.get(person.job,10)),147)
			var quote: String=Voices.say(person,c,chat)
			label(r,"%s   •   %s, %d\n“%s”\n%s   •   %s   •   Trust %d"%[person.name,person.job,person.age,quote,person.trait,person.activity,person.trust],25,INK,false,true)
			button(rows,"Talk some more",func():
				chat+=1
				refresh(),DARK)
			decision(rows,"Give a gift   •   10 gold",t.gift.bind(index),"A gesture remembered.",0)
			prose("Health %d    Hunger %d    Energy %d    Joy %d    Loyalty %d\nWealth %d   •   Skill %d   •   Reputation %d   •   Faith of the %s"%[person.health,person.hunger,person.energy,person.happiness,person.loyalty,person.wealth,person.skill,person.reputation,person.belief])
			prose("Ambition   •   "+person.ambition+"     Pet   •   "+person.pet)
			prose("Partner   •   "+person.get("partner","None")+"     Child   •   "+person.get("child","None"))
			for friend in person.bonds:
				prose(friend+"   •   Bond "+str(person.bonds[friend]))
			for memory in person.memories:
				prose(person.name+" "+memory)
		"People":
			if t.people.is_empty():
				prose("Nobody lives here yet. Build a house and keep a little food about. Somebody will see the smoke.")
			for i in t.people.size():
				var person: Dictionary=t.people[i]
				button(rows,"%s   •   %s   •   %s"%[person.name,person.job,person.activity],func():
					index=i
					show_page("Audience"),TEAL,art.frame(art.JOBS.get(person.job,10)))
		"Company":
			heading("The royal company")
			prose("%d of %d troops   •   %d heroes   •   %d lands   •   Morale %d"%[c.realms.army,t.army_limit(),c.heroes.roster.size(),c.realms.land,c.world.morale])
			pair({"Army":"Army","Heroes":"Heroes"})
			pair({"Hero duels":"Hunt","Diplomacy":"Diplomacy"})
			link("Explore the wilds","Explore",7,RED)
		"Army": army()
		"Heroes": heroes()
		"Hero": hero_record()
		"Hunt": duels()
		"Ruler":
			var r=line()
			picture(r,art.frame(s.portrait),136)
			label(r,"%s of House %s   •   %s\nLevel %d    XP %d / %d     Health %d / 120\n%s   •   %s"%[s.name,s.house,s.trait,p.level,p.xp,50*p.level,p.hp,p.gear[0],p.gear[1]],25,INK,false,true)
			pair({"Equipment":"Gear","Skills":"Skills","Dante":"Dante"})
			decision(rows,"Dismount" if p.mount else "Saddle up",mount,"Ready for the road",art.frame(24),"Build stables first")
			button(rows,"Change colors",func():
				c.player.color=(c.player.color+1)%4
				show_page(""),TEAL,4)
			prose("World seed %d   •   %s   •   %s"%[c.world.seed,c.world.mode,c.world.regions[c.world.place].title])
		"Gear":
			prose("Forge iron gear for 25 gold and 3 iron. Defeat a dungeon boss for legendary gear.")
			for item in c.GEAR:
				var buff: Array=c.GEAR[item]
				var desc: String="Attack +%d"%buff[0] if buff[0] else "Guard +%d"%buff[1]
				var r=line()
				label(r,item+"   •   "+desc,24)
				var worn: bool=item in p.gear
				var available: bool=item in p.items
				var b=decision(r,"Equipped" if worn else ("Equip" if available else ("Legendary" if item in ["Sunbreaker","Dragon coat"] else "Forge")),c.equip.bind(item),"Equipment updated",6)
				b.disabled=b.disabled or worn or (not available and item in ["Sunbreaker","Dragon coat"])
		"Skills":
			prose("Each level grants one point. Available points   •   "+str(p.points))
			for branch in c.SKILLS:
				heading(branch)
				var r=line()
				for skill in c.SKILLS[branch]:
					var b=decision(r,skill+("  •  Learned" if skill in p.skills else ""),c.learn.bind(skill),"New talent learned",13,"Learn the first talent and earn a point")
					b.disabled=b.disabled or skill in p.skills
			prose("Steel counters during Hold and increases attack. Arcana upgrades Starfall and adds burning. Stewardship raises gathering yields and income.")
		"Atlas": atlas()
		"Explore":
			var place: Dictionary=c.world.regions[c.world.place]
			heading(place.title+"   •   "+place.biome)
			prose("%s    •    %s    •    %d food    •    %d mana"%[place.site,"Cleared" if place.cleared else "Chamber %d / 3"%(place.depth+1),t.food,t.stock.mana])
			if c.world.place==0 or place.cleared:
				button(rows,"Fight a patrol",fight.bind("Patrol"),RED,6).disabled=c.world.mode=="Observer"
			else:
				var boss: bool=place.depth==2
				button(rows,"Challenge the Cinder Queen" if boss else "Enter the next chamber",fight.bind("Boss" if boss else "Explore"),RED,6).disabled=c.world.mode=="Observer"
			decision(rows,"Camp   •   Recover for 5 food",camp,"Rested",1)
			link("World map","Atlas",7)
			if c.world.place:
				button(rows,"Return home",journey.bind(0),DARK,4)
		_: government()

func mount():
	if c.town.level("Stables")==0:
		return false
	c.player.mount=not c.player.mount
	return true

func camp():
	if c.town.food<5:
		return false
	c.town.food-=5
	c.player.hp=120
	c.town.stock.mana=mini(100,c.town.stock.mana+20)
	return true

func open_site(k):
	kind=k
	show_page("Site")

func build():
	if not c.town.construct(kind):
		toast("Check your resources and available crews.")
		return
	game.sound.cue("build")
	game.destination=Vector2(game.stage.site_x(game.stage.lots().find(kind)),501)
	game.pending=""
	show_page("")
	toast("Work began on "+kind+".")
	print("TK_BUILD ",kind)

func pet(play):
	if not c.tend(play):
		return false
	game.sound.cue("bark")
	print("TK_DANTE bond=",c.player.bond)
	return true

func army():
	prose("%d / %d serving    •    Rank %d    •    Morale %d    •    %d food"%[c.realms.army,c.town.army_limit(),c.world.rank,c.world.morale,c.town.food])
	var r=line()
	for shape in ["Line","Shield","Wedge"]:
		button(r,shape,func():
			c.world.formation=shape
			refresh(),RED if shape==c.world.formation else TEAL).disabled=c.world.mode=="Observer"
	decision(rows,"Train the company   •   25 gold",c.train,"The company trained",6)
	heading("Recruit five at a time")
	for unit in c.UNITS:
		var price: Array=c.UNITS[unit]
		r=line()
		picture(r,art.frame(price[6]),76)
		label(r,unit+"   × "+str(c.world.army.get(unit,0)),25,INK,true)
		decision(r,"%d gold   •   %d food"%[price[0],price[1]],enlist.bind(unit),"Five recruits joined",0,"Need gold, food and five free places")
	decision(rows,"Equip troops   •   3 metal, 4 leather",outfit,"Squad equipment improved",6,"Need supplies, a forge and room to improve")
	prose("Armory level "+str(c.world.get("armory",0))+" / 5   •   +2 attack per rank.")
	prose("Shield blunts arrows and blades. Wedge adds damage. Pikemen counter riders and ballistae breach keeps. Up to twelve squads deploy.")

func enlist(unit):
	var ok: bool=c.recruit(unit)
	if ok:
		game.sound.cue("recruit")
		print("TK_RECRUIT ",c.realms.army)
	return ok

func heroes():
	heading("Party   •   Up to three companions")
	for i in c.heroes.roster.size():
		var h: Dictionary=c.heroes.roster[i]
		button(rows,"%s   •   Lv %d   •   %s"%[h.name,h.level,"Party" if h.party else h.fate],func():
			index=i
			show_page("Hero"),DARK,6)
	heading("Recruit   •   30 gold")
	var row: HBoxContainer
	var n:=0
	for job in c.heroes.CLASSES:
		if n%3==0:
			row=line()
		decision(row,job,c.heroes.recruit.bind(job,c.town),"A hero joined the company",6)
		n+=1

func toggle_party(h):
	var count:=0
	for other in c.heroes.roster:
		if other.party:
			count+=1
	if not h.party and count>=3:
		return false
	h.party=not h.party
	if not h.party and c.world.commander==h.name:
		c.world.commander=""
	return true

func hero_record():
	var h: Dictionary=c.heroes.roster[index]
	heading(h.name+"   •   "+h["class"])
	prose(h.bio+"   "+h.trait+"   •   Bond %d   •   Wounds %d / 3"%[h.bond,h.wounds])
	prose("Lv %d   •   XP %d   •   %d points   •   HP %d   •   Mana %d"%[h.level,h.xp,h.points,h.hp,h.mana])
	if h.fate!="Active":
		prose(h.fate)
		return
	var r=line()
	decision(r,"Leave party" if h.party else "Join party",toggle_party.bind(h),"Party changed")
	decision(r,"Train   •   10g",c.heroes.train.bind(index,c.town),"Gained 25 XP")
	decision(r,"Rest   •   5 food",c.combat.rest.bind(index,c.heroes,c.town),"Rested")
	if h.party:
		decision(rows,"Appoint commander",func():
			c.world.commander=h.name
			return true,"Commander appointed",6)
	prose("%s  •  Tier %d  •  Durability %d  •  %s"%[h.weapon,h.get("tier",0),h.get("durability",100),h.get("enchantment","Plain")])
	r=line()
	decision(r,"Forge   •   20g",c.heroes.equip.bind(index,c.town),"Weapon forged",-1,"Need 20 gold, 5 wood and 5 stone")
	decision(r,"Upgrade",c.heroes.upgrade.bind(index,c.town),"Weapon enhanced",-1,"Need a forged weapon, 30 gold and 3 metal per tier")
	decision(r,"Repair   •   10g",c.heroes.repair.bind(index,c.town),"Repaired")
	heading("Skills   •   Learn in order")
	for branch in [c.heroes.CLASSES[h["class"]],c.heroes.SPECIALIZATIONS[h["class"]]]:
		r=line()
		for skill in branch:
			var b=decision(r,skill,c.heroes.learn.bind(index,skill),"Mastered "+skill)
			b.disabled=b.disabled or skill in h.skills or h.get("specialization","")==skill
	prose("The last two are specializations. Choose one at level three. Three field wounds are fatal.")
	decision(rows,"Retire from the guard",func():
		h.party=false
		h.fate="Retired"
		if c.world.commander==h.name:
			c.world.commander=""
		c.town.record(h.name+" retired from the guard.")
		return true,"Service recorded",-1,"Unavailable",RED)

func duels():
	var b=c.combat
	prose(b.log_line if b.log_line else "Choose a hero for a turn-based duel. Field battles are available in Explore.")
	if b.active:
		var h: Dictionary=c.heroes.roster[b.hero_index]
		var r=line()
		picture(r,art.frame(16+b.MONSTERS.keys().find(b.enemy)),115)
		label(r,"%s   •   HP %d\n%s   •   HP %d   Mana %d"%[b.enemy,b.hp,h.name,h.hp,h.mana],25,INK,true,true)
		var options:=["Attack","Guard","Retreat"]
		for skill in h.skills:
			if skill not in options:
				options.append(skill)
		for skill in options:
			button(rows,skill,func():
				b.turn(skill,c.heroes,c.town)
				game.sound.cue("sword1")
				refresh(),TEAL,6)
		return
	link("Recruit and train","Heroes",6)
	for i in c.heroes.roster.size():
		var h: Dictionary=c.heroes.roster[i]
		if h.fate!="Active":
			continue
		heading(h.name)
		decision(rows,"Rest   •   5 food",b.rest.bind(i,c.heroes,c.town),"Rested",1)
		for monster in b.MONSTERS:
			decision(rows,monster,b.start.bind(monster,i,c.heroes),"Duel started",art.frame(16+b.MONSTERS.keys().find(monster)))

func atlas():
	var site: Dictionary=c.world.regions[c.world.place]
	prose("%s   •   %s   •   Travel to an adjacent land for %d food."%[site.title,site.site,2 if c.town.level("Bridge") or c.world.mode=="Adventure" else 4])
	var chart:=Control.new()
	chart.custom_minimum_size=Vector2(900,334)
	rows.add_child(chart)
	var map=picture(chart,preload("res://art/chart.png"),0)
	map.stretch_mode=TextureRect.STRETCH_SCALE
	fixed(map,0,0,910,334)
	var pins: Array[Vector2]=[]
	map.show_behind_parent=true
	chart.clip_contents=true
	for i in 20:
		var region: Dictionary=c.world.regions[i]
		var at:=Vector2(95+i%5*178+region.x,47+i/5*80+region.y)
		pins.append(at)
		var here: bool=i==c.world.place
		if not region.seen and not c.nearby(i):
			var fog=picture(chart,art.part("cloud"),0)
			fog.modulate=Color(0.85,0.86,0.99,0.92)
			fixed(fog,at.x-92,at.y-104,184,184)
			var hidden=label(chart,"?",29,INK,true)
			fixed(hidden,at.x-18,at.y-25,36,43)
			continue
		var title: String=("Home" if i==0 else region.title) if region.seen else "Scout"
		var b=button(chart,title,journey.bind(i),RED if here else (TEAL if region.seen else DARK),4 if here else -1,146,56)
		b.add_theme_font_size_override("font_size",18)
		b.add_theme_constant_override("icon_max_width",22)
		fixed(b,at.x-73,at.y-28,146,56)
		b.disabled=not here and (c.world.mode=="Observer" or (i!=0 and not c.nearby(i)))
		b.tooltip_text=region.biome+" • "+region.site if region.seen else "Uncharted"
	chart.draw.connect(func():
		for i in 20:
			if c.nearby(i):
				chart.draw_dashed_line(pins[c.world.place],pins[i],INK,5,9))
	link("Explore this land","Explore",7)

func journey(i):
	if i!=c.world.place and not c.travel(i):
		toast("Need food and a neighboring land.")
		return
	game.destination=c.player.pos
	game.pending=""
	show_page("" if c.battle.active else "Explore")

func fight(mission):
	if c.combat.active:
		toast("Finish your hero duel first.")
		return
	c.battle.begin(c,mission)
	show_page("")

func p_():
	return c.player

func government():
	var t=c.town
	var s: Dictionary=c.court.state
	match page:
		"Court":
			heading("House "+s.house+"    •    Year "+str(c.world.year))
			prose("%d citizens    •    %d lands    •    %d crimes    •    Legitimacy %d"%[t.people.size(),c.realms.land,s.crimes,s.legitimacy])
			pair({"Dynasty":"Family","Decrees":"Decrees","Townfolk":"People"})
			pair({"Diplomacy":"Diplomacy","Chronicle":"Chronicle"})
			if c.world.get("dilemma",{}):
				var dilemma: Dictionary=c.world.dilemma
				heading(dilemma.name)
				prose(dilemma.detail)
				var choice=line()
				for yes in [true,false]:
					button(choice,dilemma.offer if yes else dilemma.deny,resolve_story.bind(yes),TEAL if yes else RED).disabled=c.world.mode=="Observer"
			if c.director.pending:
				prose(c.director.event)
				var r=line()
				for i in 2:
					var cost: String=c.director.price(i)
					decision(r,c.director.card()[4+i][0]+("   •   "+cost if cost else ""),c.director.resolve.bind(["Relief","Ignore"][i],t,c.court,p_()),c.director.card()[4+i][2],9)
			heading("Story director")
			var options:HBoxContainer
			for key in c.director.NARRATORS:
				if c.director.NARRATORS.keys().find(key)%3==0:
					options=line()
				button(options,key,func():
					c.director.mode=key
					refresh(),RED if key==c.director.mode else TEAL)
			prose(c.director.NARRATORS.get(c.director.mode,c.director.NARRATORS.Chronicler)[1]+" Leaving a matter unresolved costs legitimacy every day.")
		"Family":
			for ancestor in s.line:
				prose("%s + %s    •    Reign ended day %d"%[ancestor.name,ancestor.spouse,ancestor.day+1])
			var r=line()
			picture(r,art.frame(s.portrait),116)
			label(r,"Generation %d   •   %s, age %d\nConsort   •   %s"%[s.generation,s.name,s.age,s.spouse if s.spouse else "Unmarried"],28,INK,true,true)
			var kids=line()
			for child in s.heirs:
				var v:=VBoxContainer.new()
				kids.add_child(v)
				picture(v,art.frame(32+child.get("portrait",0)),85)
				label(v,"%s, %d"%[child.name,child.age],23)
			for rival in s.claims:
				prose(rival.name+" holds a claim to the throne.")
			r=line()
			for action in ["Marry","Welcome heir","Abdicate"]:
				decision(r,{"Marry":"Marry   •   30g","Welcome heir":"Heir   •   20g","Abdicate":"Abdicate"}[action],c.court.act.bind(action,t),"Dynasty updated",4)
			prose("Your eldest inherits at age 70. Abdicate earlier with an adult heir. Rival claimants may rise if legitimacy falls below 35.")
		"Decrees":
			heading("Taxes %d / 3   •   Law of the realm   •   %s"%[s.tax,s.law])
			for titles in [["Raise taxes","Lower taxes"],["Merciful law","Strict law"],["Resolve crime","Festival"]]:
				var actions=line()
				for action in titles:
					decision(actions,action,c.court.act.bind(action,t),"Decree sealed",9)
			prose("A festival costs 15 food and 10 gold. High taxes increase revenue but alienate workers and merchants.")
			for faction in s.factions:
				prose("%s   •   %d approval"%[faction,s.factions[faction]])
		"Diplomacy":
			for i in c.realms.realms.size():
				var r: Dictionary=c.realms.realms[i]
				var item=line()
				picture(item,art.frame([1,0,39][i]),93)
				label(item,"%s   •   %s\n%s   •   Relations %d"%[r.name,r.ruler,r.pact,r.relation],24,INK,false,true)
				button(item,"Audience",func():
					index=i
					show_page("Realm"),TEAL,4,176).size_flags_stretch_ratio=0.58
		"Realm":
			var r: Dictionary=c.realms.realms[index]
			heading(r.name+"   •   "+r.ruler)
			prose("%s   •   Goal %s   •   %s   •   Relations %d\n%d lands   •   %d troops   •   %d people   •   %d gold   •   %d food"%[r.culture,r.goal,r.pact,r.relation,r.land,r.army,r.population,r.wealth,r.food])
			for group in [["Gift","Trade","Alliance"],["Marriage","Spy","Vassal"],["War","Peace","Campaign"]]:
				var options=line()
				for action in group:
					var b=button(options,action,negotiate.bind(action),RED if action in ["Campaign","War"] else TEAL)
					b.disabled=c.world.mode=="Observer"
			prose("Gift 20 gold for 15 favor. Trade requires 20 favor, marriage 35 and 30 gold, alliance 50. Spies weaken keeps for five days at a cost of 12 gold.")
			prose("Peace costs 30 gold. March with five troops and 15 food while at war. A weaker foe with three or fewer lands can be made a vassal.")
			for event in r.history:
				prose(event)
		"Journal":
			pair({"Quests":"Quests","Chronicle":"Chronicle"})
			heading("Word from the road")
			prose(c.world.rumor)
			heading("Legends of the realm")
			if not c.world.legends:
				prose("The Cinder Queen guards the third chamber. Defeat her to earn a place in the chronicles.")
			for legend in c.world.legends:
				prose(legend)
		"Quests":
			heading("The royal trail")
			var goal: int=c.world.quest
			if goal<4:
				var counts: Array=[c.player.gathered,c.player.bond,c.world.won,t.buildings.size()]
				var needs: Array=[3,40,2,6]
				prose(["Gather three times","Befriend Dante","Win two battles","Found six workplaces"][goal]+"   •   %d / %d"%[counts[goal],needs[goal]])
				decision(rows,"Claim 25 gold and 30 XP",func():
					if counts[goal]<needs[goal] or goal!=c.world.quest:
						return false
					c.world.quest+=1
					t.gold+=25
					c.gain(30)
					return true,"Reward claimed",0)
			heading("Petitions")
			for i in range(c.quests.quests.size()-1,-1,-1):
				var q: Dictionary=c.quests.quests[i]
				prose("%s   •   %s   •   Day %d"%[q.title,q.status,q.deadline+1])
				if q.status=="Open":
					decision(rows,"Deliver %d %s   •   Earn %d gold"%[q.amount,q.resource,q.reward],c.quests.complete.bind(i,t,c.court),"Petition fulfilled",9)
		"Chronicle":
			for i in range(t.chronicle.size()-1,-1,-1):
				prose(t.chronicle[i])

func negotiate(action:String):
	if c.diplomacy(index,action):
		if c.battle.active:
			show_page("")
		else:
			refresh()
			toast("Recorded   •   "+action)
	else:
		toast("Check treaty terms, resources and army size.")


func resolve_story(yes:bool):
	if c.choose_story(yes):
		show_page("" if c.battle.active else "Court")
		if not c.battle.active:
			toast(c.world.rumor)
	else:
		toast("Check land, treasury and active duels.")


func outfit():
	var rank: int=c.world.get("armory",0)
	if rank>=5 or c.town.level("Forge")==0 or c.town.stock.metal<3 or c.town.stock.leather<4:
		return false
	c.town.stock.metal-=3
	c.town.stock.leather-=4
	c.world.armory=rank+1
	return true
