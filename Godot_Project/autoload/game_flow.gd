# GameFlow — scene transitions for the playable vertical slice.
#
# Autoload: registered as "GameFlow" (after SaveSystem, before EdmundUI).
#
#   Main Menu -> New Game  : resets systems -> intro -> blackthorne
#   Main Menu -> Continue  : blackthorne -> SaveSystem.load_game()
#   Pause     -> Main Menu : back to the menu (unsaved progress is lost)
#
# main_scene points at scenes/ui/main_menu.tscn; the world scene remains
# res://scenes/world/village/blackthorne.tscn (village branch's scene).
extends Node

const MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const INTRO := "res://scenes/ui/intro.tscn"
const CREDITS := "res://scenes/ui/credits.tscn"
const WORLD := "res://scenes/world/village/blackthorne.tscn"

var current_flow := "menu"   # menu / intro / world / credits


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


# ── transitions ───────────────────────────────────────────────────
func new_game() -> void:
	_reset_systems()
	current_flow = "intro"
	get_tree().paused = false
	get_tree().change_scene_to_file(INTRO)


func continue_game() -> void:
	_reset_systems()
	current_flow = "world"
	get_tree().paused = false
	get_tree().change_scene_to_file(WORLD)
	# restore the saved state once the world + player exist
	await get_tree().process_frame
	await get_tree().process_frame
	var saver := get_node_or_null("/root/SaveSystem")
	if saver and saver.has_save():
		saver.load_game()


func go_to_world() -> void:
	current_flow = "world"
	get_tree().paused = false
	get_tree().change_scene_to_file(WORLD)


func go_to_credits() -> void:
	current_flow = "credits"
	get_tree().paused = false
	get_tree().change_scene_to_file(CREDITS)


func go_to_main_menu() -> void:
	current_flow = "menu"
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)


func exit_game() -> void:
	get_tree().quit()


# ── helpers ───────────────────────────────────────────────────────
func _reset_systems() -> void:
	for n in ["/root/SkillSystem", "/root/CaseManager", "/root/DialogueRunner"]:
		var node := get_node_or_null(n)
		if node and node.has_method("reset"):
			node.reset()


func has_save() -> bool:
	var saver := get_node_or_null("/root/SaveSystem")
	return saver != null and saver.has_save()


func save_now() -> bool:
	var saver := get_node_or_null("/root/SaveSystem")
	if saver == null:
		return false
	var payload: Dictionary = saver.save_game()
	return not payload.is_empty()
