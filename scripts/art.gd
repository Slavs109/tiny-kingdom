class_name Art
extends RefCounted
## Every scenery model, built from simple solids in the flat colours of the citizens.

static var _mats := {}

static func mat(color: Color, glow := 0.0) -> StandardMaterial3D:
	var key := [color, glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 1.0
		if color.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = glow
		_mats[key] = m
	return _mats[key]

static func _add(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat(color, glow)
	node.position = pos
	parent.add_child(node)
	return node

static func box(parent: Node3D, size: Vector3, color: Color, pos: Vector3, glow := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return _add(parent, m, color, pos, glow)

static func cone(parent: Node3D, bottom: float, top: float, height: float, color: Color, pos: Vector3, sides := 8, glow := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	return _add(parent, m, color, pos, glow)

static func ball(parent: Node3D, radius: float, color: Color, pos: Vector3, squash := 1.0) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius * 2.0 * squash
	m.radial_segments = 9
	m.rings = 5
	return _add(parent, m, color, pos)

static func roof(parent: Node3D, size: Vector3, color: Color, pos: Vector3) -> MeshInstance3D:
	var m := PrismMesh.new()
	m.size = size
	return _add(parent, m, color, pos)

const BARK := Color("8a5a34")
const PLANK := Color("c08a52")
const DARK := Color("6b4428")
const STONE := Color("8d8a85")
const CREAM := Color("efe0bd")
const LEAF := [Color("5f9e45"), Color("4f8c3f"), Color("74ad4a")]

static func node_model(kind: String, seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	if kind == "tree":
		var leaf: Color = LEAF[rng.randi() % 3]
		cone(root, 0.2, 0.14, 0.9, BARK, Vector3(0, 0.45, 0), 6)
		for i in 3:
			cone(root, 0.95 - i * 0.22, 0.0, 1.0, leaf.lightened(i * 0.07), Vector3(0, 1.15 + i * 0.52, 0), 7)
	elif kind == "rock":
		ball(root, 0.75, STONE, Vector3(0, 0.3, 0), 0.8).rotation.y = rng.randf() * TAU
		ball(root, 0.45, STONE.darkened(0.12), Vector3(0.6, 0.2, 0.3), 0.85)
		ball(root, 0.35, STONE.lightened(0.12), Vector3(-0.4, 0.55, 0.1))
	else:
		ball(root, 0.5, Color("4c8a3a"), Vector3(0, 0.3, 0), 0.8)
		ball(root, 0.34, Color("62a246"), Vector3(0.34, 0.25, 0.2))
		for i in 9:
			var a := i * 2.4
			ball(root, 0.09, Color("d0353c"), Vector3(cos(a) * 0.38, 0.35 + 0.22 * sin(i * 1.7), sin(a) * 0.38))
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3.ONE * rng.randf_range(0.9, 1.15)
	return root

static func stump(kind: String) -> Node3D:
	var root := Node3D.new()
	if kind == "tree":
		cone(root, 0.24, 0.2, 0.25, BARK, Vector3(0, 0.12, 0))
		cone(root, 0.18, 0.18, 0.02, CREAM, Vector3(0, 0.26, 0))
	elif kind == "rock":
		ball(root, 0.2, STONE.darkened(0.2), Vector3(0, 0.05, 0), 0.6)
	else:
		ball(root, 0.3, Color("4c8a3a"), Vector3(0, 0.1, 0), 0.6)
	return root

static func _house(root: Node3D, w: float, h: float, d: float, wall: Color, top: Color) -> void:
	box(root, Vector3(w + 0.1, 0.2, d + 0.1), STONE, Vector3(0, 0.1, 0))
	box(root, Vector3(w, h, d), wall, Vector3(0, 0.2 + h / 2, 0))
	roof(root, Vector3(w + 0.5, h * 0.85, d + 0.4), top, Vector3(0, 0.2 + h + h * 0.42, 0))
	box(root, Vector3(0.42, 0.75, 0.08), DARK, Vector3(0, 0.55, d / 2 + 0.02))
	for x in [-w / 2 + 0.06, w / 2 - 0.06]:
		box(root, Vector3(0.14, h, 0.1), DARK, Vector3(x, 0.2 + h / 2, d / 2 + 0.01))

## Returns the model. Parts named "lit" are switched on at night.
static func building(kind: String, variant := 0) -> Node3D:
	var root := Node3D.new()
	var windows := func(w: float, d: float):
		for x in [-w, w]:
			var pane := box(root, Vector3(0.28, 0.28, 0.06), Color("ffcf6b"), Vector3(x, 0.8, d), 0.0)
			pane.add_to_group("lit")
	match kind:
		"fire":
			for i in 7:
				ball(root, 0.2, STONE, Vector3(cos(i * TAU / 7) * 0.6, 0.08, sin(i * TAU / 7) * 0.6), 0.7)
			for i in 3:
				var log_piece := cone(root, 0.1, 0.1, 0.9, BARK, Vector3(0, 0.15, 0), 6)
				log_piece.rotation = Vector3(PI / 2, i * TAU / 6, 0)
			var flames := Node3D.new()
			flames.name = "flames"
			root.add_child(flames)
			cone(flames, 0.32, 0.0, 0.85, Color("ff8a2a"), Vector3(0, 0.55, 0), 6, 1.6)
			cone(flames, 0.18, 0.0, 0.6, Color("ffd34d"), Vector3(0.05, 0.45, 0.08), 6, 2.0)
		"hut":
			var tops := [Color("b8533b"), Color("3f6f9a"), Color("7a5a9a"), Color("4f8a5b"), Color("c38a2e"), Color("9a3f52")]
			_house(root, 1.6, 1.0, 1.4, CREAM, tops[variant % tops.size()])
			windows.call(0.5, 0.72)
		"farm":
			box(root, Vector3(3.0, 0.08, 2.4), Color("8c6239"), Vector3(0, 0.04, 0))
			for row in 5:
				for i in 7:
					var p := Vector3(-1.25 + i * 0.42, 0.22, -0.9 + row * 0.45)
					cone(root, 0.09, 0.0, 0.34, Color("e2b93b") if row % 2 == 0 else Color("7fb84a"), p, 5)
			for x in [-1.55, 1.55]:
				for z in [-1.25, 0.0, 1.25]:
					box(root, Vector3(0.1, 0.45, 0.1), PLANK, Vector3(x, 0.22, z))
		"lodge":
			_house(root, 1.7, 0.95, 1.3, PLANK, Color("5d7a3a"))
			for i in 3:
				var log_piece := cone(root, 0.17, 0.17, 1.1, BARK, Vector3(1.15, 0.17 + (0.28 if i == 2 else 0.0), -0.2 + (i % 2) * 0.36 if i < 2 else -0.02), 7)
				log_piece.rotation.x = PI / 2
			windows.call(0.55, 0.68)
		"mason":
			_house(root, 1.7, 0.95, 1.3, STONE.lightened(0.15), Color("6c6f78"))
			for p in [Vector3(1.15, 0.18, 0.3), Vector3(1.2, 0.18, -0.15), Vector3(1.17, 0.5, 0.08)]:
				box(root, Vector3(0.4, 0.3, 0.4), STONE, p)
			windows.call(0.55, 0.68)
		"store":
			_house(root, 2.3, 1.25, 1.8, PLANK, Color("8d3f2e"))
			for p in [Vector3(1.4, 0.3, 0.6), Vector3(-1.4, 0.3, 0.5), Vector3(1.45, 0.3, 0.05)]:
				cone(root, 0.24, 0.24, 0.55, DARK.lightened(0.15), p)
			windows.call(0.75, 0.92)
		"well":
			cone(root, 0.7, 0.7, 0.55, STONE, Vector3(0, 0.27, 0), 10)
			cone(root, 0.5, 0.5, 0.02, Color("3c8fc4"), Vector3(0, 0.56, 0), 10)
			for x in [-0.6, 0.6]:
				box(root, Vector3(0.12, 1.3, 0.12), DARK, Vector3(x, 0.8, 0))
			roof(root, Vector3(1.6, 0.5, 1.0), Color("b8533b"), Vector3(0, 1.65, 0))
		"hall":
			_house(root, 3.0, 1.9, 2.4, CREAM, Color("8d2f3c"))
			for x in [-1.8, 1.8]:
				cone(root, 0.5, 0.45, 2.6, STONE, Vector3(x, 1.3, 0.7), 10)
				cone(root, 0.65, 0.0, 1.0, Color("3f5f9a"), Vector3(x, 3.1, 0.7), 10)
				box(root, Vector3(0.05, 0.6, 0.05), DARK, Vector3(x, 3.8, 0.7))
				box(root, Vector3(0.5, 0.3, 0.03), Color("e8b83a"), Vector3(x + 0.27, 3.95, 0.7))
			windows.call(0.9, 1.22)
	return root

static func flowers(seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	var colors := [Color("f4f0e0"), Color("f2c14e"), Color("e06a8c"), Color("8fb4f0")]
	for i in 12:
		var p := Vector3(rng.randf_range(-0.7, 0.7), 0.1, rng.randf_range(-0.7, 0.7))
		ball(root, 0.07, colors[rng.randi() % 4], p)
	return root
