# UNIFIED INTERACTION SYSTEM — THE LAST SIN: Blackthorne village.
# ONE class handles every interactive object in the village. No per-item code
# duplication: builders only set `interact_kind` + data fields, this script
# does the rest (prompt text, E-key handling, door animation, locked-gates,
# evidence collection, reading overlay, drawer animation).
#
# Kinds:
#   door        — swings open/closed; `locked_by` blocks it until a
#                 narrative condition is met (key/flag/story gate)
#   drawer      — slides out revealing contents (hidden evidence spots)
#   read        — letters/books/signs: opens the reading overlay
#   evidence    — collectible (routes through NarrativeCore, real JSON data)
#   examine     — flavor examination text (world building, hints)
#   light       — toggles an OmniLight3D child (candles/lamps)
#
# Works with the EXISTING player scanner (scripts/interaction/interaction_scanner.gd)
# and its "interactables" group — no player-controller changes (per the brief).
extends Area3D

signal state_changed(node: Area3D, new_open: bool)

@export_enum("door", "drawer", "read", "evidence", "examine", "light") var interact_kind: String = "examine"
@export var display_name: String = "Something"
@export var evidence_id: String = ""            # for kind=evidence
@export var text_body: String = ""              # for kind=read / examine body
@export var locked_by: String = ""              # door: narrative flag required, "" = unlocked
@export var locked_msg: String = "It is locked."  # shown when blocked
@export var unlock_hint: String = ""            # door: e.g. "Requires the Y Porth key"
@export var swings_open: bool = true            # door: true=swing, false=slide

var is_open := false
var _animating := false
var _closed_transform: Transform3D
var _prompt: Label3D

@onready var _hinge: Node3D = get_node_or_null("Hinge")
@onready var _visual: Node3D = get_node_or_null("Visual")


func _ready() -> void:
	add_to_group("interactables")
	_closed_transform = (_hinge if _hinge else self).transform
	_prompt = _make_prompt()
	_prompt.visible = false
	add_child(_prompt)
	if interact_kind == "light":
		var lamp: OmniLight3D = get_node_or_null("Lamp")
		if lamp:
			lamp.visible = true  # lamps start lit; toggling hides


func _make_prompt() -> Label3D:
	var l := Label3D.new()
	l.name = "PromptLabel"
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color("E8A34D")
	l.outline_size = 8
	l.font_size = 40
	l.pixel_size = 0.011
	l.no_depth_test = true
	l.position = Vector3(0, 1.2, 0)
	return l


func set_prompt_visible(v: bool) -> void:
	_prompt.visible = v
	if v:
		_prompt.text = _prompt_text()


func _prompt_text() -> String:
	match interact_kind:
		"door":
			if locked_by != "" and not _gate_open(locked_by):
				return "%s — %s" % [display_name, unlock_hint if unlock_hint != "" else locked_msg]
			return "%s — %s [E]" % [display_name, "Close" if is_open else "Open"]
		"drawer":
			return "%s — %s [E]" % [display_name, "Close" if is_open else "Open"]
		"read":
			return "Read: %s [E]" % display_name
		"evidence":
			return "Examine: %s [E]" % display_name if not is_open else "Taken"
		"light":
			return "%s [E]" % display_name
	return "Examine: %s [E]" % display_name


# ── public entry (called by the EXISTING scanner on E) ────────────
func try_interact(_player_body: Node) -> bool:
	match interact_kind:
		"door":
			return _interact_door()
		"drawer":
			return _interact_drawer()
		"read":
			return _interact_read()
		"evidence":
			return _interact_evidence()
		"light":
			return _interact_light()
		_:
			return _interact_examine()


# ── narrative gate (talks to NarrativeCore session flags — real system) ──
func _gate_open(flag: String) -> bool:
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core and flag in core.session_flags:
		return true
	# story-known keys currently held by the player are flags set on the core
	return false


func _interact_door() -> bool:
	if locked_by != "" and not is_open and not _gate_open(locked_by):
		_show_float(locked_msg if unlock_hint == "" else locked_msg, 2.2)
		return true  # interacted (denied) — still consumes the key
	if _animating:
		return false
	is_open = not is_open
	_animate_door()
	return true


func _interact_drawer() -> bool:
	if _animating:
		return false
	is_open = not is_open
	_animate_drawer()
	return true


func _interact_read() -> bool:
	var reader: CanvasLayer = _get_reader()
	if reader:
		reader.open_text(display_name, text_body if text_body != "" else "(blank)")
	return true


func _interact_evidence() -> bool:
	if is_open:
		return false
	var core: Node = get_tree().get_first_node_in_group("narrative_core")
	if core and core.has_method("collect_evidence"):
		var ev: Variant = core.collect_evidence(evidence_id)
		if ev != null:
			is_open = true
			_show_float("Taken: %s" % str(ev.get("name", display_name)), 2.5)
			var visual: Node3D = get_node_or_null("Visual")
			if visual:
				visual.visible = false
			return true
	return false


func _interact_light() -> bool:
	var lamp: OmniLight3D = get_node_or_null("Lamp")
	if lamp:
		lamp.visible = not lamp.visible
	return true


func _interact_examine() -> bool:
	_show_float(text_body if text_body != "" else "Nothing more to learn here.", 3.0)
	return true


# ── animation (tween on hinge rotation / drawer slide) ────────────
func _animate_door() -> void:
	var node: Node3D = _hinge if _hinge else self
	var tw := create_tween()
	_animating = true
	if swings_open:
		var target := 0.0 if not is_open else (sign(1.0) * 1.9)
		tw.tween_property(node, "rotation:y", target, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		var target_vec: Vector3 = _closed_transform.origin + (Vector3(0, 0, 1.1) if is_open else Vector3.ZERO)
		tw.tween_property(node, "position", target_vec, 0.4)
	tw.tween_callback(func() -> void: _animating = false)
	# unlock collision while open so the player can pass
	_set_door_collision(not is_open)
	state_changed.emit(self, is_open)


func _set_door_collision(blocks: bool) -> void:
	var col: CollisionShape3D = get_node_or_null("DoorCollision")
	if col:
		col.set_deferred("disabled", not blocks)


func _animate_drawer() -> void:
	var node: Node3D = _hinge if _hinge else self
	var tw := create_tween()
	_animating = true
	var target: Vector3 = node.position + (Vector3(0, 0, -0.45) if is_open else Vector3.ZERO)
	tw.tween_property(node, "position", target, 0.35).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void: _animating = false)


# ── floating world-space message (shared) ────────────────────────
func _show_float(text: String, seconds: float) -> void:
	var l := Label3D.new()
	l.text = text
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = Color("D9CBB2")
	l.outline_size = 8
	l.font_size = 34
	l.pixel_size = 0.012
	l.no_depth_test = true
	l.position = Vector3(0, 0.35, 0)
	add_child(l)
	var tw := create_tween()
	tw.tween_property(l, "position:y", 1.4, seconds).set_trans(Tween.TRANS_LINEAR)
	tw.parallel().tween_property(l, "modulate:a", 0.0, seconds).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)


# ── reading overlay access (created once by the village root) ─────
func _get_reader() -> CanvasLayer:
	var n: CanvasLayer = get_tree().get_first_node_in_group("reading_overlay")
	if n == null:
		n = _create_reader()
	return n


func _create_reader() -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = "ReadingOverlay"
	layer.add_to_group("reading_overlay")
	layer.set_script(load("res://scripts/ui/reading_overlay.gd"))
	get_tree().current_scene.add_child(layer)
	return layer
