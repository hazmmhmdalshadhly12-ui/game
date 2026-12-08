# Print animation track paths to plan the retarget/copy strategy.
extends SceneTree


func _initialize() -> void:
	for p in ["res://assets/characters/edmund/tls_anm_001_idle_v001.fbx",
			"res://assets/characters/edmund/tls_anm_002_walk_v001.fbx"]:
		print("\n=== ", p, " ===")
		var scene: PackedScene = load(p)
		var inst := scene.instantiate()
		var ap := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if ap == null:
			print("  no AnimationPlayer")
			continue
		for a in ap.get_animation_list():
			var anim := ap.get_animation(a)
			print("  ANIM '", a, "' len=", anim.length, " step=", anim.step, " loop=", anim.loop_mode)
			for t in anim.get_track_count():
				print("    track[%d] type=%d path=%s" % [t, anim.track_get_type(t), anim.track_get_path(t)])
		inst.free()
	quit(0)
