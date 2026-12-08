# Minimal interactable stub for the player movement test: try_interact
# succeeds once, no NarrativeCore needed.
extends Area3D

var used := false


func _ready() -> void:
	add_to_group("interactables")


func try_interact(_player_body: Node) -> bool:
	if used:
		return false
	used = true
	print("TLS-PLY-TEST stub: interacted")
	return true


func set_prompt_visible(_v: bool) -> void:
	pass


func player_distance(player: Node3D) -> float:
	return global_position.distance_to(player.global_position)
