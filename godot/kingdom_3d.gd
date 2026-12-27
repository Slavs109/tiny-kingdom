extends Node
## Original articulated 3D render atlas. One transparent viewport preserves the
## canvas game's depth sorting, hit rectangles and save/simulation coordinates.
const GRID := 4
const CELL := 192
const SPAN := 3.4
const HIGH_INTERVAL := 1.0 / 15.0
const LOW_INTERVAL := 1.0 / 8.0
const GAIT_SECONDS := 1.12
const STANCE_FRACTION := 0.60
const SKIN := [Color("e4b58a"), Color("c68c62"), Color("986344"), Color("704734")]
const CLOTH := [Color("687b52"), Color("507486"), Color("9b6548"), Color("85748d")]
var viewport: SubViewport
var scene: Node3D
var camera: Camera3D
var tiles: Array[AtlasTexture] = []
var rigs: Array[Skeleton3D] = []
var clock := 0.0
var active := true:
	set(value):
		if active != value:
			active = value
			# Re-entering the town needs one fresh atlas even when motion is reduced.
			dirty = true
var low := false:
	set(value):
		if low != value:
			low = value
			dirty = true
var reduced := false:
	set(value):
		if reduced != value:
			reduced = value
			dirty = true
var motion_time := 0.0
var dirty := true
var mat := {}
var live := false

func _ready():
	# A dummy renderer is used by CI headless gameplay tests.
	live = DisplayServer.get_name() != "headless"
	if live: build()

func material(tone: Color, rough := 0.85) -> StandardMaterial3D:
	var key := str(tone)+str(rough)
	if mat.has(key): return mat[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = tone
	m.roughness = rough
	# A small shared, generated micro-normal adds grain without asset downloads.
	if not mat.has("normal"):
		var n := FastNoiseLite.new()
		n.frequency = 0.22
		# Generate this small image synchronously so short-lived tests and scenes
		# cannot leave a background texture-generation task running on exit.
		var normal := n.get_seamless_image(64,64)
		normal.bump_map_to_normal_map(0.4)
		mat["normal"] = ImageTexture.create_from_image(normal)
	m.normal_enabled = true
	m.normal_texture = mat["normal"]
	mat[key] = m
	return m

func mesh(parent: Node3D, shape: Mesh, at: Vector3, scale_: Vector3, color: Color, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = material(color)
	n.position = at
	n.scale = scale_
	n.rotation_degrees = rot
	parent.add_child(n)
	return n

func sphere(parent: Node3D, at: Vector3, size: Vector3, color: Color):
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 12
	s.rings = 6
	return mesh(parent,s,at,size,color)

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO):
	return mesh(parent,BoxMesh.new(),at,size,color,rot)

func cylinder(parent: Node3D, at: Vector3, size: Vector3, color: Color, taper := 0.85):
	var s := CylinderMesh.new()
	s.top_radius = 0.5*taper
	s.bottom_radius = 0.5
	s.height = 1.0
	s.radial_segments = 10
	return mesh(parent,s,at,size,color)

func bone(rig: Skeleton3D, name_: String, parent: int, at: Vector3) -> BoneAttachment3D:
	var i := rig.get_bone_count()
	rig.add_bone(name_)
	rig.set_bone_parent(i,parent)
	rig.set_bone_rest(i,Transform3D(Basis.IDENTITY,at))
	var a := BoneAttachment3D.new()
	a.bone_name = name_
	rig.add_child(a)
	return a

func human(root: Node3D, tone: int):
	var rig := Skeleton3D.new()
	root.add_child(rig)
	rigs.append(rig)
	var skin: Color = SKIN[tone]
	var cloth: Color = CLOTH[tone]
	var leather := Color("41332a")
	var pelvis := bone(rig,"pelvis",-1,Vector3(0,0.77,0))
	sphere(pelvis,Vector3(0,0.08,0),Vector3(0.55,0.42,0.40),cloth.darkened(0.22))
	var torso := bone(rig,"spine",0,Vector3(0,0.16,0))
	sphere(torso,Vector3(0,0.26,0),Vector3(0.67,0.72,0.43),cloth)
	cylinder(torso,Vector3(0,0.04,0),Vector3(0.58,0.10,0.43),leather)
	box(torso,Vector3(0,0.04,0.25),Vector3(0.14,0.12,0.05),Color("c6a063"))
	var head := bone(rig,"head",1,Vector3(0,0.62,0))
	sphere(head,Vector3(0,0.21,0),Vector3(0.62,0.66,0.56),skin)
	sphere(head,Vector3(0,0.41,-0.04),Vector3(0.65,0.35,0.57),Color("49332a").lightened(tone*0.06))
	for side in [-1,1]:
		sphere(head,Vector3(side*0.30,0.20,0),Vector3(0.12,0.19,0.15),skin)
		sphere(head,Vector3(side*0.105,0.24,0.256),Vector3(0.055,0.065,0.034),Color("292724"))
	sphere(head,Vector3(0,0.15,0.29),Vector3(0.12,0.12,0.13),skin.lightened(0.07))
	for side in [-1,1]:
		var arm := bone(rig,"arm_"+str(side),1,Vector3(side*0.32,0.45,0))
		var ai := rig.get_bone_count()-1
		sphere(arm,Vector3(side*0.025,-0.13,0),Vector3(0.24,0.32,0.25),cloth.lightened(0.08))
		var fore := bone(rig,"fore_"+str(side),ai,Vector3(0,-0.28,0))
		sphere(fore,Vector3(0,-0.13,0),Vector3(0.17,0.31,0.18),skin)
		sphere(fore,Vector3(0,-0.29,0),Vector3(0.19,0.19,0.19),skin)
		var leg := bone(rig,"leg_"+str(side),0,Vector3(side*0.145,-0.02,0))
		var li := rig.get_bone_count()-1
		sphere(leg,Vector3(0,-0.18,0),Vector3(0.26,0.42,0.28),Color("554b40"))
		var shin := bone(rig,"shin_"+str(side),li,Vector3(0,-0.34,0))
		sphere(shin,Vector3(0,-0.16,0),Vector3(0.22,0.34,0.23),leather)
		sphere(shin,Vector3(0,-0.30,0.09),Vector3(0.27,0.19,0.41),leather)
	rig.reset_bone_poses()

func tree(root: Node3D, pine: bool, color: Color):
	cylinder(root,Vector3(0,0.70,0),Vector3(0.30,1.4,0.30),Color("66503a"),0.55)
	if pine:
		for i in 4:
			var w := 1.65-i*0.31
			cylinder(root,Vector3(0,0.78+i*0.36,0),Vector3(w,0.78,w),color.lightened(i*0.035),0.06)
	else:
		for i in 8:
			var a := i*2.39996
			var radius := 0.48 if i<6 else 0.15
			sphere(root,Vector3(cos(a)*radius,1.40+(i%3)*0.24,sin(a)*radius),Vector3(0.95,1.02,0.95),color.lightened((i%3)*0.065))

func cottage(root: Node3D):
	var stone := Color("8b8574")
	var timber := Color("5c4533")
	var plaster := Color("d3bc91")
	box(root,Vector3(0,0.13,0),Vector3(1.86,0.26,1.43),stone)
	box(root,Vector3(0,0.68,0),Vector3(1.72,1.10,1.30),plaster)
	for x in [-0.79,0.79]:
		for z in [-0.66,0.66]:
			box(root,Vector3(x,0.70,z),Vector3(0.13,1.13,0.13),timber)
	for y in [0.29,1.13]:
		box(root,Vector3(0,y,0.67),Vector3(1.76,0.11,0.10),timber)
	box(root,Vector3(0,0.55,0.69),Vector3(0.41,0.72,0.10),timber)
	for x in [-0.58,0.58]:
		box(root,Vector3(x,0.78,0.69),Vector3(0.30,0.34,0.10),timber)
		box(root,Vector3(x,0.78,0.75),Vector3(0.21,0.25,0.03),Color("738487"))
	for side in [-1,1]:
		for i in 8:
			box(root,Vector3(side*0.48,1.42,-0.73+i*0.21),Vector3(1.24,0.14,0.24),Color("82724e").lightened(i%3*0.035),Vector3(0,0,-side*32))
	box(root,Vector3(0.61,1.60,-0.26),Vector3(0.28,0.83,0.31),stone)

func build():
	viewport = SubViewport.new()
	viewport.size = Vector2i.ONE*CELL*GRID
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(viewport)
	scene = Node3D.new()
	viewport.add_child(scene)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b7c8cf")
	env.environment.ambient_light_energy = 0.55
	scene.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48,-35,0)
	sun.light_color = Color("ffe0b2")
	sun.light_energy = 1.35
	scene.add_child(sun)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = SPAN*GRID
	camera.position = Vector3(0,10,17)
	scene.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	var basis := camera.global_basis
	for i in GRID*GRID:
		var root := Node3D.new()
		scene.add_child(root)
		root.position = basis.x*(float(i%GRID)-1.5)*SPAN+basis.y*(1.5-floorf(float(i)/GRID))*SPAN-basis.y*0.88
		if i<8: human(root,i%4)
		elif i==8: tree(root,false,Color("52693c"))
		elif i==9: tree(root,true,Color("425c43"))
		elif i==10: tree(root,false,Color("b58343"))
		elif i==11: tree(root,false,Color("74864b"))
		elif i==12:
			for j in 5:
				sphere(root,Vector3(cos(j*2.4)*0.36,0.25,sin(j*2.4)*0.36),Vector3(0.62,0.65,0.60),Color("718052").lightened(j*0.025))
		elif i==13:
			for j in 4:
				sphere(root,Vector3(cos(j*2.4)*0.38,0.22,sin(j*2.4)*0.38),Vector3(0.66,0.52,0.65),Color("8e897b").darkened(j*0.035))
		elif i==14: cottage(root)
		else:
			for j in 14:
				var angle := j*2.4
				box(root,Vector3(cos(angle)*0.35,0.18,sin(angle)*0.35),Vector3(0.055,0.42+j%3*0.09,0.045),Color("78854c").lightened(j%4*0.04),Vector3(0,0,sin(angle)*24))
		var tile := AtlasTexture.new()
		tile.atlas = viewport.get_texture()
		tile.region = Rect2(i%GRID*CELL,floori(float(i)/GRID)*CELL,CELL,CELL)
		tile.filter_clip = true
		tiles.append(tile)
	dirty = true

## Loopable stylized gait: a longer loaded stance, then a shorter lifted
## recovery. Keeping the phase in seconds makes it independent of frame rate.
## Angles are local radians (thigh, knee flexion, opposite arm swing).
static func gait_pose(seconds: float, side: int, variation: int) -> Vector3:
	var phase := fposmod(seconds / GAIT_SECONDS + (0.5 if side > 0 else 0.0) + variation * 0.125, 1.0)
	var thigh: float
	var knee: float
	if phase < STANCE_FRACTION:
		var progress := phase / STANCE_FRACTION
		thigh = lerpf(-0.44, 0.38, smoothstep(0.0, 1.0, progress))
		knee = 0.10 + 0.08 * sin(PI * progress)
	else:
		var progress := (phase - STANCE_FRACTION) / (1.0 - STANCE_FRACTION)
		thigh = lerpf(0.38, -0.44, smoothstep(0.0, 1.0, progress))
		knee = 0.10 + 0.58 * sin(PI * progress)
	return Vector3(thigh, knee, -thigh * 0.65)

func _process(dt: float):
	advance_atlas(dt)

## Request at most one render per quality interval. Offscreen and reduced-motion
## atlases retain a static cached texture instead of updating every interval.
## The return value enables deterministic regression tests without a GPU.
func advance_atlas(dt: float) -> bool:
	if not viewport or not active:
		return false
	var delta := maxf(dt, 0.0)
	if not reduced:
		motion_time = fposmod(motion_time + delta, GAIT_SECONDS)
	clock += delta
	var interval := LOW_INTERVAL if low else HIGH_INTERVAL
	if not dirty and (reduced or clock + 0.000001 < interval):
		return false
	for i in rigs.size():
		var rig := rigs[i]
		for side in [-1,1]:
			var pose := Vector3.ZERO if reduced or i < 4 else gait_pose(motion_time, side, i - 4)
			rig.set_bone_pose_rotation(rig.find_bone("arm_"+str(side)),Quaternion(Vector3.RIGHT,pose.z))
			rig.set_bone_pose_rotation(rig.find_bone("leg_"+str(side)),Quaternion(Vector3.RIGHT,pose.x))
			rig.set_bone_pose_rotation(rig.find_bone("shin_"+str(side)),Quaternion(Vector3.RIGHT,pose.y))
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Keep fractional interval remainder at non-divisible frame rates. Large
	# deltas never dispatch multiple renders or change the simulation clock.
	clock = 0.0 if dirty else maxf(0.0, clock - interval * floorf((clock + 0.000001) / interval))
	dirty = false
	return true

func figure(skin: int, pose: String) -> Texture2D:
	if not live or not active or tiles.size()!=16: return null
	if pose not in ["Idle","Walking","Running","Listening"]: return null
	return tiles[clampi(skin,0,3)+(4 if pose in ["Walking","Running"] else 0)]

func prop(kind: String) -> Texture2D:
	if not live or not active or tiles.size()!=16: return null
	var i: int = {"oak":8,"pine":9,"autumn":10,"apple":11,"bush":12,"rocks":13,"House":14,"grass":15}.get(kind,-1)
	return tiles[i] if i>=0 else null
