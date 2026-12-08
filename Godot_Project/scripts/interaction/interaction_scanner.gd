# Interaction scanner: sits on the player, finds the nearest interactable
# within RADIUS metres in front of the player, shows its prompt, and on
# "interact" (E) forwards the interaction. Kept allocation-free for weak CPUs.
extends Node3D

const RADIUS := 2.5

var _nearest: Area3D = null
var _player_body: CharacterBody3D


func _ready() -> void:
	_player_body = get_parent() as CharacterBody3D
	set_physics_process(true)


func _physics_process(_delta: float) -> void:
	_nearest = null
	var best := RADIUS
	for area in get_tree().get_nodes_in_group("interactables"):
		if area is Area3D:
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


var _cached_nearest: Area3D = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearest:
		_nearest.try_interact(_player_body)
