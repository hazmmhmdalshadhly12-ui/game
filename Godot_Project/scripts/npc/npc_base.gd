# NPCBase — dialogue-giving villager for Blackthorne (edmund-gameplay).
#
# Joins the "interactables" group so the existing InteractionScanner finds
# it (same contract as evidence props: try_interact(player) -> bool), and
# the "npcs" group for scene-wide queries. Interacting starts that NPC's
# canon dialogue via DialogueRunner.
#
# VISUAL PLACEHOLDER (documented): a dark period-styled capsule + name
# label stands in until the character team (other agent) delivers real NPC
# models. Swap the visual subtree under "Visual" — the script only needs
# $Visual and $PromptLabel to exist. Same contract as EdmundRig.
#
# Exported:
#   npc_id      — canon id (CHR-03 Gwendolyn, CHR-04 Crane, CHR-06 Mair,
#                 CHR-13 Coles, CHR-17 Ifor) — must exist in the registry
#   npc_display — display name for the prompt (registry name by default)
extends Node3D

@export var npc_id: String = "CHR-03"
@export var npc_display: String = ""

@onready var prompt: Label3D = $PromptLabel


func _ready() -> void:
	add_to_group("interactables")
	add_to_group("npcs")
	if npc_display == "":
		var runner := get_node_or_null("/root/DialogueRunner")
		if runner:
			npc_display = runner.npc_name(npc_id)
	if prompt:
		prompt.text = "[E] Speak with %s" % npc_display
		prompt.visible = false


func try_interact(player_body: Node) -> bool:
	var runner := get_node_or_null("/root/DialogueRunner")
	if runner == null or not runner.has_tree(npc_id):
		return false
	# face each other — a conversation has manners
	if player_body is Node3D:
		var to: Vector3 = player_body.global_position - global_position
		to.y = 0.0
		if to.length() > 0.01:
			rotation.y = atan2(to.x, to.z)
		if player_body.has_method("face_towards"):
			player_body.face_towards(global_position)
	runner.start_dialogue(npc_id)
	return true


func set_prompt_visible(v: bool) -> void:
	if prompt:
		prompt.visible = v


func player_distance(player: Node3D) -> float:
	return global_position.distance_to(player.global_position)
