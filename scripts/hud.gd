class_name Hud
extends CanvasLayer
## Everything drawn flat over the valley.

signal build_chosen(kind: String)
signal build_confirmed
signal build_cancelled
signal new_game_confirmed
signal sound_toggled

var root: Control
var stock: Label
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
	for state in [["normal", "7a4a2a"], ["hover", "8c5a36"], ["pressed", "5c361d"], ["disabled", "6e6258"]]:
		theme.set_stylebox(state[0], "Button", _box(Color(state[1]), 14))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_stylebox("panel", "PanelContainer", _box(Color(0.18, 0.12, 0.08, 0.88), 16))
	theme.set_color("font_color", "Label", Color("fbf1d8"))
	theme.set_color("font_color", "Button", Color("fbf1d8"))
	theme.set_color("font_disabled_color", "Button", Color("d8cfc2"))
	root.theme = theme
	add_child(root)

	stock = _card_label(Control.PRESET_TOP_LEFT, Vector2(20, 16))
	clock = _card_label(Control.PRESET_TOP_RIGHT, Vector2(-250, 16))
	goal = _card_label(Control.PRESET_CENTER_TOP, Vector2(-330, 82))
	goal.get_parent().custom_minimum_size.x = 660
	goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal.custom_minimum_size.x = 620
	toast = _card_label(Control.PRESET_CENTER_BOTTOM, Vector2(-250, -180))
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

	build_panel = _panel(Vector2(900, 440))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	build_panel.add_child(grid)
	for kind in Sim.BUILDINGS:
		var card := _button("", Vector2(430, 92))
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
	stock.text = "Wood %d    Stone %d    Food %d    People %d/%d" % [sim.wood, sim.stone, sim.food, sim.people.size(), sim.beds()]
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
