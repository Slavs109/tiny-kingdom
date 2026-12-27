extends Node3D
## Draws the simulation and turns touches into commands.

const SAVE := "user://kingdom.json"
const SETTINGS := "user://settings.json"

var sim: Sim
var hud: Hud
var sfx: Sfx
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var fire_light: OmniLight3D
var world: Node3D
var views := {}          # id -> Node3D
var focus := Vector3.ZERO
var zoom := 13.0
var selected := 0
var placing := ""
var ghost: Node3D
var ghost_at := Vector2.ZERO
var save_path := SAVE
var _touches := {}
var _press := Vector2.ZERO
var _lifted := 0
var _moved := false
var _pinch := 0.0
var _save_in := 5.0
var _night := 0.0

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_tree().quit_on_go_back = false
	_scenery()
	sfx = Sfx.new()
	add_child(sfx)
	hud = Hud.new()
	add_child(hud)
	hud.build_chosen.connect(start_placing)
	hud.build_confirmed.connect(confirm_placing)
	hud.build_cancelled.connect(stop_placing)
	hud.new_game_confirmed.connect(new_game)
	hud.sound_toggled.connect(func():
		_set_sound(not sfx.enabled)
		var f := FileAccess.open(SETTINGS, FileAccess.WRITE)
		f.store_string(JSON.stringify({"sound": sfx.enabled})))
	var settings = JSON.parse_string(FileAccess.get_file_as_string(SETTINGS)) if FileAccess.file_exists(SETTINGS) else null
	if settings is Dictionary:
		_set_sound(bool(settings.get("sound", true)))
	var fresh := Sim.new(randi())
	if FileAccess.file_exists(save_path) and not fresh.from_json(FileAccess.get_file_as_string(save_path)):
		# Keep what could not be read instead of saving over it.
		DirAccess.copy_absolute(save_path, save_path + ".unreadable")
	_use(fresh)

func _set_sound(on: bool) -> void:
	sfx.enabled = on
	hud.sound_button.text = "Sound: on" if on else "Sound: off"

func _scenery() -> void:
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.far = 200.0
	add_child(camera)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 90.0
	sun.shadow_opacity = 0.75
	sun.shadow_blur = 1.5
	add_child(sun)
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("41672f")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var ground := Art.ground(Sim.HALF)
	ground.name = "ground"
	add_child(ground)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for group in [["grass", 520], ["flower", 90], ["pebble", 110]]:
		var places := PackedVector3Array()
		var patch := Vector2.ZERO
		for i in group[1]:
			# Flowers grow in little drifts; the rest is spread evenly.
			if i % 6 == 0:
				patch = Vector2(rng.randf_range(-Sim.HALF.x, Sim.HALF.x), rng.randf_range(-Sim.HALF.y, Sim.HALF.y))
			var p := patch + Vector2(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.9, 0.9))
			if group[0] != "flower":
				p = Vector2(rng.randf_range(-Sim.HALF.x, Sim.HALF.x), rng.randf_range(-Sim.HALF.y, Sim.HALF.y))
			places.append(Vector3(p.x, 0, p.y))
		add_child(Art.scatter(group[0], places, group[1]))
	# The forest around the valley, two rows deep.
	for ring in 2:
		for i in 76 + ring * 16:
			var a: float = i * TAU / (76 + ring * 16)
			var edge := Vector2(cos(a), sin(a)) * 3.0
			var out := 1.8 + ring * 2.2
			edge = edge.clamp(-Vector2.ONE, Vector2.ONE) * (Sim.HALF + Vector2(out + rng.randf_range(-0.6, 0.8), out + rng.randf_range(-0.6, 0.8)))
			var t := Art.node_model("tree", i * 2 + ring)
			t.position = Vector3(edge.x, 0, edge.y)
			t.scale *= 1.0 + ring * 0.18
			add_child(t)

func _use(new_sim: Sim) -> void:
	sim = new_sim
	sim.happened.connect(_on_happened)
	stop_placing()
	selected = 0
	hud.banner.visible = false
	if world:
		world.queue_free()
	world = Node3D.new()
	add_child(world)
	views = {}
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color("ffab52")
	fire_light.omni_range = 11.0
	fire_light.visible = false
	world.add_child(fire_light)
	for n in sim.nodes:
		_show_node(n)
	for b in sim.buildings:
		_show_building(b)
	for p in sim.people:
		_show_person(p)
	focus = Vector3.ZERO
	_aim()

func new_game() -> void:
	_use(Sim.new(randi()))
	save()

func save() -> void:
	var f := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(sim.to_json())
	f.close()
	DirAccess.rename_absolute(save_path + ".tmp", save_path)

func _notification(what: int) -> void:
	if sim == null:
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST]:
		save()
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if placing != "":
			stop_placing()
		elif hud.build_panel.visible or hud.menu_panel.visible:
			hud.build_panel.visible = false
			hud.menu_panel.visible = false
		else:
			get_tree().quit()

# ---------------------------------------------------------------- views
static func ground3(p: Vector2) -> Vector3:
	return Vector3(p.x, 0, p.y)

func _show_node(n: Dictionary) -> void:
	if views.has(n["id"]):
		views[n["id"]].queue_free()
	var view := Art.node_model(n["kind"], n["id"]) if n["left"] > 0 else Art.stump(n["kind"])
	view.position = ground3(n["pos"])
	world.add_child(view)
	views[n["id"]] = view

func _show_building(b: Dictionary) -> void:
	var index := 0
	for other in sim.buildings:
		if other["id"] == b["id"]:
			break
		if other["kind"] == b["kind"]:
			index += 1
	var view := Art.building(b["kind"], index)
	view.position = ground3(b["pos"])
	world.add_child(view)
	views[b["id"]] = view
	if b["kind"] == "fire":
		fire_light.position = ground3(b["pos"]) + Vector3(0, 1.4, 0)
	_set_smoke(view, b["done"])
	if b["done"]:
		_neighbors(b)
	else:
		view.scale.y = 0.15

func _set_smoke(view: Node3D, on: bool) -> void:
	for smoke in view.find_children("*", "CPUParticles3D", true, false):
		smoke.emitting = on
		smoke.visible = on

## Huts that stand close together grow a flower patch between them.
func _neighbors(b: Dictionary) -> void:
	if b["kind"] != "hut":
		return
	for other in sim.buildings:
		if other["id"] != b["id"] and other["kind"] == "hut" and other["done"] and other["pos"].distance_to(b["pos"]) < 5.0:
			var patch := Art.flowers(b["id"] * 31 + other["id"])
			patch.position = ground3((other["pos"] + b["pos"]) / 2.0)
			world.add_child(patch)

func _show_person(p: Dictionary) -> void:
	var view := Villager.new()
	world.add_child(view)
	view.setup(sim.people.find(p), p["name"])
	view.position = ground3(p["pos"])
	views[p["id"]] = view

func _pop(view: Node3D, to := Vector3.ONE) -> void:
	view.scale = to * 0.5
	create_tween().tween_property(view, "scale", to, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_happened(kind: String, data: Dictionary) -> void:
	match kind:
		"placed":
			_show_building(data)
			sfx.play("place")
		"built":
			views[data["id"]].scale = Vector3.ONE
			_pop(views[data["id"]])
			_set_smoke(views[data["id"]], true)
			_neighbors(data)
			sfx.play("built")
			hud.say("%s finished" % Sim.BUILDINGS[data["kind"]]["name"])
		"arrived":
			_show_person(data)
			sfx.play("arrive")
			hud.say("%s saw your fire and joined you" % data["name"])
		"depleted", "regrown":
			_show_node(data)
			if kind == "regrown":
				_pop(views[data["id"]], views[data["id"]].scale)
		"delivered":
			sfx.play("tap", 1.3)
			_float("+%d %s" % [data["amount"], "food" if data["job"] == "farm" else data["job"]], data["pos"])
		"night":
			sfx.play("night")
			hud.say("Night falls. The fire will use 2 wood.")
		"dawn":
			sfx.play("dawn")
			if data["cold"]:
				hud.say("A cold night. Everyone is slow today: keep 2 wood.")
			elif data["hungry"] > 0:
				hud.say("%d went hungry. Gather or farm food." % data["hungry"])
			else:
				hud.say("Day %d. Everyone ate well." % sim.day)
		"won":
			sfx.play("won")
			hud.show_banner("From one fire, a kingdom.\nDay %d, %d people." % [sim.day, sim.people.size()])

func _float(text: String, at: Vector2) -> void:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.012
	label.font_size = 40
	label.outline_size = 12
	label.modulate = Color("fff2a8")
	label.position = ground3(at) + Vector3(0, 2.8, 0)
	world.add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", 4.0, 0.9)
	tween.tween_callback(label.queue_free)

# ---------------------------------------------------------------- frame
func _process(delta: float) -> void:
	delta = minf(delta, 0.1)
	sim.step(delta)
	for p in sim.people:
		_animate(p, delta)
	for b in sim.buildings:
		if not b["done"]:
			views[b["id"]].scale.y = 0.15 + 0.85 * b["progress"]
		elif b["kind"] == "fire":
			var flames: Node3D = views[b["id"]].get_node("flames")
			var t := Time.get_ticks_msec() * 0.012
			flames.scale = Vector3(1.0 + 0.08 * sin(t * 1.3), 1.0 + 0.16 * sin(t), 1.0 + 0.08 * cos(t * 1.7))
			var glow: MeshInstance3D = views[b["id"]].get_node("glow")
			glow.scale = Vector3.ONE * (1.0 + 0.05 * sin(t * 0.7))
			glow.material_override.albedo_color.a = lerpf(0.1, 0.34, _night)
	_daylight(delta)
	hud.refresh(sim, delta)
	_save_in -= delta
	if _save_in <= 0.0:
		_save_in = 5.0
		save()

func _animate(p: Dictionary, delta: float) -> void:
	var view: Villager = views[p["id"]]
	view.ring.visible = p["id"] == selected or p["id"] == _lifted
	if p["id"] == _lifted:
		view.play("wave")
		view.hold("")
		return
	var target := ground3(p["pos"])
	var move := target - view.position
	view.position = view.position.lerp(target, minf(1.0, delta * 12.0))
	var face := Vector2(move.x, move.z)
	var job: String = p["job"]
	view.hold(job)
	match p["state"]:
		"go", "stroll":
			view.play("run_fwd", 1.35)
		"haul":
			view.play("carry_basket_walk", 2.2)
		"work":
			var clip: String = {"wood": "chop_tree", "stone": "mine_overhead", "food": "harvest_pick", "farm": "till_hoe", "build": "hammer_bench"}[job]
			var before := view.player.current_animation_position
			view.play(clip, 1.2)
			if view.player.current_animation_position < before:
				sfx.play({"wood": "chop", "stone": "mine", "food": "pick", "farm": "pick", "build": "hammer"}[job])
			var at := sim.find(sim.buildings if job in ["farm", "build"] else sim.nodes, p["target"])
			if not at.is_empty():
				face = at["pos"] - p["pos"]
		_:
			view.play("idle")
	if face.length() > 0.005:
		view.rotation.y = lerp_angle(view.rotation.y, atan2(face.x, face.y), minf(1.0, delta * 10.0))

func _daylight(delta: float) -> void:
	var want := 1.0 if sim.is_night() else 0.0
	_night = move_toward(_night, want, delta * 0.35)
	sun.light_color = Color("ffe8c0").lerp(Color("7f98e0"), _night)
	sun.light_energy = lerpf(0.95, 0.36, _night)
	env.ambient_light_color = Color("b8cbea").lerp(Color("5566a8"), _night)
	env.ambient_light_energy = lerpf(0.42, 0.42, _night)
	env.background_color = Color("41672f").lerp(Color("1a2436"), _night)
	fire_light.visible = sim.has("fire")
	fire_light.light_energy = lerpf(0.3, 2.6, _night) + 0.1 * sin(Time.get_ticks_msec() * 0.011)
	for pane in get_tree().get_nodes_in_group("lit"):
		pane.material_override = Art.mat(Color("ffcf6b"), 1.8) if _night > 0.5 else Art.mat(Color("6f8fa8"))

# ---------------------------------------------------------------- camera
func _aim() -> void:
	focus.x = clampf(focus.x, -Sim.HALF.x * 0.7, Sim.HALF.x * 0.7)
	focus.z = clampf(focus.z, -Sim.HALF.y * 0.8, Sim.HALF.y * 0.8)
	camera.size = zoom
	var back := Vector3(0, sin(deg_to_rad(46)), cos(deg_to_rad(46)))
	camera.position = focus + back * 60.0
	camera.look_at_from_position(camera.position, focus)

func to_ground(screen: Vector2) -> Vector2:
	var from := camera.project_ray_origin(screen)
	var dir := camera.project_ray_normal(screen)
	var hit := from - dir * (from.y / dir.y)
	return Vector2(hit.x, hit.z)

func to_screen(p: Vector2, height := 0.0) -> Vector2:
	return camera.unproject_position(ground3(p) + Vector3(0, height, 0))

# ---------------------------------------------------------------- touch
func _person_at(screen: Vector2) -> int:
	var best := 0
	var score := 70.0
	for p in sim.people:
		var d := screen.distance_to(to_screen(p["pos"], 0.9))
		if d < score:
			score = d
			best = p["id"]
	return best

## The tree, rock, bush, farm or building site under a finger.
func _target_at(screen: Vector2) -> int:
	var best := 0
	var score := 80.0
	for n in sim.nodes:
		if n["left"] > 0:
			var d := screen.distance_to(to_screen(n["pos"], 0.8 if n["kind"] == "tree" else 0.3))
			if d < score:
				score = d
				best = n["id"]
	var at := to_ground(screen)
	for b in sim.buildings:
		if (b["kind"] == "farm" or not b["done"]) and at.distance_to(b["pos"]) < Sim.BUILDINGS[b["kind"]]["radius"] + 0.3:
			best = b["id"]
	return best

func _send(person_id: int, target: int) -> void:
	if sim.assign(person_id, target):
		sfx.play("tap")
		var at := sim.find(sim.nodes, target)
		if at.is_empty():
			at = sim.find(sim.buildings, target)
		_pop(views[target], views[target].scale)
	else:
		sfx.play("no")

func _tap(screen: Vector2) -> void:
	var person := _person_at(screen)
	if person != 0:
		selected = 0 if selected == person else person
		var p := sim.find(sim.people, person)
		if selected != 0:
			hud.say("%s: now tap a tree, rock, bush or farm" % p["name"])
		sfx.play("tap")
		return
	var target := _target_at(screen)
	if target == 0:
		selected = 0
		return
	var who := selected
	if who == 0:
		var at := to_ground(screen)
		var score := INF
		for p in sim.people:
			var d: float = p["pos"].distance_to(at) + {"": 0.0, "build": 1000.0, "farm": 200.0}.get(p["job"], 100.0)
			if d < score:
				score = d
				who = p["id"]
	_send(who, target)
	selected = 0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			if hud.covers(event.position):
				return
			_touches[event.index] = event.position
			if _touches.size() == 1:
				_press = event.position
				_moved = false
				_lifted = 0 if placing != "" else _person_at(event.position)
				if placing != "":
					_move_ghost(event.position)
			else:
				_drop(Vector2.INF)
				_moved = true
				_pinch = _spread()
		elif _touches.erase(event.index) and _touches.is_empty():
			if placing == "":
				if _lifted != 0 and _moved:
					_drop(event.position)
				else:
					_lifted = 0
					if not _moved:
						_tap(event.position)
	elif event is InputEventScreenDrag and _touches.has(event.index):
		var before: Vector2 = _touches[event.index]
		_touches[event.index] = event.position
		if event.position.distance_to(_press) > 18.0:
			_moved = true
		if _touches.size() > 1:
			var now := _spread()
			if now > 10.0 and _pinch > 10.0:
				zoom = clampf(zoom * _pinch / now, 9.0, 26.0)
				_aim()
			_pinch = now
		elif placing != "":
			_move_ghost(event.position)
		elif _lifted != 0:
			if _moved:
				views[_lifted].position = ground3(to_ground(event.position)) + Vector3(0, 0.9, 0)
		elif _moved:
			var shift := to_ground(before) - to_ground(event.position)
			focus += Vector3(shift.x, 0, shift.y)
			_aim()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		zoom = clampf(zoom * (0.9 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 9.0, 26.0)
		_aim()

func _spread() -> float:
	var points := _touches.values()
	return points[0].distance_to(points[1])

func _drop(screen: Vector2) -> void:
	if _lifted == 0:
		return
	var who := _lifted
	_lifted = 0
	if screen == Vector2.INF:
		return
	var target := _target_at(screen)
	if target != 0:
		_send(who, target)

# ---------------------------------------------------------------- building
func start_placing(kind: String) -> void:
	stop_placing()
	if sim.blocked(kind) != "":
		return
	placing = kind
	ghost = Art.building(kind, sim.count(kind, false))
	for pane in ghost.find_children("*", "MeshInstance3D", true, false):
		pane.remove_from_group("lit")
	for smoke in ghost.find_children("*", "CPUParticles3D", true, false):
		smoke.emitting = false
		smoke.visible = false
	world.add_child(ghost)
	var ring := Art.cone(ghost, Sim.BUILDINGS[kind]["radius"], Sim.BUILDINGS[kind]["radius"], 0.03, Color(1, 1, 1, 0.5), Vector3(0, 0.03, 0), 24)
	ring.name = "footprint"
	hud.build_panel.visible = false
	hud.build_button.visible = false
	hud.place_bar.visible = true
	# Start on the nearest free spot to the middle of the screen.
	var middle := Vector2(focus.x, focus.z)
	var spot := sim.nearest_spot(kind, middle)
	ghost_at = middle if spot == Vector2.INF else spot
	_update_ghost()

func _move_ghost(screen: Vector2) -> void:
	ghost_at = to_ground(screen).snapped(Vector2(0.25, 0.25))
	_update_ghost()

func _update_ghost() -> void:
	ghost.position = ground3(ghost_at)
	var ok := sim.can_place(placing, ghost_at)
	ghost.get_node("footprint").material_override = Art.mat(Color(0.3, 1.0, 0.4, 0.55) if ok else Color(1.0, 0.25, 0.2, 0.6))
	hud.confirm_button.disabled = not ok
	hud.confirm_button.text = "Build here" if ok else "No room here"

func confirm_placing() -> void:
	if placing != "" and sim.place(placing, ghost_at):
		stop_placing()

func stop_placing() -> void:
	placing = ""
	if ghost:
		ghost.queue_free()
		ghost = null
	if hud:
		hud.place_bar.visible = false
		hud.build_button.visible = true
