# GameplayLayer — the integration layer that connects the blackthorne
# village world (feature/blackthorne-village) with the Edmund gameplay
# systems (feature/edmund-gameplay). Added as ONE child node of
# blackthorne.tscn ("GameplayLayer") — no village-owned file is modified.
#
# Responsibilities:
#   1. Spawn the five CANON NPCs at their landmarks (placeholder visuals,
#      documented — real NPC models swap into the same Visual subtree).
#   2. Spawn Observation-gated hidden clues (see hidden_clue.gd).
#   3. Story boundary at the moor gate: leaving early is blocked with a
#      hint; once the story conclusion flag is set, crossing ends the
#      vertical slice (summary overlay -> credits).
#   4. StoryDirector: objective tracking wired to the real systems
#      (conversations, evidence, linking, insights) + objective HUD.
extends Node3D

const NPC_SPOTS := {
	"CHR-03": Vector3(-16.0, 0.0, 11.6),   # Gwendolyn — the Lantern & Shears door
	"CHR-04": Vector3(0.0, 0.4, -28.6),    # Rev. Crane — church steps
	"CHR-13": Vector3(10.6, 0.4, -28.2),   # Bedwyr Coles — churchyard
	"CHR-06": Vector3(3.6, 0.0, 3.8),      # Mair Hughes — market square
	"CHR-17": Vector3(-11.2, 0.0, 12.4),   # Ifor Meredith — by the inn side
}

var _objectives := []
var _obj_hud: Label
var _end_overlay: CanvasLayer
var _conversations := {}
var slice_ended := false


func _ready() -> void:
	_spawn_npcs()
	_spawn_hidden_clues()
	_setup_moor_boundary()
	_setup_objectives()
	_setup_objective_hud()
	_connect_systems()
	print("GAMEPLAY-LAYER: NPCs=%d clues=2 objectives=%d"
			% [get_tree().get_nodes_in_group("npcs").size(), _objectives.size()])


# ── NPCs (canon, DialogueRunner registry ids) ─────────────────────
func _spawn_npcs() -> void:
	for npc_id in NPC_SPOTS:
		var npc := Node3D.new()
		npc.name = "NPC_" + npc_id
		npc.position = NPC_SPOTS[npc_id]
		npc.set_script(load("res://scripts/npc/npc_base.gd"))
		npc.set("npc_id", npc_id)
		var body := MeshInstance3D.new()
		body.name = "Visual"
		var cap := CapsuleMesh.new()
		cap.radius = 0.28
		cap.height = 1.6
		body.mesh = cap
		body.position = Vector3(0, 0.85, 0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("2e3438")
		body.material_override = mat
		npc.add_child(body)
		var lbl := Label3D.new()
		lbl.name = "NameLabel"
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.modulate = Color("d9cbb2")
		lbl.outline_size = 6
		lbl.pixel_size = 0.01
		lbl.position = Vector3(0, 2.0, 0)
		npc.add_child(lbl)
		var prompt := Label3D.new()
		prompt.name = "PromptLabel"
		prompt.text = "[E] Speak"
		prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		prompt.modulate = Color("e8a34d")
		prompt.outline_size = 6
		prompt.visible = false
		prompt.position = Vector3(0, 1.85, 0)
		npc.add_child(prompt)
		var area := Area3D.new()
		area.name = "InteractArea"
		var col := CollisionShape3D.new()
		var sph := SphereShape3D.new()
		sph.radius = 1.1
		col.shape = sph
		area.add_child(col)
		npc.add_child(area)
		add_child(npc)
		# display name comes from the DialogueRunner registry in npc_base._ready
		var runner := get_node_or_null("/root/DialogueRunner")
		if runner:
			(lbl as Label3D).text = runner.npc_name(npc_id)


# ── hidden clues (Observation-gated) ──────────────────────────────
func _spawn_hidden_clues() -> void:
	# wheel-race scratches by the mine road (Observation 2)
	_add_clue(Vector3(38.0, 0.5, 2.0), "Wheel-race scratches", "EVD-FOOTPRINTS", 2,
			"Fresh scratches cross the old wheel-race — someone dragged the salt sack to the wheel.")
	# a chalk shepherd's mark behind the church (Observation 3)
	_add_clue(Vector3(2.6, 1.2, -31.8), "Chalk shepherd's mark", "EVD-RITE-PAPER", 3,
			"Behind the ivy, a chalk mark: the sin-eater's cross, drawn within the month.")


func _add_clue(pos: Vector3, display: String, evidence: String, obs_level: int, text: String) -> void:
	var clue := Area3D.new()
	clue.name = "Clue_" + display.replace(" ", "_")
	clue.position = pos
	clue.set_script(load("res://scripts/interaction/hidden_clue.gd"))
	var col := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 1.0
	col.shape = sph
	clue.add_child(col)
	var prompt := Label3D.new()
	prompt.name = "PromptLabel"
	prompt.text = "[E] " + display
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate = Color("e8a34d")
	prompt.outline_size = 6
	prompt.visible = false
	clue.add_child(prompt)
	add_child(clue)
	clue.set("interact_id", "INT-" + display.replace(" ", "-").to_upper())
	clue.set("display_name", display)
	clue.set("evidence_id", evidence)
	clue.set("observation_level_required", obs_level)


# ── moor gate story boundary ──────────────────────────────────────
func _setup_moor_boundary() -> void:
	var trigger := Area3D.new()
	trigger.name = "MoorGateBoundary"
	trigger.position = Vector3(0, 1.5, 41.0)
	var col := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(6, 4, 3)
	col.shape = box
	trigger.add_child(col)
	trigger.body_entered.connect(_on_moor_boundary)
	add_child(trigger)


func _on_moor_boundary(_body: Node3D) -> void:
	if slice_ended:
		return
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr and (case_mgr.insights_unlocked() as Array).size() > 0:
		_end_slice()
	else:
		var ui := get_node_or_null("/root/EdmundUI")
		if ui:
			ui.tick("The fog holds you. The case in Blackthorne is not closed yet.")
		# gentle push-back
		var player := get_tree().get_first_node_in_group("player")
		if player is CharacterBody3D:
			player.global_position.z -= 2.5


func _end_slice() -> void:
	slice_ended = true
	if _end_overlay == null:
		_build_end_overlay()
	_end_overlay.visible = true
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("set_input_locked"):
		player.set_input_locked(true)


func _build_end_overlay() -> void:
	_end_overlay = CanvasLayer.new()
	_end_overlay.layer = 40
	_end_overlay.visible = false
	add_child(_end_overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.05, 0.06, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_overlay.add_child(center)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", HistoricalTheme.sheet_box(4))
	sheet.custom_minimum_size = Vector2(620, 420)
	center.add_child(sheet)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	sheet.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title := HistoricalTheme.label("— THE FIRST DAY CLOSES —", 24, HistoricalTheme.INK)
	box.add_child(title)
	box.add_child(HistoricalTheme.rule())
	var body := RichTextLabel.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_color_override("default_color", HistoricalTheme.INK)
	var case_mgr := get_node_or_null("/root/CaseManager")
	var lines := ""
	lines += "Edmund Vale came to Blackthorne to bury his father's silence.\n\n"
	if case_mgr:
		lines += "Evidence gathered: %d of %d\n" % [case_mgr.collected_count(), case_mgr.evidence_count()]
		var ins: Array = case_mgr.insights_unlocked()
		for i in ins:
			lines += "\n[b]INSIGHT — %s[/b]\n%s\n" % [String(i.get("name", "")), String(i.get("description", ""))]
		if ins.is_empty():
			lines += "\n[i]No insight was reached. The moor keeps its counsel.[/i]"
	body.text = lines
	box.add_child(body)
	var row := HBoxContainer.new()
	box.add_child(row)
	var cont := Button.new()
	cont.text = "Return to the village"
	cont.pressed.connect(func() -> void:
		_end_overlay.visible = false
		slice_ended = false
		var player := get_tree().get_first_node_in_group("player")
		if player and player.has_method("set_input_locked"):
			player.set_input_locked(false)
		player.global_position.z = 36.0)
	row.add_child(cont)
	var credits := Button.new()
	credits.text = "End of the slice — Credits"
	credits.pressed.connect(func() -> void:
		var flow := get_node_or_null("/root/GameFlow")
		if flow:
			flow.go_to_credits())
	row.add_child(credits)


# ── objectives (StoryDirector data lives here; HUD in EdmundUI) ───
func _setup_objectives() -> void:
	_objectives = [
		{"id": "arrive", "text": "Arrive in Blackthorne", "done": true},
		{"id": "talk", "text": "Speak with the villagers (0/4)", "done": false, "count": 0, "need": 4},
		{"id": "evidence", "text": "Gather the case's evidence (0/6)", "done": false, "count": 0, "need": 6},
		{"id": "link", "text": "Draw a line between two pieces of evidence", "done": false},
		{"id": "conclusion", "text": "Reach a conclusion about Josiah's death", "done": false},
	]


func _setup_objective_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ObjectiveHUD"
	layer.layer = 14
	add_child(layer)
	var strip := PanelContainer.new()
	strip.add_theme_stylebox_override("panel", HistoricalTheme.sheet_box(0))
	strip.position = Vector2(16, 64)
	strip.custom_minimum_size = Vector2(330, 0)
	layer.add_child(strip)
	_obj_hud = HistoricalTheme.label("", 14, HistoricalTheme.INK)
	strip.add_child(_obj_hud)
	_refresh_objectives()


func _refresh_objectives() -> void:
	var lines := "[b]THE CASE —[/b]\n"
	for o in _objectives:
		if bool(o.get("done", false)):
			lines += "[color=#5a6b4a]✓ %s[/color]\n" % String(o["text"])
		else:
			lines += "· %s\n" % String(o["text"])
	_obj_hud.text = lines


func complete_objective(id: String) -> void:
	for o in _objectives:
		if String(o.get("id", "")) == id and not bool(o.get("done", false)):
			o["done"] = true
			var ui := get_node_or_null("/root/EdmundUI")
			if ui:
				ui.tick("Objective met: %s" % String(o["text"]))
			if id == "conclusion":
				_unlock_moor_exit()
	_refresh_objectives()


func _unlock_moor_exit() -> void:
	var ui := get_node_or_null("/root/EdmundUI")
	if ui:
		ui.tick("The moor road is open to you now.")


# ── system wiring ─────────────────────────────────────────────────
func _connect_systems() -> void:
	var runner := get_node_or_null("/root/DialogueRunner")
	if runner:
		runner.dialogue_finished.connect(_on_dialogue_finished)
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr:
		case_mgr.evidence_collected_sig.connect(_on_evidence)
		case_mgr.link_made.connect(func(_l: Dictionary) -> void:
			complete_objective("link"))
		case_mgr.insight_unlocked.connect(func(_i: Dictionary) -> void:
			complete_objective("conclusion"))


func _on_dialogue_finished(npc_id: String) -> void:
	_conversations[npc_id] = true
	var o: Dictionary = _objectives[1]
	o["count"] = _conversations.keys().size()
	o["text"] = "Speak with the villagers (%d/%d)" % [int(o["count"]), int(o["need"])]
	if int(o["count"]) >= int(o["need"]):
		o["done"] = true
	_refresh_objectives()


func _on_evidence(_ev: Dictionary) -> void:
	var o: Dictionary = _objectives[2]
	o["count"] = mini(o["count"] + 1, 99)
	var case_mgr := get_node_or_null("/root/CaseManager")
	if case_mgr:
		o["count"] = case_mgr.collected_count()
	o["text"] = "Gather the case's evidence (%d/%d)" % [int(o["count"]), int(o["need"])]
	if int(o["count"]) >= int(o["need"]):
		o["done"] = true
	_refresh_objectives()
