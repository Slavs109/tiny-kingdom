extends Node2D
var ruler := Vector2(480, 360)
var destination := ruler
var names := ["Mara", "Osric", "Bram", "Ada", "Silas", "Rowan"]
var citizens: Array[Vector2] = []
var elapsed := 0.0
var status: Label
var town = preload("res://town.gd").new()
var heroes = preload("res://heroes.gd").new()
var combat = preload("res://combat.gd").new()
var realms = preload("res://realms.gd").new()
var court = preload("res://court.gd").new()
var director = preload("res://director.gd").new()
var quests = preload("res://quests.gd").new()
var clock := 0.0
var selected := -1
var hud: Label
var gift_button: Button
var pet_position := Vector2(514,370)
func _ready():
	town.load_game()
	heroes.load_game()
	realms.load_game()
	court.load_game()
	director.load_game()
	quests.load_game()
	for i in range(6):
		citizens.append(Vector2(110 + i * 145, 310 + (i % 2) * 80))
	status = Label.new()
	status.position = Vector2(20, 15)
	status.text = "Tiny Kingdom | Tap the path to walk, or a villager to talk"
	add_child(status)
	hud = Label.new()
	hud.position = Vector2(20,42)
	add_child(hud)
	gift_button = Button.new()
	gift_button.text = "Give 10 gold"
	gift_button.position = Vector2(760,12)
	gift_button.disabled = true
	gift_button.pressed.connect(give_gift)
	add_child(gift_button)
	var economy := Button.new()
	economy.text = "Build / Trade"
	economy.position = Vector2(760,48)
	economy.pressed.connect(open_economy)
	add_child(economy)
	var company := Button.new()
	company.text = "Heroes"
	company.position = Vector2(760,84)
	company.pressed.connect(open_heroes)
	add_child(company)
	var hunt := Button.new()
	hunt.text = "Explore / Hunt"
	hunt.position = Vector2(760,120)
	hunt.pressed.connect(open_hunt)
	add_child(hunt)
	var diplomacy := Button.new()
	diplomacy.text = "World / Diplomacy"
	diplomacy.position = Vector2(760,156)
	diplomacy.pressed.connect(open_realms)
	add_child(diplomacy)
	var royal := Button.new()
	royal.text = "Court / Chronicle"
	royal.position = Vector2(760,192)
	royal.pressed.connect(open_court)
	add_child(royal)
	var journal := Button.new()
	journal.text = "Quest journal"
	journal.position = Vector2(760,228)
	journal.pressed.connect(open_quests)
	add_child(journal)
	update_hud()
func _process(delta):
	elapsed += delta
	clock += delta
	if clock >= 5.0:
		clock -= 5.0
		town.advance()
		realms.advance(town)
		court.advance(town)
		director.advance(town,court)
		quests.advance(town,court)
		court.save_game()
		town.save_game()
		update_hud()
	for i in range(citizens.size()):
		var target := Vector2(90+i*150, 350)
		match town.people[i].activity:
			"Sleeping": target.y = 280
			"Working": target.y = 305
			"Eating": target.y = 400
			"Socializing": target = Vector2(420+i*24,450)
		citizens[i] = citizens[i].move_toward(target, 35*delta)
	pet_position = pet_position.move_toward(ruler+Vector2(34,10), 115*delta)
	ruler = ruler.move_toward(destination, 140 * delta)
	queue_redraw()
func _unhandled_input(event):
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		choose(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		choose(event.position)
func choose(point: Vector2):
	for i in range(citizens.size()):
		if point.distance_to(citizens[i]) < 32:
			selected = i
			gift_button.disabled = false
			var profile: Dictionary = town.people[i]
			status.text = names[i] + ": " + ["One day I shall own this town.", "Taxes are a creative form of theft.", "Lovely weather for a funeral.", "The pigeons know too much.", "No refunds, Your Majesty.", "I found a cursed spoon."][i] + " | " + str(town.people[i].activity) + " | Trust " + str(town.people[i].trust) + " | Partner: " + str(profile.get("partner","None")) + " | Happiness: " + str(profile.get("happiness",60))
			return
	destination = Vector2(clampf(point.x, 30, 930), clampf(point.y, 260, 500))
func person(at: Vector2, coat: Color, royal: bool):
	draw_ellipse_shadow(at)
	draw_circle(at + Vector2(0, -5), 19, Color("#302a25"))
	draw_circle(at + Vector2(0, -5), 16, coat)
	draw_circle(at + Vector2(0, -30), 19, Color("#302a25"))
	draw_circle(at + Vector2(0, -30), 16, Color("#e9bc87"))
	draw_circle(at + Vector2(-6, -31), 2.5, Color("#302a25"))
	draw_circle(at + Vector2(6, -31), 2.5, Color("#302a25"))
	if royal:
		draw_colored_polygon(PackedVector2Array([at+Vector2(-17,-44),at+Vector2(-19,-62),at+Vector2(-7,-53),at+Vector2(0,-65),at+Vector2(8,-53),at+Vector2(19,-62),at+Vector2(17,-44)]),Color("#e8bc49"))
func draw_ellipse_shadow(at: Vector2):
	draw_set_transform(at + Vector2(0, 13), 0, Vector2(1, 0.35))
	draw_circle(Vector2.ZERO, 23, Color(0,0,0,0.25))
	draw_set_transform(Vector2.ZERO)
func _draw():
	draw_rect(Rect2(0,0,960,540),Color("#83b6b4"))
	draw_rect(Rect2(0,130,960,410),Color("#527a45"))
	draw_rect(Rect2(0,270,960,55),Color("#b99b68"))
	for i in range(6):
		var x = 30 + i*155
		draw_rect(Rect2(x,155,125,110),Color("#302a25"))
		draw_rect(Rect2(x+4,159,117,102),Color("#d8c49a"))
		draw_colored_polygon(PackedVector2Array([Vector2(x-12,155),Vector2(x+62,85),Vector2(x+137,155)]),Color("#874c38"))
		draw_rect(Rect2(x+48,210,30,51),Color("#4c392b"))
		draw_rect(Rect2(x+15,177,25,24),Color("#f5d878"))
		person(citizens[i],Color.from_hsv(float(i)/6,0.45,0.75),false)
	person(ruler,Color("#9d403e"),true)
	var dog = pet_position
	draw_circle(dog,13,Color("#302a25"))
	draw_circle(dog+Vector2(6,0),8,Color("#f4e6bd"))
	draw_circle(dog+Vector2(13,-5),8,Color("#302a25"))
	draw_circle(dog+Vector2(10,-13),4,Color("#302a25"))
	draw_circle(dog+Vector2(17,-13),4,Color("#302a25"))

func update_hud():
	hud.text = "Day %d %02d:00 | Gold %d | Food %d | Wood %d | Stone %d" % [town.day+1,town.hour,town.gold,town.food,town.wood,town.stone]
func give_gift():
	if town.gift(selected):
		status.text = names[selected] + " remembers your generosity."
		town.save_game()
	else:
		status.text = "Not enough gold."
	update_hud()

func open_economy():
	var panel := PopupPanel.new()
	add_child(panel)
	var rows := VBoxContainer.new()
	panel.add_child(rows)
	var heading := Label.new()
	heading.text = "Kingdom economy | Projects: %d/3" % town.projects.size()
	rows.add_child(heading)
	var inventory := Label.new()
	inventory.text = "Grain %d | Flour %d | Ore %d | Metal %d" % [town.stock.grain,town.stock.flour,town.stock.ore,town.stock.metal]
	rows.add_child(inventory)
	for kind in town.businesses:
		var firm: Dictionary = town.businesses[kind]
		var report := Label.new()
		report.text = "%s | %s | Cash %d | Profit %d | Workers %d" % [kind,firm.status,firm.cash,firm.profit,firm.workers]
		rows.add_child(report)
	for project in town.projects:
		var progress := Label.new()
		progress.text = "%s: %d hours left" % [project.kind,project.remaining]
		rows.add_child(progress)
	for kind in town.PLANS:
		var cost: Array = town.PLANS[kind]
		var button := Button.new()
		button.text = "%s (%d built) | %d wood, %d stone, %d gold | %dh" % [kind,town.buildings.get(kind,0),cost[0],cost[1],cost[2],cost[3]]
		rows.add_child(button)
		button.pressed.connect(func():
			status.text = "Construction started: "+kind if town.construct(kind) else "Insufficient resources or construction slots."
			town.save_game()
			update_hud()
			panel.hide())
	for buy in [true,false]:
		var button := Button.new()
		button.text = "Buy 5 food (%d gold)" % (town.food_price()*5) if buy else "Sell 5 food (%d gold)" % (maxi(1,town.food_price()-1)*5)
		rows.add_child(button)
		button.pressed.connect(func():
			var success: bool = town.buy_food() if buy else town.sell_food()
			status.text = "Trade completed." if success else "Trade failed: insufficient resources."
			town.save_game()
			update_hud()
			panel.hide())
	var close := Button.new()
	close.text = "Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(550,350))

func open_heroes():
	var panel := PopupPanel.new()
	add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var heading := Label.new()
	heading.text = "Royal company | Recruit for 30 gold"
	rows.add_child(heading)
	for kind in heroes.CLASSES:
		var button := Button.new()
		button.text = "Recruit "+kind
		rows.add_child(button)
		button.pressed.connect(func():
			finish_hero_action(heroes.recruit(kind,town),panel))
	for i in range(heroes.roster.size()):
		var h: Dictionary = heroes.roster[i]
		var label := Label.new()
		label.text = "%s | Lv %d | XP %d | Skill points %d | %s" % [h.name,h.level,h.xp,h.points,h.weapon]
		rows.add_child(label)
		var train := Button.new()
		train.text = "Train "+h.name+" (10 gold)"
		rows.add_child(train)
		train.pressed.connect(func(): finish_hero_action(heroes.train(i,town),panel))
		var equip := Button.new()
		equip.text = "Forge weapon (20 gold, 5 wood, 5 stone)"
		rows.add_child(equip)
		equip.pressed.connect(func(): finish_hero_action(heroes.equip(i,town),panel))
		var gear := Label.new()
		gear.text = "Weapon tier %d | Durability %d | %s" % [h.get("tier",0),h.get("durability",100),h.get("enchantment","Unenchanted")]
		rows.add_child(gear)
		var upgrade := Button.new()
		upgrade.text = "Upgrade weapon (gold and metal)"
		rows.add_child(upgrade)
		upgrade.pressed.connect(func(): finish_hero_action(heroes.upgrade(i,town),panel))
		var repair := Button.new()
		repair.text = "Repair weapon (10 gold)"
		rows.add_child(repair)
		repair.pressed.connect(func(): finish_hero_action(heroes.repair(i,town),panel))
		for skill in heroes.SPECIALIZATIONS[h["class"]]:
			var specialize := Button.new()
			specialize.text = "Specialize: "+skill+" (Lv 3)"
			specialize.disabled = h.level<3 or h.has("specialization") or h.points<1
			rows.add_child(specialize)
			specialize.pressed.connect(func(): finish_hero_action(heroes.learn(i,skill),panel))
		for skill in heroes.CLASSES[h["class"]]:
			var learn := Button.new()
			learn.text = ("Learn " if not skill in h.skills else "Learned ")+skill
			learn.disabled = skill in h.skills
			rows.add_child(learn)
			learn.pressed.connect(func(): finish_hero_action(heroes.learn(i,skill),panel))
	var close := Button.new()
	close.text = "Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(650,430))
func finish_hero_action(success: bool,panel: PopupPanel):
	status.text = "Royal company updated." if success else "Requirements not met."
	town.save_game()
	update_hud()
	panel.hide()

func open_hunt():
	var panel := PopupPanel.new()
	add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	var heading := Label.new()
	heading.text = combat.log_line if combat.log_line!="" else "Choose an expedition"
	rows.add_child(heading)
	if combat.active:
		var h: Dictionary = heroes.roster[combat.hero_index]
		var stats := Label.new()
		stats.text = "%s HP %d | Mana %d | %s HP %d" % [h.name,h.hp,h.mana,combat.enemy,combat.hp]
		rows.add_child(stats)
		var actions: Array = ["Attack","Guard","Retreat"]
		for skill in h.skills:
			if not skill in actions:
				actions.append(skill)
		for action in actions:
			var button := Button.new()
			button.text = action
			rows.add_child(button)
			button.pressed.connect(func():
				combat.turn(action,heroes,town)
				update_hud()
				panel.hide()
				open_hunt())
	else:
		if heroes.roster.is_empty():
			var notice := Label.new()
			notice.text = "Recruit a hero before exploring."
			rows.add_child(notice)
		for i in range(heroes.roster.size()):
			var h: Dictionary = heroes.roster[i]
			var rest := Button.new()
			rest.text = "Rest %s (HP %d, mana %d) | 5 food" % [h.name,h.hp,h.mana]
			rows.add_child(rest)
			rest.pressed.connect(func():
				combat.log_line = "Rested." if combat.rest(i,heroes,town) else "Cannot rest."
				update_hud()
				panel.hide()
				open_hunt())
			for kind in combat.MONSTERS:
				var button := Button.new()
				button.text = h.name+" vs "+kind
				button.disabled = h.hp<=0
				rows.add_child(button)
				button.pressed.connect(func():
					if combat.start(kind,i,heroes):
						panel.hide()
						open_hunt())
	var close := Button.new()
	close.text = "Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(620,430))

func open_realms():
	var panel := PopupPanel.new()
	add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	var heading := Label.new()
	heading.text = "Your realm | Land %d | Soldiers %d" % [realms.land,realms.army]
	rows.add_child(heading)
	var recruit := Button.new()
	recruit.text = "Recruit 5 soldiers (15 gold, 10 food)"
	rows.add_child(recruit)
	recruit.pressed.connect(func(): finish_realm_action(realms.recruit(town),panel))
	for i in range(realms.realms.size()):
		var realm: Dictionary = realms.realms[i]
		var label := Label.new()
		label.text = "%s | %s | %s | Relations %d | Land %d | Army %d" % [realm.name,realm.ruler,realm.pact,realm.relation,realm.land,realm.army]
		rows.add_child(label)
		var actions := HFlowContainer.new()
		rows.add_child(actions)
		for action in ["Gift","Trade","Alliance","War","Peace","Campaign"]:
			var button := Button.new()
			button.text = action
			actions.add_child(button)
			button.pressed.connect(func(): finish_realm_action(realms.act(i,action,town),panel))
	var close := Button.new()
	close.text = "Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(760,430))
func finish_realm_action(success: bool,panel: PopupPanel):
	status.text = "Diplomatic action completed." if success else "Requirements not met."
	town.save_game()
	update_hud()
	panel.hide()

func open_court():
	var panel := PopupPanel.new()
	add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	var label := Label.new()
	label.text = "Generation %d | Age %d | Tax %d | Legitimacy %d | Crimes %d" % [court.state.generation,court.state.age,court.state.tax,court.state.legitimacy,court.state.crimes]
	rows.add_child(label)
	var family := Label.new()
	family.text = "Consort: %s | Heirs: %d | Law: %s" % [court.state.spouse,court.state.heirs.size(),court.state.law]
	rows.add_child(family)
	for heir in court.state.heirs:
		var heir_label := Label.new()
		heir_label.text = "%s | Age %d" % [heir.name,heir.age]
		rows.add_child(heir_label)
	for faction in court.state.factions:
		var line := Label.new()
		line.text = "%s approval: %d" % [faction,court.state.factions[faction]]
		rows.add_child(line)
	for action in ["Marry","Welcome heir","Raise taxes","Lower taxes","Merciful law","Strict law","Resolve crime","Festival"]:
		var button := Button.new()
		button.text = action
		rows.add_child(button)
		button.pressed.connect(func():
			status.text = "Court decision recorded." if court.act(action,town) else "Requirements not met."
			update_hud()
			panel.hide())
	var event := Label.new()
	event.text = "Story: "+director.event
	rows.add_child(event)
	for action in ["Relief","Ignore"]:
		var button := Button.new()
		button.text = action
		button.disabled = not director.pending
		rows.add_child(button)
		button.pressed.connect(func():
			status.text = "Event resolved." if director.resolve(action,town,court) else "Requirements not met."
			update_hud()
			panel.hide())
	for mode in ["Chronicler","Gardener","Mad God"]:
		var button := Button.new()
		button.text = "Director: "+mode
		rows.add_child(button)
		button.pressed.connect(func():
			director.mode=mode
			director.save_game()
			panel.hide())
	for i in range(town.chronicle.size()-1,maxi(-1,town.chronicle.size()-21),-1):
		var line := Label.new()
		line.text = town.chronicle[i]
		rows.add_child(line)
	var close := Button.new()
	close.text = "Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(700,430))

func open_quests():
	var panel := PopupPanel.new()
	add_child(panel)
	var scroll := ScrollContainer.new()
	panel.add_child(scroll)
	var rows := VBoxContainer.new()
	scroll.add_child(rows)
	for i in range(quests.quests.size()-1,-1,-1):
		var q: Dictionary=quests.quests[i]
		var label := Label.new()
		label.text="%s | %s | Deliver %d %s | Reward %d gold | Due day %d" % [q.title,q.status,q.amount,q.resource,q.reward,q.deadline+1]
		rows.add_child(label)
		if q.status=="Open":
			var button := Button.new()
			button.text="Fulfill petition"
			rows.add_child(button)
			button.pressed.connect(func():
				status.text="Petition fulfilled." if quests.complete(i,town,court) else "Insufficient resources or expired petition."
				update_hud()
				panel.hide())
	var close := Button.new()
	close.text="Close"
	rows.add_child(close)
	close.pressed.connect(panel.hide)
	panel.popup_hide.connect(panel.queue_free)
	panel.popup_centered(Vector2i(720,420))
