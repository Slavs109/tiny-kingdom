extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var atlas = preload("res://kingdom_3d.gd").new()
	root.add_child(atlas)
	if not atlas.viewport: atlas.build()
	atlas.live = true
	await process_frame
	assert(atlas.tiles.size()==16)
	assert(atlas.rigs.size()==8)
	for rig in atlas.rigs:
		assert(rig.get_bone_count()==11)
		assert(rig.find_bone("shin_1")>=0)
	for skin in range(4):
		assert(atlas.figure(skin,"Idle")!=null)
		assert(atlas.figure(skin,"Running")!=atlas.figure(skin,"Idle"))
	assert(atlas.figure(0,"Working")==null)
	assert(atlas.prop("oak")!=null)
	assert(atlas.prop("Castle")==null)
	atlas.active=false
	assert(atlas.prop("oak")==null)
	atlas.queue_free()
	await process_frame
	print("3D atlas: geometry, skeleton, frame selection, fallback and disable passed")
	quit()
