# Probe bone rotation axes: applies +0.3 rad around each local axis of key bones
# and prints the world-space delta of the bone tip, to map animation axes.
extends SceneTree


func _initialize() -> void:
	var scene: PackedScene = load("res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx")
	var inst: Node3D = scene.instantiate()
	# Manual world transform (node not in tree in a SceneTree script):
	# world = inst_xf * rig_xf(-90°X) * sk_xf(identity) * bone_global_pose
	var rig := inst.find_child("TLS_Rig_Human_Edmund", true, false) as Node3D
	rig.rotation.x = -PI / 2.0
	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	var sk_xf: Transform3D = rig.transform * sk.transform

	var probes := {
		"thigh.R": "shin.R", "shin.R": "foot.R", "foot.R": "toe.R",
		"upper_arm.R": "forearm.R", "forearm.R": "hand.R",
		"spine02": "chest", "chest": "neck", "head": "eye.L", "pelvis": "spine01",
		"clavicle.R": "upper_arm.R", "hand.R": "index_1.R", "toe.R": null,
	}
	for bname in probes:
		var bi := sk.find_bone(bname)
		if bi < 0:
			continue
		var rest := sk.get_bone_rest(bi)
		var tip_name: Variant = probes[bname]
		var tip_i := -1
		if tip_name != null:
			tip_i = sk.find_bone(String(tip_name))
		var before := sk.get_bone_global_pose(tip_i if tip_i >= 0 else bi)
		for axis in [Vector3(1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, 1)]:
			sk.reset_bone_poses()
			var delta := Quaternion(axis, 0.3)
			sk.set_bone_pose_rotation(bi, rest.basis.get_rotation_quaternion() * delta)
			sk.force_update_all_bone_transforms()
			var after := sk.get_bone_global_pose(tip_i if tip_i >= 0 else bi)
			var w_before: Vector3 = (sk_xf * before).origin
			var w_after: Vector3 = (sk_xf * after).origin
			var d := w_after - w_before
			print("  %s rot +0.3 around local %s -> tip world delta = %s" % [bname, axis, d])
		sk.reset_bone_poses()

	# face direction: eye.L vs eye.R x-offset, and nose guess (between eyes forward)
	var el := sk.find_bone("eye.L")
	var er := sk.find_bone("eye.R")
	var el_w: Vector3 = (sk_xf * sk.get_bone_global_pose(el)).origin
	var er_w: Vector3 = (sk_xf * sk.get_bone_global_pose(er)).origin
	print("\neye.L world=", el_w, " eye.R world=", er_w)
	print("(delta x sign tells left/right; face forward = body +Z or -Z, see anim probes)")
	inst.free()
	quit(0)
