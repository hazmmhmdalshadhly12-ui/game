# SaveSystem — THE LAST SIN save/load (edmund-gameplay).
#
# Autoload: registered as "SaveSystem" in project.godot.
#
# JSON at user://tls_save_v3.json. Saves the state of:
#   SkillSystem (levels/xp), CaseManager (evidence/examined/links/insights/
#   notes/memory), DialogueRunner (flags/trust/tension), and the player's
#   transform. Format version 3 keeps a compat line with the repo's save-v3
#   contract (backward compatible: unknown keys are ignored on load).
extends Node

signal game_saved
signal game_loaded

const SAVE_PATH := "user://tls_save_v3.json"
const FORMAT_VERSION := 3


func save_game() -> Dictionary:
	var payload := {
		"version": FORMAT_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"skills": {},
		"case": {},
		"dialogue": {},
		"player": {},
	}
	var skills := get_node_or_null("/root/SkillSystem")
	if skills:
		payload["skills"] = skills.save_state()
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr:
		payload["case"] = case_mgr.save_state()
	var dialogue := get_node_or_null("/root/DialogueRunner")
	if dialogue:
		payload["dialogue"] = dialogue.save_state()
	var player: Node = get_tree().get_first_node_in_group("player")
	if player is Node3D:
		var xf: Transform3D = player.global_transform
		payload["player"] = {
			"position": [xf.origin.x, xf.origin.y, xf.origin.z],
			"yaw": player.rotation.y,
		}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("SaveSystem: cannot write %s" % SAVE_PATH)
		return {}
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	game_saved.emit()
	print("TLS-SAVE: written ", SAVE_PATH)
	return payload


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func load_game() -> bool:
	if not has_save():
		push_warning("SaveSystem: no save file at %s" % SAVE_PATH)
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		push_error("SaveSystem: corrupt save file")
		return false
	var data: Dictionary = parsed
	var skills := get_node_or_null("/root/SkillSystem")
	if skills and data.has("skills"):
		skills.load_state(data["skills"])
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr and data.has("case"):
		case_mgr.load_state(data["case"])
	var dialogue := get_node_or_null("/root/DialogueRunner")
	if dialogue and data.has("dialogue"):
		dialogue.load_state(data["dialogue"])
	if data.has("player"):
		var player: Node = get_tree().get_first_node_in_group("player")
		if player is Node3D:
			var pos: Array = data["player"].get("position", [0, 1, 0])
			player.global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
			player.rotation.y = float(data["player"].get("yaw", 0.0))
	game_loaded.emit()
	print("TLS-SAVE: loaded ", SAVE_PATH)
	return true
