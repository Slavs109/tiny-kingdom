class_name Hud
extends CanvasLayer
## Everything drawn flat over the valley.

signal build_chosen(kind: String)
signal build_confirmed
signal build_cancelled
signal new_game_confirmed
signal sound_toggled

var root: Control
var stock: HBoxContainer
var _amounts := {}
var clock: Label
var goal: Label
var toast: Label
var build_button: Button
var menu_button: Button
var build_panel: PanelContainer
var menu_panel: PanelContainer
var banner: PanelContainer
var place_bar: HBoxContainer
var confirm_button: Button
var sound_button: Button
var cards := {}
var _new_button: Button
var _sure := false
var _toast_time := 0.0

func _ready() -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	theme.default_font_size = 26
	for state in [["normal", "8a5530", "d9a95c", 6], ["hover", "9a6238", "f0c473", 6], ["pressed", "6a3f22", "d9a95c", 2], ["disabled", "5b5048", "8a7c6c", 3]]:
		var style := _box(Color(state[1]), 18)
		style.set_border_width_all(3)
		style.border_width_bottom = state[3]
		style.border_color = Color(state[2])
		theme.set_stylebox(state[0], "Button", style)
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var board := _box(Color(0.17, 0.11, 0.07, 0.92), 20)
	board.set_border_width_all(3)
	board.border_color = Color("b98a4a")
	board.content_margin_left = 20
	board.content_margin_right = 20
	theme.set_stylebox("panel", "PanelContainer", board)
	theme.set_color("font_color", "Label", Color("fbf1d8"))
	theme.set_color("font_color", "Button", Color("fbf1d8"))
	theme.set_color("font_disabled_color", "Button", Color("d8cfc2"))
	root.theme = theme
	add_child(root)

	var shelf := PanelContainer.new()
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shelf)
	shelf.position = Vector2(20, 16)
	stock = HBoxContainer.new()
	stock.add_theme_constant_override("separation", 10)
	shelf.add_child(stock)
	for item in ["wood", "stone", "food", "people"]:
		var icon := Icon.new()
		icon.kind = item
		stock.add_child(icon)
		var amount := Label.new()
		amount.custom_minimum_size.x = 76 if item == "people" else 62
		stock.add_child(amount)
		_amounts[item] = amount
	clock = _card_label(Control.PRESET_TOP_RIGHT, Vector2(-250, 16))
	goal = _card_label(Control.PRESET_CENTER_TOP, Vector2(-330, 82))
	goal.get_parent().custom_minimum_size.x = 660
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.custom_minimum_size.x = 620
	toast = _card_label(Control.PRESET_CENTER_BOTTOM, Vector2(-250, -84))
	toast.custom_minimum_size.x = 480
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.get_parent().visible = false

	build_button = _button("Build", Vector2(200, 90))
	root.add_child(build_button)
	_pin(build_button, Vector2(1, 1), Vector2(-220, -110), Vector2(200, 90))
	build_button.pressed.connect(func():
		build_panel.visible = not build_panel.visible
		menu_panel.visible = false)
	menu_button = _button("Menu", Vector2(130, 70))
	root.add_child(menu_button)
	_pin(menu_button, Vector2(0, 1), Vector2(20, -90), Vector2(130, 70))
	menu_button.pressed.connect(func():
		menu_panel.visible = not menu_panel.visible
		build_panel.visible = false
		_sure = false
		_new_button.text = "New game")

	build_panel = _panel(Vector2(1000, 440))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	build_panel.add_child(grid)
	for kind in Sim.BUILDINGS:
		var card := _button("", Vector2(474, 92))
		card.icon = _portrait(kind)
		card.expand_icon = true
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_constant_override("icon_max_width", 82)
		card.add_theme_constant_override("h_separation", 12)
		card.add_theme_font_size_override("font_size", 21)
		card.pressed.connect(func(): build_chosen.emit(kind))
		grid.add_child(card)
		cards[kind] = card

	menu_panel = _panel(Vector2(520, 320))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 12)
	menu_panel.add_child(list)
	var help := Label.new()
	help.text = "Tap a tree, rock or bush to send someone.\nDrag a person to choose who goes.\nDrag the ground to look around, pinch to zoom."
	help.add_theme_font_size_override("font_size", 21)
	list.add_child(help)
	sound_button = _button("Sound: on", Vector2(0, 70))
	sound_button.pressed.connect(func(): sound_toggled.emit())
	list.add_child(sound_button)
	_new_button = _button("New game", Vector2(0, 70))
	_new_button.pressed.connect(func():
		if _sure:
			menu_panel.visible = false
			new_game_confirmed.emit()
		else:
			_new_button.text = "Tap again to erase this kingdom"
		_sure = not _sure)
	list.add_child(_new_button)

	place_bar = HBoxContainer.new()
	place_bar.add_theme_constant_override("separation", 30)
	root.add_child(place_bar)
	var cancel := _button("Cancel", Vector2(200, 90))
	cancel.pressed.connect(func(): build_cancelled.emit())
	place_bar.add_child(cancel)
	confirm_button = _button("Build here", Vector2(260, 90))
	confirm_button.pressed.connect(func(): build_confirmed.emit())
	place_bar.add_child(confirm_button)
	_pin(place_bar, Vector2(0.5, 1), Vector2(-245, -110), Vector2(490, 90))
	place_bar.visible = false

	banner = _panel(Vector2(700, 260))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	banner.add_child(box)
	var title := Label.new()
	title.name = "title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var ok := _button("Carry on", Vector2(240, 80))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): banner.visible = false)
	box.add_child(ok)

## A small picture of the building, rendered once from the real model.
func _portrait(kind: String) -> Texture2D:
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_2X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	var model := Art.building(kind)
	view.add_child(model)
	# No smoke, firelight or patch of earth in a portrait.
	for extra in model.find_children("*", "CPUParticles3D", true, false):
		extra.visible = false
	for extra in model.find_children("*", "MeshInstance3D", true, false):
		extra.remove_from_group("lit")
		if extra.mesh is PlaneMesh and not extra.mesh is QuadMesh:
			extra.visible = false
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0)
	sun.light_energy = 1.1
	view.add_child(sun)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8cbea")
	env.ambient_light_energy = 0.5
	var holder := WorldEnvironment.new()
	holder.environment = env
	view.add_child(holder)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var sizes := {"fire": 1.9, "hut": 2.9, "farm": 3.6, "lodge": 3.2, "mason": 3.1, "store": 3.8, "well": 2.5, "hall": 6.2}
	var heights := {"fire": 0.45, "hut": 1.1, "farm": 0.2, "lodge": 0.9, "mason": 1.0, "store": 1.1, "well": 1.0, "hall": 2.1}
	camera.size = sizes[kind]
	var middle := Vector3(0, heights[kind], 0)
	view.add_child(camera)
	camera.look_at_from_position(middle + Vector3(0, 0.5, 1.0).normalized() * 12.0, middle)
	return view.get_texture()

## Fixes a control of a known size to a corner or edge of the screen.
func _pin(control: Control, anchor: Vector2, offset: Vector2, size: Vector2) -> void:
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = offset.x
	control.offset_top = offset.y
	control.offset_right = offset.x + size.x
	control.offset_bottom = offset.y + size.y

func _box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(12)
	return box

func _button(text: String, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = size
	b.focus_mode = Control.FOCUS_NONE
	return b

func _card_label(preset: int, offset: Vector2) -> Label:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	panel.set_anchors_preset(preset)
	panel.position = panel.position
	panel.offset_left = offset.x
	panel.offset_top = offset.y
	var label := Label.new()
	panel.add_child(label)
	return label

func _panel(size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	root.add_child(panel)
	panel.custom_minimum_size = size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -size.x / 2
	panel.offset_right = size.x / 2
	panel.offset_top = -size.y / 2
	panel.offset_bottom = size.y / 2
	panel.visible = false
	return panel

## True when a touch at this point belongs to the interface, not the valley.
func covers(point: Vector2) -> bool:
	for control in [build_button, menu_button, build_panel, menu_panel, banner, place_bar]:
		if control.visible and control.get_global_rect().has_point(point):
			return true
	return false

func say(text: String) -> void:
	toast.text = text
	toast.get_parent().visible = true
	_toast_time = 3.0

func show_banner(text: String) -> void:
	banner.get_child(0).get_node("title").text = text
	banner.visible = true

func refresh(sim: Sim, delta: float) -> void:
	_amounts["wood"].text = str(sim.wood)
	_amounts["stone"].text = str(sim.stone)
	_amounts["food"].text = str(sim.food)
	_amounts["people"].text = "%d/%d" % [sim.people.size(), sim.beds()]
	clock.text = "Day %d  %s" % [sim.day, "Night" if sim.is_night() else "Daylight"]
	goal.text = sim.goal()
	if build_panel.visible:
		for kind in cards:
			var info: Dictionary = Sim.BUILDINGS[kind]
			var why := sim.blocked(kind)
			var cost := []
			for r in ["wood", "stone"]:
				if info[r] > 0:
					cost.append("%d %s" % [info[r], r])
			cards[kind].text = "%s  (%s)\n%s" % [info["name"], ", ".join(cost), info["about"] if why == "" else why]
			cards[kind].disabled = why != ""
	_toast_time -= delta
	if _toast_time <= 0.0:
		toast.get_parent().visible = false

## Little drawn symbols for the stores.
class Icon:
	extends Control
	var kind := ""

	func _init() -> void:
		custom_minimum_size = Vector2(34, 34)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2
		match kind:
			"wood":
				for p in [Vector2(-8, 6), Vector2(8, 6), Vector2(0, -7)]:
					draw_circle(c + p, 8.5, Color("7c4f30"), true, -1.0, true)
					draw_circle(c + p, 5.5, Color("e8c88e"), true, -1.0, true)
					draw_circle(c + p, 2.0, Color("c99a62"), true, -1.0, true)
			"stone":
				draw_colored_polygon(PackedVector2Array([c + Vector2(-15, 10), c + Vector2(-11, -5), c + Vector2(0, -13), c + Vector2(12, -6), c + Vector2(15, 10)]), Color("a7a29a"))
				draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -5), c + Vector2(0, -13), c + Vector2(3, -1), c + Vector2(-5, 2)]), Color("cbc7bf"))
			"food":
				draw_circle(c + Vector2(-5, 3), 9.5, Color("d9363f"), true, -1.0, true)
				draw_circle(c + Vector2(5, 3), 9.5, Color("d9363f"), true, -1.0, true)
				draw_line(c + Vector2(0, -5), c + Vector2(2, -13), Color("7c4f30"), 3.0, true)
				draw_circle(c + Vector2(8, -10), 4.5, Color("6fae44"), true, -1.0, true)
			"people":
				draw_circle(c + Vector2(0, -7), 7.5, Color("f0c49a"), true, -1.0, true)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 15), c + Vector2(-9, 3), c + Vector2(0, 0), c + Vector2(9, 3), c + Vector2(13, 15)]), Color("6d9fd6"))
