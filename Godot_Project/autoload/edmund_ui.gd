# EdmundUI — UI orchestrator autoload (registered as "EdmundUI").
#
# Owns every overlay panel + the interaction HUD, routes the input actions
# (J ledger, K skills, I satchel, P pause, F inspect), wires the dialogue
# UI to DialogueRunner, feeds the ticker from CaseManager, and plays the
# matching hold animation while inspecting/reading.
#
# Runs with PROCESS_MODE_ALWAYS so the pause menu still receives input
# while the tree is paused.
extends Node

var journal: EdmundPanel
var settings_panel: EdmundPanel
var skills_panel: EdmundPanel
var inventory: EdmundPanel
var inspection: EvidenceInspection
var pause_panel: EdmundPanel
var dialogue_ui: DialogueUI
var hud: InteractionHUD

var _panels := []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_connect_systems()
	_dedupe_legacy_ui()
	var saver := get_node_or_null("/root/SaveSystem")
	if saver:
		saver.game_loaded.connect(_restore_world_state)


# The village scene also instantiates the phase-2 journal overlay (J).
# The richer ledger wins; the old instance is removed at RUNTIME so both
# journal source files stay untouched (village-owned code preserved).
func _dedupe_legacy_ui() -> void:
	for node in get_tree().root.get_children():
		if node is CanvasLayer and node.get_script() != null \
				and (node.get_script() as Script).resource_path.ends_with("journal_ui.gd"):
			node.queue_free()
			print("EdmundUI: legacy phase-2 journal overlay replaced by the ledger")


# After Continue/load: mark already-collected evidence props as taken in
# the world (external state restoration — unified_interactable untouched).
func _restore_world_state() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr == null:
		return
	await get_tree().process_frame
	for node in get_tree().get_nodes_in_group("interactables"):
		if "interact_kind" in node and String(node.get("interact_kind")) == "evidence":
			var ev_id := String(node.get("evidence_id"))
			if ev_id != "" and case_mgr.has_evidence(ev_id):
				node.set("is_open", true)
				var visual: Node3D = node.get_node_or_null("Visual")
				if visual:
					visual.visible = false


func _build_ui() -> void:
	hud = InteractionHUD.new()
	add_child(hud)
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	journal = JournalLedger.new()
	add_child(journal)
	skills_panel = SkillsPanel.new()
	add_child(skills_panel)
	inventory = InventoryPanel.new()
	add_child(inventory)
	inspection = EvidenceInspection.new()
	add_child(inspection)
	pause_panel = PauseMenu.new()
	add_child(pause_panel)
	dialogue_ui = DialogueUI.new()
	add_child(dialogue_ui)
	_panels = [journal, skills_panel, inventory, inspection, pause_panel]


func _connect_systems() -> void:
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr:
		case_mgr.evidence_collected_sig.connect(_on_evidence)
		case_mgr.insight_unlocked.connect(_on_insight)
		case_mgr.evidence_examined.connect(func(ev: Dictionary) -> void:
			hud.tick("Examined: %s" % String(ev.get("name", "?"))))
	var runner := get_node_or_null("/root/DialogueRunner")
	if runner:
		runner.dialogue_started.connect(_on_dialogue_started)
		runner.node_entered.connect(_on_node_entered)
		runner.dialogue_finished.connect(_on_dialogue_finished)
		runner.trust_changed.connect(func(_id: String, t: int) -> void:
			hud.tick("Their manner shifts (trust %d)." % t))
	dialogue_ui.choice_picked.connect(func(choice: Dictionary) -> void:
		runner.choose(choice))
	inspection.inspection_closed.connect(func(_id: String) -> void:
		_release_hold_anim())


func _process(_delta: float) -> void:
	_update_prompt()


func _update_prompt() -> void:
	if dialogue_ui.is_open or _any_panel_open():
		hud.show_prompt("")
		return
	var player := get_tree().get_first_node_in_group("player")
	var target := _player_target(player)
	if target == null:
		hud.show_prompt("")
		return
	var name_txt := _target_name(target)
	hud.show_prompt("[E] %s      [F] examine" % name_txt)


func _any_panel_open() -> bool:
	for p in _panels:
		if p.is_open:
			return true
	return false


func _player_target(player: Node) -> Area3D:
	if player == null:
		return null
	var scanner := player.get_node_or_null("InteractionScanner")
	if scanner and scanner.has_method("current_target"):
		return scanner.current_target()
	return null


func _target_name(target: Area3D) -> String:
	if target.has_method("get") and "display_name" in target:
		return String(target.display_name)
	if "npc_display" in target:
		return String(target.npc_display)
	return "Something"


# ── input routing ─────────────────────────────────────────────────
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if dialogue_ui.is_open:
		return   # dialogue owns the keyboard (1..9 choices)
	if event.is_action_pressed("pause_menu"):
		if _any_panel_open():
			_close_all()
		else:
			pause_panel.open()
		get_viewport().set_input_as_handled()
		return
	if _any_panel_open():
		return
	if event.is_action_pressed("toggle_journal"):
		journal.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("open_skills"):
		skills_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("open_inventory"):
		inventory.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("inspect"):
		_inspect_target()
		get_viewport().set_input_as_handled()


func _close_all() -> void:
	for p in _panels:
		if p.is_open:
			p.close()
	_release_hold_anim()


# ── inspect flow (F) ──────────────────────────────────────────────
func _inspect_target() -> void:
	var player := get_tree().get_first_node_in_group("player")
	var target := _player_target(player)
	if target == null:
		return
	var ev_id := String(target.get("evidence_id")) if "evidence_id" in target else ""
	if ev_id == "":
		hud.tick("Nothing of the case here — try [E].")
		return
	var case_mgr := get_node_or_null("/root/CaseManager")
	var ev: Dictionary = case_mgr.get_evidence(ev_id)
	if ev.is_empty():
		hud.tick("A curious thing, but not the case's.")
		return
	inspection.open_for(ev_id)
	_hold_anim_for(String(ev.get("type", "physical")))


func _hold_anim_for(evidence_type: String) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("play_hold_anim"):
		var kind: int = 2 if evidence_type == "documentary" else 1
		player.play_hold_anim(kind)


func _release_hold_anim() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("stop_hold_anim"):
		player.stop_hold_anim()


# ── dialogue flow ─────────────────────────────────────────────────
func _on_dialogue_started(npc_id: String, npc_name: String) -> void:
	var runner := get_node_or_null("/root/DialogueRunner")
	dialogue_ui.show_node(npc_name, runner.find_node(npc_id, String(runner.find_node(npc_id, "ROOT").get("id", "ROOT"))),
			runner.available_choices(npc_id, runner.find_node(npc_id, "ROOT")), runner.trust(npc_id))


func _on_node_entered(node: Dictionary, choices: Array) -> void:
	var runner := get_node_or_null("/root/DialogueRunner")
	dialogue_ui.show_node(runner.npc_name(runner.active_npc), node, choices, runner.trust(runner.active_npc))


func _on_dialogue_finished(_npc_id: String) -> void:
	dialogue_ui.hide_plate()
	hud.tick("The conversation settles into memory.")


# ── notifications ─────────────────────────────────────────────────
func _on_evidence(ev: Dictionary) -> void:
	hud.tick("Case ledger: %s" % String(ev.get("name", "?")))


func _on_insight(insight: Dictionary) -> void:
	hud.tick("INSIGHT — %s" % String(insight.get("name", "?")))


func tick(text: String) -> void:
	hud.tick(text)


# ── test hooks (TLS_UI_TEST=1) ────────────────────────────────────
func test_open_all_panels() -> void:
	journal.open()
	assert(journal.is_open)
	journal.close()
	skills_panel.open()
	assert(skills_panel.is_open)
	skills_panel.close()
	inventory.open()
	assert(inventory.is_open)
	inventory.close()
	inspection.open_for("EVD-DISH")
	assert(inspection.is_open)
	inspection.close()
	assert(not _any_panel_open())
