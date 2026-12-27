extends SceneTree
## Plays the whole game with a simple player, and checks saves and rules.

var failures := 0

func check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		print("FAIL: ", what)

func spot(sim: Sim, kind: String) -> Vector2:
	for ring in range(0, 60):
		var r := 1.0 + ring * 0.25
		for a in 24:
			var p := Vector2.from_angle(a * TAU / 24.0) * r
			if sim.can_place(kind, p):
				return p
	return Vector2.INF

## Buys the next thing and keeps everybody on whatever is shortest.
func think(sim: Sim) -> void:
	var order := ["fire", "hut", "farm", "lodge", "hut", "mason", "hut", "store", "well", "farm", "hall"]
	var built := {}
	var want := ""
	for kind in order:
		built[kind] = built.get(kind, 0) + 1
		if sim.count(kind, false) < built[kind]:
			want = kind
			break
	if want != "" and sim.blocked(want) == "":
		sim.place(want, spot(sim, want))
	var need := {"wood": 6, "stone": 0, "food": sim.people.size() * 2}
	if want != "":
		need["wood"] = Sim.BUILDINGS[want]["wood"] + 6
		need["stone"] = Sim.BUILDINGS[want]["stone"]
	var farms: Array = sim.buildings.filter(func(b): return b["kind"] == "farm" and b["done"])
	var farmers := 0
	for p in sim.people:
		if p["job"] == "build":
			continue
		var job := "wood"
		if farmers < farms.size():
			farmers += 1
			if p["job"] != "farm":
				sim.assign(p["id"], farms[farmers - 1]["id"])
			continue
		if sim.food < need["food"] and farms.is_empty():
			job = "food"
		elif sim.stone < need["stone"] and (sim.wood >= need["wood"] or p["id"] % 2 == 0):
			job = "stone"
		if p["job"] != job:
			var node := sim._nearest_node(job, p["pos"])
			if not node.is_empty():
				sim.assign(p["id"], node["id"])

func _init() -> void:
	for seed_value in [1, 2, 3, 7, 11]:
		var sim := Sim.new(seed_value)
		var seconds := 0.0
		var first := -1.0
		var hungry := [0]
		sim.happened.connect(func(kind, data): if kind == "dawn": hungry[0] += data["hungry"])
		while not sim.won and seconds < 3600.0:
			if int(seconds * 10) % 20 == 0:
				think(sim)
			sim.step(0.1)
			seconds += 0.1
			if first < 0 and sim.has("fire"):
				first = seconds
		print("seed %d: fire %.0fs, hall %.0fs, day %d, people %d, hungry meals %d" % [
			seed_value, first, seconds, sim.day, sim.people.size(), hungry[0]])
		check(sim.won, "seed %d can be won" % seed_value)
		check(first > 0 and first < 60.0, "seed %d: fire within a minute" % seed_value)
		check(sim.wood >= 0 and sim.stone >= 0 and sim.food >= 0, "nothing goes negative")

	var a := Sim.new(3)
	for i in 900:
		if i % 20 == 0:
			think(a)
		a.step(0.1)
	var b := Sim.new(99)
	check(b.from_json(a.to_json()), "a save loads")
	check(b.to_json() == a.to_json(), "a loaded game is the same game")
	for i in 600:
		a.step(0.1)
		b.step(0.1)
	check(b.wood == a.wood and b.people.size() == a.people.size(), "both carry on alike")
	var before := b.to_json()
	for junk in ["", "{", "[1]", "{\"version\":2}", "{\"version\":1,\"wood\":\"x\"}"]:
		check(not b.from_json(junk), "rejects " + junk)
	check(b.to_json() == before, "a bad save changes nothing")

	var c := Sim.new(1)
	check(not c.place("fire", Vector2.ZERO), "cannot buy without wood")
	c.wood = 100
	check(not c.place("hut", Vector2(3, 0)), "fire comes first")
	check(not c.place("fire", c.nodes[0]["pos"]), "cannot build on a tree")
	check(c.place("fire", Vector2.ZERO), "fire can be placed")
	check(not c.place("fire", Vector2(3, 0)), "only one fire")
	c.wood = 0
	c.food = 0
	for i in 1500:
		c.step(0.1)
	check(c.people.all(func(p): return p["hungry"]), "no food slows people down")
	var bush := c._nearest_node("food", Vector2.ZERO)
	check(c.assign(c.people[0]["id"], bush["id"]), "a hungry person can still gather")

	print("sim_test: %d failures" % failures)
	quit(1 if failures > 0 else 0)
