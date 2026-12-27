class_name Villager
extends Node3D
## One chibi citizen: model, shared animations, tool in hand, name and selection ring.

const LOOKS := ["base_villager", "base_peasant", "farmer", "builder", "lumberjack", "miner", "base_elder", "base_princess", "baker"]
const CLIPS := ["idle", "run_fwd", "carry_basket_walk", "chop_tree", "mine_overhead", "harvest_pick", "till_hoe", "hammer_bench", "wave"]
const TOOLS := {"wood": "axe", "stone": "pickaxe", "farm": "hoe", "build": "hammer", "food": "basket_hand"}

static var _library: AnimationLibrary

var player: AnimationPlayer
var ring: MeshInstance3D
var tag: Label3D
var _skeleton: Skeleton3D
var _holder: BoneAttachment3D
var _tool := ""
var _clip := ""

static func library() -> AnimationLibrary:
	if _library == null:
		var scene: Node = load("res://art/animations.glb").instantiate()
		var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		_library = AnimationLibrary.new()
		for clip in CLIPS:
			var anim: Animation = source.get_animation(clip).duplicate()
			anim.loop_mode = Animation.LOOP_LINEAR
			_library.add_animation(clip, anim)
		scene.free()
	return _library

func setup(look: int, person_name: String) -> void:
	var model: Node3D = load("res://art/citizens/%s.glb" % LOOKS[look % LOOKS.size()]).instantiate()
	add_child(model)
	for old in model.find_children("*", "AnimationPlayer", true, false):
		old.get_parent().remove_child(old)
		old.free()
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	player = AnimationPlayer.new()
	model.add_child(player)
	player.add_animation_library("", library())
	ring = Art.cone(self, 0.65, 0.65, 0.04, Color(1.0, 0.85, 0.25, 0.75), Vector3(0, 0.05, 0), 20)
	ring.visible = false
	tag = Label3D.new()
	tag.text = person_name
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	tag.fixed_size = false
	tag.pixel_size = 0.0075
	tag.font_size = 38
	tag.outline_size = 12
	tag.modulate = Color("fff4d8")
	tag.outline_modulate = Color(0.16, 0.1, 0.06, 0.9)
	tag.position.y = 2.3
	add_child(tag)
	play("idle")

func play(clip: String, speed := 1.0) -> void:
	player.speed_scale = speed
	if clip != _clip:
		_clip = clip
		player.play(clip, 0.2)

func hold(job: String) -> void:
	var item: String = TOOLS.get(job, "")
	if item == _tool:
		return
	_tool = item
	if _holder:
		_holder.queue_free()
		_holder = null
	if item == "":
		return
	var bone := _skeleton.find_bone("socket_hand.R")
	if bone < 0:
		return
	_holder = BoneAttachment3D.new()
	_holder.bone_name = "socket_hand.R"
	_skeleton.add_child(_holder)
	var node: Node3D = load("res://art/items/%s.glb" % item).instantiate()
	node.transform = Transform3D(_skeleton.get_bone_global_rest(bone).basis.inverse(), Vector3.ZERO)
	_holder.add_child(node)
