# Interactable item in the world (phase 2: the Sin-Dish + the Ledger page).
# Uses an Area3D; the player's InteractionScanner asks for the nearest visible
# interactable in range and shows a prompt. Interact → collects evidence via
# NarrativeCore, plays a candle-light pulse, then disables itself.
extends Area3D

@export var interact_id: String = "INT-DISH"
@export var display_name: String = "The Untouched Sin-Dish"
@export var evidence_id: String = "EVD-DISH"

var _collected := false

@onready var prompt: Label3D = $PromptLabel


func player_distance(player: Node3D) -> float:
	return global_position.distance_to(player.global_position)


func try_interact(player_body: Node) -> bool:
	if _collected:
		return false
	var narrative: Node = get_tree().get_first_node_in_group("narrative_core")
	if narrative and narrative.has_method("collect_evidence"):
		var ev: Variant = narrative.collect_evidence(evidence_id)
		if ev != null:
			_collected = true
			prompt.text = "Taken: %s\n%s" % [display_name, str(ev.get("name", display_name))]
			# Fade the mesh out gradually (cheap: just hide after a beat).
			var mesh: Node3D = get_node_or_null("Visual")
			if mesh:
				var tw := create_tween()
				tw.tween_callback(func() -> void: mesh.visible = false)
			return true
	return false


func set_prompt_visible(v: bool) -> void:
	if not _collected:
		prompt.visible = v
