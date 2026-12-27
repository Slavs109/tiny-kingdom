class_name Sim
extends RefCounted
## All game rules. No drawing here, so the tests can play whole games quickly.

signal happened(kind: String, data: Dictionary)

const DAY := 120.0          # seconds in a day
const NIGHT_AT := 85.0      # night lasts from here to the end of the day
const SPEED := 2.2
const HALF := Vector2(17.0, 11.0)   # half size of the valley

const BUILDINGS := {
	"fire": {"name": "Campfire", "wood": 6, "stone": 0, "work": 4.0, "radius": 0.9, "max": 1,
		"about": "Warmth. Someone will see the smoke."},
	"hut": {"name": "Hut", "wood": 16, "stone": 0, "work": 8.0, "radius": 1.3, "max": 6,
		"about": "Two beds. More people can stay."},
	"farm": {"name": "Farm", "wood": 10, "stone": 4, "work": 8.0, "radius": 1.7, "max": 4,
		"about": "Food that never runs out. Drag someone onto it."},
	"lodge": {"name": "Wood lodge", "wood": 15, "stone": 5, "work": 8.0, "radius": 1.3, "max": 1,
		"about": "Axes are kept sharp: more wood each trip."},
	"mason": {"name": "Stone shed", "wood": 20, "stone": 0, "work": 8.0, "radius": 1.3, "max": 1,
		"about": "Better picks: more stone each trip."},
	"store": {"name": "Storehouse", "wood": 45, "stone": 30, "work": 12.0, "radius": 1.6, "max": 1,
		"about": "Everyone carries more."},
	"well": {"name": "Well", "wood": 0, "stone": 20, "work": 7.0, "radius": 0.9, "max": 1,
		"about": "Farms give more food."},
	"hall": {"name": "Great Hall", "wood": 160, "stone": 120, "work": 45.0, "radius": 2.4, "max": 1,
		"about": "The heart of a kingdom. Needs six people."},
}
const NODES := {
	"tree": {"gives": "wood", "amount": 12, "work": 1.6, "regrow": 90.0, "radius": 0.6},
	"rock": {"gives": "stone", "amount": 16, "work": 2.0, "regrow": 140.0, "radius": 0.8},
	"bush": {"gives": "food", "amount": 6, "work": 1.2, "regrow": 45.0, "radius": 0.5},
}
const NAMES := ["Ada", "Bram", "Cora", "Doran", "Elsie", "Finn", "Greta", "Hale", "Ivy", "Joss",
	"Kit", "Lark", "Mira", "Ned", "Orla", "Pip"]

var wood := 0
var stone := 0
var food := 4
var time := 20.0
var day := 1
var people: Array = []      # {id,name,pos,job,target,state,timer,carry,carry_kind,hungry}
var nodes: Array = []       # {id,kind,pos,left,back}
var buildings: Array = []   # {id,kind,pos,progress,done}
var arrivals: Array = []    # seconds until each newcomer walks in
var won := false
var next_id := 1

func _init(seed_value := 1) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# A first grove, rock and berry patch close to the middle, so the first minute is easy.
	for p in [Vector2(-4.5, -2.5), Vector2(-5.8, -1.0), Vector2(-5.2, 0.8), Vector2(-6.8, -3.2)]:
		_add_node("tree", p)
	_add_node("rock", Vector2(5.5, -3.0))
	_add_node("bush", Vector2(3.8, 3.2))
	_add_node("bush", Vector2(5.0, 3.8))
	for want in [["tree", 34], ["rock", 9], ["bush", 7]]:
		var made := 0
		for attempt in 4000:
			if made >= want[1]:
				break
			var p := Vector2(rng.randf_range(-HALF.x + 1, HALF.x - 1), rng.randf_range(-HALF.y + 1, HALF.y - 1))
			if (p / Vector2(1.3, 1.0)).length() < 6.0 or not _clear(p, 1.2):
				continue
			_add_node(want[0], p)
			made += 1
	_add_person(Vector2(0.0, 1.5))

func _add_node(kind: String, p: Vector2) -> void:
	nodes.append({"id": next_id, "kind": kind, "pos": p, "left": NODES[kind]["amount"], "back": 0.0})
	next_id += 1

func _add_person(p: Vector2) -> Dictionary:
	var person := {"id": next_id, "name": NAMES[people.size() % NAMES.size()], "pos": p, "job": "",
		"target": 0, "state": "idle", "timer": 0.0, "carry": 0, "hungry": false}
	next_id += 1
	people.append(person)
	return person

# ---------------------------------------------------------------- queries
func find(list: Array, id: int) -> Dictionary:
	for item in list:
		if item["id"] == id:
			return item
	return {}

func has(kind: String) -> bool:
	return count(kind) > 0

func count(kind: String, finished := true) -> int:
	var n := 0
	for b in buildings:
		if b["kind"] == kind and (b["done"] or not finished):
			n += 1
	return n

func beds() -> int:
	return (2 if has("fire") else 1) + 2 * count("hut")

func is_night() -> bool:
	return time >= NIGHT_AT

func _clear(p: Vector2, radius: float) -> bool:
	if absf(p.x) > HALF.x - radius or absf(p.y) > HALF.y - radius:
		return false
	for n in nodes:
		if n["left"] > 0 and p.distance_to(n["pos"]) < radius + NODES[n["kind"]]["radius"]:
			return false
	for b in buildings:
		if p.distance_to(b["pos"]) < radius + BUILDINGS[b["kind"]]["radius"]:
			return false
	return true

## Why this building cannot be bought, or "" when it can.
func blocked(kind: String) -> String:
	var info: Dictionary = BUILDINGS[kind]
	if count(kind, false) >= info["max"]:
		return "Already built"
	if kind != "fire" and not has("fire"):
		return "Light a fire first"
	if kind == "hall" and people.size() < 6:
		return "Needs six people"
	if wood < info["wood"]:
		return "Needs %d more wood" % (info["wood"] - wood)
	if stone < info["stone"]:
		return "Needs %d more stone" % (info["stone"] - stone)
	return ""

func can_place(kind: String, p: Vector2) -> bool:
	return _clear(p, BUILDINGS[kind]["radius"])

## The free place for this building closest to a point, or Vector2.INF if the valley is full.
func nearest_spot(kind: String, around: Vector2) -> Vector2:
	var best := Vector2.INF
	for x in range(-int(HALF.x) * 4, int(HALF.x) * 4 + 1):
		for y in range(-int(HALF.y) * 4, int(HALF.y) * 4 + 1):
			var p := Vector2(x, y) * 0.25
			if p.distance_squared_to(around) < best.distance_squared_to(around) and can_place(kind, p):
				best = p
	return best

# ---------------------------------------------------------------- commands
func place(kind: String, p: Vector2) -> bool:
	if blocked(kind) != "" or not can_place(kind, p):
		return false
	wood -= BUILDINGS[kind]["wood"]
	stone -= BUILDINGS[kind]["stone"]
	var b := {"id": next_id, "kind": kind, "pos": p, "progress": 0.0, "done": false}
	next_id += 1
	buildings.append(b)
	happened.emit("placed", b)
	var builder := _best_builder(p)
	if not builder.is_empty():
		_start(builder, "build", b["id"])
	return true

func _best_builder(p: Vector2) -> Dictionary:
	var best := {}
	var score := INF
	for person in people:
		if person["job"] == "build":
			continue
		var d: float = person["pos"].distance_to(p) + (0.0 if person["job"] == "" else 100.0)
		if d < score:
			score = d
			best = person
	return best

## Send a person to a tree, rock, bush, farm or building site.
func assign(person_id: int, target_id: int) -> bool:
	var person := find(people, person_id)
	if person.is_empty():
		return false
	var node := find(nodes, target_id)
	if not node.is_empty():
		if node["left"] <= 0:
			return false
		_start(person, NODES[node["kind"]]["gives"], target_id)
		return true
	var b := find(buildings, target_id)
	if b.is_empty():
		return false
	if not b["done"]:
		_start(person, "build", target_id)
		return true
	if b["kind"] == "farm":
		_start(person, "farm", target_id)
		return true
	return false

func _start(person: Dictionary, job: String, target_id: int) -> void:
	person["job"] = job
	person["target"] = target_id
	person["state"] = "go"
	person["timer"] = 0.0
	happened.emit("assigned", person)

func _rest(person: Dictionary) -> void:
	person["job"] = ""
	person["target"] = 0
	person["state"] = "idle"

func carry_size() -> int:
	return 3 + (2 if has("store") else 0)

func _load_of(job: String) -> int:
	var n := carry_size()
	if (job == "wood" and has("lodge")) or (job == "stone" and has("mason")):
		n += 2
	if job == "farm":
		n += 1 + (2 if has("well") else 0)
	return n

func _home() -> Vector2:
	for kind in ["store", "fire"]:
		for b in buildings:
			if b["kind"] == kind and b["done"]:
				return b["pos"]
	return Vector2.ZERO

func _hearth() -> Vector2:
	for b in buildings:
		if b["kind"] == "fire":
			return b["pos"]
	return Vector2.ZERO

func _walk(person: Dictionary, goal: Vector2, reach: float, delta: float) -> bool:
	var p: Vector2 = person["pos"]
	var to := goal - p
	if to.length() <= reach:
		return true
	var pace := SPEED * (0.6 if person["hungry"] else 1.0) * (0.8 if is_night() else 1.0)
	p += to.normalized() * minf(pace * delta, to.length())
	# Slide round buildings instead of walking through them.
	for b in buildings:
		var r: float = BUILDINGS[b["kind"]]["radius"]
		if b["kind"] != "farm" and goal.distance_to(b["pos"]) > r and p.distance_to(b["pos"]) < r:
			var out: Vector2 = (p - b["pos"]).normalized()
			p = b["pos"] + out * r
			p += out.orthogonal() * signf(out.orthogonal().dot(to) + 0.001) * pace * delta * 0.5
	person["pos"] = p
	return false

# ---------------------------------------------------------------- time
func step(delta: float) -> void:
	var was_night := is_night()
	time += delta
	if not was_night and is_night():
		happened.emit("night", {})
	if time >= DAY:
		time -= DAY
		_dawn()
	for n in nodes:
		if n["left"] <= 0:
			n["back"] -= delta
			# Nothing grows back through a building.
			if n["back"] <= 0.0 and _clear(n["pos"], NODES[n["kind"]]["radius"]):
				n["left"] = NODES[n["kind"]]["amount"]
				happened.emit("regrown", n)
	for i in range(arrivals.size() - 1, -1, -1):
		arrivals[i] -= delta
		if arrivals[i] <= 0.0 and people.size() < beds():
			arrivals.remove_at(i)
			var person := _add_person(Vector2(-HALF.x, 2.0))
			happened.emit("arrived", person)
	for person in people:
		_act(person, delta)

func _act(person: Dictionary, delta: float) -> void:
	var job: String = person["job"]
	if job == "":
		# Idle people drift to the fire.
		var seat := _hearth() + Vector2.from_angle(person["id"] * 2.4) * 1.8
		person["state"] = "idle" if _walk(person, seat, 0.2, delta) else "stroll"
		return
	var slow := 0.6 if person["hungry"] else 1.0
	if job == "build":
		var b := find(buildings, person["target"])
		if b.is_empty() or b["done"]:
			_rest(person)
			return
		if _walk(person, b["pos"], BUILDINGS[b["kind"]]["radius"] + 0.3, delta):
			person["state"] = "work"
			b["progress"] += delta * slow / BUILDINGS[b["kind"]]["work"]
			if b["progress"] >= 1.0:
				_finish(b)
				_rest(person)
		else:
			person["state"] = "go"
		return
	if person["state"] == "haul":
		if _walk(person, _home(), 1.4, delta):
			match job:
				"wood": wood += person["carry"]
				"stone": stone += person["carry"]
				_: food += person["carry"]
			happened.emit("delivered", {"job": job, "amount": person["carry"], "pos": person["pos"]})
			person["carry"] = 0
			person["state"] = "go"
		return
	var goal := Vector2.ZERO
	var reach := 1.0
	var work := 3.0
	if job == "farm":
		var farm := find(buildings, person["target"])
		if farm.is_empty():
			_rest(person)
			return
		goal = farm["pos"] + Vector2.from_angle(person["id"] * 1.7) * 0.8
		reach = 0.2
		work = 5.0
	else:
		var node := find(nodes, person["target"])
		if node.is_empty() or node["left"] <= 0:
			node = _nearest_node(job, person["pos"])
			if node.is_empty():
				_rest(person)
				return
			person["target"] = node["id"]
		goal = node["pos"]
		reach = NODES[node["kind"]]["radius"] + 0.45
		work = NODES[node["kind"]]["work"] * _load_of(job) * 0.6
	if not _walk(person, goal, reach, delta):
		person["state"] = "go"
		return
	person["state"] = "work"
	person["timer"] += delta * slow
	if person["timer"] >= work:
		person["timer"] = 0.0
		var amount := _load_of(job)
		if job != "farm":
			var node := find(nodes, person["target"])
			amount = mini(amount, node["left"])
			node["left"] -= amount
			if node["left"] <= 0:
				node["back"] = NODES[node["kind"]]["regrow"]
				happened.emit("depleted", node)
		person["carry"] = amount
		person["state"] = "haul"

func _nearest_node(gives: String, from: Vector2) -> Dictionary:
	var best := {}
	var score := INF
	for n in nodes:
		if n["left"] > 0 and NODES[n["kind"]]["gives"] == gives and from.distance_to(n["pos"]) < score:
			score = from.distance_to(n["pos"])
			best = n
	return best

func _finish(b: Dictionary) -> void:
	b["done"] = true
	b["progress"] = 1.0
	happened.emit("built", b)
	if b["kind"] == "fire":
		arrivals.append(6.0)
	elif b["kind"] == "hut":
		arrivals.append_array([8.0, 20.0])
	elif b["kind"] == "hall":
		won = true
		happened.emit("won", b)

func _dawn() -> void:
	day += 1
	var short := 0
	for person in people:
		person["hungry"] = food <= 0
		if food > 0:
			food -= 1
		else:
			short += 1
	# The fire burns a little wood each night.
	var cold := false
	if has("fire"):
		cold = wood < 2
		wood = maxi(0, wood - 2)
	if cold:
		for person in people:
			person["hungry"] = true
	happened.emit("dawn", {"hungry": short, "cold": cold})

# ---------------------------------------------------------------- what to do next
func goal() -> String:
	var farms := count("farm")
	for b in buildings:
		if not b["done"]:
			return "Building the %s..." % BUILDINGS[b["kind"]]["name"].to_lower()
	if not has("fire"):
		return ("Tap a tree to send %s for wood (%d/6)" % [people[0]["name"], wood]) if wood < 6 \
			else "Open Build and light a Campfire"
	if count("hut") == 0:
		return "Build a Hut so more people can stay (%d/16 wood)" % mini(wood, 16)
	if farms == 0:
		return "Build a Farm: everyone eats at dawn (%d/10 wood, %d/4 stone)" % [mini(wood, 10), mini(stone, 4)]
	if not people.any(func(p): return p["job"] == "farm"):
		return "Drag a person onto the Farm"
	if not has("lodge"):
		return "Build a Wood lodge"
	if people.size() < 6:
		return "Grow to six people (%d/6): build more Huts" % people.size()
	if not has("store"):
		return "Build a Storehouse"
	if not won:
		return "Raise the Great Hall (%d/160 wood, %d/120 stone)" % [mini(wood, 160), mini(stone, 120)]
	return "Your kingdom stands. Make it beautiful."

# ---------------------------------------------------------------- saving
const SAVED := ["wood", "stone", "food", "time", "day", "people", "nodes", "buildings", "arrivals", "won", "next_id"]

func to_json() -> String:
	var out := {"version": 1}
	for key in SAVED:
		var value = get(key)
		if value is Array:
			value = value.duplicate(true)
			for item in value:
				if item is Dictionary:
					item["pos"] = [item["pos"].x, item["pos"].y]
		out[key] = value
	return JSON.stringify(out)

## False (and nothing changed) if the text is not a save this version understands.
func from_json(text: String) -> bool:
	var json := JSON.new()
	if json.parse(text) != OK:
		return false
	var data = json.data
	if not data is Dictionary or data.get("version") != 1.0:
		return false
	for key in SAVED:
		if not data.has(key) or typeof(data[key]) not in [TYPE_FLOAT, TYPE_BOOL, TYPE_ARRAY]:
			return false
	for key in ["people", "nodes", "buildings"]:
		for item in data[key]:
			if not item is Dictionary or not item.get("pos") is Array or item["pos"].size() != 2:
				return false
	for key in SAVED:
		var value = data[key]
		if key in ["wood", "stone", "food", "day", "next_id"]:
			value = int(value)
		elif key in ["people", "nodes", "buildings"]:
			for item in value:
				item["pos"] = Vector2(item["pos"][0], item["pos"][1])
				for n in ["id", "target", "carry", "left"]:
					if item.has(n):
						item[n] = int(item[n])
		set(key, value)
	return true
