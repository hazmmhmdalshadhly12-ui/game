# Probe character orientation + material colors, to decide the rig container fix.
extends SceneTree


func _initialize() -> void:
	var path := OS.get_environment("PROBE_PATH")
	if path.is_empty():
		path = "res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx"
	var scene: PackedScene = load(path)
	var inst := scene.instantiate()
	root.add_child(inst)  # need to be in tree for global transforms

	var sk := inst.find_child("Skeleton3D", true, false) as Skeleton3D
	if sk:
		print("SKELETON global_position=", sk.global_position, " global_basis=")
		print(sk.global_transform.basis)
		for b in [0, 1, 6, 7, 50]:
			if b < sk.get_bone_count():
				print("  bone[%d] '%s' global_pos=%s" % [b, sk.get_bone_name(b),
					sk.get_bone_global_pose(b).origin])
	# Mesh AABBs (in local space, then parented under skeleton?)
	for mi in _find_meshes(inst):
		var aabb: AABB = mi.get_aabb()
		print("MESH '%s' pos=%s aabb.size=%s skeleton_path=%s" % [
			mi.name, mi.position, aabb.size, mi.skeleton])

	# Material colors
	var seen := {}
	for mi in _find_meshes(inst):
		var m: Mesh = mi.mesh
		if m == null:
			continue
		for s in m.get_surface_count():
			var mat: Material = mi.get_active_material(s)
			if mat and not seen.has(mat.resource_name):
				seen[mat.resource_name] = true
				var line := "MAT '%s' class=%s" % [mat.resource_name, mat.get_class()]
				if mat is StandardMaterial3D:
					line += " albedo=%s tex=%s" % [mat.albedo_color, mat.albedo_texture]
				if mat is BaseMaterial3D:
					line += " rough=%.2f metallic=%.2f" % [mat.roughness, mat.metallic]
				print(line)
	inst.free()
	quit(0)


func _find_meshes(node: Node) -> Array:
	var out := []
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		out.append_array(_find_meshes(c))
	return out
