# Resolves the character's facing direction INSIDE skeleton space using
# anatomical evidence: foot->toe and hand->finger deltas point forward.
# Run: godot46 --headless --path Godot_Project res://tools/probe_facing_scene.tscn
extends Node3D


func _ready() -> void:
	var scene: PackedScene = load("res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx")
	var inst: Node3D = scene.instantiate()
	add_child(inst)
	var rig := inst.find_child("TLS_Rig_Human_Edmund", true, false) as Node3D
	rig.rotation.x = -PI / 2.0
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D

	var foot_r := sk.find_bone("foot.R")
	var toe_r := sk.find_bone("toe.R")
	var d_toe: Vector3 = sk.get_bone_rest(toe_r).origin - sk.get_bone_rest(foot_r).origin
	print("foot.R -> toe.R delta (skeleton space) = ", d_toe, "  => forward is sign of Y: ", d_toe.y)

	var foot_l := sk.find_bone("foot.L")
	var toe_l := sk.find_bone("toe.L")
	var d_toe_l: Vector3 = sk.get_bone_rest(toe_l).origin - sk.get_bone_rest(foot_l).origin
	print("foot.L -> toe.L delta = ", d_toe_l)

	var hand_r := sk.find_bone("hand.R")
	var idx_r := sk.find_bone("index_1.R")
	var d_hand: Vector3 = sk.get_bone_rest(idx_r).origin - sk.get_bone_rest(hand_r).origin
	print("hand.R -> index_1.R delta = ", d_hand, " (fingers extend forward-ish)")

	var thigh_r := sk.find_bone("thigh.R")
	var thigh_l := sk.find_bone("thigh.L")
	var pelvis := sk.find_bone("pelvis")
	print("thigh.R origin = ", sk.get_bone_rest(thigh_r).origin, " (x offset from pelvis)")
	print("thigh.L origin = ", sk.get_bone_rest(thigh_l).origin)
	print("pelvis origin  = ", sk.get_bone_rest(pelvis).origin)

	var el := sk.find_bone("eye.L")
	var er := sk.find_bone("eye.R")
	print("eye.L rest origin = ", sk.get_bone_rest(el).origin)
	print("eye.R rest origin = ", sk.get_bone_rest(er).origin)

	# World-space sanity after the -90X container fix:
	var pelvis_w := (sk.global_transform * sk.get_bone_global_pose(pelvis)).origin
	var toe_w := (sk.global_transform * sk.get_bone_global_pose(toe_r)).origin
	print("\nworld: pelvis=", pelvis_w, " toe.R=", toe_w)
	get_tree().quit(0)
