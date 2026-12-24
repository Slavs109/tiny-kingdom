extends Node
var levels:={"Music":0.65,"Effects":0.75,"Ambience":0.6}
var tracks: Array[AudioStreamPlayer]=[]
var pool: Array[AudioStreamPlayer]=[]
var bed: AudioStreamPlayer
var side:=0
var current:=""
var environment:=""
var next:=0
var assets:={}

func _ready():
	for i in 11:
		var voice:=AudioStreamPlayer.new()
		add_child(voice)
		if i<2:
			tracks.append(voice)
		elif i==2:
			bed=voice
		else:
			pool.append(voice)

func sample(key:String):
	if not assets.has(key):
		assets[key]=load("res://audio/"+key+".ogg")
	return assets[key]

func scene(music:String, ambient:String):
	if DisplayServer.get_name()=="headless":
		return
	if music!=current:
		current=music
		side=1-side
		tracks[side].stream=sample("music_"+music)
		tracks[side].volume_linear=0
		tracks[side].play()
	if ambient!=environment:
		environment=ambient
		bed.stream=sample("amb_"+ambient)
		bed.play()

func _process(dt):
	bed.volume_linear=levels.Ambience*0.55
	for i in 2:
		var v:=tracks[i]
		v.volume_linear=move_toward(v.volume_linear,levels.Music*0.74 if side==i else 0,dt*0.6)
		if side!=i and v.volume_linear<0.001 and v.playing:
			v.stop()

func cue(key:String, loud:=1.0, pitch:=1.0):
	if DisplayServer.get_name()=="headless":
		return
	if not key or levels.Effects<=0:
		return
	var v:=pool[next]
	next=(next+1)%pool.size()
	v.stream=sample(("sting_" if key in ["victory","defeat"] else "sfx_")+key)
	v.volume_linear=levels.Effects*loud
	v.pitch_scale=pitch*(randf_range(0.88,1.13) if key.begins_with("step") else randf_range(0.96,1.04))
	v.play()

func shutdown():
	for player in tracks+pool+[bed]:
		player.stop()
		player.stream=null
	assets.clear()

func _exit_tree():
	shutdown()
