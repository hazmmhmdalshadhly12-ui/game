# FBX import inspector — prints skeleton bones, meshes, materials, animations
# for the Edmund character assets. Run headless:
#   godot46 --headless --path Godot_Project --script tools/inspect_fbx.gd
extends SceneTree


func _initialize() -> void:
	var paths := [
		"res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx",
		"res://assets/characters/edmund/tls_chr_030_edmund_outfit_v001.fbx",
		"res://assets/characters/edmund/tls_anm_001_idle_v001.fbx",
		"res://assets/characters/edmund/tls_anm_002_walk_v001.fbx",
	]
	for p in paths:
		print("\n=== ", p, " ===")
		if not ResourceLoader.exists(p):
			print("  MISSING / NOT IMPORTED")
			continue
		var scene: PackedScene = load(p)
		if scene == null:
			print("  load() returned null")
			continue
		var inst := scene.instantiate()
		_dump(inst, 1)
		inst.free()
	print("\nINSPECT-DONE")
	quit(0)


func _dump(node: Node, depth: int) -> void:
	var ind := "  ".repeat(depth)
	var info := "%s%s (%s)" % [ind, node.name, node.get_class()]
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		var mm := mi.mesh
		var tris := 0
		var surf_count := 0
		if mm:
			surf_count = mm.get_surface_count()
			for s in surf_count:
				var idx: Variant = mm.surface_get_arrays(s)[Mesh.ARRAY_INDEX]
				if idx is PackedInt32Array:
					tris += (idx as PackedInt32Array).size() / 3
		info += " | surfaces=%d tris=%d skinning=%s" % [surf_count, tris, str(mi.skin != null)]
		if mi.get_surface_override_material_count() > 0 or surf_count > 0:
			for s in surf_count:
				var mat := mi.get_active_material(s)
				if mat:
					info += " mat[%d]=%s" % [s, mat.resource_name]
	if node is Skeleton3D:
		var sk := node as Skeleton3D
		info += " | bones=%d" % sk.get_bone_count()
		var names := PackedStringArray()
		for b in sk.get_bone_count():
			names.append(sk.get_bone_name(b))
		info += "\n" + ind + "BONES: " + ", ".join(names)
	if node is AnimationPlayer:
		var ap := node as AnimationPlayer
		info += " | anims=" + ", ".join(ap.get_animation_list())
		for a in ap.get_animation_list():
			var anim := ap.get_animation(a)
			info += "\n%s  [%s] len=%.2f tracks=%d" % [ind, a, anim.length, anim.get_track_count()]
	print(info)
	for c in node.get_children():
		_dump(c, depth + 1)
