# SpringArm direction probe: where does the child camera land?
extends SceneTree

var _frames := 0


func _initialize() -> void:
	var rig := Node3D.new()
	rig.name = "ProbeRig"
	root.add_child(rig)
	var arm := SpringArm3D.new()
	arm.spring_length = 3.0
	rig.add_child(arm)
	var cam := Camera3D.new()
	arm.add_child(cam)


func _physics_process(_d: float) -> bool:
	_frames += 1
	if _frames >= 5:
		var arm := root.get_node("ProbeRig").get_child(0) as SpringArm3D
		var cam := arm.get_child(0) as Camera3D
		print("arm hit_length=", arm.get_hit_length())
		print("camera pos in arm space: ", cam.position)
		var cam_node := arm.get_child(0) as Node3D
		var rig := root.get_node("ProbeRig") as Node3D
		print("camera global pos relative to rig: ",
				cam_node.global_position - rig.global_position)
		var cam_xf := arm.global_transform * cam.transform
		print("camera forward dir (world): ", (cam_xf.basis * Vector3(0, 0, -1)))
		quit(0)
	return false
