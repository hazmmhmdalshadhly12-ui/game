# HiddenClue — a scene clue only Edmund's trained eye can see.
# Stays hidden until the Observation skill reaches observation_level_required,
# then joins the "interactables" group and behaves like any interactable.
# Place these in village/scene levels; the EdmundUI orchestrator reveals
# them automatically when the skill level rises.
extends Area3D

@export var interact_id: String = "INT-HIDDEN"
@export var display_name: String = "An unnoticed mark"
@export var evidence_id: String = ""
@export var observation_level_required: int = 2

var _collected := false

@onready var prompt: Label3D = $PromptLabel


func _ready() -> void:
	visible = false
	set_process_mode(Node.PROCESS_MODE_DISABLED)
	var skills := get_node_or_null("/root/SkillSystem")
	if skills and skills.has_signal("skills_changed"):
		skills.skills_changed.connect(_check_reveal)
	_check_reveal()


func _check_reveal() -> void:
	var skills := get_node_or_null("/root/SkillSystem")
	if skills and skills.observation_reveals(observation_level_required) and not _collected:
		set_process_mode(Node.PROCESS_MODE_INHERIT)
		visible = true
		add_to_group("interactables")


func try_interact(player_body: Node) -> bool:
	if _collected:
		return false
	_collected = true
	visible = false
	remove_from_group("interactables")
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr and evidence_id != "":
		case_mgr.grant_evidence(evidence_id)
	if prompt:
		prompt.text = "Noticed: %s" % display_name
	var hud := get_node_or_null("/root/EdmundUI")
	if hud and hud.has_method("tick"):
		hud.tick("You notice what others step past: %s" % display_name)
	return true


func set_prompt_visible(v: bool) -> void:
	if prompt and not _collected:
		prompt.visible = v


func player_distance(player: Node3D) -> float:
	return global_position.distance_to(player.global_position)
