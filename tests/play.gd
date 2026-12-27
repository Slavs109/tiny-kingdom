extends SceneTree
## Drives the real scene by touch and, when CAPTURE is set, takes pictures.

var main: Node
var failures := 0
var capture := OS.get_environment("CAPTURE")

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)

func frames(n: int) -> void:
	for i in n:
		await process_frame

func touch(at: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = at
	e.pressed = pressed
	root.push_input(e, true)

func tap(at: Vector2) -> void:
	touch(at, true)
	await frames(1)
	touch(at, false)
	await frames(2)

func drag(from: Vector2, to: Vector2) -> void:
	touch(from, true)
	for i in range(1, 9):
		var e := InputEventScreenDrag.new()
		e.position = from.lerp(to, i / 8.0)
		root.push_input(e, true)
		await frames(1)
	touch(to, false)
	await frames(2)

func shot(label: String) -> void:
	if capture == "":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [capture, label])

func run_seconds(seconds: float) -> void:
	for i in int(seconds * 10):
		main.sim.step(0.1)
	await frames(30)

func _init() -> void:
	DirAccess.remove_absolute("user://test.json")
	main = load("res://main.tscn").instantiate()
	main.save_path = "user://test.json"
	root.add_child(main)
	await frames(10)
	main.new_game()
	await frames(10)
	var sim: Sim = main.sim
	await shot("1-start")
	var screen := Rect2(Vector2.ZERO, root.get_visible_rect().size)
	check(screen.encloses(main.hud.build_button.get_global_rect()), "the Build button is on screen")
	check(screen.encloses(main.hud.menu_button.get_global_rect()), "the Menu button is on screen")

	var tree: Dictionary = sim.nodes[0]
	await tap(main.to_screen(tree["pos"], 0.8))
	check(sim.people[0]["job"] == "wood", "tapping a tree sends someone to chop")
	await run_seconds(5)
	await shot("2-chopping")
	await run_seconds(25)
	check(sim.wood >= 6, "wood arrives (%d)" % sim.wood)

	main.hud.build_button.pressed.emit()
	await frames(3)
	await shot("3-build-menu")
	main.hud.cards["fire"].pressed.emit()
	await frames(3)
	check(main.placing == "fire", "choosing a card starts placing")
	await tap(main.to_screen(Vector2(0.5, -0.5)))
	await shot("4-placing")
	main.hud.confirm_button.pressed.emit()
	await frames(3)
	check(sim.count("fire", false) == 1, "fire is placed")
	await run_seconds(25)
	check(sim.has("fire") and sim.people.size() == 2, "fire is built and someone arrives")
	check(main.views.has(sim.people[-1]["id"]), "the newcomer is shown")

	var second: Dictionary = sim.people[1]
	var rock: Dictionary = sim.nodes.filter(func(n): return n["kind"] == "rock")[0]
	await drag(main.to_screen(second["pos"], 0.9), main.to_screen(rock["pos"], 0.3))
	check(second["job"] == "stone", "dragging a person onto a rock sends them")

	var zoom_focus: Vector3 = main.focus
	await drag(main.to_screen(Vector2(-1, 6)), main.to_screen(Vector2(-4, 6)))
	check(main.focus != zoom_focus, "dragging the ground moves the view")

	# A grown village, to see it by day and by night.
	main.focus = Vector3.ZERO
	main._aim()
	sim.wood = 600
	sim.stone = 500
	sim.food = 80
	var spots := {"hut": [Vector2(3, -1.5), Vector2(5.8, -0.5), Vector2(3.5, 1.2)], "farm": [Vector2(-1, 4.5)],
		"lodge": [Vector2(-3, -5)], "mason": [Vector2(2, -5)], "store": [Vector2(-1, -2.8)], "well": [Vector2(1.5, 2.8)], "hall": [Vector2(8, 4)]}
	for kind in spots:
		for want in spots[kind]:
			if kind == "hall":
				await run_seconds(60)
			var at := sim.nearest_spot(kind, want)
			check(sim.place(kind, at), "place " + kind + " (" + sim.blocked(kind) + ")")
			await run_seconds(20)
	await run_seconds(90)
	check(sim.won and main.hud.banner.visible, "the hall wins the game")
	await shot("5-won")
	main.hud.banner.visible = false
	sim.time = 30.0
	await run_seconds(3)
	await shot("6-village-day")
	sim.time = Sim.NIGHT_AT + 1.0
	await frames(240 if capture != "" else 5)
	await shot("7-village-night")

	main.save()
	var saved: String = sim.to_json()
	main.queue_free()
	await frames(5)
	main = load("res://main.tscn").instantiate()
	main.save_path = "user://test.json"
	root.add_child(main)
	await frames(1)
	check(main.sim.buildings.size() == 10 and main.sim.won, "the kingdom is there after a restart")
	check(main.sim.people.size() == JSON.parse_string(saved)["people"].size(), "with its people")
	print("play: %d failures" % failures)
	quit(1 if failures > 0 else 0)
