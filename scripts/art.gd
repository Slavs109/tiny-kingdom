class_name Art
extends RefCounted
## Every scenery model, built from simple solids and baked into one mesh per model,
## so detail costs vertices rather than draw calls.

static var _mats := {}
static var _baked: StandardMaterial3D
static var _soft: GradientTexture2D

const BARK := Color("7c4f30")
const PLANK := Color("b87c46")
const DARK := Color("5e3a22")
const STONE := Color("98938c")
const CREAM := Color("f0ddb4")
const GRASS := Color("6f9e42")
const LEAF := [Color("4f8f38"), Color("3f7d3a"), Color("6a9e36"), Color("8aa838")]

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

static func baked_material() -> StandardMaterial3D:
	if _baked == null:
		_baked = StandardMaterial3D.new()
		_baked.vertex_color_use_as_albedo = true
		_baked.vertex_color_is_srgb = true
		_baked.roughness = 1.0
	return _baked

## A soft round patch, used for worn earth and for firelight.
static func soft_patch(radius: float, color: Color, y: float, additive := false) -> MeshInstance3D:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.0)])
		_soft = GradientTexture2D.new()
		_soft.gradient = gradient
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(1.0, 0.5)
		_soft.width = 64
		_soft.height = 64
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * radius * 2.0
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = _soft
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = m
	node.position.y = y
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

# ---------------------------------------------------------------- baking
## Collects coloured triangles. Lower vertices are darkened a little, a cheap contact shade.
class Baker:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	func add(mesh: PrimitiveMesh, xform: Transform3D, color: Color, shade := 0.18, flat := true) -> void:
		var a := mesh.get_mesh_arrays()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var turned := xform.basis.inverse().transposed()
		var low := INF
		var high := -INF
		var placed := PackedVector3Array()
		for p in v:
			var q := xform * p
			placed.append(q)
			low = minf(low, q.y)
			high = maxf(high, q.y)
		var span := maxf(high - low, 0.001)
		for i in range(0, index.size(), 3):
			var tri := [index[i], index[i + 1], index[i + 2]]
			var face: Vector3 = (placed[tri[2]] - placed[tri[0]]).cross(placed[tri[1]] - placed[tri[0]])
			if face.length_squared() < 1e-10:
				continue
			face = face.normalized()
			for k in tri:
				verts.append(placed[k])
				normals.append(face if flat else (turned * n[k]).normalized())
				colors.append(color.darkened(shade * (1.0 - (placed[k].y - low) / span)))

	func box(size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO, shade := 0.12) -> void:
		var m := BoxMesh.new()
		m.size = size
		add(m, Transform3D(Basis.from_euler(rot), pos), color, shade)

	func cone(bottom: float, top: float, height: float, color: Color, pos: Vector3, sides := 8, rot := Vector3.ZERO, shade := 0.18) -> void:
		var m := CylinderMesh.new()
		m.bottom_radius = bottom
		m.top_radius = top
		m.height = height
		m.radial_segments = sides
		m.rings = 0
		add(m, Transform3D(Basis.from_euler(rot), pos), color, shade)

	func ball(radius: float, color: Color, pos: Vector3, squash := 1.0, shade := 0.3, flat := false, detail := 8) -> void:
		var m := SphereMesh.new()
		m.radius = radius
		m.height = radius * 2.0 * squash
		m.radial_segments = detail
		m.rings = detail / 2
		add(m, Transform3D(Basis.IDENTITY, pos), color, shade, flat)

	func prism(size: Vector3, color: Color, pos: Vector3, rot := Vector3.ZERO) -> void:
		var m := PrismMesh.new()
		m.size = size
		add(m, Transform3D(Basis.from_euler(rot), pos), color, 0.1)

	func node(parent: Node3D) -> MeshInstance3D:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var out := MeshInstance3D.new()
		out.mesh = mesh
		out.material_override = Art.baked_material()
		parent.add_child(out)
		return out

static func cone(parent: Node3D, bottom: float, top: float, height: float, color: Color, pos: Vector3, sides := 8, glow := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = bottom
	m.top_radius = top
	m.height = height
	m.radial_segments = sides
	m.rings = 0
	var node := MeshInstance3D.new()
	node.mesh = m
	node.material_override = mat(color, glow)
	node.position = pos
	parent.add_child(node)
	return node

# ---------------------------------------------------------------- nature
static func node_model(kind: String, seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	var b := Baker.new()
	if kind == "tree":
		var leaf: Color = LEAF[rng.randi() % 4]
		if rng.randf() < 0.55:
			# Pine: overlapping skirts, each turned a little so the outline is ragged.
			b.cone(0.22, 0.14, 0.8, BARK, Vector3(0, 0.4, 0), 7)
			var deep := leaf.darkened(0.12)
			for i in 4:
				var wide := 1.05 - i * 0.22
				b.cone(wide, wide * 0.18, 0.72, deep.lightened(i * 0.06), Vector3(0, 0.98 + i * 0.44, 0), 9,
					Vector3(0, i * 0.7, 0), 0.34)
			b.cone(0.22, 0.0, 0.5, deep.lightened(0.28), Vector3(0, 2.72, 0), 7)
		else:
			# Broadleaf: a clump of soft rounded crowns.
			b.cone(0.2, 0.13, 1.1, BARK, Vector3(0, 0.55, 0), 7)
			b.ball(0.78, leaf, Vector3(0, 1.55, 0), 0.92, 0.42, false, 10)
			b.ball(0.5, leaf.lightened(0.08), Vector3(0.5, 1.35, 0.18), 1.0, 0.4)
			b.ball(0.46, leaf.darkened(0.06), Vector3(-0.52, 1.42, 0.05), 1.0, 0.4)
			b.ball(0.52, leaf.lightened(0.16), Vector3(-0.08, 2.12, 0.05), 0.9, 0.35)
	elif kind == "rock":
		var stone := STONE.darkened(rng.randf_range(0.0, 0.12))
		b.ball(0.74, stone, Vector3(0, 0.3, 0), 0.82, 0.35, true, 7)
		b.ball(0.46, stone.darkened(0.1), Vector3(0.62, 0.2, 0.3), 0.85, 0.35, true, 6)
		b.ball(0.34, stone.lightened(0.14), Vector3(-0.42, 0.56, 0.12), 1.0, 0.25, true, 6)
		b.ball(0.2, stone, Vector3(-0.66, 0.1, 0.42), 0.7, 0.2, true, 5)
		b.ball(0.3, Color("6d8f3e"), Vector3(-0.1, 0.78, -0.1), 0.3, 0.1)
	else:
		b.ball(0.48, Color("3f7f36"), Vector3(0, 0.3, 0), 0.85, 0.45)
		b.ball(0.34, Color("58993f"), Vector3(0.36, 0.25, 0.2), 0.9, 0.4)
		b.ball(0.3, Color("4c8a3a"), Vector3(-0.34, 0.22, 0.16), 0.9, 0.4)
		for i in 11:
			var a := i * 2.4
			var p := Vector3(cos(a) * 0.4, 0.38 + 0.2 * sin(i * 1.7), sin(a) * 0.4)
			b.ball(0.095, Color("d9363f"), p, 1.0, 0.15, false, 6)
			b.ball(0.03, Color("ffb3a8"), p + Vector3(-0.03, 0.08, 0.04), 1.0, 0.0, false, 4)
	b.node(root)
	root.rotation.y = rng.randf() * TAU
	root.scale = Vector3.ONE * rng.randf_range(0.9, 1.15)
	return root

static func stump(kind: String) -> Node3D:
	var root := Node3D.new()
	var b := Baker.new()
	if kind == "tree":
		b.cone(0.28, 0.2, 0.28, BARK, Vector3(0, 0.14, 0), 8)
		b.cone(0.18, 0.18, 0.02, Color("e8c88e"), Vector3(0, 0.29, 0), 8, Vector3.ZERO, 0.0)
		b.cone(0.09, 0.09, 0.02, Color("c99a62"), Vector3(0, 0.305, 0), 8, Vector3.ZERO, 0.0)
	elif kind == "rock":
		for p in [Vector3(0, 0.07, 0), Vector3(0.25, 0.04, 0.15), Vector3(-0.2, 0.04, -0.1)]:
			b.ball(0.16, STONE.darkened(0.15), p, 0.65, 0.2, true, 5)
	else:
		b.ball(0.3, Color("4c8a3a"), Vector3(0, 0.1, 0), 0.6)
	b.node(root)
	return root

# ---------------------------------------------------------------- buildings
## A pitched roof with its ridge along x: rows of shingles, gable ends and a ridge beam.
static func _roof(b: Baker, w: float, d: float, eave: float, rise: float, color: Color, wall: Color) -> void:
	var half := d / 2 + 0.24
	var slope := atan2(rise, half)
	var length := sqrt(half * half + rise * rise)
	for side in [-1.0, 1.0]:
		for row in 4:
			var t := (row + 0.5) / 4.0
			var tint := color.darkened(0.1) if row % 2 == 0 else color
			b.box(Vector3(w + 0.44, 0.09, length / 4.0 + 0.07), tint,
				Vector3(0, eave + rise * (1.0 - t) + 0.02 + row * 0.006, side * half * t),
				Vector3(side * slope, 0, 0), 0.08)
	for x in [-w / 2 + 0.04, w / 2 - 0.04]:
		b.prism(Vector3(d, rise, 0.08), wall.darkened(0.05), Vector3(x, eave + rise / 2 - 0.03, 0), Vector3(0, PI / 2, 0))
		b.box(Vector3(0.1, rise * 0.8, 0.09), DARK, Vector3(x * 1.02, eave + rise * 0.4, 0))
	b.box(Vector3(w + 0.52, 0.12, 0.14), color.darkened(0.3), Vector3(0, eave + rise + 0.06, 0))

## A framed window. The pane is its own node so it can light up at night.
static func _window(root: Node3D, b: Baker, pos: Vector3) -> void:
	b.box(Vector3(0.38, 0.38, 0.05), DARK, pos)
	b.box(Vector3(0.46, 0.07, 0.12), PLANK.lightened(0.15), pos + Vector3(0, -0.21, 0.03))
	b.box(Vector3(0.46, 0.06, 0.08), DARK, pos + Vector3(0, 0.21, 0.01))
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.27, 0.27)
	pane.mesh = quad
	pane.material_override = mat(Color("6f8fa8"))
	pane.position = pos + Vector3(0, 0, 0.032)
	pane.add_to_group("lit")
	root.add_child(pane)
	var bars := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.035, 0.28, 0.02)
	bars.mesh = bar
	bars.material_override = mat(DARK)
	bars.position = pos + Vector3(0, 0, 0.045)
	root.add_child(bars)

static func _house(root: Node3D, b: Baker, w: float, h: float, d: float, wall: Color, top: Color, window_x: float) -> void:
	b.box(Vector3(w + 0.14, 0.22, d + 0.14), STONE.darkened(0.08), Vector3(0, 0.11, 0))
	b.box(Vector3(w, h, d), wall, Vector3(0, 0.2 + h / 2, 0), Vector3.ZERO, 0.22)
	for x in [-w / 2, w / 2]:
		for z in [-d / 2, d / 2]:
			b.box(Vector3(0.13, h, 0.13), DARK, Vector3(x, 0.2 + h / 2, z))
	b.box(Vector3(w + 0.06, 0.1, d + 0.06), DARK, Vector3(0, 0.2 + h - 0.03, 0))
	# Door, its frame and a stone step.
	b.box(Vector3(0.56, 0.84, 0.06), DARK.darkened(0.15), Vector3(0, 0.6, d / 2 + 0.02))
	b.box(Vector3(0.42, 0.74, 0.06), PLANK.darkened(0.12), Vector3(0, 0.57, d / 2 + 0.045))
	b.ball(0.035, Color("e8b83a"), Vector3(0.12, 0.56, d / 2 + 0.1), 1.0, 0.0, false, 6)
	b.box(Vector3(0.66, 0.1, 0.26), STONE.lightened(0.1), Vector3(0, 0.07, d / 2 + 0.18))
	_roof(b, w, d, 0.2 + h, h * 0.82, top, wall)
	for x in [-window_x, window_x]:
		_window(root, b, Vector3(x, 0.24 + h * 0.56, d / 2 + 0.03))

static func _smoke(root: Node3D, at: Vector3, amount := 7) -> void:
	var puff := SphereMesh.new()
	puff.radius = 0.13
	puff.height = 0.26
	puff.radial_segments = 6
	puff.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	puff.material = m
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fade.colors = PackedColorArray([Color(0.95, 0.93, 0.9, 0.0), Color(0.95, 0.93, 0.9, 0.4), Color(0.95, 0.93, 0.9, 0.0)])
	var smoke := CPUParticles3D.new()
	smoke.name = "smoke"
	smoke.mesh = puff
	smoke.amount = amount
	smoke.lifetime = 3.2
	smoke.preprocess = 3.0
	smoke.direction = Vector3(0.35, 1, 0)
	smoke.spread = 10.0
	smoke.gravity = Vector3(0.08, 0, 0)
	smoke.initial_velocity_min = 0.35
	smoke.initial_velocity_max = 0.55
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.5
	smoke.color_ramp = fade
	smoke.position = at
	root.add_child(smoke)

static func _chimney(root: Node3D, b: Baker, pos: Vector3) -> void:
	b.box(Vector3(0.26, 0.7, 0.26), STONE.darkened(0.12), pos)
	b.box(Vector3(0.34, 0.09, 0.34), STONE.lightened(0.05), pos + Vector3(0, 0.38, 0))
	_smoke(root, pos + Vector3(0, 0.5, 0))

static func _barrel(b: Baker, p: Vector3) -> void:
	b.cone(0.22, 0.25, 0.28, PLANK.darkened(0.2), p + Vector3(0, 0.14, 0), 9)
	b.cone(0.25, 0.22, 0.28, PLANK.darkened(0.2), p + Vector3(0, 0.42, 0), 9)
	for y in [0.1, 0.46]:
		b.cone(0.26, 0.26, 0.05, Color("4a4a50"), p + Vector3(0, y, 0), 9)
	b.cone(0.2, 0.2, 0.02, PLANK, p + Vector3(0, 0.57, 0), 9)

static func _logs(b: Baker, p: Vector3) -> void:
	for spot in [Vector2(-0.19, 0.17), Vector2(0.19, 0.17), Vector2(0.0, 0.46)]:
		var at := p + Vector3(spot.x, spot.y, 0)
		b.cone(0.18, 0.18, 1.05, BARK, at, 8, Vector3(PI / 2, 0, 0))
		b.cone(0.13, 0.13, 1.07, Color("e8c88e"), at, 8, Vector3(PI / 2, 0, 0), 0.0)

## Returns the model. Parts in the group "lit" are switched on at night.
static func building(kind: String, variant := 0) -> Node3D:
	var root := Node3D.new()
	var body := Node3D.new()
	root.add_child(body)
	var b := Baker.new()
	var earth := Color("a98a58")
	match kind:
		"fire":
			root.add_child(soft_patch(1.7, Color(earth, 0.85), 0.012))
			for i in 9:
				b.ball(0.18, STONE.darkened(0.06 * (i % 3)), Vector3(cos(i * TAU / 9) * 0.6, 0.08, sin(i * TAU / 9) * 0.6), 0.75, 0.3, true, 6)
			b.cone(0.45, 0.45, 0.03, Color("3a2a22"), Vector3(0, 0.03, 0), 10)
			for i in 3:
				b.cone(0.1, 0.1, 0.92, BARK.darkened(0.15), Vector3(0, 0.14 + i * 0.02, 0), 7, Vector3(PI / 2, i * TAU / 6, 0))
			var flames := Node3D.new()
			flames.name = "flames"
			root.add_child(flames)
			cone(flames, 0.3, 0.0, 0.85, Color("ff7a22"), Vector3(0, 0.55, 0), 7, 1.4)
			cone(flames, 0.19, 0.0, 0.66, Color("ffb52e"), Vector3(0.12, 0.45, 0.08), 6, 1.6)
			cone(flames, 0.15, 0.0, 0.52, Color("ffe36a"), Vector3(-0.06, 0.38, 0.14), 6, 1.8)
			var glow := soft_patch(3.6, Color(1.0, 0.55, 0.18, 0.12), 0.03, true)
			glow.name = "glow"
			root.add_child(glow)
			_smoke(root, Vector3(0, 1.05, 0), 9)
		"hut":
			var tops := [Color("b9553a"), Color("3d6e99"), Color("75589a"), Color("47855a"), Color("c4882c"), Color("9c3d51")]
			root.add_child(soft_patch(1.8, Color(earth, 0.7), 0.012))
			_house(root, b, 1.6, 1.0, 1.4, CREAM, tops[variant % tops.size()], 0.5)
			_chimney(body, b, Vector3(0.48, 1.85, -0.3))
			b.ball(0.2, Color("4c8a3a"), Vector3(-0.66, 0.16, 0.86), 0.8)
			for i in 3:
				b.ball(0.055, Color("f2c14e"), Vector3(-0.74 + i * 0.09, 0.32, 0.9 + 0.05 * (i % 2)), 1.0, 0.0, false, 5)
		"farm":
			b.box(Vector3(3.0, 0.09, 2.4), Color("7a5230"), Vector3(0, 0.045, 0))
			for row in 5:
				var z := -0.9 + row * 0.45
				b.box(Vector3(2.8, 0.09, 0.2), Color("8f6440"), Vector3(0, 0.11, z))
				for i in 8:
					var p := Vector3(-1.26 + i * 0.36, 0.14, z)
					if row % 2 == 0:
						for k in 3:
							var lean := Vector3((k - 1) * 0.22, 0, (k - 1) * 0.16)
							b.cone(0.018, 0.012, 0.36, Color("c9a236"), p + Vector3((k - 1) * 0.06, 0.18, 0), 4, lean)
							b.ball(0.055, Color("f0cc52"), p + Vector3((k - 1) * 0.11, 0.38, (k - 1) * 0.04), 1.6, 0.2, false, 5)
					else:
						b.ball(0.13, Color("6fae44"), p + Vector3(0, 0.08, 0), 0.8, 0.35, false, 6)
						b.ball(0.08, Color("9fce60"), p + Vector3(0, 0.16, 0), 0.8, 0.2, false, 5)
			for z in [-1.28, 1.28]:
				for i in 6:
					b.box(Vector3(0.11, 0.5, 0.11), PLANK.darkened(0.1), Vector3(-1.55 + i * 0.62, 0.25, z))
				if z < 0:
					b.box(Vector3(3.2, 0.07, 0.05), PLANK, Vector3(0, 0.36, z))
			for x in [-1.55, 1.55]:
				b.box(Vector3(0.05, 0.07, 2.56), PLANK, Vector3(x, 0.36, 0))
		"lodge":
			root.add_child(soft_patch(2.0, Color(earth, 0.75), 0.012))
			_house(root, b, 1.6, 0.95, 1.3, PLANK, Color("56763a"), 0.5)
			_logs(b, Vector3(1.22, 0, -0.05))
			b.cone(0.2, 0.18, 0.3, BARK, Vector3(-1.05, 0.15, 0.62), 8)
			b.box(Vector3(0.06, 0.42, 0.06), DARK, Vector3(-1.02, 0.46, 0.62), Vector3(0, 0, -0.5))
			b.box(Vector3(0.2, 0.12, 0.05), Color("b9c0c8"), Vector3(-1.1, 0.33, 0.62), Vector3(0, 0, -0.5))
		"mason":
			root.add_child(soft_patch(2.0, Color(earth, 0.75), 0.012))
			_house(root, b, 1.6, 0.95, 1.3, STONE.lightened(0.2), Color("5f6470"), 0.5)
			_chimney(body, b, Vector3(-0.45, 1.75, -0.28))
			for p in [Vector3(1.12, 0.17, 0.35), Vector3(1.2, 0.17, -0.14), Vector3(1.16, 0.48, 0.1), Vector3(-1.1, 0.14, 0.66)]:
				b.box(Vector3(0.38, 0.3, 0.38), STONE.lightened(0.06), p, Vector3(0, p.x * 0.7, 0), 0.25)
		"store":
			root.add_child(soft_patch(2.5, Color(earth, 0.75), 0.012))
			_house(root, b, 2.2, 1.2, 1.7, PLANK, Color("91412f"), 0.7)
			for p in [Vector3(1.4, 0, 0.62), Vector3(-1.38, 0, 0.55), Vector3(1.44, 0, 0.08)]:
				_barrel(b, p)
			for p in [Vector3(-1.36, 0.2, -0.05), Vector3(-1.4, 0.58, -0.02)]:
				b.box(Vector3(0.38, 0.36, 0.38), PLANK.lightened(0.12), p, Vector3(0, p.y, 0))
		"well":
			root.add_child(soft_patch(1.4, Color(earth, 0.8), 0.012))
			b.cone(0.68, 0.68, 0.5, STONE, Vector3(0, 0.25, 0), 12)
			for i in 12:
				var a := i * TAU / 12
				b.box(Vector3(0.3, 0.14, 0.2), STONE.lightened(0.1 * (i % 2)), Vector3(cos(a) * 0.62, 0.55, sin(a) * 0.62), Vector3(0, -a + PI / 2, 0))
			b.cone(0.5, 0.5, 0.02, Color("3c8fc4"), Vector3(0, 0.6, 0), 12, Vector3.ZERO, 0.0)
			for x in [-0.62, 0.62]:
				b.box(Vector3(0.11, 1.4, 0.11), DARK, Vector3(x, 0.85, 0))
			b.cone(0.05, 0.05, 1.2, PLANK, Vector3(0, 1.28, 0), 6, Vector3(0, 0, PI / 2))
			b.cone(0.13, 0.15, 0.2, PLANK.darkened(0.2), Vector3(0.1, 0.95, 0), 8)
			b.box(Vector3(0.02, 0.28, 0.02), Color("d8c49a"), Vector3(0.1, 1.15, 0))
			_roof(b, 1.1, 0.7, 1.55, 0.4, Color("b9553a"), PLANK)
		"hall":
			root.add_child(soft_patch(3.6, Color(earth, 0.8), 0.012))
			_house(root, b, 2.9, 1.8, 2.2, CREAM, Color("8d2f3c"), 0.9)
			for x in [-0.45, 0.45]:
				b.box(Vector3(0.11, 1.8, 0.08), DARK, Vector3(x, 1.1, 1.11))
			b.box(Vector3(0.44, 0.6, 0.04), Color("3f5f9a"), Vector3(0, 1.45, 1.14))
			b.ball(0.11, Color("e8b83a"), Vector3(0, 1.5, 1.17), 1.0, 0.0)
			for x in [-1.75, 1.75]:
				b.cone(0.52, 0.45, 2.6, STONE.lightened(0.08), Vector3(x, 1.3, 0.75), 12)
				for i in 8:
					var a := i * TAU / 8
					b.box(Vector3(0.18, 0.2, 0.18), STONE.lightened(0.15), Vector3(x + cos(a) * 0.45, 2.66, 0.75 + sin(a) * 0.45), Vector3(0, -a, 0))
				b.cone(0.62, 0.0, 1.15, Color("3f5f9a"), Vector3(x, 3.22, 0.75), 12)
				b.box(Vector3(0.05, 0.7, 0.05), DARK, Vector3(x, 4.0, 0.75))
				b.box(Vector3(0.5, 0.28, 0.03), Color("eebc3c"), Vector3(x + 0.27, 4.2, 0.75))
				_window(root, b, Vector3(x, 1.6, 1.25))
	b.node(body)
	# Turned a little so two sides show. The campfire is round already.
	if kind in ["hut", "lodge", "mason", "store", "hall"]:
		for child in root.get_children():
			child.rotation.y = -0.22
			child.position = child.position.rotated(Vector3.UP, -0.22)
	return root

static func flowers(seed_value: int) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var root := Node3D.new()
	var b := Baker.new()
	var colors := [Color("f7f3e3"), Color("f2c14e"), Color("e06a8c"), Color("8fb4f0")]
	for i in 16:
		var p := Vector3(rng.randf_range(-0.75, 0.75), 0.14, rng.randf_range(-0.75, 0.75))
		b.box(Vector3(0.025, 0.14, 0.025), Color("4f8c3f"), p - Vector3(0, 0.07, 0))
		b.ball(0.075, colors[rng.randi() % 4], p, 0.6, 0.1, false, 6)
		b.ball(0.03, Color("f6a821"), p + Vector3(0, 0.04, 0), 1.0, 0.0, false, 4)
	b.node(root)
	return root

# ---------------------------------------------------------------- the valley floor
## Grass that changes shade across the valley and darkens under the surrounding forest.
static func ground(half: Vector2) -> MeshInstance3D:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.09
	var size := Vector2(96, 76)
	var nx := 96
	var nz := 76
	var shade := func(p: Vector2) -> Color:
		var color := GRASS.lerp(Color("8cb04a"), clampf(noise.get_noise_2d(p.x, p.y) * 1.6 + 0.35, 0.0, 1.0))
		color = color.lerp(Color("5d8a3c"), clampf(noise.get_noise_2d(p.x * 2.3 + 40.0, p.y * 2.3) * 1.8 - 0.25, 0.0, 0.7))
		var outside := maxf(absf(p.x) - half.x, absf(p.y) - half.y)
		return color.lerp(Color("41672f"), clampf((outside + 1.0) / 4.0, 0.0, 1.0))
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for z in nz:
		for x in nx:
			var a := Vector2(x, z) * size / Vector2(nx, nz) - size / 2
			var c := Vector2(x + 1, z + 1) * size / Vector2(nx, nz) - size / 2
			for p in [a, Vector2(c.x, a.y), c, a, c, Vector2(a.x, c.y)]:
				verts.append(Vector3(p.x, 0, p.y))
				normals.append(Vector3.UP)
				colors.append(shade.call(p))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = baked_material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Many copies of one small thing in a single draw call.
static func scatter(kind: String, places: PackedVector3Array, seed_value: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var b := Baker.new()
	if kind == "grass":
		for i in 5:
			var a := i * TAU / 5
			b.cone(0.045, 0.0, 0.26, Color("7fac45"), Vector3(cos(a) * 0.07, 0.12, sin(a) * 0.07), 3,
				Vector3(sin(a) * 0.4, 0, -cos(a) * 0.4), 0.3)
	elif kind == "flower":
		for p in [Vector3(0, 0.12, 0), Vector3(0.18, 0.09, 0.1), Vector3(-0.12, 0.08, 0.16)]:
			b.ball(0.065, Color.WHITE, p, 0.55, 0.05, false, 5)
	else:
		b.ball(0.11, STONE.lightened(0.1), Vector3(0, 0.03, 0), 0.6, 0.2, true, 5)
	var holder := Node3D.new()
	var mesh := b.node(holder).mesh
	holder.free()
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = places.size()
	var tints := [Color.WHITE, Color("ffd257"), Color("f08aa8"), Color("a9c6ff")]
	for i in places.size():
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.3))
		multi.set_instance_transform(i, Transform3D(basis, places[i]))
		multi.set_instance_color(i, tints[rng.randi() % 4] if kind == "flower" else Color.WHITE)
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	node.material_override = baked_material()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
