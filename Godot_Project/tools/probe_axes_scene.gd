# In-tree probe: bone rotation axes (scene version — skeleton pose system needs
# the node inside the SceneTree for set_bone_pose_rotation to take effect).
# Run: godot46 --headless --path Godot_Project res://tools/probe_axes_scene.tscn
extends Node3D


func _ready() -> void:
	var scene: PackedScene = load("res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx")
	var inst: Node3D = scene.instantiate()
	add_child(inst)
	var rig := inst.find_child("TLS_Rig_Human_Edmund", true, false) as Node3D
	rig.rotation.x = -PI / 2.0
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D

	var probes := {
		"thigh.R": "shin.R", "shin.R": "foot.R", "foot.R": "toe.R",
		"upper_arm.R": "forearm.R", "forearm.R": "hand.R",
		"spine02": "chest", "chest": "neck", "head": "eye.L", "pelvis": "spine01",
		"clavicle.R": "upper_arm.R", "hand.R": "index_1.R", "toe.R": null,
		"spine01": "spine02", "neck": "head",
	}
	for bname: String in probes:
		var bi := sk.find_bone(bname)
		if bi < 0:
			continue
		var rest := sk.get_bone_rest(bi)
		var tip_name: Variant = probes[bname]
		var tip_i := -1
		if tip_name != null:
			tip_i = sk.find_bone(String(tip_name))
		var tip := tip_i if tip_i >= 0 else bi
		var before := sk.get_bone_global_pose(tip)
		for axis: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
			sk.reset_bone_poses()
			sk.set_bone_pose_rotation(bi, rest.basis.get_rotation_quaternion() * Quaternion(axis, 0.3))
			var after := sk.get_bone_global_pose(tip)
			var d: Vector3 = after.origin - before.origin
			print("  %s +0.3rad local %s -> child '%s' LOCAL delta = %s" % [bname, axis, sk.get_bone_name(tip), d])
		sk.reset_bone_poses()
	# sanity: pelvis height in world (should be ~0.92 after the -90°X fix)
	var pelvis := sk.find_bone("pelvis")
	var pelvis_w := (sk.global_transform * sk.get_bone_global_pose(pelvis)).origin
	print("pelvis world height = %.3f (expect ~0.92)" % pelvis_w.y)
	get_tree().quit(0)
