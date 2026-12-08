# Probe rest pose rotations + FBX animation pose coverage (what actually moves).
extends SceneTree


func _initialize() -> void:
	var scene: PackedScene = load("res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx")
	var inst: Node3D = scene.instantiate()
	root.add_child(inst)
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D

	print("== REST POSE (skeleton rest) rotations (deg euler) ==")
	for bname in ["upper_arm.L", "upper_arm.R", "forearm.L", "thigh.R", "shin.R", "spine01", "chest", "head", "pelvis"]:
		var i := sk.find_bone(bname)
		if i >= 0:
			var q := sk.get_bone_rest(i).basis.get_rotation_quaternion()
			var e := q.get_euler() * 180.0 / PI
			print("  %s euler=%s" % [bname, e])

	print("\n== REST bone directions (local axes) ==")
	for bname in ["upper_arm.L", "thigh.R", "spine01"]:
		var i := sk.find_bone(bname)
		if i >= 0:
			var rest := sk.get_bone_rest(i)
			print("  %s origin=%s basis.y=%s" % [bname, rest.origin, rest.basis.y])

	inst.free()

	# Animation coverage: which bones and how much they move
	for path in ["res://assets/characters/edmund/tls_anm_001_idle_v001.fbx",
			"res://assets/characters/edmund/tls_anm_002_walk_v001.fbx"]:
		print("\n== ANIM COVERAGE ", path.get_file(), " ==")
		var a_scene: PackedScene = load(path)
		var a_inst := a_scene.instantiate()
		var ap := a_inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var anim_name := ""
		for a in ap.get_animation_list():
			if ap.get_animation(a).length > 1.0:
				anim_name = a
		var anim := ap.get_animation(anim_name)
		print("anim='", anim_name, "' len=", anim.length)
		for t in anim.get_track_count():
			var tp := anim.track_get_path(t)
			var ttype := anim.track_get_type(t)
			var keys := anim.track_get_key_count(t)
			# sample first and mid value
			var info := "  track[%d] type=%d path=%s keys=%d" % [t, ttype, tp, keys]
			if keys > 0:
				var v0: Variant = anim.track_get_key_value(t, 0)
				var vm: Variant = anim.track_get_key_value(t, keys / 2)
				if v0 is Quaternion:
					var q0: Quaternion = v0
					var qm: Quaternion = vm
					info += " q0=%s qmid=%s |delta|=%.3frad" % [q0.get_euler(), qm.get_euler(), q0.angle_to(qm)]
				elif v0 is Vector3:
					info += " v0=%s vmid=%s" % [v0, vm]
			print(info)
		a_inst.free()
	quit(0)
