# Village — the main scene script. Builds a small Gothic-mystery slice of
# Blackthorne procedurally (keep it cheap: ~40 boxes + 2 lights + fog),
# wires the world palette/fog values from the ORIGINAL blockout JSON, and
# runs the automated self-test when TLS_TEST=1 (headless validation on CI
# or in this dev sandbox — no claim about the target device).
extends Node3D

const PALETTE_DEFAULT := {
	"SLT": Color("3A4550"), "MSS": Color("5A6B4A"), "BRF": Color("6E5340"),
	"CDL": Color("E8A34D"), "SBL": Color("7FA8C9"), "INK": Color("1C2226"),
	"PPR": Color("D9CBB2"),
}

var _fps_label: Label
var _fps_accum := 0.0
var _fps_frames := 0
var _fps_min := 999999.0
var _fps_max := 0.0
var _fps_last := 0.0
var _started := 0

@export var run_self_test: bool = false


func _ready() -> void:
	_started = Time.get_ticks_msec()
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	var pal: Dictionary = core.palette() if core else PALETTE_DEFAULT
	if pal.is_empty():
		pal = PALETTE_DEFAULT
	# The FULL village (feature/blackthorne-village) is built by the
	# VillageWorld child node (scripts/world/village_builder.gd). The old
	# primitive slice below stays as documented fallback ONLY when that
	# builder is absent (kept for the phase-2 branch compatibility).
	var has_village_builder: bool = get_node_or_null("VillageWorld") != null
	if not has_village_builder:
		_build_world(pal)
	_setup_environment()
	_setup_fps_counter()
	_setup_ambience()
	# UI scenes (title + journal) instantiated here so the main scene stays one file.
	var title_ui: CanvasLayer = load("res://scenes/ui/title_controls.tscn").instantiate()
	add_child(title_ui)
	var journal_ui: CanvasLayer = load("res://scenes/ui/journal.tscn").instantiate()
	add_child(journal_ui)
	if OS.get_environment("TLS_TEST").to_int() == 1 or run_self_test:
		await _run_self_test()
		# self-test keeps the game runnable; does not close the window
		get_tree().paused = false


func _hex(c: Variant) -> Color:
	if c is Color:
		return c
	var col: Color = PALETTE_DEFAULT.get(String(c), Color("3A4550"))
	return col


# ── world construction ────────────────────────────────────────────
func _add_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color, name_: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name_
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	mat.metallic = 0.0
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	var col := CollisionShape3D.new()
	var body := StaticBody3D.new()
	body.name = name_ + "Body"
	body.add_child(col)
	# reuse a single BoxShape3D via unique shape per size
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.position = pos
	mi.add_child(body)
	return mi


func _build_world(pal: Dictionary) -> void:
	var ink := _hex(pal.get("INK", "1C2226"))
	var slate := _hex(pal.get("SLT", "3A4550"))
	var moor := _hex(pal.get("MSS", "5A6B4A"))
	var brf := _hex(pal.get("BRF", "6E5340"))
	var paper := _hex(pal.get("PPR", "D9CBB2"))
	var candle := _hex(pal.get("CDL", "E8A34D"))
	# SBL (steel-blue) reserved for the hunger-story scenes per the bible §7.

	var ground_root := Node3D.new()
	ground_root.name = "GroundAndBuildings"
	add_child(ground_root)

	# Ground: 60×60 board — small prototype slice of the 240×250 world.
	_add_box(ground_root, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), moor, "GroundMoor")
	_add_box(ground_root, Vector3(10, 0.22, 60), Vector3(0, 0.02, -28), brf, "NorthLane")
	# Boundary stone + the Sin-Dish beside it (the real Day-1 interactable).
	_add_box(ground_root, Vector3(0.8, 1.4, 0.5), Vector3(-8, 0.7, -12), slate, "BoundaryStone")
	var dish := _make_interactable("INT-DISH", "The Untouched Sin-Dish", "EVD-DISH",
		Vector3(-8, 0.25, -10.6), Color("E8A34D"), "SinDish")
	add_child(dish)
	# The torn ledger page near the cottage door.
	var page := _make_interactable("INT-TORN-PAGE", "Torn Ledger Page", "EVD-TORN-PAGE",
		Vector3(6.2, 0.25, 3.4), paper, "TornPage")
	add_child(page)
	# The father's grave marker (churchyard side).
	_add_box(ground_root, Vector3(0.7, 1.1, 0.25), Vector3(12, 0.55, -10), slate, "JosiahGrave")
	var register := _make_interactable("INT-GRAVE-REGISTER", "Burial Register Entry", "EVD-GRAVE",
		Vector3(12, 0.25, -8.4), paper, "Register")
	add_child(register)

	# A few cottages (from the blockout's cottage style: SLT walls, INK trim).
	var cottage_rects := [Vector2(-6, 8), Vector2(-18, 2), Vector2(14, 6), Vector2(-26, -14)]
	for i in range(cottage_rects.size()):
		_build_cottage(ground_root, cottage_rects[i], slate, ink, candle, i)

	# The inn (bigger, board-and-batten + chimney) on the square's west side.
	_build_inn(ground_root, slate, ink, candle)

	# Perimeter: dead trees (cheap cones), low stone wall ring.
	_build_perimeter(ground_root, ink, moor)

	# The NPC post for Gwendolyn (inn door) — dialogue comes in a later phase.
	_add_box(ground_root, Vector3(0.9, 0.9, 0.2), Vector3(-16.0, 0.45, 9.0), paper, "GwendolynPost")


func _build_cottage(parent: Node3D, at: Vector2, slate: Color, ink: Color, candle: Color, idx: int) -> void:
	var x := at.x
	var z := at.y
	# Walls (4.2 m tall per blockout height_m), 6×5 footprint.
	_add_box(parent, Vector3(6, 4.2, 0.3), Vector3(x, 2.1, z - 2.5), slate, "CottageW%dN" % idx)
	_add_box(parent, Vector3(0.3, 4.2, 5), Vector3(x - 3, 2.1, z), slate, "CottageW%dW" % idx)
	_add_box(parent, Vector3(0.3, 4.2, 5), Vector3(x + 3, 2.1, z), slate, "CottageW%dE" % idx)
	_add_box(parent, Vector3(2.2, 4.2, 0.3), Vector3(x - 1.9, 2.1, z + 2.5), slate, "CottageW%dS1" % idx)
	_add_box(parent, Vector3(2.2, 4.2, 0.3), Vector3(x + 1.9, 2.1, z + 2.5), slate, "CottageW%dS2" % idx)
	# Roof: two slabs (slate).
	_add_box(parent, Vector3(6.8, 0.3, 3.2), Vector3(x, 4.6, z - 1.35), ink, "CottageR%dA" % idx)
	_add_box(parent, Vector3(6.8, 0.3, 3.2), Vector3(x, 4.6, z + 1.35), ink, "CottageR%dB" % idx)
	# Chimney + one candle-lit window (CDL — "the only color of life").
	_add_box(parent, Vector3(0.8, 2.0, 0.8), Vector3(x + 1.5, 5.2, z - 1.0), slate, "CottageCh%d" % idx)
	_add_box(parent, Vector3(1.0, 1.2, 0.1), Vector3(x, 2.4, z - 2.55), candle, "CottageWin%d" % idx)


func _build_inn(parent: Node3D, slate: Color, ink: Color, candle: Color) -> void:
	var x := -16.0
	var z := 12.0
	_add_box(parent, Vector3(10, 5.4, 0.4), Vector3(x, 2.7, z - 4), slate, "InnN")
	_add_box(parent, Vector3(0.4, 5.4, 8), Vector3(x - 5, 2.7, z), slate, "InnW")
	_add_box(parent, Vector3(0.4, 5.4, 8), Vector3(x + 5, 2.7, z), slate, "InnE")
	_add_box(parent, Vector3(3.6, 5.4, 0.4), Vector3(x - 3.2, 2.7, z + 4), slate, "InnS1")
	_add_box(parent, Vector3(3.6, 5.4, 0.4), Vector3(x + 3.2, 2.7, z + 4), slate, "InnS2")
	# Big roof.
	_add_box(parent, Vector3(11.5, 0.4, 5.2), Vector3(x, 6.1, z - 2.4), ink, "InnRoofA")
	_add_box(parent, Vector3(11.5, 0.4, 5.2), Vector3(x, 6.1, z + 2.4), ink, "InnRoofB")
	# Two candle windows on the inn face + hanging sign post.
	_add_box(parent, Vector3(1.2, 1.4, 0.12), Vector3(x - 2.5, 3.0, z - 4.2), candle, "InnWin1")
	_add_box(parent, Vector3(1.2, 1.4, 0.12), Vector3(x + 2.5, 3.0, z - 4.2), candle, "InnWin2")
	_add_box(parent, Vector3(0.15, 1.6, 0.15), Vector3(x + 4.0, 5.4, z - 4.6), ink, "InnSignArm")


func _build_perimeter(parent: Node3D, ink: Color, moor: Color) -> void:
	# Dead trees: trunk + cone canopy, 10 around the clearing.
	var rng := RandomNumberGenerator.new()
	rng.seed = 18471021
	for i in range(10):
		var ang := TAU * float(i) / 10.0
		var r := 27.0 + rng.randf_range(-1.5, 1.5)
		var px := cos(ang) * r
		var pz := sin(ang) * r
		_add_box(parent, Vector3(0.35, 4.2, 0.35), Vector3(px, 2.1, pz), ink, "TreeTrunk%d" % i)
		var mi := MeshInstance3D.new()
		mi.name = "TreeTop%d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.05
		cone.bottom_radius = 1.6
		cone.height = 3.4
		mi.mesh = cone
		var mat := StandardMaterial3D.new()
		mat.albedo_color = moor.darkened(0.35)
		mi.material_override = mat
		mi.position = Vector3(px, 4.6, pz)
		parent.add_child(mi)
	# Low drystone wall segments at the square's south edge.
	for i in range(7):
		_add_box(parent, Vector3(3.4, 0.9, 0.4), Vector3(-10.0 + i * 3.5, 0.45, 24.0), ink, "WallSeg%d" % i)


func _make_interactable(id: String, label: String, evidence: String, pos: Vector3, col: Color, mesh_name: String) -> Area3D:
	var area := Area3D.new()
	area.name = mesh_name
	area.add_to_group("interactables")
	area.position = pos
	area.set_script(load("res://scripts/interaction/interactable.gd"))
	# Visual: small flat cylinder (the dish) or thin box (page/register).
	var visual := MeshInstance3D.new()
	visual.name = "Visual"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.45 if id == "INT-DISH" else 0.22
	cyl.bottom_radius = cyl.top_radius * 0.8
	cyl.height = 0.08 if id == "INT-DISH" else 0.02
	visual.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col.darkened(0.4)
	mat.emission_energy_multiplier = 0.6
	visual.material_override = mat
	area.add_child(visual)
	# Prompt label above the item.
	var prompt := Label3D.new()
	prompt.name = "PromptLabel"
	prompt.text = "[E] " + label
	prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate = Color("E8A34D")
	prompt.outline_size = 8
	prompt.visible = false
	prompt.position = Vector3(0, 0.9, 0)
	area.add_child(prompt)
	# Collision sphere for the Area3D.
	var col_shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.8
	col_shape.shape = sph
	area.add_child(col_shape)
	# Set script-exported values AFTER set_script (script properties).
	area.set("interact_id", id)
	area.set("display_name", label)
	area.set("evidence_id", evidence)
	return area


# ── environment: fog + lights (all cheap for Compatibility) ───────
func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	# October overcast: cold slate sky, light valley fog (blockout: day1
	# "thick valley fog, visibility 60 m" — softened for playability).
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("232B31")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("2E3A42")
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_light_color = Color("313D46")
	env.fog_density = 0.012
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.name = "OvercastSun"
	sun.rotation = Vector3(deg_to_rad(-55), deg_to_rad(-30), 0)
	sun.light_color = Color("B8C2CC")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 40.0
	sun.directional_shadow_blend_splits = false
	add_child(sun)

	# The inn's candle window light (warm point light — the only warmth).
	var candle_light := OmniLight3D.new()
	candle_light.name = "InnCandle"
	candle_light.position = Vector3(-16, 3.2, 8.0)
	candle_light.light_color = Color("E8A34D")
	candle_light.light_energy = 2.2
	candle_light.omni_range = 9.0
	candle_light.shadow_enabled = false
	add_child(candle_light)


# ── ambience: wind loop from the repo's own 04_Audio (licensed asset) ──
func _setup_ambience() -> void:
	var wind_path := "res://assets/audio/tls_snd_002_wind.wav"
	if not FileAccess.file_exists(wind_path):
		return
	var stream: AudioStream = load(wind_path)
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.name = "WindAmbience"
	player.stream = stream
	player.volume_db = -8.0
	player.autoplay = true
	player.max_distance = 200.0
	player.unit_size = 8.0
	# wind carries over the whole moor
	player.position = Vector3(0, 8, 0)
	add_child(player)
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = stream.data.size() / 2


func _setup_fps_counter() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "FPSLayer"
	add_child(canvas)
	_fps_label = Label.new()
	_fps_label.name = "FpsLabel"
	_fps_label.position = Vector2(12, 70)
	_fps_label.add_theme_font_size_override("font_size", 16)
	_fps_label.add_theme_color_override("font_color", Color("E8A34D"))
	_fps_label.text = "F: fps"
	canvas.add_child(_fps_label)


func _process(delta: float) -> void:
	_fps_accum += delta
	_fps_frames += 1
	if _fps_accum >= 0.5:
		_fps_last = float(_fps_frames) / _fps_accum
		_fps_min = minf(_fps_min, _fps_last)
		_fps_max = maxf(_fps_max, _fps_last)
		_fps_accum = 0.0
		_fps_frames = 0
		if Input.is_action_just_pressed("toggle_fps") or true:
			_fps_label.text = "FPS %d (min %d / max %d)" % [int(round(_fps_last)), int(round(_fps_min)), int(round(_fps_max))]


# ── automated self-test (TLS_TEST=1) ─────────────────────────────
func _run_self_test() -> void:
	get_tree().paused = false
	print("TLS-SELFTEST: begin")
	var failures := 0
	var core: Node = get_tree().get_first_node_in_group("narrative_core")

	# 1) narrative data loaded from the ORIGINAL 05_Narrative JSON
	var counts: Dictionary = core.test_counts()
	print("TLS-SELFTEST counts=", JSON.stringify(counts))
	if int(counts.get("evidence_total", 0)) != 16:
		print("TLS-SELFTEST FAIL: evidence_total != 16")
		failures += 1
	if int(counts.get("dialogue_nodes", 0)) != 12:
		print("TLS-SELFTEST FAIL: dialogue_nodes != 12")
		failures += 1
	if str(counts.get("dialogue_npc", "")) != "CHR-03":
		print("TLS-SELFTEST FAIL: dialogue_npc != CHR-03")
		failures += 1
	if int(counts.get("world_buildings", 0)) != 21:
		print("TLS-SELFTEST FAIL: world_buildings != 21")
		failures += 1
	if int(counts.get("palette_entries", 0)) < 7:
		print("TLS-SELFTEST FAIL: palette_entries < 7")
		failures += 1

	# 2) evidence collection through the real path
	var ev: Variant = core.collect_evidence("EVD-DISH")
	if ev == null or str(ev.get("id", "")) != "EVD-DISH":
		print("TLS-SELFTEST FAIL: EVD-DISH not collected")
		failures += 1
	var ev2: Variant = core.collect_evidence("EVD-GRAVE")
	if ev2 == null:
		print("TLS-SELFTEST FAIL: EVD-GRAVE not collected")
		failures += 1

	# 3) dialogue node walk: ROOT exists, first choice leads somewhere
	var root: Dictionary = core.start_dialogue()
	if root.is_empty() or str(root.get("id", "")) != "ROOT":
		print("TLS-SELFTEST FAIL: dialogue ROOT missing")
		failures += 1
	var first_choice: Dictionary = root.get("choices", [{}])[0] if not root.get("choices", []).is_empty() else {}
	var next_id: String = str(first_choice.get("next", first_choice.get("id", "")))
	var next_node: Dictionary = core.find_node(next_id)
	if next_node.is_empty():
		print("TLS-SELFTEST FAIL: dialogue branch dead-end at %s" % next_id)
		failures += 1

	# 4) interactables present in scene tree
	var n_interact := get_tree().get_nodes_in_group("interactables").size()
	print("TLS-SELFTEST interactables=", n_interact)
	if n_interact < 3:
		print("TLS-SELFTEST FAIL: interactables < 3")
		failures += 1

	# 4b) village feature checks: doors, drawers, readers, lights, evidence,
	# building shells, world-bounds walls — the full Blackthorne contract
	var doors := 0
	var drawers := 0
	var readers := 0
	var lights_kind := 0
	var evidence_kind := 0
	var bodies := 0
	var bounds_walls := 0
	for n in get_tree().get_nodes_in_group("interactables"):
		var kind: String = str(n.get("interact_kind"))
		match kind:
			"door": doors += 1
			"drawer": drawers += 1
			"read": readers += 1
			"light": lights_kind += 1
			"evidence": evidence_kind += 1
	print("TLS-SELFTEST kinds: doors=%d drawers=%d readers=%d lights=%d evidence=%d" % [doors, drawers, readers, lights_kind, evidence_kind])
	if doors < 7:
		print("TLS-SELFTEST FAIL: doors < 7 (church+inn+store+doctor+edmund+3 houses)")
		failures += 1
	if drawers < 3:
		print("TLS-SELFTEST FAIL: drawers < 3")
		failures += 1
	if readers < 7:
		print("TLS-SELFTEST FAIL: readers < 7 (notice/signs/registers)")
		failures += 1
	if lights_kind < 2:
		print("TLS-SELFTEST FAIL: light interactables < 2")
		failures += 1
	if evidence_kind < 4:
		print("TLS-SELFTEST FAIL: evidence interactables < 4")
		failures += 1

	# 4c) collision integrity: count StaticBodies + the 4 world-bounds walls
	for node in get_tree().get_nodes_in_group("interactables"):
		pass
	recursive_count_bodies(self)
	print("TLS-SELFTEST static_bodies=%d bounds_walls=%d" % [body_count_total, bounds_count_total])
	if bounds_count_total < 4:
		print("TLS-SELFTEST FAIL: world bounds walls < 4 (player could fall off)")
		failures += 1
	if body_count_total < 120:
		print("TLS-SELFTEST FAIL: static bodies < 120 (collision missing?)")
		failures += 1

	# 4d) door behavior: open one, verify collision disabled, close it
	var church_door: Area3D = null
	for n in get_tree().get_nodes_in_group("interactables"):
		if str(n.name) == "church_door":
			church_door = n
			break
	if church_door:
		church_door.try_interact(null)   # open
		var col: CollisionShape3D = church_door.get_node_or_null("Hinge/DoorBody/DoorCollision")
		if col == null:
			print("TLS-SELFTEST FAIL: church door has no collision shape")
			failures += 1
		else:
			await get_tree().create_timer(0.05).timeout  # let set_deferred land
			if col.disabled:
				print("TLS-SELFTEST FAIL: open door still blocks (collision not disabled)")
				failures += 1
			await get_tree().create_timer(0.55).timeout   # let tween finish
			church_door.try_interact(null)   # close
			await get_tree().create_timer(0.6).timeout
			if col.disabled:
				print("TLS-SELFTEST FAIL: closed door collision should be enabled")
				failures += 1
	else:
		print("TLS-SELFTEST FAIL: church_door not found")
		failures += 1

	# 4e) drawer behavior: open and close
	var inn_drawer: Area3D = null
	for n in get_tree().get_nodes_in_group("interactables"):
		if str(n.name) == "inn_drawer":
			inn_drawer = n
			break
	if inn_drawer:
		inn_drawer.try_interact(null)
		await get_tree().create_timer(0.45).timeout
		inn_drawer.try_interact(null)
	else:
		print("TLS-SELFTEST FAIL: inn_drawer not found")
		failures += 1

	# 4f) reading overlay opens and closes
	var notice: Area3D = null
	for n in get_tree().get_nodes_in_group("interactables"):
		if str(n.name) == "square_notice":
			notice = n
			break
	if notice:
		notice.try_interact(null)
		await get_tree().create_timer(0.2).timeout
		var overlay: CanvasLayer = get_tree().get_first_node_in_group("reading_overlay")
		if overlay == null:
			print("TLS-SELFTEST FAIL: reading overlay did not spawn")
			failures += 1
	else:
		print("TLS-SELFTEST FAIL: square_notice not found")
		failures += 1

	# 5) world nodes sanity
	var n_meshes := 0
	for node in get_children():
		if node is Node3D:
			n_meshes += 1
	print("TLS-SELFTEST node3d_children=", n_meshes)

	# 6) fps measured for ~1.5 s in THIS environment (not the target device)
	await get_tree().create_timer(1.5).timeout
	print("TLS-SELFTEST fps=%.1f (sandbox-only, NOT the target device)" % _fps_last)

	var elapsed := Time.get_ticks_msec() - _started
	print("TLS-SELFTEST total_frame_ms=%d" % elapsed)
	print("TLS-SELFTEST result=%s" % ("PASS" if failures == 0 else "FAIL(%d)" % failures))
	set_meta("tls_selftest_result", "PASS" if failures == 0 else "FAIL")
	set_meta("tls_selftest_failures", failures)
	get_tree().call_deferred("quit", 0 if failures == 0 else 1)
	print("TLS-SELFTEST: end")


# recursive body/bounds counters (self-test helpers)
var body_count_total := 0
var bounds_count_total := 0


func recursive_count_bodies(node: Node) -> void:
	body_count_total = 0
	bounds_count_total = 0
	_count_bodies(node)


func _count_bodies(node: Node) -> void:
	if node is StaticBody3D:
		body_count_total += 1
		if str(node.name).begins_with("Bounds"):
			bounds_count_total += 1
	for child in node.get_children():
		_count_bodies(child)
