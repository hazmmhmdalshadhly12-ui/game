# GameFlow end-to-end test (headless) — the vertical slice as a PLAYER
# would play it:
#   godot46 --headless --path Godot_Project --script tests/test_game_flow.gd
#
# Menu -> New Game -> intro cards -> the full Blackthorne world ->
# movement -> talk to a canon NPC -> collect evidence (E-path) ->
# journal panels -> link two pieces -> INSIGHT forms -> conclusion
# objective -> moor-gate boundary ends the slice -> save -> load roundtrip.
extends SceneTree

var failures := 0
var _step := 0
var _move_start := Vector3.ZERO
var _walk_active := false
var _walk_t0 := 0
var _walk_released := false


func _check(label: String, ok: bool) -> void:
	if ok:
		print("TLS-FLOW ok: ", label)
	else:
		print("TLS-FLOW FAIL: ", label)
		failures += 1


func _process(_d: float) -> bool:
	_step += 1
	# headless process frames run faster than 60 Hz physics — gate the walk
	# on real wall-clock time so the distance is FPS-independent
	if _walk_active and Time.get_ticks_msec() - _walk_t0 > 1500:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_W
		ev.pressed = false
		Input.parse_input_event(ev)
		Input.action_release("move_forward")
		_walk_active = false
		_walk_released = true
	match _step:
		1: _phase_menu()
		5: _phase_new_game()
		8: _phase_intro_check()
		9, 10, 11, 12: _phase_intro_advance()
		20: _phase_world_checks()
		26: _phase_move()
		# the walk releases itself on WALL time (~1.5s); at headless FPS that
		# needs many frames — schedule the rest after release is certain
		350: _phase_npc_talk()
		356: _phase_npc_press()
		364: _phase_npc_assert()
		372: _phase_evidence()
		384: _phase_panels_and_link()
		396: _phase_boundary()
		406: _phase_save_load()
		416: _finish()
	return false


# ── 1. main menu ──────────────────────────────────────────────────
func _phase_menu() -> void:
	print("TLS-FLOW: [1] main menu")
	# deterministic start: remove any save/settings left by earlier runs
	if FileAccess.file_exists("user://tls_save_v3.json"):
		DirAccess.remove_absolute("user://tls_save_v3.json")
	var flow := root.get_node("/root/GameFlow")
	_check("GameFlow autoload", flow != null)
	var menu_scene: PackedScene = load("res://scenes/ui/main_menu.tscn")
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	current_scene = menu   # exactly how the real app boots (main scene = menu)
	await _frames(3)
	var buttons := []
	_collect_buttons(menu, buttons)
	_check("main menu has buttons (>=5)", buttons.size() >= 5)
	var labels := []
	for b in buttons:
		labels.append((b as Button).text)
	_check("menu lists New Game", "New Game" in labels)
	_check("menu lists Continue", "Continue" in labels)
	_check("menu lists Settings", "Settings" in labels)
	_check("menu lists Credits", "Credits" in labels)
	_check("menu lists Exit", "Exit" in labels)
	_check("Continue disabled without a save", (buttons[labels.find("Continue")] as Button).disabled)
	# menu stays as current_scene; new_game() swaps it for the intro


# ── 2. intro (through the REAL flow; scene change lands end-of-frame) ──
func _phase_new_game() -> void:
	print("TLS-FLOW: [2] new game")
	root.get_node("/root/GameFlow").new_game()


func _phase_intro_check() -> void:
	var intro := current_scene
	_check("intro scene loaded", intro != null and intro.get_script() != null \
			and (intro.get_script() as Script).resource_path.ends_with("intro_scene.gd"))


func _phase_intro_advance() -> void:
	# the player clicks through the cards, one per step
	if current_scene != null and current_scene.has_method("_advance"):
		current_scene._advance()


func _phase_world_checks() -> void:
	print("TLS-FLOW: [3] world entered")
	var world := current_scene
	_check("blackthorne world is current", world != null \
			and (world.get_script() as Script).resource_path.ends_with("village.gd"))
	var player := get_first_node_in_group("player")
	_check("player present", player != null)
	if player:
		_check("real character rig in world", player.get_node_or_null("Visual/TLS_Rig_Human_Edmund") != null)
	_check("canon NPCs spawned", get_nodes_in_group("npcs").size() == 5)
	_check("interactables present (village layer)", get_nodes_in_group("interactables").size() >= 33)
	var ui := root.get_node("/root/EdmundUI")
	_check("UI orchestrator panels", ui.journal != null and ui.settings_panel != null and ui.dialogue_ui != null)
	_check("objective HUD built", world.get_node_or_null("GameplayLayer/ObjectiveHUD") != null)


# ── 4. movement ───────────────────────────────────────────────────
func _phase_move() -> void:
	print("TLS-FLOW: [4] movement")
	var player := get_first_node_in_group("player") as CharacterBody3D
	if player == null:
		_check("movement (player missing)", false)
		return
	# walk the open south road (spawn path runs into house_stone_b — the
	# wall block is CORRECT collision behaviour, so use the clear lane)
	player.global_position = Vector3(0, 1.0, 25)
	player.rotation.y = 0.0   # face +Z (south, toward the moor gate)
	_move_start = player.global_position
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	Input.action_press("move_forward")
	_walk_active = true
	_walk_released = false
	_walk_t0 = Time.get_ticks_msec()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _phase_npc_talk() -> void:
	print("TLS-FLOW: [5] walk result + stand before Gwendolyn")
	var player := get_first_node_in_group("player") as CharacterBody3D
	if _walk_active:
		# safety release if the time gate has not fired yet
		Input.action_release("move_forward")
		_walk_active = false
	var walked: float = player.global_position.distance_to(_move_start) if player else 0.0
	_check("player actually walked (>0.5m in 1.5s, walked %.2f)" % walked, walked > 0.5)
	if player == null:
		return
	var gwen := current_scene.get_node_or_null("GameplayLayer/NPC_CHR-03")
	_check("Gwendolyn present at the inn", gwen != null)
	if gwen == null:
		return
	player.global_position = (gwen as Node3D).global_position + Vector3(0, 0.6, 1.4)
	if player.has_method("face_towards"):
		player.face_towards((gwen as Node3D).global_position)


func _phase_npc_press() -> void:
	# scanner has now had physics frames to see the NPC — press E
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_E
	ev.pressed = true
	Input.parse_input_event(ev)


func _phase_npc_assert() -> void:
	var ui := root.get_node("/root/EdmundUI")
	var runner := root.get_node("/root/DialogueRunner")
	var player := get_first_node_in_group("player")
	_check("dialogue opened via E", runner.active_npc == "CHR-03" and ui.dialogue_ui.is_open)
	_check("player input locked during dialogue", player.input_locked)
	if runner.active_npc == "CHR-03":
		var node: Dictionary = runner.find_node("CHR-03", "ROOT")
		var choices: Array = runner.available_choices("CHR-03", node)
		if choices.size() > 0:
			runner.choose(choices[0])
		runner.choose({"id": "FLOW-END", "next": ""})
	_check("conversation finished + player unlocked", runner.active_npc == "" and not player.input_locked)


func _phase_evidence() -> void:
	print("TLS-FLOW: [6] evidence collection via the E-path")
	var player := get_first_node_in_group("player") as CharacterBody3D
	var case_mgr := root.get_node("/root/CaseManager")
	if player == null:
		return
	# the sin-dish in Edmund's cottage (village evidence prop)
	var dish := current_scene.get_node_or_null("GameplayLayer/../VillageWorld").get_node_or_null("sin_dish")
	if dish == null:
		dish = _find_node(current_scene, "sin_dish")
	_check("sin-dish prop found", dish != null)
	if dish:
		var ok: bool = (dish as Area3D).try_interact(player)
		_check("dish collected (E-path)", ok and case_mgr.has_evidence("EVD-DISH"))
	# the torn page in the inn drawer spot
	var page := _find_node(current_scene, "inn_drawer_ev")
	_check("torn page prop found", page != null)
	if page:
		var ok2: bool = (page as Area3D).try_interact(player)
		_check("torn page collected", ok2 and case_mgr.has_evidence("EVD-TORN-PAGE"))
	var det: Dictionary = case_mgr.examine_evidence("EVD-DISH")
	_check("deep examine reveals detail", String(det.get("examine_detail", "")) != "")


func _phase_panels_and_link() -> void:
	print("TLS-FLOW: [7] journal panels + linking + insight")
	var ui := root.get_node("/root/EdmundUI")
	ui.journal.open()
	_check("journal ledger opens", ui.journal.is_open)
	ui.journal.close()
	ui.skills_panel.open()
	_check("skills panel opens", ui.skills_panel.is_open)
	ui.skills_panel.close()
	ui.inventory.open()
	_check("satchel opens", ui.inventory.is_open)
	ui.inventory.close()
	var case_mgr := root.get_node("/root/CaseManager")
	var res: Dictionary = case_mgr.try_link("EVD-DISH", "EVD-TORN-PAGE")
	_check("valid link accepted", bool(res.get("ok", false)))
	_check("INSIGHT INS-REFUSAL formed", (case_mgr.insights_unlocked() as Array).size() > 0)
	var layer := current_scene.get_node_or_null("GameplayLayer")
	if layer and layer.has_method("complete_objective"):
		var objectives: Array = layer._objectives
		var concl_done := false
		for o in objectives:
			if String(o.get("id", "")) == "conclusion" and bool(o.get("done", false)):
				concl_done = true
		_check("conclusion objective auto-completed by the insight", concl_done)


func _phase_boundary() -> void:
	print("TLS-FLOW: [8] moor-gate story boundary")
	var player := get_first_node_in_group("player") as CharacterBody3D
	var layer := current_scene.get_node_or_null("GameplayLayer")
	if player == null or layer == null:
		_check("boundary (missing pieces)", false)
		return
	player.global_position = Vector3(0, 1.2, 41.5)
	for i in 8:
		await _frames(1)
	var case_mgr := root.get_node("/root/CaseManager")
	print("TLS-FLOW DBG: insights=%d boundary=%s ended=%s player_z=%.1f" % [
		(case_mgr.insights_unlocked() as Array).size(),
		str(layer.get_node_or_null("MoorGateBoundary") != null),
		str(bool(layer.slice_ended)), player.global_position.z])
	_check("slice ends at the gate after the conclusion", bool(layer.slice_ended))
	# leave the overlay, return into the village
	(layer as Node).get_node_or_null("MoorGateBoundary")


func _phase_save_load() -> void:
	print("TLS-FLOW: [9] save -> mutate -> load")
	var saver := root.get_node("/root/SaveSystem")
	var case_mgr := root.get_node("/root/CaseManager")
	var payload: Dictionary = saver.save_game()
	_check("save written", saver.has_save() and not payload.is_empty())
	var links_before: int = (case_mgr.links_made() as Array).size()
	case_mgr.grant_evidence("EVD-GRAVE")
	var skills := root.get_node("/root/SkillSystem")
	skills.add_xp("observation", 250, "flow-test")
	saver.load_game()
	_check("load: mutation rolled back", not case_mgr.has_evidence("EVD-GRAVE"))
	_check("load: links preserved", (case_mgr.links_made() as Array).size() == links_before)
	var settings := root.get_node("/root/SettingsSystem")
	settings.set_graphics("low")
	_check("settings: low quality applied", settings.graphics_quality == "low")
	settings.set_graphics("medium")


func _finish() -> void:
	print("TLS-FLOW result=%s" % ("PASS" if failures == 0 else "FAIL(%d)" % failures))
	quit(0 if failures == 0 else 1)


func _collect_buttons(node: Node, out: Array) -> void:
	if node is Button:
		out.append(node)
	for c in node.get_children():
		_collect_buttons(c, out)


func _find_node(root_node: Node, target_name: String) -> Node:
	if String(root_node.name) == target_name:
		return root_node
	for c in root_node.get_children():
		var found := _find_node(c, target_name)
		if found:
			return found
	return null
