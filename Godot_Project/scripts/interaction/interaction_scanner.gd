# Interaction scanner: sits on the player, finds the nearest interactable
# (evidence props AND NPCs — both join the "interactables" group) within
# RADIUS metres, shows its prompt, and on "interact" (E) forwards the
# interaction. Kept allocation-free for weak CPUs.
#
# v2 (edmund-gameplay):
#   - the search radius scales with the Observation skill (SkillSystem)
#   - after a successful interaction the player is notified via
#     notify_interacted(area) so the interact animation can play
extends Node3D

const BASE_RADIUS := 2.5

var _nearest: Node3D = null
var _cached_nearest: Node3D = null
var _player_body: CharacterBody3D


func _ready() -> void:
	_player_body = get_parent() as CharacterBody3D
	set_physics_process(true)


func current_radius() -> float:
	var r := BASE_RADIUS
	var skills := get_tree().root.get_node_or_null("SkillSystem")
	if skills and skills.has_method("observation_radius_scale"):
		r *= float(skills.observation_radius_scale())
	return r


func _physics_process(_delta: float) -> void:
	_nearest = null
	var best := current_radius()
	for area in get_tree().get_nodes_in_group("interactables"):
		# evidence props/drawers are Area3D; NPCs are Node3D roots with an
		# Area child — accept ANY group member that speaks the contract
		# (try_interact + set_prompt_visible) so one scanner drives all.
		if area is Node3D and area.has_method("try_interact"):
			var d: float = area.global_position.distance_to(_player_body.global_position)
			if d < best:
				best = d
				_nearest = area
	# Update prompt labels only when the candidate changes (no per-frame text writes).
	if _nearest != _cached_nearest:
		if _cached_nearest and _cached_nearest.has_method("set_prompt_visible"):
			_cached_nearest.set_prompt_visible(false)
		if _nearest and _nearest.has_method("set_prompt_visible"):
			_nearest.set_prompt_visible(true)
		_cached_nearest = _nearest


func current_target() -> Node3D:
	# nearest interactable this frame (null if none) — used by the UI
	# orchestrator for the F-inspect flow and the prompt HUD.
	return _nearest


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearest:
		var area := _nearest
		var ok: bool = area.try_interact(_player_body)
		if ok and _player_body and _player_body.has_method("notify_interacted"):
			_player_body.notify_interacted(area)
