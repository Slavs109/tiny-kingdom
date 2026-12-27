extends SceneTree

func _initialize():
	call_deferred("run")

func run():
	var atlas = preload("res://kingdom_3d.gd").new()
	root.add_child(atlas)
	if not atlas.viewport: atlas.build()
	atlas.live = true
	atlas.set_process(false)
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
	# Gait remains finite, bounded and continuous, with opposite sides and
	# per-tone phase offsets. A sampled stance/swing has more recovery flexion.
	var script = atlas.get_script()
	for frame in range(121):
		var t: float = float(frame) * atlas.GAIT_SECONDS / 120.0
		for side in [-1, 1]:
			var pose: Vector3 = script.gait_pose(t,side,0)
			assert(pose.is_finite())
			assert(pose.x >= -0.441 and pose.x <= 0.381)
			assert(pose.y >= 0.099 and pose.y <= 0.681)
			assert(absf(pose.z + pose.x * 0.65) < 0.001)
			assert(pose.distance_to(script.gait_pose(t + atlas.GAIT_SECONDS,side,0)) < 0.001)
	assert(script.gait_pose(atlas.GAIT_SECONDS * 0.8,-1,0).y > script.gait_pose(atlas.GAIT_SECONDS * 0.3,-1,0).y)
	assert(script.gait_pose(0.2,-1,0) != script.gait_pose(0.2,1,0))
	assert(script.gait_pose(0.2,-1,0) != script.gait_pose(0.2,-1,1))
	# Count actual update requests at fixed simulated frame rates and verify
	# phase equivalence, independent of device rendering speed.
	for quality in [false,true]:
		var reference := -1.0
		for fps in [30,60,120]:
			atlas.low = quality
			atlas.clock = 0.0
			atlas.motion_time = 0.0
			atlas.dirty = true
			assert(atlas.advance_atlas(0.0))
			var renders := 0
			for frame in fps * 2:
				if atlas.advance_atlas(1.0 / fps):
					renders += 1
			assert(renders == (16 if quality else 30))
			if reference < 0.0:
				reference = atlas.motion_time
			assert(absf(reference - atlas.motion_time) < 0.00001)
	# Reduced motion requests exactly one neutral frame and then remains
	# static; repeated assignments cannot dirty it, even when the town draws.
	atlas.reduced = true
	assert(atlas.advance_atlas(0.0))
	var frozen: float = atlas.motion_time
	for i in 120:
		atlas.reduced = true
		atlas.low = true
		atlas.active = true
		assert(not atlas.advance_atlas(1.0/60.0))
	assert(is_equal_approx(atlas.motion_time,frozen))
	var rig: Skeleton3D = atlas.rigs[4]
	assert(rig.get_bone_pose_rotation(rig.find_bone("leg_1")).is_equal_approx(Quaternion.IDENTITY))
	atlas.active=false
	assert(atlas.prop("oak")==null)
	assert(not atlas.advance_atlas(2.0))
	atlas.active=true
	assert(atlas.advance_atlas(0.0))
	assert(not atlas.advance_atlas(2.0))
	atlas.reduced=false
	assert(atlas.advance_atlas(0.0))
	assert(atlas.advance_atlas(0.13))
	print("3D atlas motion: deterministic gait, 15/8 Hz budget at 30/60/120 FPS, static reduced motion and offscreen cache passed")
	atlas.queue_free()
	await process_frame
	print("3D atlas: geometry, skeleton, frame selection, fallback and disable passed")
	quit()
