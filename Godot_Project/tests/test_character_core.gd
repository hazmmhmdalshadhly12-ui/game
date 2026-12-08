# Character core smoke test (headless):
#   godot46 --headless --path Godot_Project res://tests/test_character_core.tscn
# Verifies: rig assembly, skeleton, outfit merge, animation library,
# playback of every animation, and bone pose sanity (feet below pelvis etc.)
extends Node3D

var failures := 0


func _ready() -> void:
	print("TLS-CHR-TEST: begin")
	var rig_result: Dictionary = EdmundRig.build($Visual)
	if rig_result.is_empty():
		print("TLS-CHR-TEST FAIL: rig build failed")
		_finish()
		return
	var rig: Node3D = rig_result.rig
	var sk: Skeleton3D = rig_result.skeleton

	_check("skeleton exists", sk != null)
	if sk:
		_check("bone count == 65", sk.get_bone_count() == 65)
		var head := sk.find_bone("head")
		var head_h := (sk.global_transform * sk.get_bone_global_pose(head)).origin.y
		_check("head height ~1.53m (got %.2f)" % head_h, absf(head_h - 1.535) < 0.15)

	var mesh_count := _count_meshes(rig)
	_check("meshes merged (12 expected, got %d)" % mesh_count, mesh_count == 12)

	# animation library
	var ap := AnimationPlayer.new()
	add_child(ap)
	ap.root_node = NodePath("../Visual")
	var lib: AnimationLibrary = EdmundAnimBuilder.build_library(sk)
	var lib_name := "edmund"
	ap.add_animation_library(lib_name, lib)
	var expected := ["idle", "walk", "run", "turn_left", "turn_right",
			"start_step", "stop_settle", "interact", "inspect", "read"]
	for a in expected:
		var has := ap.has_animation(lib_name + "/" + a)
		_check("anim '%s' exists" % a, has)
		if has:
			var anim := ap.get_animation(lib_name + "/" + a)
			_check("anim '%s' has tracks" % a, anim.get_track_count() >= 4)

	# playback smoke test: play each anim a few frames, verify it keeps playing
	for a in expected:
		ap.play(lib_name + "/" + a, 0.0)
		for i in 3:
			await get_tree().process_frame
		_check("playing '%s' (got '%s')" % [a, ap.current_animation],
				ap.current_animation.ends_with(a))
	var thigh_r := sk.find_bone("thigh.R")
	ap.play(lib_name + "/walk", 0.0)
	ap.advance(0.125)
	var pose_q := sk.get_bone_pose_rotation(thigh_r)
	var rest_q := sk.get_bone_rest(thigh_r).basis.get_rotation_quaternion()
	_check("walk anim moves thigh.R (delta %.3f rad)" % rest_q.angle_to(pose_q),
			rest_q.angle_to(pose_q) > 0.1)

	# feet below pelvis sanity (upright rig)
	var pelvis_h := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("pelvis"))).origin.y
	var foot_h := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("foot.R"))).origin.y
	_check("foot below pelvis (%.2f < %.2f)" % [foot_h, pelvis_h], foot_h < pelvis_h)

	_finish()


func _check(label: String, ok: bool) -> void:
	if ok:
		print("TLS-CHR-TEST ok: ", label)
	else:
		print("TLS-CHR-TEST FAIL: ", label)
		failures += 1


func _count_meshes(node: Node) -> int:
	var n := 0
	if node is MeshInstance3D:
		n += 1
	for c in node.get_children():
		n += _count_meshes(c)
	return n


func _finish() -> void:
	print("TLS-CHR-TEST result=%s" % ("PASS" if failures == 0 else "FAIL(%d)" % failures))
	get_tree().quit(0 if failures == 0 else 1)
