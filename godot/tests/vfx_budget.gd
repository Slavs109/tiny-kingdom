extends SceneTree
## Regression coverage for the actual canvas emission path and its reusable budget.
const VFX=preload("res://vfx_budget.gd")
var total:=0
var bad:=0

func check(ok:bool, what:String):
	total+=1
	if not ok:
		bad+=1
		print("FAILED ",what)

func particle(kind:String, number:=0) -> Array:
	return [Vector2(number,0),Vector2.ZERO,1.0,1.0,kind,8.0,0.0]

func _init():
	for low in [false,true]:
		var bits:Array=[]
		var cap:=VFX.capacity(low)
		var reserve:=VFX.LOW_RESERVE if low else VFX.HIGH_RESERVE
		for i in cap*3: VFX.push(bits,particle("dust",i),low)
		check(bits.size()==cap-reserve,"Decorative emissions leave room for important cues")
		for i in reserve: check(VFX.push(bits,particle("ring",i),low),"Critical cue admitted")
		check(bits.size()==cap,"Every reserved slot can be used")
		check(not VFX.push(bits,particle("smoke"),low),"Decorations cannot evict critical cues")
		for i in cap*3:
			check(VFX.push(bits,particle("fx:lightning",i),low),"New spell always admitted")
			check(bits.size()==cap,"Hard capacity enforced under critical storm")
		check(bits.all(func(p): return VFX.essential(p[4])),"Decorations evicted before cues")
		check(bits.back()[0]==Vector2(cap*3-1,0),"Most recent feedback survives")
	var stage=preload("res://theatre.gd").new()
	check(stage.spatial==null,"An unattached stage does not allocate the 3D renderer")
	for i in 500: stage.bit(Vector2.ZERO,Vector2.ZERO,1.0,"dust")
	for i in 40: stage.add_bit(particle("ring",i))
	stage.low=true
	check(stage.bits.size()==VFX.LOW_CAP,"Switching to light graphics trims existing particles")
	check(stage.bits.filter(func(p): return p[4]=="ring").size()==40,"Graphics downgrade protects existing rings")
	stage.bits.clear()
	for kind in ["ring","wave","flash","fx:lightning"]:
		stage.add_bit(particle(kind))
	stage.drift(0.2)
	stage.drift(0.2)
	check(stage.bits.all(func(p): return p[0]==Vector2.ZERO),"Impact cues stay anchored at the target")
	stage.drift(0.7)
	check(stage.bits.is_empty(),"Expired cues are released")
	stage.free()
	# Catch future bypasses of the single admission method in world/canvas sources.
	for path in ["res://world.gd","res://theatre.gd"]:
		check(not FileAccess.get_file_as_string(path).contains("bits.append("),"No direct particle append in "+path)
	print("VFX budget: %d checks, %d failures"%[total,bad])
	quit(1 if bad else 0)
