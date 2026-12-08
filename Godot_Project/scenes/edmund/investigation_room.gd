# InvestigationRoom — the standalone investigation test scene:
#   godot46 --headless --path Godot_Project res://scenes/edmund/investigation_room.tscn
#   (TLS_TEST=1 runs the automated self-test)
#
# A candle-lit evidence room demonstrating the full loop WITHOUT touching
# the village scene: Edmund walks among 3 evidence props (collect with E,
# examine with F), one Observation-gated hidden clue, and Gwendolyn
# (canon CHR-03, dialogue + perception overlay).
extends Node3D

@export var run_self_test := false

var _failures := 0
var _player: CharacterBody3D


func _ready() -> void:
	_build_room()
	_build_props()
	if OS.get_environment("TLS_TEST").to_int() == 1 or run_self_test:
		await _self_test()
	get_tree().paused = false


# ── construction ──────────────────────────────────────────────────
func _add_box(size: Vector3, pos: Vector3, color: Color, name_: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	var body := StaticBody3D.new()
	body.name = name_ + "Body"
	body.add_child(col)
	col.position = pos
	mi.add_child(body)


func _build_room() -> void:
	var slate := Color("3a4550")
	var moor := Color("4a4438")
	var candle := Color("e8a34d")
	_add_box(Vector3(16, 0.2, 16), Vector3(0, -0.1, 0), moor, "Floor")
	_add_box(Vector3(16, 4, 0.4), Vector3(0, 2, -8), slate, "WallN")
	_add_box(Vector3(16, 4, 0.4), Vector3(0, 2, 8), slate, "WallS")
	_add_box(Vector3(0.4, 4, 16), Vector3(-8, 2, 0), slate, "WallW")
	_add_box(Vector3(0.4, 4, 16), Vector3(8, 2, 0), slate, "WallE")

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1c2226")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("2e3a42")
	e.ambient_light_energy = 0.5
	env.environment = e
	add_child(env)
	for lp in [Vector3(-4, 3, -4), Vector3(4, 3, 4)]:
		var l := OmniLight3D.new()
		l.position = lp
		l.light_color = candle
		l.light_energy = 1.8
		l.omni_range = 9.0
		add_child(l)


func _make_prop(id: String, label: String, evidence: String, pos: Vector3, color: Color) -> Area3D:
	var area := Area3D.new()
	area.name = id
	area.add_to_group("interactables")
	area.position = pos
	area.set_script(load("res://scripts/interaction/interactable.gd"))
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.3
	cyl.bottom_radius = 0.24
	cyl.height = 0.06
	visual.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color.darkened(0.4)
	mat.emission_energy_multiplier = 0.5
	visual.material_override = mat
	area.add_child(visual)
	var prompt := Label3D.new()
	prompt.name = "PromptLabel"
	prompt.text = "[E] " + label
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate = Color("e8a34d")
	prompt.outline_size = 8
	prompt.visible = false
	prompt.position = Vector3(0, 0.8, 0)
	area.add_child(prompt)
	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.8
	shape.shape = sph
	area.add_child(shape)
	area.set("interact_id", id)
	area.set("display_name", label)
	area.set("evidence_id", evidence)
	return area


func _build_props() -> void:
	add_child(_make_prop("PropDish", "The Untouched Sin-Dish", "EVD-DISH",
			Vector3(-2.5, 0.3, -3), Color("e8a34d")))
	add_child(_make_prop("PropPage", "The Torn First Page", "EVD-TORN-PAGE",
			Vector3(3.5, 0.3, 1), Color("d9cbb2")))
	add_child(_make_prop("PropRegister", "The Burial Register Entry", "EVD-GRAVE",
			Vector3(-4, 0.3, 4), Color("c4b497")))

	# Observation-gated hidden clue (level 2 reveals it)
	var clue := Area3D.new()
	clue.name = "HiddenClueWall"
	clue.position = Vector3(6.5, 1.6, -6.5)
	clue.set_script(load("res://scripts/interaction/hidden_clue.gd"))
	var cl_shape := CollisionShape3D.new()
	var cl_sph := SphereShape3D.new()
	cl_sph.radius = 0.9
	cl_shape.shape = cl_sph
	clue.add_child(cl_shape)
	var cl_prompt := Label3D.new()
	cl_prompt.name = "PromptLabel"
	cl_prompt.text = "[E] A scratched mark behind the candle"
	cl_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cl_prompt.modulate = Color("e8a34d")
	cl_prompt.visible = false
	clue.add_child(cl_prompt)
	add_child(clue)
	clue.set("interact_id", "INT-SCRATCH")
	clue.set("display_name", "A scratched mark")
	clue.set("evidence_id", "EVD-LEDGER")
	clue.set("observation_level_required", 2)

	# canon NPC: Gwendolyn Meredith (CHR-03) — placeholder visual documented
	var npc := Node3D.new()
	npc.name = "Gwendolyn"
	npc.position = Vector3(2.5, 0.0, -2.5)
	npc.set_script(load("res://scripts/npc/npc_base.gd"))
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
	lbl.text = "Gwendolyn Meredith"
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.modulate = Color("d9cbb2")
	lbl.outline_size = 6
	lbl.pixel_size = 0.01
	lbl.position = Vector3(0, 2.0, 0)
	npc.add_child(lbl)
	var nprompt := Label3D.new()
	nprompt.name = "PromptLabel"
	nprompt.text = "[E] Speak with Gwendolyn Meredith"
	nprompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nprompt.modulate = Color("e8a34d")
	nprompt.outline_size = 6
	nprompt.visible = false
	nprompt.position = Vector3(0, 1.9, 0)
	npc.add_child(nprompt)
	var area := Area3D.new()
	area.name = "InteractArea"
	var ashape := CollisionShape3D.new()
	var asph := SphereShape3D.new()
	asph.radius = 1.0
	ashape.shape = asph
	area.add_child(ashape)
	npc.add_child(area)
	add_child(npc)


# ── self-test (TLS_TEST=1) ────────────────────────────────────────
func _check(label: String, ok: bool) -> void:
	if ok:
		print("TLS-ROOM-TEST ok: ", label)
	else:
		print("TLS-ROOM-TEST FAIL: ", label)
		_failures += 1


func _self_test() -> void:
	print("TLS-ROOM-TEST: begin")
	var player := get_tree().get_first_node_in_group("player")
	_check("player present with real rig",
			player != null and player.get_node_or_null("Visual/TLS_Rig_Human_Edmund") != null)
	_check("interactables present", get_tree().get_nodes_in_group("interactables").size() >= 3)
	var runner := get_node_or_null("/root/DialogueRunner")
	_check("dialogue runner loaded", runner != null and runner.has_tree("CHR-03"))
	var case_mgr := get_node_or_null("/root/CaseManager")
	_check("case manager data", case_mgr != null and case_mgr.evidence_count() == 16)
	var ui := get_node_or_null("/root/EdmundUI")
	_check("ui orchestrator panels", ui != null and ui.journal != null and ui.dialogue_ui != null)
	ui.test_open_all_panels()
	_check("ui open/close cycle", not ui._any_panel_open())
	# NPC interaction → dialogue starts (player input locked)
	var gwen := get_node("Gwendolyn")
	var ok: bool = gwen.try_interact(player)
	_check("npc try_interact starts dialogue", ok and runner.active_npc == "CHR-03")
	_check("player locked during dialogue", player.input_locked)
	_check("dialogue ui visible", ui.dialogue_ui.is_open)
	runner.choose({"id": "T-END", "next": ""})
	_check("dialogue end unlocks player", not player.input_locked and runner.active_npc == "")
	# evidence collect via the village-compatible interactable path
	var dish := get_node("PropDish")
	var collected: bool = dish.try_interact(player)
	_check("evidence prop collects via E-path", collected and case_mgr.has_evidence("EVD-DISH"))
	# examine → detail revealed
	var det: Dictionary = case_mgr.examine_evidence("EVD-DISH")
	_check("examine reveals detail", String(det.get("examine_detail", "")) != "")
	# hidden clue gated by observation
	await skill_check(case_mgr)
	print("TLS-ROOM-TEST result=%s" % ("PASS" if _failures == 0 else "FAIL(%d)" % _failures))
	get_tree().quit(0 if _failures == 0 else 1)


func skill_check(case_mgr: Node) -> void:
	var clue := get_node("HiddenClueWall")
	var skills := get_node_or_null("/root/SkillSystem")
	_check("hidden clue hidden at observation 1", not clue.visible)
	while skills.level("observation") < 2:
		skills.add_xp("observation", 100, "test")
	await get_tree().process_frame
	_check("hidden clue revealed at observation 2", clue.visible)
	_check("clue joins interactables when revealed", clue.is_in_group("interactables"))
	var got: bool = clue.try_interact(get_tree().get_first_node_in_group("player"))
	_check("clue grants evidence", got and case_mgr.has_evidence("EVD-LEDGER"))
