# EdmundRig — assembles the REAL Edmund Vale character at runtime.
#
# Sources (Godot_Project/assets/characters/edmund/):
#   tls_chr_001_edmund_vale_v001.fbx  body: 5 skinned meshes, 65-bone skeleton
#   tls_chr_030_edmund_outfit_v001.fbx outfit: 7 skinned meshes (1847 cut)
#
# The two FBX scenes carry IDENTICAL 65-bone skeletons (same names, same
# order — verified by tools/inspect_fbx.gd), so outfit meshes are merged
# onto the body skeleton with no retargeting.
#
# Coordinate fix: the rig is authored Z-up (Blender). The container node
# "TLS_Rig_Human_Edmund" gets rotation.x = -PI/2 so the character stands
# upright in Godot (Y-up) and FACES +Z of its parent — matching the
# player controller convention (yaw = atan2(dir.x, dir.z)).
#
# Output structure (inside the player's Visual node):
#   TLS_Rig_Human_Edmund (Node3D, rot.x=-90°)
#     ├─ Skeleton3D
#     └─ Edmund_Body / Edmund_EyeL / ... / Edmund_Coat / ... (MeshInstance3D)
class_name EdmundRig
extends RefCounted

const CHAR_FBX := "res://assets/characters/edmund/tls_chr_001_edmund_vale_v001.fbx"
const OUTFIT_FBX := "res://assets/characters/edmund/tls_chr_030_edmund_outfit_v001.fbx"
const RIG_NODE := "TLS_Rig_Human_Edmund"

# Material tuning (period-accurate, Compatibility renderer — no SSR/SDFGI).
# Colors come from the Blender pipeline; we only fix response curves here.
const METALLIC_MATS := {          # name -> [metallic, roughness]
	"TLS_Edmund_Brass": [0.85, 0.35],
}
const LEATHER_MATS := {           # name -> roughness
	"TLS_Edmund_BootLeather": 0.62,
	"TLS_Edmund_SoleLeather": 0.75,
	"TLS_Edmund_SatchelLeather": 0.68,
}
const CLOTH_MATS := {             # name -> roughness
	"TLS_Edmund_CoatWool": 0.96,
	"TLS_Edmund_TrousersWool": 0.95,
	"TLS_Edmund_Waistcoat": 0.9,
	"TLS_Edmund_ShirtLinen": 0.88,
	"TLS_Edmund_Neckcloth": 0.85,
}
const SKIN_ROUGHNESS := 0.72


# Builds the rig under `visual` (a Node3D inside the player) and returns
# { rig: Node3D, skeleton: Skeleton3D }. Safe to call twice — returns the
# existing rig if already built.
static func build(visual: Node3D) -> Dictionary:
	var existing := visual.get_node_or_null(RIG_NODE)
	if existing != null:
		return {"rig": existing, "skeleton": existing.get_node_or_null("Skeleton3D")}

	var char_scene: PackedScene = load(CHAR_FBX)
	var outfit_scene: PackedScene = load(OUTFIT_FBX)
	if char_scene == null:
		push_error("EdmundRig: character FBX failed to load")
		return {}

	var char_inst := char_scene.instantiate()
	var char_rig := char_inst.find_child(RIG_NODE, true, false) as Node3D
	if char_rig == null:
		push_error("EdmundRig: rig node '%s' not found in character FBX" % RIG_NODE)
		char_inst.free()
		return {}
	char_rig.rotation.x = -PI / 2.0          # Z-up -> Y-up, face = parent +Z
	char_rig.name = RIG_NODE

	var skeleton := char_rig.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		push_error("EdmundRig: Skeleton3D not found")
		char_inst.free()
		return {}

	visual.add_child(char_inst)               # keep the wrapper (scale-safe)
	char_inst.name = "EdmundBodyScene"
	_tune_materials(char_rig)

	# Detach the rig node from the FBX wrapper so the runtime tree is exactly
	# Visual/TLS_Rig_Human_Edmund/Skeleton3D... (animation track paths depend
	# on this layout — see EdmundAnimBuilder.TRACK_BASE).
	_clear_owners(char_rig)
	char_inst.remove_child(char_rig)
	visual.add_child(char_rig)
	char_inst.free()

	# ── merge the outfit onto the body skeleton ─────────────────────
	var outfit_inst := outfit_scene.instantiate()
	var outfit_rig := outfit_inst.find_child(RIG_NODE, true, false) as Node3D
	if outfit_rig != null:
		var outfit_meshes: Array[MeshInstance3D] = []
		_collect_meshes(outfit_rig, outfit_meshes)
		for mesh in outfit_meshes:
			_clear_owners(mesh)
			var original_parent := mesh.get_parent() as Node3D
			original_parent.remove_child(mesh)
			char_rig.add_child(mesh)          # same layout: sibling of Skeleton3D
			mesh.skeleton = NodePath("../Skeleton3D")  # body skeleton (same bones)
			_tune_materials(mesh)
			mesh.name = _unique_name(char_rig, mesh.name)
		outfit_inst.free()                    # drops outfit skeleton + wrapper
	else:
		push_warning("EdmundRig: outfit FBX rig node not found — body only")

	return {"rig": char_rig, "skeleton": skeleton}


# Runtime-built subtrees don't need editor owners; leaving stale owners
# produces add_child warnings when we reparent nodes between scenes.
static func _clear_owners(node: Node) -> void:
	node.owner = null
	for c in node.get_children():
		_clear_owners(c)


static func _collect_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out.append(node)
	for c in node.get_children():
		_collect_meshes(c, out)


static func _tune_materials(node: Node3D) -> void:
	if not (node is MeshInstance3D):
		return
	var mi := node as MeshInstance3D
	var mesh := mi.mesh
	if mesh == null:
		return
	for s in mesh.get_surface_count():
		var mat := mi.get_active_material(s)
		if mat == null or not (mat is StandardMaterial3D):
			continue
		var std := mat as StandardMaterial3D
		var n := mat.resource_name
		if METALLIC_MATS.has(n):
			std.metallic = METALLIC_MATS[n][0]
			std.roughness = METALLIC_MATS[n][1]
			std.metallic_specular = 0.6
		elif LEATHER_MATS.has(n):
			std.roughness = LEATHER_MATS[n]
		elif CLOTH_MATS.has(n):
			std.roughness = CLOTH_MATS[n]
		elif n.begins_with("TLS_Edmund_Skin"):
			std.roughness = SKIN_ROUGHNESS


static func _unique_name(parent: Node, base: String) -> String:
	if parent.get_node_or_null(base) == null:
		return base
	var i := 2
	while parent.get_node_or_null("%s%d" % [base, i]) != null:
		i += 1
	return "%s%d" % [base, i]
