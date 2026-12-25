extends CanvasLayer
const INK=Color("442436")
const PAPER=Color("fff2c9")
const TEAL=Color("146468")
const RED=Color("b43538")
const DARK=Color("39243c")
const GOLD=Color("e6ad59")
const TABS={"Build":["Build",5],"World":["Atlas",7],"Kingdom":["Kingdom",4],"Farm":["Herd",1]}
const Estate=preload("res://estate.gd")
const Tasks=preload("res://tasks.gd")
const Pages=preload("res://pages.gd")
var ring:Control            # the choices around whatever was touched
var ring_at:Callable
var beast:=0               # the animal and the bed being looked at
var bed:=0
const HALLS=["Market","Company","Court","Journal","Ruler","Dante"]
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
var rules:={"aging":true,"mortality":true,"events":true,"double_tax":false}
var slot:=0
var stats:=[]
var owed:=[0,0,0,0]
var clock:Control
var badge:Panel            # the goal of the moment
var badge_text:Label
var badge_count:Label
var badge_fill:ColorRect
var goal_id:=""
var done_time:=0.0
var strip:Panel
var shown:=[false,false,false,false]
var known:={}              # buttons this reign has already met
var hub:=false             # came here through the Kingdom page
var more:=false
var wanted:Button          # the button the goal asks for
var tale_line:Label
var story_tap:Button
const TRIALS=[["Story","Enemies are gentle. You are here for the people."],["Fair","The way it was meant."],["Hard","They hit like they mean it."]]
var trial:=1
var joystick:Panel
var knob:Panel
var act_ring:Panel
var act_icon:TextureRect
var act_word:Label
var previous:=""
var menu_buttons:={}
var chat:=0
const Voices=preload("res://voices.gd")
const Talk=preload("res://talk.gd")
const Pets=preload("res://pets.gd")
const Works=preload("res://works.gd")
const Romance=preload("res://romance.gd")
const Face=preload("res://face.gd")
var from_site:=false         # the townsperson was met on a building's page
var companion:="Dante"
var said:=""
var bubble:PanelContainer
var tail:Polygon2D
var spoken:Label
var spoken_time:=0.0
var meters:={}

func init(root):
	game=root
	art=root.stage.art
	note=Label.new()
	add_child(note)
	note.position=Vector2(160,84)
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
	done_time-=dt
	if page=="Scene" and is_instance_valid(act_words) and act_words.visible_ratio<1.0:
		act_seen+=get_process_delta_time()*46.0
		act_words.visible_ratio=minf(1.0,act_seen/maxf(1.0,act_words.text.length()))
		if act_words.visible_ratio>=1.0: scene_answers()
	if is_instance_valid(wanted):
		wanted.modulate=Color.WHITE*(1.12+0.22*sin(Time.get_ticks_msec()*0.006))
		wanted.modulate.a=1.0
	if page=="Audience" and is_instance_valid(bubble):
		place_bubble(dt)
	if is_instance_valid(ui):      # menus step aside while a door is being walked through
		var shown: float=1.0-clampf(game.stage.cover()*2.2,0,1) if page=="" else 1.0
		ui.modulate.a=shown
		ui.visible=shown>0.02

func toast(text:String):
	note.text=text
	note_time=2.9
	note.position.y=(130 if c and c.battle.active else (84 if game.stage.parlor.is_empty() else 146)) if page=="" else 104
	note.modulate.a=1

func typography(control:Control, size:int, title:=false, color:=INK, outline:=0):
	if game and game.contrast:
		var light:=color.get_luminance()>0.4
		color=Color.WHITE if light else Color.BLACK
		control.add_theme_color_override("font_outline_color",Color.BLACK if light else Color.WHITE)
		outline=maxi(3,outline)
	else:
		control.add_theme_color_override("font_outline_color",INK)
	control.add_theme_font_override("font",art.TITLE if title else art.TEXT)
	control.add_theme_font_size_override("font_size",size)
	control.add_theme_color_override("font_color",color)
	control.add_theme_constant_override("outline_size",outline)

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

func portrait(parent:Control, person:Dictionary, size:float, alive:=false, whole:=false):
	var f=Face.new()
	f.person=person
	f.alive=alive
	f.whole=whole
	f.custom_minimum_size=Vector2.ONE*size
	f.size_flags_vertical=Control.SIZE_SHRINK_CENTER
	f.size=Vector2.ONE*size
	parent.add_child(f)
	return f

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
		"People":"Court","Record":"People","Diplomacy":"Court","Realm":"Diplomacy","Family":"Court","Chronicle":"Journal",
		"Quests":"Journal","Saga":"Journal","Decrees":"Court","Gear":"Ruler","Skills":"Ruler","Credits":"Settings",
		"Settings":"Pause" if c else "Start","Saves":"Pause" if c else "Start","Create":"Start",
		"Romance":"Kingdom","Animal":"Herd","Crop":"Fields","Stats":"Ruler","Deeds":"Board","Works":"Kingdom","Satchel":"Ruler","Guide":"Pause","Import":"Start","Leave":"Pause","Replace":"Saves","New Game Plus":"Pause"}
	if page=="Tale":
		game.end_tale()
		return
	if page in ["Scene","Revel"]: return
	if page=="Chest":
		Loot.open(c)
		show_page("")
		return
	if page=="Date":
		if game.stage.date.has("done"): game.end_date()
		return
	if page=="Record" and from_site:
		show_page("Site")
		return
	if page in HALLS and hub:
		show_page("Kingdom")
		return
	show_page(pages.get(page,"" if c else "Start"))

func refresh():
	var pos:=scroll.scroll_vertical if is_instance_valid(scroll) else 0
	show_page(page,true)
	if is_instance_valid(scroll):
		scroll.set_deferred("scroll_vertical",pos)

func show_page(to:String, redraw:=false):
	if to!="": placing=""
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
	if to!="Record": from_site=false
	hub=to!="" and (hub or page=="Kingdom" or to=="Kingdom")
	page=to
	wanted=null
	if game.c!=c:
		known.clear()
		shown=[false,false,false,false]
		goal_id=""
	c=game.c
	game.active_stick=false
	if to=="Audience" and (c.world.place!=0 or index>=game.stage.town.folk.size()):
		to="Record"
		page=to
	game.stage.selected=index if to=="Audience" else -1
	bubble=null
	ring=null
	if to=="Audience":
		talk_screen(redraw)
		print("TK_PAGE Audience")
		return
	game.update_audio.call_deferred()
	if to=="Tale":
		tale_screen()
		return
	if to=="Date":
		date_screen()
		return
	if to=="Scene":
		scene_screen()
		return
	if to=="Revel":
		var side_: Vector2=game.stage.margin+Vector2(4,4)
		var g:=Revel.new()
		g.art=art
		g.mode=party[0]
		g.done=party[1]
		g.trick_pose=party[2]
		g.pet=party[3]
		g.me=art.ruler(c)
		g.cue=game.sound.cue
		g.hats=Kennel.worn(c,party[3])
		g.night=c.town.hour>=19 or c.town.hour<6 or party[0]=="lights"
		g.pet_tex=(func(pose):return art.dog(pose,3.0)) if party[3]=="Dante" else (func(_pose):return art.frame(Pets.KINDS[party[3]].art))
		ui.add_child(g)
		g.position=-side_
		g.size=Vector2(1280,720)+side_*2
		print("TK_PAGE Revel ",party[0])
		return
	if to=="Chest":
		if Loot.st(c).chest.is_empty(): show_page.call_deferred("")
		else: Vault.chest(self)
		print("TK_PAGE Chest")
		return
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
	var title: String={"Record":"Townfolk","Dante":"Companions","Create":"A new reign","Saves":"The royal archive","Site":kind,
		"Hero":"Hero record","Realm":"Royal audience","Atlas":"The known world","Hunt":"Hero duels","Gear":"Equipment",
		"Build":"The builders","Kingdom":"Your kingdom","Ruler":"You","Herd":"The farm","Fields":"The farm","Goods":"The stores","Board":"Notice board","Crop":"Sow a field","Deeds":"What you did","Stats":"Your talents","Import":"Old kingdom","Leave":"Return to title?","Saga":"Your story","Works":"Great works","Satchel":"Your satchel"}.get(to,to)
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
	trace_controls.call_deferred(page,ui)

## Geometry trace for the real Android touch test; never invokes an action.
func trace_controls(expected:String,screen:Control):
	await get_tree().create_timer(0.45).timeout
	if not is_instance_valid(screen) or ui!=screen or page!=expected: return
	var keys: Array=["Harvest ripe crops","Water fields","Sell produce","Sell all wheat","Back","Build  •  10 gold","Begin construction","Court","Townfolk","Mara","Go and talk","Goodbye.","Previous","Next"]
	for key in keys:
		trace_point(key,key)
	if expected=="Audience":
		var person: Dictionary=c.town.people[index]
		var all:=Talk.hub(person,c)
		if not all.is_empty(): trace_point("topic",all[0][0])
		for key in menu_buttons:
			if key!="Let's talk about something else." and key!="Goodbye.":
				trace_point("response",key)
				break

func trace_point(alias:String,key:String):
	var btn=menu_buttons.get(key)
	if not is_instance_valid(btn) or not btn.is_visible_in_tree() or btn.disabled: return
	var p: Vector2=btn.get_global_rect().get_center()
	print("TK_UI_BUTTON ",page,"|",alias,"|",roundi(p.x),"|",roundi(p.y))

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
	cont.visible=latest>=0
	if latest>=0:
		bar("Saved games",show_page.bind("Saves"),490,517,300,73,9)
	bar("Settings",show_page.bind("Settings"),536,612 if latest>=0 else 427,208,67,10)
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
	if mode==0: fresh.start_farmstead()
	fresh.world.tutor=game.tutorial
	fresh.world["trial"]=trial
	if mode==1: fresh.world["rules"]=rules.duplicate()
	if not game.archive.save(fresh,slot):
		toast(game.archive.message)
		return
	game.enter(fresh)
	if mode==0 and (not game.testing or game.opening):
		game.begin_tale()

## The opening: a line of story, a way to skip, and a tap anywhere for the next picture.
func tale_screen():
	var all:=Button.new()
	all.flat=true
	all.focus_mode=Control.FOCUS_NONE
	for state in ["normal","pressed","hover","focus"]: all.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	ui.add_child(all)
	fixed(all,-600,-300,2480,1320)
	all.pressed.connect(func():game.next_picture())
	tale_line=label(ui,"",33,PAPER,true)
	fixed(tale_line,60,632,1160,62)
	typography(tale_line,33,true,PAPER,6)
	bar("Skip",func():game.end_tale(),1132,20,124,58)

## ---- the long story: a painted screen, somebody talking, and now and then a choice
const Tableau=preload("res://tableau.gd")
const Saga=preload("res://saga.gd")
var act_:={}               # the scene being told
var act_id:=""
var act_n:=0
var act_words:Label
var act_seen:=0.0
var act_stage
var act_answer:={}          # what was chosen, once it was

## A small game. When it is over, `then` hears how it went, from 0 to 1.
var party: Array=[]
func revel(mode:String, then:Callable, pose:="Celebrating", pet:="Dante"):
	party=[mode,then,pose,pet]
	show_page("Revel")

func homecoming(pet:String, trip:String):
	var t: Array=Kennel.TRIPS[trip]
	toast("%s is back!  %s"%[pet,t[4]])
	note_time=6.0
	game.sound.cue("bark" if pet=="Dante" else "achievement")
	if game.stage.over(): game.stage.cheer(c.player.dog if pet=="Dante" else game.stage.second,18)

func tell_scene(id:String):
	act_id=id
	act_=Saga.scene(c,id)
	if act_.is_empty():
		show_page("")
		return
	act_n=0
	act_answer={}
	print("TK_SCENE ",id)
	show_page("Scene")

func scene_face(who:String) -> Texture2D:
	if who=="me": return art.ruler(c)
	if who=="maren" and act_id=="ember1": return art.outfit(1,"Patched shirt")
	if who=="dante": return art.dog("Idle",0.0 if act_id.begins_with("ember") else 3.0)
	return art.frame(Saga.face(who))

func scene_screen():
	var side: Vector2=game.stage.margin+Vector2(4,4)
	act_stage=Tableau.new()
	act_stage.land=art.backdrop(act_.land)
	act_stage.part=0.5
	act_stage.lift=side.y+196
	act_stage.fx=act_.get("fx","")
	act_stage.night=act_.get("night",false)
	act_stage.warm=act_.get("warm",false)
	act_stage.enter=0.0
	for q in act_.cast: act_stage.cast.append([scene_face(q[0]),q[1],q[2],float(q[3])])
	act_stage.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(act_stage)
	act_stage.position=-side
	act_stage.size=Vector2(1280,720)+side*2
	var all:=Button.new()
	all.flat=true
	all.focus_mode=Control.FOCUS_NONE
	for state in ["normal","pressed","hover","focus"]: all.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	ui.add_child(all)
	fixed(all,-600,-300,2480,1320)
	all.pressed.connect(scene_next)
	menu_buttons["Next"]=all
	scene_words()

## One line of the scene. It writes itself out; a tap finishes it, the next tap goes on.
func scene_words():
	for old in ui.get_children():
		if old.has_meta("words"):
			old.hide()
			old.queue_free()
	var said: Array=act_.say[act_n] if act_answer.is_empty() else [act_answer.who,act_answer.words]
	var who: String=said[0]
	act_stage.speaker=-1
	for i in act_.cast.size():
		if act_.cast[i][0]==who: act_stage.speaker=i
	var box:=Panel.new()
	box.set_meta("words",true)
	box.mouse_filter=Control.MOUSE_FILTER_IGNORE
	box.add_theme_stylebox_override("panel",leather(Color(0.17,0.10,0.20,0.95),GOLD,24))
	ui.add_child(box)
	fixed(box,60,512,1160,190)
	if who!="":
		var frame_:=Panel.new()
		frame_.mouse_filter=Control.MOUSE_FILTER_IGNORE
		frame_.add_theme_stylebox_override("panel",leather(Color("f3dba6"),GOLD,20))
		box.add_child(frame_)
		fixed(frame_,18,18,150,154)
		fixed(picture(frame_,scene_face(who),0),8,8,134,138)
		var called: Label=fixed(label(box,c.court.state.name if who=="me" else Saga.called(c,who),26,Color("ffd98a"),true),190,12,900,36)
		typography(called,26,true,Color("ffd98a"),4)
		called.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	act_words=label(box,said[1],27,PAPER,false,true)
	Pages.put(self,act_words,190 if who!="" else 50,48 if who!="" else 24,940 if who!="" else 1060,132 if who!="" else 144)
	act_words.vertical_alignment=VERTICAL_ALIGNMENT_TOP if who!="" else VERTICAL_ALIGNMENT_CENTER
	act_words.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT if who!="" else HORIZONTAL_ALIGNMENT_CENTER
	act_words.visible_ratio=0.0
	act_seen=0.0
	if who!="": game.sound.cue("tap",0.35)

func scene_next():
	if act_words.visible_ratio<1.0:
		act_words.visible_ratio=1.0
		scene_answers()
		return
	if not act_answer.is_empty():
		scene_over()
	elif act_n<act_.say.size()-1:
		act_n+=1
		scene_words()
	elif act_.answers.is_empty(): scene_over()

func scene_answers():
	if act_n<act_.say.size()-1 or not act_answer.is_empty() or act_.answers.is_empty() or menu_buttons.has("Answer 0"): return
	var n: int=act_.answers.size()
	for i in n:
		var a: Array=act_.answers[i]
		var ok: bool=Saga.affords(c,a[1])
		var b:=button(ui,a[0],func():
			if not Saga.affords(c,a[1]):
				toast(Saga.missing(c,act_id) if a[1].get("locked",false) else "You cannot afford that")
				return
			for old in ui.get_children():
				if old.has_meta("choice"):
					old.hide()
					old.queue_free()
			act_answer={"what":a[1],"who":a[2],"words":a[3]}
			game.sound.cue("achievement",0.5)
			scene_words(),TEAL if i==0 else (DARK if i==1 else RED))
		menu_buttons["Answer %d"%i]=b
		b.set_meta("choice",true)
		b.modulate=Color.WHITE if ok else Color(0.72,0.7,0.75)
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size",23 if n<3 else 21)
		fixed(b,60+i*(1160.0+12)/n,430,(1160.0-12*(n-1))/n,72)

func scene_over():
	var id:=act_id
	var next:="again" if act_.get("again",false) else Saga.close(c,id,act_answer.get("what",{}))
	act_={}
	act_id=""
	c.refill()
	game.scene_done(id,next)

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
	label(r,"Your name",28,INK,true).size_flags_stretch_ratio=0.5
	field(r,royal,"Your name",18,func(s):royal=s)
	var looks=line()
	for i in 2:
		button(looks,["Lad","Lass"][i],func():
			profile=i
			refresh(),RED if i==profile else TEAL,art.outfit(i,"Patched shirt"),0,112).add_theme_constant_override("icon_max_width",100)
	if slot<0:
		link("Archive a world first","Saves",8)
	else:
		button(rows,"Begin",start_new,RED,4,0,82)
	var hard=line()
	for i in 3:
		button(hard,TRIALS[i][0],func():
			trial=i
			refresh(),RED if trial==i else TEAL,-1,0,56)
	prose("Fights: "+TRIALS[trial][1])
	button(rows,"Fewer options" if more else "More options",func():
		more=not more
		refresh(),DARK,-1,0,56)
	if not more:
		return
	var modes=line()
	for i in 4:
		button(modes,game.Campaign.MODES[i],func():
			mode=i
			refresh(),RED if mode==i else TEAL)
	prose(["A patched shirt, a stick and a puppy. Build a roof, and people will come.",
		"Experiment with construction and laws. Choose whether supplies run out.",
		"Explore with a ranger, an iron blade and an extra skill point.",
		"Watch the council build, recruit and govern at four times normal speed."][mode])
	if mode==1:
		button(rows,"Unlimited resources   "+("On" if abundant else "Off"),func():
			abundant=not abundant
			refresh(),DARK)
		var names:={"aging":"Citizen and dynasty aging","mortality":"Citizen death and royal succession","events":"Storyteller events","double_tax":"Double tax income"}
		for key in names:
			button(rows,names[key]+"   "+("On" if rules[key] else "Off"),func():
				rules[key]=not rules[key]
				refresh(),DARK)
	var seeds=line()
	label(seeds,"World number",26,INK,true).size_flags_stretch_ratio=0.5
	field(seeds,number,"Seed",12,func(s):number=s)

func compact(n:int):
	return str(n) if n<10000 else ("%.1fk"%(n/1000.0) if n<1000000 else "%.1fm"%(n/1000000.0))

var placing:=""

func relocate(at:Vector2):
	var town=game.stage.town
	if not town.relocate(c,placing,at):
		toast("Choose open land away from roads, water and other plots.")
		return
	c.player.pos=town.opening(c.player.pos)
	c.player.dog=town.opening(c.player.dog)
	game.destination=c.player.pos
	game.trail.clear()
	game.pending=""
	game.stage.fly_to(at)
	show_page("Site")
	toast("Plot moved. Construction costs are unchanged.")

func hud():
	owed=[0,0,0,0]
	if placing!="":
		bar("Cancel",show_page.bind("Site"),30,22,165,66)
		bar("Original plot",relocate.bind(game.stage.town.original_plots[placing][0]),1020,22,225,66)
		typography(fixed(label(ui,"Tap open land for the "+placing,26,PAPER,true),356,22,650,66),26,true,PAPER,5)
		return
	if c.battle.active:
		meters.clear()
		var card:=Panel.new()
		card.add_theme_stylebox_override("panel",leather(Color(0.22,0.14,0.24,0.88),GOLD,22))
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.add_child(card)
		fixed(card,20,14,500,92)
		var solo: bool=c.battle.kind=="Duel"
		fixed(picture(ui,art.ruler(c) if not solo else art.frame(c.battle.fighters[0].art),0),24 if not solo else 34,16,86 if not solo else 64,86 if not solo else 64)
		if solo:
			card.size.y=70
		for i in (2 if solo else 3):
			meter(["Health","Mana","Morale"][i],116,24+i*26,384,20,[Color("5fd39a"),Color("58a8ef"),Color("ffc858")][i])
		battle_hud()
		bar("II",show_page.bind("Pause"),1175,16,80,65)
		hud_update()
		return
	if not game.stage.parlor.is_empty():
		Pages.room_hud(self)
		if c.world.mode!="Observer": thumb_pads(true)
		return
	strip=Panel.new()
	strip.add_theme_stylebox_override("panel",leather(DARK,GOLD,20))
	strip.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(strip)
	for i in 4:
		var item: Button=bar("0",show_page.bind("Market"),24+i*106,18,102,52,i)
		for state in ["normal","pressed","hover","disabled"]: item.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		stats.append(item)
	count_strip()
	bar("II",show_page.bind("Pause"),1180,16,76,58)
	if game.stage.inside:
		bar("Way out",func():game.go(Vector2(110,520),"leave"),1060,92,196,60)
	tabs()
	joystick=null
	act_ring=null
	thumb_pads(not game.stage.over())
	badge=Panel.new()
	badge.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel",leather(Color(0.22,0.14,0.24,0.86),GOLD,20,2))
	ui.add_child(badge)
	badge_fill=ColorRect.new()
	badge_fill.color=Color("5fd39a")
	badge_fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	badge.add_child(badge_fill)
	badge_text=label(badge,"",24,PAPER,true)
	typography(badge_text,24,true,PAPER,5)
	badge_count=label(badge,"",24,Color("ffd88a"),true)
	typography(badge_count,24,true,Color("ffd88a"),5)
	badge.visible=false
	if c.world.place!=0:
		bar("Explore",show_page.bind("Explore"),1060,160 if game.stage.inside else 92,196,60,7,TEAL)
	hud_update()

## The stick on the left and, where there is something to do, the round button on the right.
func thumb_pads(act:bool):
	if joystick_enabled():
		joystick=round_(game.STICK,78,Color(0.20,0.13,0.24,0.50),PAPER,4)
		knob=round_(game.STICK,38,Color("f6d58c"),INK,4)
	if c.world.mode!="Observer" and act:
		act_ring=round_(game.ACT,66,RED,GOLD,5)
		act_icon=picture(ui,art.icon(6),0)
		fixed(act_icon,game.ACT.x-31,game.ACT.y-50,62,62)
		act_word=fixed(label(ui,"Action",25,PAPER,true),game.ACT.x-66,game.ACT.y+8,132,38)
		typography(act_word,25,true,PAPER,6)

## Battle orders remain available until the player commits.
var pads:={}
var fury:Control
var chain_text:Label
var chain_seen:=0

func battle_hud():
	clock=fixed(label(ui,"",22,PAPER,true),530,18,470,34)
	typography(clock,22,true,PAPER,6)
	pads.clear()
	arts.clear()
	var solo:=Champion.hero(c.battle,c)
	bar("Auto",order.bind("Auto"),24,630,158,66)
	bar("Speed",order.bind("Speed"),190,630,88,66)
	var looks:={"strike":[art.tool(art.BLADES[c.player.gear[0]]) if not solo else art.tool({"blade":"iron","arrow":"star","spark":"staff"}[Champion.form(c.battle,c)[0]]),"Strike" if not solo or Champion.form(c.battle,c)[0]=="blade" else "Shoot",RED],"guard":[art.mark("guard"),"Block",Color("3d6fa8")],"dodge":[art.mark("speed"),"Dodge",TEAL]}
	for what in looks:
		var r: float=game.pad_slot(what)[1]
		var at: Vector2=game.pad_at(what)
		var p:=round_(at,r,Color(looks[what][2],0.86),GOLD,4)
		fixed(picture(p,looks[what][0],0),r-r*0.56,r*0.16,r*1.12,r*1.12)
		var l=fixed(label(p,looks[what][1],24 if r>60 else 20,PAPER,true),-10,r*1.28,r*2+20,r*0.6)
		typography(l,24 if r>60 else 20,true,PAPER,6)
		pads[what]=p
	fury=Control.new()
	fury.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(fury)
	fury.position=game.pad_at("strike")
	fury.draw.connect(func():
		var full: float=c.battle.fighters[0].get("fury",0.0)/100.0
		fury.draw_arc(Vector2.ZERO,game.pad_slot("strike")[1]+10,-PI/2,PI*1.5,56,Color(0.15,0.08,0.16,0.75),12,true)
		if full>0.01: fury.draw_arc(Vector2.ZERO,game.pad_slot("strike")[1]+10,-PI/2,-PI/2+TAU*full,56,Color("ffd23f") if full<1 else Color(1,0.62+0.25*sin(game.stage.elapsed*10),0.18),9,true))
	if solo:
		skills(solo)
		return
	var row:=0
	for key in Loot.POTIONS:
		if Loot.held(c,key)<=0 or row>=4: continue
		var at:=Vector2(game.spell_anchor()+8-row*86,206)
		var b_: Button=bar("Potion "+key,order.bind("Potion "+key),at.x,at.y,78,78,art.loot(key),Color("5b2f4a"))
		for state in ["normal","pressed","hover","disabled"]: b_.add_theme_stylebox_override(state,leather(Color(0.36,0.19,0.30,0.88) if state!="disabled" else Color(0.25,0.2,0.3,0.6),GOLD,39,3))
		b_.text=""
		b_.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b_.add_theme_constant_override("icon_max_width",58)
		var many: Label=fixed(label(b_,str(Loot.held(c,key)),22,PAPER,true),46,48,34,30)
		typography(many,22,true,PAPER,6)
		arts[key]=[b_,many]
		row+=1
	var star: Button=bar("Starfall",order.bind("Starfall"),game.spell_anchor()-52,316,104,104,art.tool("star"),Color("5a3f92"))
	for state in ["normal","pressed","hover","disabled"]:
		star.add_theme_stylebox_override(state,leather(Color("5a3f92") if state!="disabled" else Color(0.25,0.2,0.3,0.7),GOLD,52,4))
	star.text=""
	star.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	star.add_theme_constant_override("icon_max_width",58)
	typography(fixed(label(ui,"Starfall",20,PAPER,true),game.spell_anchor()-70,396,140,32),20,true,PAPER,6)
	var company: Array=c.battle.fighters.filter(func(f):return f.side==0 and f.role in ["army","hero","support"])
	if company:
		var x:=290
		for command in ["Charge","Hold","Rally"]:
			var btn: Button=bar(command,order.bind(command),x,640,172,62,{"Charge":6,"Hold":4,"Rally":1}[command])
			btn.add_theme_font_size_override("font_size",22)
			x+=182
	var team:=Pets.party(c)
	for i in team.size():
		var skill:=Pets.ability(c,team[i])
		if skill and (i or c.player.loyalty>=30):
			bar(skill[0],order.bind("Pet Dante" if i==0 else "Pet friend"),20+i*196,116,186,62,art.frame(Pets.KINDS[team[i]].art),TEAL)
	bar("Retreat",order.bind("Retreat"),1010,16,154,58,-1,Color(0.36,0.17,0.2,0.92)).add_theme_font_size_override("font_size",22)
	for f in c.battle.fighters:
		if f.role in ["boss","nemesis"]:
			meter(f.name,400,102,560,26,Color("f2604c"))
			break
	chain_seen=0
	chain_text=fixed(label(ui,"",44,Color("ffd23f"),true),24,188,420,60)
	typography(chain_text,44,true,Color("ffd23f"),10)
	chain_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	chain_text.pivot_offset=Vector2(60,30)

## What this hero can do, in round buttons over the strike.
var arts:={}
var skill_page:=0
func skills(h:Dictionary):
	var all:=Champion.moves(h)
	var spots:=[Vector2(-52,316),Vector2(-168,336),Vector2(-52,196),Vector2(-168,216)]
	var pages:=maxi(1,ceili(all.size()/4.0))
	skill_page=skill_page%pages
	if pages>1:
		bar("Skills %d/%d"%[skill_page+1,pages],func():
			skill_page=(skill_page+1)%pages
			refresh(),24,540,210,64)
	for i in mini(4,all.size()-4*skill_page):
		var at: Vector2=Vector2(game.spell_anchor(),0)+spots[i]
		var skill: String=all[4*skill_page+i]
		var b_: Button=bar("Skill "+skill,order.bind("Skill "+skill),at.x,at.y,98,98,Scrolls.pic(self,Scrolls.SKILL_PIC.get(skill,"tstar")),Color("5a3f92"))
		for state in ["normal","pressed","hover","disabled"]: b_.add_theme_stylebox_override(state,leather(Color("5a3f92") if state!="disabled" else Color(0.25,0.2,0.3,0.7),GOLD,49,4))
		b_.text=""
		b_.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
		b_.add_theme_constant_override("icon_max_width",56)
		typography(fixed(label(ui,skill,18,PAPER,true),at.x-26,at.y+78,150,28),18,true,PAPER,6)
		arts[skill]=[b_,null]
	bar("Retreat",order.bind("Retreat"),1010,16,154,58,-1,Color(0.36,0.17,0.2,0.92)).add_theme_font_size_override("font_size",22)
	for f in c.battle.fighters:
		if f.role=="boss": meter(f.name,400,102,560,26,Color("f2604c"))
	chain_seen=0
	chain_text=fixed(label(ui,"",44,Color("ffd23f"),true),24,188,420,60)
	typography(chain_text,44,true,Color("ffd23f"),10)
	chain_text.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	chain_text.pivot_offset=Vector2(60,30)

func arts_update():
	var solo:=Champion.hero(c.battle,c)
	for key in arts:
		var btn: Button=arts[key][0]
		if not is_instance_valid(btn): continue
		if solo: btn.disabled=not c.battle.choosing() or c.battle.cooldown>0 or solo.mana<10
		else:
			var n:=Loot.held(c,key)
			btn.disabled=not c.battle.choosing() or c.battle.sip>0 or n<=0
			arts[key][1].text=str(n)
		btn.modulate.a=0.6 if btn.disabled else 1.0

func press_pad(what:String):
	if pads.has(what) and is_instance_valid(pads[what]):
		pads[what].scale=Vector2.ONE*0.84
		pads[what].create_tween().tween_property(pads[what],"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func battle_update():
	var b=c.battle
	var me: Dictionary=b.fighters[0]
	arts_update()
	if is_instance_valid(knob): knob.position=game.stick_at()-knob.size/2+game.stick*44
	if is_instance_valid(fury): fury.queue_redraw()
	for pad in pads.values(): pad.modulate.a=1.0 if b.choosing() else 0.45
	if pads.has("dodge") and b.choosing(): pads.dodge.modulate.a=0.45 if b.roll>0 else 1.0
	if pads.has("guard") and b.choosing(): pads.guard.modulate=Color(1.35,1.35,1.5) if b.guarding else Color.WHITE
	for f in b.fighters:
		if f.role in ["boss","nemesis"]: fill(f.name,f.hp,f.max)
	if is_instance_valid(chain_text):
		var n: int=me.get("chain",0) if b.time-me.get("chained",-9.0)<2.2 else 0
		if n!=chain_seen:
			chain_seen=n
			if n>1:
				chain_text.text="%d hits%s"%[n,"!" if n<6 else ("!!" if n<12 else "  Unstoppable!")]
				chain_text.scale=Vector2.ONE*1.45
				chain_text.create_tween().tween_property(chain_text,"scale",Vector2.ONE,0.18)
		chain_text.modulate.a=move_toward(chain_text.modulate.a,1.0 if n>1 else 0.0,0.08)

## Which buttons there is a use for by now. A new reign meets them one at a time.
func unlocked(what:String) -> bool:
	if what=="Farm": return c.town.level("Farm")>0
	if not c.town.bare or c.world.place!=0:
		return true
	match what:
		"Build": return c.town.wood+c.town.stone>0 or c.town.level("House")>0 or c.town.projects.size()>0
		"Kingdom": return c.town.people.size()>0
	return c.town.level("House")>0

func tabs():
	var greet:=not known.is_empty()
	var i:=0
	for title in TABS:
		if unlocked(title) and not menu_buttons.has(title):
			var target: String="Fields" if title=="Farm" and c.world.get("farmstead",false)==true else TABS[title][0]
			var btn: Button=bar(title,show_page.bind(target),19+188*i,634,178,72,TABS[title][1],RED if title=="Build" else DARK)
			arrive(title,btn,greet)
			if title=="Kingdom":
				var dot:=Panel.new()
				dot.name="dot"
				dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
				dot.add_theme_stylebox_override("panel",leather(Color("e8564f"),PAPER,14,3))
				btn.add_child(dot)
				fixed(dot,154,-8,28,28)
		i+=1
	if unlocked("Map") and not menu_buttons.has("Map") and game.stage.over():
		arrive("Map",bar("Map",zoom,1180,84,76,56),greet)
		arrive("Lens",bar("Lens",change_lens,1180,150,76,56,art.mark("lens")),greet)
		menu_buttons.Lens.text=""
	if unlocked("Clock") and not menu_buttons.has("Clock"):
		clock=bar("Clock",change_speed,938,16,234,58,14)
		typography(clock,22,true,PAPER,3)
		arrive("Clock",clock,greet)
	known["hud"]=true
	chip()

## Something is going on in town: one tap goes there.
func chip():
	var word: String=Moments.title(c) if game.stage.over() else ""
	if word=="":
		if menu_buttons.has("Moment"):
			menu_buttons.Moment.queue_free()
			menu_buttons.erase("Moment")
		return
	if not menu_buttons.has("Moment"):
		var btn: Button=bar("Moment",game.to_moment,842,84,330,56,art.mark(Moments.icon(c)),RED)
		btn.add_theme_constant_override("icon_max_width",38)
		btn.add_theme_font_size_override("font_size",21)
	menu_buttons.Moment.text=word

## The first time a button is there, it drops in and gets noticed.
func arrive(title:String, btn:Button, greet:bool):
	if greet and not known.has(title):
		btn.pivot_offset=btn.size/2
		btn.scale=Vector2.ZERO
		var t:=btn.create_tween()
		t.tween_property(btn,"scale",Vector2(1.25,1.25),0.22).set_ease(Tween.EASE_OUT)
		t.tween_property(btn,"scale",Vector2.ONE,0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		game.sound.cue("open")
		game.buzz(18,0.35)
		print("TK_NEW ",title)
	known[title]=true

## Only what you have ever had is counted on screen.
func count_strip():
	var x:=24
	for i in 4:
		if not c.town.bare or c.town.get(["gold","food","wood","stone"][i])>0:
			shown[i]=true
		stats[i].visible=shown[i]
		if shown[i]:
			stats[i].position.x=x
			x+=106
	strip.visible=x>24
	fixed(strip,18,14,x-14,60)

func waiting() -> bool:
	return c.director.pending or c.world.get("dilemma",{}).size()>0

## What you just earned flies up to its counter, and the counter only counts it once it arrives.
func fly(which:int, from:Vector2, amount:int):
	if page!="" or which<0 or which>=stats.size() or c.battle.active:
		return
	count_strip()
	var goal: Control=stats[which]
	var start: Vector2=transform.affine_inverse()*(from+game.stage.position)
	var n:=clampi(amount,1,6)
	var share:=amount
	for i in n:
		var part:=ceili(float(share)/(n-i))
		share-=part
		owed[which]+=part
		var pic: TextureRect=picture(ui,art.icon(which),0)
		fixed(pic,start.x-27,start.y-27,54,54)
		pic.pivot_offset=Vector2(27,27)
		pic.scale=Vector2.ZERO
		var burst:=start+Vector2.from_angle(randf()*TAU)*randf_range(26,62)
		var end:=goal.position+Vector2(34,goal.size.y/2)
		var bow:=burst.lerp(end,0.45)+Vector2(randf_range(-150,150),randf_range(-20,90))
		var t:=pic.create_tween()
		t.tween_interval(i*0.055)
		t.tween_property(pic,"scale",Vector2.ONE,0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(pic,"position",burst-Vector2(27,27),0.16).set_ease(Tween.EASE_OUT)
		t.tween_method(func(k:float):
			pic.position=burst.lerp(bow,k).lerp(bow.lerp(end,k),k)-Vector2(27,27)
			pic.scale=Vector2.ONE*(1.0-0.3*k),0.0,1.0,0.46).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_callback(func():
			owed[which]=maxi(0,owed[which]-part)
			game.sound.cue("pop",0.5,1.0+0.07*i)
			game.buzz(9,0.2)
			bump(goal)
			pic.queue_free())

func bump(goal:Control):
	if not is_instance_valid(goal): return
	goal.pivot_offset=goal.size/2
	var t:=goal.create_tween()
	t.tween_property(goal,"scale",Vector2(1.12,1.12),0.05)
	t.tween_property(goal,"scale",Vector2.ONE,0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func round_(at:Vector2, r:float, color:Color, edge:Color, width:int) -> Panel:
	var p:=Panel.new()
	p.add_theme_stylebox_override("panel",leather(color,edge,int(r),width))
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(p)
	fixed(p,at.x-r,at.y-r,r*2,r*2)
	p.pivot_offset=Vector2(r,r)
	return p

## A press you can feel.
func press_action():
	if is_instance_valid(act_ring):
		act_ring.scale=Vector2.ONE*0.86
		act_ring.create_tween().tween_property(act_ring,"scale",Vector2.ONE,0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func meter(title:String,x:float,y:float,w:float,h:float,color:Color):
	var back:=ColorRect.new()
	back.color=Color("1f1424")
	fixed(back,x,y,w,h)
	back.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(back)
	var bar_:=ColorRect.new()
	bar_.color=color
	fixed(bar_,x+2,y+2,w-4,h-4)
	bar_.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(bar_)
	var l=fixed(label(ui,title,16,PAPER,true),x,y-3,w,h+4)
	typography(l,16,true,PAPER,4)
	meters[title]=[bar_,w-4,l]

func fill(title:String, now_:float, most:float):
	if meters.has(title):
		var m: Array=meters[title]
		m[0].size.x=lerpf(m[0].size.x,m[1]*clampf(now_/maxf(1,most),0,1),0.2)
		m[2].text="%s  %d"%[title,now_]

func joystick_enabled():
	return game.joystick and c.world.mode!="Observer"

## The whole valley, or back to your own two feet.
func zoom():
	if not game.stage.over():
		return
	var far: bool=game.stage.desired>game.stage.fit()+0.2
	game.stage.desired=game.stage.fit() if far else 1.35
	unwheel()
	menu_buttons["Map"].text="Near" if far else "Map"

func change_speed():
	game.speed={1:2,2:4,4:10,10:1}[game.speed]

func order(command:String):
	if not c.battle.command(c,command):
		toast("Check mana, supplies and cooldown.")
	elif command=="Auto":
		print("TK_AUTO ",c.battle.turn().auto)
	if not c.battle.active:
		game.after_battle()

## Pictures per second and the slowest of the last ninety, for anybody who asked to see it.
var dial: Label
var rim: Control
func gauge():
	if not game.gauge:
		if is_instance_valid(rim): rim.queue_free()
		return
	if not is_instance_valid(dial):
		rim=Control.new()
		rim.mouse_filter=Control.MOUSE_FILTER_IGNORE
		rim.z_index=50
		add_child(rim)
		dial=label(rim,"",20,Color("d7ffe6"),true)
		typography(dial,20,true,Color("d7ffe6"),7)
		dial.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
		fixed(dial,24,78,420,30)
	rim.visible=page==""
	var worst:=0.0
	for q in game.clock_: worst=maxf(worst,q)
	if Engine.get_process_frames()%12==0: dial.text="%d per second   •   slowest %d ms%s"%[roundi(game.rate()),roundi(worst*1000),"   •   light" if game.stage.low else ""]

func thumbs():
	if is_instance_valid(joystick) and is_instance_valid(knob):
		knob.position=game.STICK-knob.size/2+game.stick*44
	if is_instance_valid(act_ring):
		var n: Dictionary=game.near
		act_word.text=n.get("say","Action")
		act_icon.texture=art.icon(n.icon) if n and n.icon!=10 else art.frame(10) if n else art.icon(6)
		for part in [act_ring,act_icon,act_word]:
			part.modulate.a=1.0 if n else 0.5

func hud_update():
	if page!="" or not c or placing!="":
		return
	if c.battle.active:
		var turn: Dictionary=c.battle.turn()
		clock.text="Round %d   •   %s"%[turn.number,{"Choose":"Your turn","Party":"Allies","Enemy":"Enemies"}.get(turn.phase,"Resolving")]
		menu_buttons.Auto.text="Stop auto" if turn.auto else "Auto"
		menu_buttons.Speed.text="%dx"%turn.speed
		for key in ["Retreat","Hold","Charge","Rally"]:
			if menu_buttons.has(key): menu_buttons[key].disabled=not c.battle.choosing()
		battle_update()
		var me: Dictionary=c.battle.fighters[0]
		fill("Health",me.hp,me.max)
		var solo:=Champion.hero(c.battle,c)
		fill("Mana",c.town.stock.mana if not solo else solo.mana,100 if not solo else 50)
		if solo:
			return
		fill("Morale",c.battle.morale,100)
		menu_buttons.Starfall.disabled=not c.battle.choosing() or c.battle.cooldown>0 or c.town.stock.mana<c.battle.star_cost(c)
		for name in Pets.party(c):
			var skill:=Pets.ability(c,name)
			if skill and menu_buttons.has(skill[0]):
				menu_buttons[skill[0]].disabled=not c.battle.choosing() or not c.battle.pet_ready(c,name)
		return
	place_ring()
	if not game.stage.parlor.is_empty():
		Pages.room_update(self)
		thumbs()
		return
	thumbs()
	count_strip()
	tabs()
	for i in stats.size():
		stats[i].text=compact(maxi(0,c.town.get(["gold","food","wood","stone"][i])-owed[i]))
	if menu_buttons.has("Clock"):
		clock.icon=art.mark("moon") if c.town.hour>=20 or c.town.hour<6 else art.icon(14)
		clock.text="Day %d   %02d:00%s"%[c.town.day+1,c.town.hour,"" if game.speed==1 else "  %dx"%game.speed]
	if menu_buttons.has("Kingdom"):
		menu_buttons.Kingdom.get_node("dot").visible=waiting()
	show_goal()

func change_lens():
	var all: Array=[""]+game.stage.LENSES
	game.stage.lens=all[(all.find(game.stage.lens)+1)%all.size()]
	toast({"":"Plain sight","mood":"Mood: who is happy","food":"Hunger: who has eaten","health":"Health: who is well","wear":"Wear: what needs mending","wealth":"Purse: who has money"}[game.stage.lens])

## ---- the choices around whatever was touched: a picture and a word each

func wheel(title:String, at:Callable, items:Array, person:Dictionary={}):
	if page!="" or not is_instance_valid(ui): return
	unwheel()
	ring=Control.new()
	ring.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(ring)
	ring_at=at
	var row:=items.size()*112.0
	var words: float=art.TITLE.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+44+(54 if person else 0)
	var wide:=maxf(row,words)
	ring.size=Vector2(wide,176)
	var plate:=Panel.new()
	plate.add_theme_stylebox_override("panel",leather(DARK,GOLD,18,3))
	plate.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ring.add_child(plate)
	fixed(plate,(wide-words)/2,0,words,46)
	fixed(label(plate,title,23,PAPER,true),50 if person else 0,2,words-(50 if person else 0),42)
	if person: fixed(portrait(plate,person,50,true),6,-6,50,50)
	for i in items.size():
		var it: Array=items[i]
		var b:=button(ring,it[1],func():
			var what: Callable=it[2]
			unwheel()
			what.call(),TEAL if i else RED,-1,104,112)
		b.text=""
		fixed(b,(wide-row)/2+i*112+4,56,104,112)
		if it[0].begins_with("face:"): fixed(portrait(b,Tasks.person(c,it[0].trim_prefix("face:")),64,true),20,7,64,64)
		else: fixed(picture(b,art.mark(it[0]),0),20,7,64,64)
		var size_:=19 if it[1].length()<10 else 15
		typography(fixed(label(b,it[1],size_,PAPER,true),0,74,104,32),size_,true,PAPER,4)
		b.pivot_offset=Vector2(52,56)
		b.scale=Vector2.ZERO
		var t:=b.create_tween()
		t.tween_interval(i*0.035)
		t.tween_property(b,"scale",Vector2.ONE,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	place_ring()
	print("TK_WHEEL ",title)

func unwheel() -> bool:
	if not is_instance_valid(ring) or ring.is_queued_for_deletion(): return false
	for b in ring.get_children():
		if b is Button and menu_buttons.get(b.tooltip_text)==b: menu_buttons.erase(b.tooltip_text)
	ring.hide()
	ring.queue_free()
	ring=null
	return true

func place_ring():
	if not is_instance_valid(ring): return
	var at: Vector2=transform.affine_inverse()*(ring_at.call()+game.stage.position)
	if at.x<-260 or at.x>1540 or at.y<-120 or at.y>900:
		unwheel()
		return
	ring.position=Vector2(clampf(at.x-ring.size.x/2,14,1266-ring.size.x),clampf(at.y-ring.size.y-6,84,452))

## Something came back up the road. A letter at the top of the screen; a tap opens the whole story.
func news(text:String):
	if page!="" or not is_instance_valid(ui): return
	var b:=button(ui,text,show_page.bind("Deeds"),Color("fff2c9"),art.mark("deed"),820,64)
	b.clip_text=false
	b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	typography(b,20,false,INK,0)
	for state in ["normal","pressed","hover"]: b.add_theme_color_override("font_"+state+"_color",INK)
	b.add_theme_color_override("font_color",INK)
	fixed(b,230,-80,820,66)
	var t:=b.create_tween()
	t.tween_property(b,"position:y",80,0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(8.0)
	t.tween_property(b,"modulate:a",0.0,0.5)
	t.tween_callback(b.queue_free)
	game.sound.cue("achievement",0.6)

func open_animal(id:int):
	beast=id
	show_page("Animal")

func open_field(i:int):
	bed=i
	show_page("Crop")

func show_goal():
	var g:=goal()
	var id: String=g.get("id","")
	if id!=goal_id:
		if goal_id!="" and page=="" and g.get("step",false):
			done_time=1.0
			game.sound.cue("achievement",0.45)
			bump(badge)
		goal_id=id
	var cheer:=done_time>0
	var text: String="Done!" if cheer else g.get("text","")
	badge.visible=text!=""
	if is_instance_valid(story_tap): story_tap.visible=g.get("story",false) and not cheer
	game.stage.guide={} if cheer or not c.world.tutor else g
	var aim=menu_buttons.get(g.get("tab","")) if c.world.tutor and not cheer else null
	if is_instance_valid(wanted) and wanted!=aim: wanted.modulate=Color.WHITE
	wanted=aim
	if text=="": return
	var need: int=0 if cheer else g.get("need",0)
	badge_text.text=text
	badge_count.text="%d / %d"%[mini(g.have,need),need] if need else ""
	var a: float=art.TITLE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x
	var b: float=art.TITLE.get_string_size(badge_count.text,HORIZONTAL_ALIGNMENT_LEFT,-1,24).x+18 if need else 0.0
	var wide:=a+b+44
	var left: float=strip.position.x+strip.size.x if strip.visible else 18.0
	var right:=938.0 if menu_buttons.has("Clock") else 1180.0
	fixed(badge,clampf(640-wide/2,left+12,maxf(left+12,right-12-wide)),16,wide,56)
	fixed(badge_text,22,4,a+2,46)
	if g.get("story",false) and not cheer:          # a tap on it opens the story
		if not is_instance_valid(story_tap) or story_tap.get_parent()!=ui:
			story_tap=button(ui,"Your story",show_page.bind("Saga"),TEAL,-1,int(wide),56)
			story_tap.self_modulate.a=0.0
			for state in ["normal","pressed","hover"]: story_tap.add_theme_color_override("font_"+state+"_color",Color(0,0,0,0))
			story_tap.add_theme_constant_override("outline_size",0)
		fixed(story_tap,badge.position.x,16,wide,56)
	fixed(badge_count,22+a+14,4,b,46)
	badge_text.add_theme_color_override("font_color",Color("9ff0b8") if cheer else PAPER)
	badge_fill.visible=need>0
	fixed(badge_fill,16,47,(wide-32)*clampf(float(g.get("have",0))/maxi(need,1),0,1),4)

## The one thing worth doing next: words, how far along, where it is, which button.
func goal() -> Dictionary:
	var t=c.town
	var map=game.stage.town
	if c.world.mode=="Observer" or c.battle.active:
		return {}
	if c.world.place!=0:
		if c.world.won==0 and c.world.tutor:
			return {"id":"fight","text":"Win your first fight","tab":"Explore"}
		return {"id":"place","text":c.world.regions[c.world.place].title}
	if not t.bare:
		var jobs: Array=Tasks.list(c).filter(func(q):return q.at!=Vector2.ZERO)
		if jobs and c.world.tutor and Estate.st(c).deeds.is_empty() and c.world.place==0:
			return {"id":"job%d"%jobs[0].id,"text":Tasks.TYPES[jobs[0].type][3],"at":jobs[0].at,"tall":150,"tap":true}
		if waiting(): return {"id":"petition","text":"Someone wants a word at court","tab":"Kingdom"}
		if c.world.won==0 and c.world.tutor and t.level("Farm")>0 and c.world.mode=="Kingdom":
			return {"id":"world","text":"See what lies beyond the valley","tab":"World","step":true}
		var tale: String=Saga.goal(c)
		if tale!="": return {"id":"saga"+str(Saga.chapter(c))+str(Saga.embers(c)),"text":tale,"story":true}
		return {}
	var busy: Array=t.projects.map(func(q):return q.kind)
	if c.world.get("farmstead",false)==true and t.level("House")==0 and not "House" in busy:
		if Estate.st(c).earned<10:
			return {"id":"farmstead","text":"Harvest and sell your first crops","tab":"Farm","have":mini(Estate.st(c).earned,10),"need":10,"step":true}
		if t.wood<14: return {"id":"wood","text":"Gather wood for your cottage","have":t.wood,"need":14,"at":map.GATHER.wood,"tall":196}
		if t.stone<6: return {"id":"stone","text":"Gather stone for your cottage","have":t.stone,"need":6,"at":map.GATHER.stone,"tall":118}
		if t.gold<10: return {"id":"farmstead_sale","text":"Sell more produce for your cottage","tab":"Farm","have":t.gold,"need":10,"step":true}
		return {"id":"house","text":"Build your first cottage","tab":"Build","build":"House","step":true}
	if t.level("House")==0 and not "House" in busy:
		if c.player.gathered==0: return {"id":"wood","text":"Tap the big tree","at":map.GATHER.wood,"tall":120,"tap":true}
		if t.wood<14: return {"id":"wood","text":"Chop wood","have":t.wood,"need":14,"at":map.GATHER.wood,"tall":196}
		if t.stone<6: return {"id":"stone","text":"Break some stone","have":t.stone,"need":6,"at":map.GATHER.stone,"tall":118,"step":true}
		return {"id":"house","text":"Build your first house","tab":"Build","build":"House","step":true}
	if t.food<6 and t.level("Farm")==0:
		return {"id":"food","text":"Pick apples for supper","have":t.food,"need":6,"at":map.GATHER.food,"tall":186,"step":true}
	if t.level("House")==0:
		if c.player.bond<=25: return {"id":"pat","text":"Play with Dante","at":c.player.dog,"tall":50,"step":true}
		return {"id":"roof","text":"The roof is going up","step":true}
	if t.people.is_empty(): return {"id":"wait","text":"Someone has seen the smoke","step":true}
	if not c.world.get("hello",false)==true and map.folk.size()>0 and not map.folk[0].inside:
		return {"id":"hello","text":"Say hello to "+t.people[0].name,"at":map.folk[0].at,"tall":84,"step":true}
	if t.level("Farm")==0 and not "Farm" in busy:
		if t.wood<20: return {"id":"wood2","text":"Wood for a farm","have":t.wood,"need":20,"at":map.GATHER.wood,"tall":196,"step":true}
		if t.stone<10: return {"id":"stone2","text":"Stone for a farm","have":t.stone,"need":10,"at":map.GATHER.stone,"tall":118,"step":true}
		return {"id":"farm","text":"Build a farm","tab":"Build","build":"Farm","step":true}
	return {"id":"grow","text":"Settlers are on their way","have":t.people.size(),"need":6,"step":true}

const Scrolls=preload("res://scrolls.gd")
const Vault=preload("res://vault.gd")
const Desk=preload("res://desk.gd")
const Loot=preload("res://loot.gd")
const Wonders=preload("res://wonders.gd")
const Champion=preload("res://champion.gd")
const Moments=preload("res://moments.gd")
const Kennel=preload("res://kennel.gd")
const Revel=preload("res://revel.gd")
const Hearth=preload("res://hearth.gd")

func populate():
	if Scrolls.open(self,page) or Vault.open(self,page):
		return
	match page:
		"Create": create()
		"New Game Plus": legacy_page()
		"Pause":
			Scrolls.opening(self,c.world.regions[c.world.place].biome,[[art.ruler(c),0.42,0.8],[art.dog("Sleeping",1.0),0.55,0.44]],"Everybody hold still","Day %d. The goose is the only one still moving."%(c.town.day+1),0.55)
			if not c.battle.active:
				button(rows,"Save now",func():game.store_game(true),TEAL,8)
				pair({"Saved games":"Saves","How to play":"Guide"})
				if Saga.st(c).ending!="":
					button(rows,"New Game Plus",func():
						successor=-1
						bequest=""
						challenge=1
						show_page("New Game Plus"))
			link("Settings","Settings",10)
			if game.practice_source:
				button(rows,"End practice",game.leave_practice,RED)
			else:
				link("Return to title","Leave",9,RED)
				if not c.battle.active and c.world.mode!="Observer":
					button(rows,"Practice battle",game.practice,TEAL)
		"Leave":
			prose("Your current kingdom will be saved before returning.")
			button(rows,"Save and return",func():
				if game.store_game():
					game.c=null
					game.stage.reset(null)
					show_page("Start")
				else:
					toast("Save to a free slot first."),RED)
		"Settings": Desk.settings(self)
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
			prose("The tunes of the seasons, the night, the feast, the deep places and the rooms, and most noises, are computed by tools/band.py. No recordings are used in them.")
			prose("Lilita One by Juan Montoreano and Baloo 2 by Ek Type. SIL Open Font License 1.1")
			for file in ["Baloo-2-OFL.txt","Lilita-One-OFL.txt"]:
				prose(FileAccess.get_file_as_string("res://licenses/"+file))
			prose(Engine.get_license_text())
		_: play_pages()

func saves():
	for i in 3:
		var r=line()
		if game.archive.occupied(i):
			var tmp=game.archive.restore(i,false)
			if tmp:
				picture(r,art.ruler(tmp),78)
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
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		heading("Portable backups")
		label(rows,"Copy a saved slot to the clipboard. Keep the code in a private note.",21)
		var copies=line()
		for index in 3:
			if game.archive.occupied(index):
				button(copies,"Copy slot %d"%(index+1),func():
					var code:String=game.archive.copy_code(index)
					if code.is_empty():
						toast("Save unreadable or too large to copy.")
						return
					DisplayServer.clipboard_set(code)
					toast("Backup copied." if DisplayServer.clipboard_get()==code else "Clipboard unavailable."))
		if free_slot()>=0:
			button(copies,"Paste into slot %d"%(free_slot()+1),func():
				if game.archive.paste_code(DisplayServer.clipboard_get(),free_slot()):
					refresh()
					toast("Backup restored.")
				else:
					toast("Cannot restore this code. Check the clipboard."))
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

## Six doors to everything a ruler has to look after, each saying what waits behind it.
func halls():
	var t=c.town
	label(rows,"%s, day %d   •   %s   •   %d people"%[t.season,t.day+1,t.weather,t.people.size()],25,INK,true).horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	var open: int=c.quests.quests.filter(func(q):return q.status=="Active" or q.status=="Open").size()
	var doors:={"Market":["Market","A fair is in town" if c.world.merchant else "Buy, sell and trade",0,c.world.merchant],
		"Company":["Company","%d soldiers, %d heroes"%[c.realms.army,c.heroes.roster.size()],6,false],
		"Court":["Court","Someone wants a word" if waiting() else "Laws, people and family",4,waiting()],
		"Journal":["Journal","%d request%s"%[open,"" if open==1 else "s"] if open else "Requests and your story",8,false],
		"You":["Ruler","%d skill to choose"%c.player.points if c.player.points else "%s, level %d"%[c.title(),c.player.level],-1,c.player.points>0],
		"Companions":["Dante","%d at your side"%Pets.party(c).size(),-2,false]}
	var grid:=GridContainer.new()
	grid.columns=3
	grid.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation",16)
	grid.add_theme_constant_override("v_separation",16)
	rows.add_child(grid)
	for title in doors:
		var d: Array=doors[title]
		var tile:=button(grid,title,show_page.bind(d[0]),TEAL,-1,298,168)
		tile.text=""
		fixed(picture(tile,art.ruler(c) if d[2]==-1 else (art.frame(2) if d[2]==-2 else art.icon(d[2])),0),107,7,84,84)
		typography(fixed(label(tile,title,29,PAPER,true),6,86,286,42),29,true,PAPER,5)
		fixed(label(tile,d[1],21,Color("ffe6a0") if d[3] else Color("cfe6dc")),6,123,286,36)
		if d[3]:
			var dot:=Panel.new()
			dot.mouse_filter=Control.MOUSE_FILTER_IGNORE
			dot.add_theme_stylebox_override("panel",leather(Color("e8564f"),PAPER,14,3))
			tile.add_child(dot)
			fixed(dot,258,12,28,28)

	link("Matters of the heart","Romance",12,Color("a8325a"))
	if Wonders.open(c): link("Great works","Works",5,TEAL)

func play_pages():
	var t=c.town
	match page:
		"Kingdom": halls()
		"Build": Desk.build(self)
		"Herd","Fields","Goods","Board","Crop","Deeds","Animal","Caravan","Stats": Pages.open(self,page)
		"Site": site_page()
		"Romance": romance_page()
		"Dante": Hearth.pets(self)
		"Record": Desk.citizen(self)

## Everything about one building.
func site_page():
	var t=c.town
	var lvl: int=t.level(kind)
	var price: Array=t.price(kind)
	var job:={}
	for task in t.projects:
		if task.kind==kind: job=task
	var r=line()
	picture(r,art.stage_of(kind,maxi(1,lvl)),188)
	var side:=VBoxContainer.new()
	side.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	side.alignment=BoxContainer.ALIGNMENT_CENTER
	r.add_child(side)
	label(side,"Level %d   •   %s"%[lvl,["Humble","Settled","Grand"][art.rank_of(lvl)]] if lvl else "Not built yet",29,RED,true)
	label(side,t.BENEFIT[kind],25,INK,false,true)
	label(side,Works.news(kind,t) if lvl else Works.TALE.get(kind,""),22,Color("6d4a55"),false,true)
	if job:
		prose("%s   •   %d hours left"%["The builders are at work" if lvl==0 else "Being improved to level %d"%(lvl+1),job.remaining])
		link("Return to town","",7)
	else:
		var need=line()
		for i in 3:
			if price[i]<=0: continue
			var have: int=[t.wood,t.stone,t.gold][i]
			var enough: bool=have>=price[i] or t.unlimited
			var l:=label(need,"%s  %d / %d"%[["Wood","Stone","Gold"][i],mini(have,99999),price[i]],24,Color("2c6b3f") if enough else RED,true)
			l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var hours:=label(need,"%d hours"%price[3],24,INK,true)
		hours.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		var b=button(rows,"Start upgrade" if lvl>0 else "Begin construction",build,RED,5)
		b.disabled=c.world.mode=="Observer"
		if goal().get("build","")==kind and c.world.tutor: wanted=b
	var both=line()
	for n in ([lvl,lvl+1] if lvl else [1]):
		var card:=PanelContainer.new()
		card.size_flags_horizontal=Control.SIZE_EXPAND_FILL
		var look: StyleBoxFlat=leather(Color("f7e3b0") if n==lvl or lvl==0 else Color("d9ead0"),Color("b98a55"),16,3)
		look.content_margin_left=18
		look.content_margin_right=14
		look.content_margin_top=10
		look.content_margin_bottom=12
		look.shadow_size=0
		card.add_theme_stylebox_override("panel",look)
		both.add_child(card)
		var v:=VBoxContainer.new()
		card.add_child(v)
		label(v,"Now" if lvl and n==lvl else ("At level %d"%n if lvl else "When it is built"),25,RED,true)
		for fact in Works.does(kind,n,t): label(v,"•  "+fact,22,INK,false,true)
		var gains: Dictionary=Works.SPANS if kind=="Bridge" else Works.GAINS
		if lvl and n>lvl and gains.has(n): label(v,"•  Looks: "+gains[n].to_lower(),22,INK,false,true)
	if lvl:
		var crew:=Works.staff(kind,t)
		if crew:
			heading("Who lives here" if kind=="House" else "Who works here")
			var faces:=GridContainer.new()
			faces.columns=8
			faces.add_theme_constant_override("h_separation",12)
			rows.add_child(faces)
			for i in crew.slice(0,24):
				var person: Dictionary=t.people[i]
				var hold_:=Button.new()
				hold_.flat=true
				hold_.focus_mode=Control.FOCUS_NONE
				hold_.custom_minimum_size=Vector2(104,124)
				for state in ["normal","pressed","hover","focus"]: hold_.add_theme_stylebox_override(state,StyleBoxEmpty.new())
				hold_.tooltip_text=person.name
				hold_.pressed.connect(func():
					index=i
					show_page("Record")
					from_site=true)
				faces.add_child(hold_)
				fixed(portrait(hold_,person,90),7,0,90,90)
				fixed(label(hold_,person.name.split(" ")[0],20,INK,true),0,92,104,28)
			if crew.size()>24: prose("And %d more."%(crew.size()-24))
		elif Works.HANDS.has(kind):
			prose("Nobody works here yet. It takes a %s."%" or a ".join(Works.HANDS[kind]).to_lower())
	if lvl and preload("res://rooms.gd").has(kind) and c.world.place==0 and game.stage.parlor.is_empty():
		button(rows,"Go inside",func():
			show_page("")
			game.enter_room(kind),TEAL,art.mark("enter"))
	if not job and c.world.mode!="Observer" and game.stage.over() and game.stage.town.movable(kind):
		button(rows,"Move plot",func():
			placing=kind
			show_page("")
			game.stage.desired=game.stage.fit())
	link("All buildings","Build",5)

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
	show_page("")
	if game.stage.over(): game.stage.fly_to(game.stage.town.plots[kind][0]-Vector2(0,40))
	elif not game.stage.parlor.is_empty(): game.leave_room()
	toast("Work began on "+kind+".")
	print("TK_BUILD ",kind)

func pet(play):
	var ok: bool=Pets.play(c,companion) if play else Pets.feed(c,companion)
	if not ok:
		game.sound.cue("error")
		toast("Already played this hour. Try again soon." if play else "Bring two food first.")
		return
	game.sound.cue("bark" if companion=="Dante" else "food")
	print("TK_DANTE bond=",c.player.bond)
	show_page("")
	if play and companion=="Dante":
		if not game.stage.parlor.is_empty():
			toast("Not indoors!")
			return
		if game.stage.over(): game.stage.fly_to(c.player.dog)
		else: game.go(c.player.pos,"")
		game.stage.start_fetch()
	else:
		game.stage.start_treat(companion)

## ---- talking

func talk_screen(redraw:bool):
	var person: Dictionary=c.town.people[index]
	if not redraw or said=="":
		chat+=1
		said=Talk.greeting(person,c,chat)
	talk_ui(person,Talk.hub(person,c),true)

func talk_ui(person:Dictionary, options:Array, top:bool):
	if is_instance_valid(ui):
		for child in ui.get_children():
			child.hide()
			child.queue_free()
	menu_buttons.clear()
	var card:=Panel.new()
	card.add_theme_stylebox_override("panel",leather(DARK,GOLD,22))
	ui.add_child(card)
	var hearts_: int=Romance.hearts(person,c)
	var tender: bool=hearts_>0 or Romance.with_me(person,c)
	fixed(card,22,14,410,130 if tender else 96)
	fixed(portrait(ui,person,90,true),28,17,90,90)
	var title=fixed(label(ui,person.name+"   •   "+person.job,24,PAPER,true),122,20,300,36)
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	meters.clear()
	meter("Trust",122,64,294,28,Color("ff8fa6"))
	meters.Trust[0].size.x=meters.Trust[1]*person.trust/100.0
	meters.Trust[2].text="Trust  %d   •   %s"%[person.trust,person.trait]
	if tender:
		meter("Hearts",122,99,294,28,Color("ff5f86"))
		meters.Hearts[0].size.x=meters.Hearts[1]*hearts_/100.0
		meters.Hearts[2].text="♥  %d   •   %s"%[hearts_,Romance.stage_name(person,c)]
	bubble=PanelContainer.new()
	var paper_: StyleBoxFlat=leather(PAPER,INK,24,4)
	paper_.content_margin_top=12
	paper_.content_margin_bottom=14
	paper_.content_margin_left=22
	paper_.content_margin_right=22
	bubble.add_theme_stylebox_override("panel",paper_)
	bubble.mouse_filter=Control.MOUSE_FILTER_IGNORE
	spoken=label(bubble,said,27,INK,false,true)
	spoken.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	spoken.custom_minimum_size=Vector2(clampf(art.TEXT.get_string_size(said,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x+8,150,520),0)
	spoken.visible_ratio=0
	ui.add_child(bubble)
	tail=Polygon2D.new()
	tail.polygon=PackedVector2Array([Vector2(-17,-7),Vector2(17,-7),Vector2(-4,25)])
	tail.color=PAPER
	var rim:=Line2D.new()
	rim.points=PackedVector2Array([Vector2(-17,-4),Vector2(-4,25),Vector2(17,-4)])
	rim.width=4
	rim.default_color=INK
	rim.antialiased=true
	tail.add_child(rim)
	ui.add_child(tail)
	spoken_time=-0.28 if top and options.size()>3 else 0.0
	var all:=options.duplicate()
	if top:
		all.append(["Gift (10 gold)","gift",""])
		all.append(["Citizen profile","record",""])
		all.append(["Goodbye.","bye",""])
	else:
		all.append(["Let's talk about something else.","hub",""])
	var wide:=404.0 if all.size()>4 else 612.0
	var per:=3 if all.size()>4 else 2
	var high:=62.0 if all.size()>4 else 72.0
	var rows_:=ceili(all.size()/float(per))
	for i in all.size():
		var option: Array=all[i]
		var tone: String=option[2]
		var b:=button(ui,option[0],answer.bind(option),{"kind":TEAL,"joke":Color("8a5a16"),"firm":Color("5b3a78"),"heart":Color("a8325a")}.get(tone,DARK),{"kind":12,"joke":14,"firm":6,"heart":12}.get(tone,-1),wide,high)
		b.add_theme_font_size_override("font_size",20 if per==3 else 22)
		b.clip_text=false
		b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
		var y:=708.0-(rows_-i/per)*(high+8)
		# The way out is always in the same corner.
		fixed(b,14+((per-1) if i==all.size()-1 else i%per)*(wide+14),y,wide,high)
		b.modulate.a=0
		var tween:=ui.create_tween()
		tween.tween_interval(0.10+i*0.035)
		tween.tween_property(b,"modulate:a",1.0,0.14)
		b.position.y=y+26
		tween.parallel().tween_property(b,"position:y",y,0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	trace_controls.call_deferred(page,ui)

func place_bubble(dt:float):
	if index>=game.stage.town.folk.size():
		return
	spoken_time+=dt
	var k:=clampf(spoken_time/0.26,0,1)
	k=1+2.4*pow(k-1,3)+1.4*pow(k-1,2)
	var stage=game.stage
	var head: Vector2=game.speaker(index)+stage.position
	head=transform.affine_inverse()*head
	bubble.size=bubble.get_combined_minimum_size()
	var size_:=bubble.size          # what it really became; a wrapped line can still make it taller
	head.x=clampf(head.x,size_.x/2+16,1264-size_.x/2)
	head.y=clampf(head.y,size_.y+130,470)
	bubble.pivot_offset=Vector2(size_.x/2,size_.y+20)
	bubble.position=head-Vector2(size_.x/2,size_.y+22)
	bubble.scale=Vector2.ONE*maxf(0.01,k)
	tail.position=head-Vector2(0,22)*k
	tail.scale=Vector2.ONE*maxf(0.01,k)
	spoken.visible_characters=int(maxf(0,spoken_time-0.1)*52)

func answer(option:Array):
	var person: Dictionary=c.town.people[index]
	var id: String=option[1]
	match id:
		"bye":
			said=""
			show_page("")
			return
		"record":
			show_page("Record")
			return
		"hub":
			said=["Go on, then.","I'm listening.","What else is on your mind?"][chat%3]
			talk_ui(person,Talk.hub(person,c),true)
			return
	chat+=1
	if id.begins_with("love:"):
		court_(id,option[0],person)
		return
	game.stage.voice(option[0])
	if id=="gift":
		var before: int=person.trust
		if c.town.gift(index):
			said="For me? I'll keep it somewhere clever."
			game.sound.cue("coin")
			feel(person,person.trust-before)
		else:
			said="Your purse is emptier than mine! Keep it, truly."
		talk_ui(person,Talk.hub(person,c),true)
		return
	var result:=Talk.effect(id,person,c)
	if result[1]=="broke":
		id="favor:broke"
	var n:=Talk.node(id,person,c,chat)
	said=n.say
	feel(person,result[0])
	talk_ui(person,n.options if n.options else Talk.hub(person,c),n.options.is_empty())
	c.world["hello"]=true
	print("TK_TALK ",id," trust=",person.trust)

## Sweet talk.
func court_(id:String, words:String, person:Dictionary):
	match id:
		"love:hub":
			said=["I'm listening. My ears are a bit red. Ignore them.","Yes?","Go on. Quietly, the baker's looking."][chat%3]
			talk_ui(person,Romance.options(person,c),false)
			return
		"love:gifts":
			said="Is that something behind your back?"
			talk_ui(person,Romance.gifts(person,c),false)
			return
		"love:places":
			said="Out? With you? Where were you thinking?"
			talk_ui(person,Romance.places(person,c),false)
			return
	if not Romance.can_court(person,c) or c.world.mode=="Observer":
		return
	var parts:=id.split(":")
	var r:=Romance.does(id,person,c)
	print("TK_LOVE ",id," hearts=",Romance.hearts(person,c))
	c.refill()
	if r.has("scene"):
		game.begin_date(r.scene,index)
		return
	if parts[1]=="say" or parts[1]=="ask": game.stage.voice(words)
	said=r.say
	warm(r.get("hearts",0))
	if r.has("cheer"):
		game.stage.cheer(here())
		game.sound.cue("achievement")
	talk_ui(person,Talk.hub(person,c),true)
	if r.has("cheer"): toast(r.cheer)

func warm(n:int):
	if n<=0: return
	var stage=game.stage
	var at: Vector2=here()
	stage.rise("♥ +%d"%n,at+Vector2(-40,-20),Color("ff8fb0"),30)
	for i in mini(14,n+3):
		stage.bit(at+Vector2(randf_range(-30,30),-70),Vector2(randf_range(-55,55),randf_range(-130,-60)),randf_range(1.0,1.7),"heart",randf_range(14,24))
	game.sound.cue("achievement" if n>=9 else "tap")

## The words over an evening out.
func date_screen():
	var d: Dictionary=game.stage.date
	if d.is_empty():
		show_page("")
		return
	var person: Dictionary=d.person
	if d.place in Romance.PLACES:
		var lines: Array=Romance.TALK[d.place]
		date_say(lines[0],Vector2(740,360),1.4)
		get_tree().create_timer(2.6).timeout.connect(func():
			if not is_instance_valid(ui) or page!="Date" or game.stage.date!=d: return
			var y:=632.0
			for i in 3:
				var o: Array=lines[i+1]
				var b:=button(ui,o[0],func():date_answer(o,person),{"sweet":TEAL,"playful":Color("8a5a16"),"bold":Color("5b3a78")}[o[1]],{"sweet":12,"playful":14,"bold":6}[o[1]],404,72)
				b.clip_text=false
				b.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
				b.add_theme_font_size_override("font_size",21)
				fixed(b,14+i*418,y,404,72))
		return
	var proposal: bool=d.place=="proposal"
	caption_(("%s. Will you marry me?"%person.name.split(" ")[0]) if proposal else "%s and %s, before the whole valley."%[c.court.state.name,person.name])
	get_tree().create_timer(4.4 if proposal else 5.4).timeout.connect(func():
		if not is_instance_valid(ui) or page!="Date" or game.stage.date!=d: return
		d["done"]=d.t
		game.sound.cue("achievement")
		game.stage.shout("They said yes!" if proposal else "Just married!")
		bar("Walk home together",func():game.end_date(),440,640,400,66,12,Color("a8325a")))

func caption_(text:String):
	var l=label(ui,text,33,PAPER,true)
	fixed(l,60,20,1160,62)
	typography(l,33,true,PAPER,7)
	l.modulate.a=0
	ui.create_tween().tween_property(l,"modulate:a",1.0,0.7)

func date_say(words:String, at:Vector2, wait:float):
	var box_:=PanelContainer.new()
	var paper_: StyleBoxFlat=leather(PAPER,INK,24,4)
	paper_.content_margin_left=22
	paper_.content_margin_right=22
	paper_.content_margin_top=12
	paper_.content_margin_bottom=14
	box_.add_theme_stylebox_override("panel",paper_)
	box_.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var l:=label(box_,words,27,INK,false,true)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size=Vector2(clampf(art.TEXT.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,27).x+8,150,480),0)
	ui.add_child(box_)
	box_.name="Bubble"
	box_.size=box_.get_combined_minimum_size()
	box_.position=at-Vector2(box_.size.x/2,box_.size.y)
	box_.pivot_offset=Vector2(box_.size.x/2,box_.size.y)
	box_.scale=Vector2.ZERO
	var tween:=ui.create_tween()
	tween.tween_interval(wait)
	tween.tween_property(box_,"scale",Vector2.ONE,0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func date_answer(option:Array, person:Dictionary):
	var d: Dictionary=game.stage.date
	if d.has("done"): return
	for child in ui.get_children(): child.queue_free()
	menu_buttons.clear()
	var r:=Romance.evening(person,c,d.place,option[1])
	d["done"]=d.t
	d["said"]=true
	d.warm=2.6
	date_say(r.say,Vector2(740,360),0.2)
	game.sound.cue("achievement")
	caption_("♥ +%d     %s"%[r.hearts,Romance.stage_name(person,c)])
	bar("Walk home together",func():game.end_date(),440,640,400,66,12,Color("a8325a"))
	print("TK_EVENING ",d.place," hearts=",Romance.hearts(person,c))

func romance_page():
	var s: Dictionary=Romance.st(c)
	var t=c.town
	if c.court.state.age<18:
		prose("You are too young for this. Go and climb something.")
		return
	for i in t.people.size():
		var p: Dictionary=t.people[i]
		if p.name!=s.with: continue
		var r=line()
		portrait(r,p,150,true)
		label(r,"%s   •   %s\n%s, %d. %s.\n♥ %d of 100"%[p.name,Romance.stage_name(p,c),p.job,p.age,p.trait,Romance.hearts(p,c)],27,INK,false,true)
		prose(likes(p))
		prose({"sweetheart":"With 75 hearts and two days together, you can ask for their hand. A ring takes 1 gem and 30 gold.","betrothed":"Talk to them to hold the wedding. The feast takes 20 food.","married":"Married life brings 4 food every morning, a kiss that heals you once a day, and one day children."}.get(s.stage,""))
		if c.world.place==0: button(rows,"Go and see them",func():game.meet(i),Color("a8325a"),12)
	if s.with=="":
		prose("Get to know somebody. Talk to them, bring presents, take them out. At 50 hearts you can ask them to be your sweetheart." if c.court.state.spouse=="" else "You are married to %s."%c.court.state.spouse)
	var sparks:=range(t.people.size()).filter(func(i):return t.people[i].name!=s.with and Romance.bar(t.people[i],c)=="")
	sparks.sort_custom(func(a,b):return Romance.hearts(t.people[a],c)*200+t.people[a].trust>Romance.hearts(t.people[b],c)*200+t.people[b].trust)
	if sparks.is_empty():
		if s.with=="": prose("Nobody here is free just now. New people arrive when there are beds and food.")
		return
	heading("Unattached")
	for i in sparks.slice(0,12):
		var p: Dictionary=t.people[i]
		var r=line()
		portrait(r,p,92)
		var h: int=Romance.hearts(p,c)
		label(r,"%s   •   %s, %d\n%s"%[p.name,p.job,p.age,("♥ %d   •   %s"%[h,Romance.stage_name(p,c)]) if h else ("Trust %d"%p.trust if p.trust>=45 else "Trust %d, needs 45 first"%p.trust)],24,INK,false,true)
		if c.world.place==0: button(r,"Visit",func():game.meet(i),TEAL,12,190)

func likes(p:Dictionary) -> String:
	var n: Dictionary=Romance.note(p,c)
	var like:=Romance.taste(p)
	var out:=[]
	if n.get("likes_gift",false): out.append(Romance.GIFTS[like.gift][0].to_lower())
	if n.get("likes_place",false): out.append(Romance.PLACES[like.place].to_lower())
	return "You don't know their favourites yet. Try different presents and places." if out.is_empty() else "Loves: "+", ".join(out)+"."

## Where the person we are talking to stands, in whatever place this is.
func here() -> Vector2:
	return game.stage.town.folk[index].at if game.stage.over() else game.speaker(index)+Vector2(0,150)

## Show on the person what your words did.
func feel(_person:Dictionary, change:int):
	if change==0:
		return
	var stage=game.stage
	var at: Vector2=here()
	stage.rise("Trust %+d"%change,at+Vector2(-46,-20),Color("ff9fb4") if change>0 else Color("b9c4e8"),28)
	for i in mini(9,absi(change)+2):
		stage.bit(at+Vector2(randf_range(-26,26),-70),Vector2(randf_range(-50,50),randf_range(-110,-50)),randf_range(0.9,1.5),"heart" if change>0 else "smoke",randf_range(13,20))
	game.sound.cue("achievement" if change>5 else ("tap" if change>0 else "error"))

## ---- one hero against one monster

func enlist(unit):
	var ok: bool=c.recruit(unit)
	if ok:
		game.sound.cue("recruit")
		print("TK_RECRUIT ",c.realms.army)
	return ok

var school:=""

func toggle_party(h):
	if h.fate!="Active" or (not h.party and c.heroes.party_size()>=c.heroes.PARTY_LIMIT):
		return false
	h.party=not h.party
	if not h.party and c.world.commander==h.name:
		c.world.commander=""
	return true

func atlas():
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
	button(rows,"Explore this land",show_page.bind("Explore"),RED,7)

func journey(i,route:String=""):
	if i!=c.world.place and not c.travel(i,route):
		toast("Need food and a neighboring land.")
		return
	# c.travel has already moved us; the old view is hidden before anything is drawn again.
	game.stage.inside=false
	game.stage.chamber=clampi(c.world.regions[i].depth,0,2)
	game.go(c.player.pos,"")
	game.stage.home_view()
	show_page("")
	# The atlas was covering everything, so begin in the dark and open on the new land.
	game.stage.passage(Callable(),"" if c.battle.active else c.world.regions[i].title)
	game.stage.passing.t=game.stage.CLOSE*0.8
	if not c.battle.active:
		toast(c.world.regions[i].biome+"   •   "+c.world.regions[i].site)

## A hero goes out alone.
func duel(monster:String, who:int) -> bool:
	if not c.combat.ready(who,c.heroes) or c.battle.active: return false
	skill_page=0
	c.combat.enemy=monster
	game.stage.passage(func():
		c.battle.begin(c,"Duel",who)
		game.stage.flow=false
		game.stage.selected=-1
		show_page("")
		toast(Champion.form(c.battle,c)[6])
		note_time=5.0
		game.update_audio()
		print("TK_FIGHT begin Duel"),monster)
	return true

func fight(mission):
	var stage=game.stage
	var region: Dictionary=c.world.regions[c.world.place]
	show_page("")
	if mission in ["Explore","Boss"] and stage.ROOMS.has(region.site):
		if stage.inside and stage.guarded():
			start_fight(mission,true)
		else:
			stage.passage(func():
				game.step_in(clampi(region.depth,0,2))
				game.place(Vector2(330,540),Vector2(330,540))
				start_fight(mission,true),"Chamber %d"%(region.depth+1))
	else:
		stage.passage(start_fight.bind(mission,false))

## here: begin exactly where everybody is standing.
func start_fight(mission:String, here:bool):
	if c.battle.active:
		return
	var stage=game.stage
	c.battle.begin(c,mission)
	stage.flow=here
	stage.selected=-1
	if here:
		var i:=0
		for f in c.battle.fighters:
			match f.role:
				"ruler": f.at=c.player.pos
				"dog": f.at=c.player.dog
				"pet": f.at=stage.second
				"foe","boss","nemesis":
					f.at=c.battle.post(i)
					i+=1
			f.at.y=clampf(f.at.y,c.battle.TOP,c.battle.LOW)
	show_page("")
	if c.world.won<3:
		toast("Tap a foe, then choose your move. Auto plays for you.")
		note_time=6.0
	game.update_audio()
	print("TK_FIGHT begin ",mission)

func p_():
	return c.player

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

var successor:=-1
var bequest:=""
var challenge:=1

func legacy_page():
	if free_slot()<0 or c.protected:
		prose("Save your reign and make room for a second kingdom first.")
		link("Saved games","Saves",8)
		return
	prose("A new map and a fresh story. Your old kingdom stays playable.")
	var dynasty:Dictionary=c.court.state
	var who:String=dynasty.name if successor<0 else dynasty.heirs[successor].name
	button(rows,"Founder   •   "+who,func():
		successor+=1
		if successor>=dynasty.heirs.size(): successor=-1
		refresh())
	var choices:=[""]
	for item in c.player.items:
		if item in Loot.WEAPONS: choices.append(item)
	button(rows,"Heirloom   •   "+("None" if bequest=="" else bequest),func():
		bequest=choices[(choices.find(bequest)+1)%choices.size()]
		refresh())
	button(rows,"Challenge   •   "+TRIALS[challenge][0],func():
		challenge=(challenge+1)%3
		refresh())
	button(rows,"Found kingdom in slot %d"%(free_slot()+1),func():
		var fresh=game.Campaign.new()
		if not Saga.next_reign(c,fresh,successor,bequest,challenge): return
		fresh.world.tutor=game.tutorial
		if not game.store_game(): return
		if game.archive.save(fresh,free_slot()): game.enter(fresh)
		else: toast(game.archive.message),RED)
